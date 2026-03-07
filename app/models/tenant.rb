class Tenant < ApplicationRecord
  belongs_to :owner, class_name: "User"

  validates :name,        presence: true
  validates :subdomain,   presence: true, uniqueness: true
  validates :schema_name, presence: true, uniqueness: true,
                          format: { with: /\A[a-z0-9_]+\z/ }

  before_validation :derive_schema_name, on: :create
  after_create      :provision
  after_destroy     :deprovision

  def controller_namespace
    schema_name.camelize
  end

  def migrations_path
    Rails.root.join("db", "migrate", "tenants", schema_name).to_s
  end

  def migrations_exist?
    Dir.exist?(migrations_path) && Dir[File.join(migrations_path, "*.rb")].any?
  end

  # Connection config for this tenant's dedicated Postgres pod
  def database_config
    {
      adapter:  "postgresql",
      host:     "postgres-#{schema_name}-service.apartment-app.svc.cluster.local",
      port:     5432,
      database: schema_name,
      username: "postgres",
      password: Digest::SHA256.hexdigest("#{ENV['SECRET_KEY_BASE']}-#{schema_name}")[0..31],
      pool:     5
    }
  end

  private

  def derive_schema_name
    self.schema_name ||= subdomain.to_s.downcase.gsub(/[^a-z0-9]/, "_")
  end

  def provision
    if Rails.env.production? && defined?(K8S_CLIENT)
      KubernetesTenantProvisioner.provision(self)
    else
      Apartment::Tenant.create(schema_name)
      run_tenant_migrations
    end
  rescue => e
      Rails.logger.error "[Tenant] Provision failed: #{e.message}"
      raise
  end

  def deprovision
    if Rails.env.production? && defined?(K8S_CLIENT)
      KubernetesTenantProvisioner.deprovision(self)
    else
      Apartment::Tenant.drop(schema_name) rescue nil
    end
  end

  def run_tenant_migrations
    return unles migrations_exist?
    Apartment::Tenant.switch(schema_name) do
      ActiveRecord::MigrationContext.new(migrations_path).migrate
    end
  end
end
