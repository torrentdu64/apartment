# lib/tasks/tenants.rake
namespace :tenants do
  desc "Migrate a single tenant: rake tenants:migrate TENANT=acme"
  task migrate: :environment do
    name   = ENV.fetch("TENANT") { abort "Provide TENANT=schema_name" }
    tenant = Tenant.find_by!(schema_name: name)
    TenantMigrator.run(tenant)
  end

  desc "Migrate ALL tenants"
  task migrate_all: :environment do
    Tenant.find_each { |t| TenantMigrator.run(t) }
  end
end
