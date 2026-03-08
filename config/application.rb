require_relative "boot"

require "rails/all"

# Must require elevator here, before middleware is set up
require "apartment/elevators/subdomain"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Apartment
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])
    # Add prometheus metrics middleware
    if ENV["KUBERNETES_SERVICE_HOST"].present?
      require "prometheus/middleware/collector"
      require "prometheus/middleware/exporter"
      config.middleware.use Prometheus::Middleware::Collector
      config.middleware.use Prometheus::Middleware::Exporter
    end

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
