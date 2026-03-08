if Rails.env.production? &&
   ENV["KUBERNETES_SERVICE_HOST"].present? &&
   ENV["SECRET_KEY_BASE_DUMMY"].blank?

  require "prometheus/client"
  require "prometheus/middleware/collector"
  require "prometheus/middleware/exporter"
end
