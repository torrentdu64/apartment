class KubernetesTenantProvisioner
  NAMESPACE = "apartment-app"
  PG_IMAGE  = "postgres:18"

  def self.provision(tenant)
    new(tenant).provision
  end

  def self.deprovision(tenant)
    new(tenant).deprovision
  end

  def initialize(tenant)
    @tenant   = tenant
    @name     = "postgres-#{tenant.schema_name}"  # e.g. postgres-acme
    @client   = K8S_CLIENT
  end

  def provision
    Rails.logger.info "[K8s] Provisioning dedicated Postgres for tenant: #{@tenant.schema_name}"

    create_pvc
    create_statefulset
    create_service
    wait_until_ready
    run_tenant_migrations

    Rails.logger.info "[K8s] Tenant #{@tenant.schema_name} provisioned at #{service_host}"
  end

  def deprovision
    Rails.logger.info "[K8s] Deprovisioning Postgres for tenant: #{@tenant.schema_name}"

    [ @client.api("apps/v1").resource("statefulsets", namespace: NAMESPACE),
     @client.api("v1").resource("services",          namespace: NAMESPACE),
     @client.api("v1").resource("persistentvolumeclaims", namespace: NAMESPACE)
    ].each do |resource|
      resource.delete(@name) rescue K8s::Error::NotFound
    end
  end

  private

  def create_pvc
    @client.api("v1").resource("persistentvolumeclaims", namespace: NAMESPACE).create_resource(
      K8s::Resource.new(
        apiVersion: "v1",
        kind: "PersistentVolumeClaim",
        metadata: { name: @name, namespace: NAMESPACE, labels: { tenant: @tenant.schema_name } },
        spec: {
          accessModes: [ "ReadWriteOnce" ],
          resources: { requests: { storage: "2Gi" } },
          storageClassName: "local-path"
        }
      )
    )
    Rails.logger.info "[K8s] PVC created: #{@name}"
  rescue K8s::Error::Conflict
    Rails.logger.warn "[K8s] PVC already exists: #{@name}"
  end

  def create_statefulset
  @client.api("apps/v1").resource("statefulsets", namespace: NAMESPACE).create_resource(
    K8s::Resource.new(
      apiVersion: "apps/v1",
      kind: "StatefulSet",
      metadata: { name: @name, namespace: NAMESPACE, labels: { tenant: @tenant.schema_name } },
      spec: {
        serviceName: "#{@name}-service",
        replicas: 1,
        selector: { matchLabels: { app: @name } },
        template: {
          metadata: { labels: { app: @name, role: "tenant-postgres", tenant: @tenant.schema_name } },
          spec: {
            securityContext: { fsGroup: 999, runAsUser: 999 },
            containers: [
              # --- existing postgres container (unchanged) ---
              {
                name: "postgres",
                image: PG_IMAGE,
                ports: [ { containerPort: 5432 } ],
                env: [
                  { name: "POSTGRES_USER",     value: "postgres" },
                  { name: "POSTGRES_PASSWORD", value: pg_password },
                  { name: "POSTGRES_DB",       value: @tenant.schema_name },
                  { name: "PGDATA",            value: "/var/lib/postgresql/data/pgdata" }
                ],
                volumeMounts: [ {
                  name: "postgres-storage",
                  mountPath: "/var/lib/postgresql/data"
                } ],
                readinessProbe: {
                  exec: { command: [ "pg_isready", "-U", "postgres" ] },
                  initialDelaySeconds: 5,
                  periodSeconds: 5
                }
              },
              # --- ADD: postgres exporter sidecar ---
              {
                name: "postgres-exporter",
                image: "prometheuscommunity/postgres-exporter:v0.15.0",
                ports: [ { containerPort: 9187, name: "metrics" } ],
                env: [
                  {
                    name: "DATA_SOURCE_URI",
                    value: "localhost:5432/#{@tenant.schema_name}?sslmode=disable"
                  },
                  { name: "DATA_SOURCE_USER", value: "postgres" },
                  { name: "DATA_SOURCE_PASS", value: pg_password }
                ],
                resources: {
                  requests: { memory: "32Mi", cpu: "10m" }
                }
              }
            ],
            volumes: [ {
              name: "postgres-storage",
              persistentVolumeClaim: { claimName: @name }
            } ]
          }
        }
      }
    )
  )
    Rails.logger.info "[K8s] StatefulSet created: #{@name}"
  rescue K8s::Error::Conflict
    Rails.logger.warn "[K8s] StatefulSet already exists: #{@name}"
  end

  def create_service
    @client.api("v1").resource("services", namespace: NAMESPACE).create_resource(
      K8s::Resource.new(
        apiVersion: "v1",
        kind: "Service",
        metadata: { name: "#{@name}-service", namespace: NAMESPACE, labels: { tenant: @tenant.schema_name } },
        spec: {
          selector: { app: @name },
          ports: [
            { port: 5432, targetPort: 5432, name: "postgres" },
            { port: 9187, targetPort: 9187, name: "metrics" }  # ← ADD
          ],
          clusterIP: "None"
        }
      )
    )
    Rails.logger.info "[K8s] Service created: #{@name}-service"
  rescue K8s::Error::Conflict
    Rails.logger.warn "[K8s] Service already exists: #{@name}-service"
  end

  def wait_until_ready(timeout: 120, interval: 3)
    Rails.logger.info "[K8s] Waiting for #{@name} to be ready..."
    deadline = Time.now + timeout

    loop do
      pod = @client.api("v1").resource("pods", namespace: NAMESPACE)
                   .list(labelSelector: "app=#{@name}")
                   .first

      if pod&.dig(:status, :conditions)
              &.any? { |c| c[:type] == "Ready" && c[:status] == "True" }
        Rails.logger.info "[K8s] #{@name} is ready"
        break
      end

      raise "Timeout waiting for #{@name}" if Time.now > deadline
      sleep interval
    end
  end

  def run_tenant_migrations
    Rails.logger.info "[K8s] Running migrations for #{@tenant.schema_name} on dedicated instance"

    # Connect directly to the new dedicated postgres instance
    dedicated_config = {
      adapter:  "postgresql",
      host:     service_host,
      port:     5432,
      database: @tenant.schema_name,
      username: "postgres",
      password: pg_password,
      pool:     2
    }

    ActiveRecord::Base.establish_connection(dedicated_config)

    path = @tenant.migrations_path
    if Dir.exist?(path) && Dir["#{path}/*.rb"].any?
      ActiveRecord::MigrationContext.new(path).migrate
    end
  ensure
    # Always restore the main connection
    ActiveRecord::Base.establish_connection(:production)
  end

  def service_host
    "#{@name}-service.#{NAMESPACE}.svc.cluster.local"
  end

  def pg_password
    # Per-tenant password derived from a master secret + tenant name
    # In production use a proper secret manager
    @pg_password ||= Digest::SHA256.hexdigest("#{ENV['SECRET_KEY_BASE']}-#{@tenant.schema_name}")[0..31]
  end
end
