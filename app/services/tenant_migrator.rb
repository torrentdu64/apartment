class TenantMigrator
  def self.run(tenant)
    path = tenant.migrations_path

    unless tenant.migrations_exist?
      puts "[skip]      #{tenant.schema_name} — no migrations at: #{path}"
      return
    end

    puts "[migrating] #{tenant.schema_name}"
    Apartment::Tenant.switch(tenant.schema_name) do
      ActiveRecord::MigrationContext.new(path).migrate  # no second argument
    end
    puts "[done]      #{tenant.schema_name}"
  end
end
