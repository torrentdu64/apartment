# frozen_string_literal: true

require "apartment/elevators/subdomain"

Apartment.configure do |config|
  # Keep User and Tenant in the public schema — never tenant-scoped
  config.excluded_models = %w[User Tenant]

  # Dynamically load all tenant schema names from the DB
  config.tenant_names = -> { Tenant.pluck(:schema_name) }

  # PostgreSQL schemas (default true, explicit for clarity)
  # config.use_schemas = true

  # Don't prepend environment to schema names
  # config.prepend_environment = false
end

Rails.application.config.middleware.use(Apartment::Elevators::Subdomain)
