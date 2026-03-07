if Rails.env.production? &&
   ENV["KUBERNETES_SERVICE_HOST"].present? &&
   ENV["SECRET_KEY_BASE_DUMMY"].blank?
  begin
    require "k8s-ruby"
    K8S_CLIENT = K8s::Client.in_cluster_config
    Rails.logger.info "[K8s] Client initialized successfully"
  rescue => e
    Rails.logger.warn "[K8s] Client init failed: #{e.message}"
  end
end
