# app/models/tenant.rb
class Tenant < ApplicationRecord
  belongs_to :owner, class_name: "User"

  validates :name,        presence: true
  validates :subdomain,   presence: true, uniqueness: true
  validates :schema_name, presence: true, uniqueness: true,
                          format: { with: /\A[a-z0-9_]+\z/ }

  before_validation :derive_schema_name, on: :create
  after_create      :provision_schema
  after_destroy     :deprovision_schema

  def controller_namespace
    schema_name.camelize
  end

  def migrations_path
    Rails.root.join("db", "migrate", "tenants", schema_name).to_s
  end

  def migrations_exist?
    Dir.exist?(migrations_path) && Dir[File.join(migrations_path, "*.rb")].any?
  end

  private

  def derive_schema_name
    self.schema_name ||= subdomain.to_s.downcase.gsub(/[^a-z0-9]/, "_")
  end

  def provision_schema
    Apartment::Tenant.create(schema_name)
    run_tenant_migrations
  rescue Apartment::TenantExists => e
    Rails.logger.warn "[Apartment] Already exists: #{e.message}"
  end

  def deprovision_schema
    Apartment::Tenant.drop(schema_name)
  rescue Apartment::TenantNotFound => e
    Rails.logger.warn "[Apartment] Not found: #{e.message}"
  end

  def run_tenant_migrations
    return unless migrations_exist?

    Rails.logger.info "[Tenant] Running migrations for #{schema_name}"
    Apartment::Tenant.switch(schema_name) do
      ActiveRecord::MigrationContext.new(migrations_path).migrate
    end
  end
end
