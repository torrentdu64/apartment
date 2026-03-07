module TokenAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_via_token!
    before_action :switch_to_tenant_database!
    attr_reader :current_api_user, :current_tenant
  end

  private

  def authenticate_via_token!
    token = request.headers["Authorization"].to_s.sub(/\ABearer\s+/, "").strip
    return render_error("Missing Authorization header", :unauthorized) if token.blank?

    @current_api_user = User.find_by(api_token: token)
    render_error("Invalid token", :unauthorized) unless @current_api_user
  end

  def switch_to_tenant_database!
    return unless @current_api_user

    @current_tenant = @current_api_user.tenant
    return render_error("No tenant for this user", :unprocessable_entity) unless @current_tenant

    if Rails.env.production?
      # Switch to the tenant's dedicated Postgres pod
      ActiveRecord::Base.establish_connection(@current_tenant.database_config)
    else
      Apartment::Tenant.switch!(@current_tenant.schema_name)
    end
  end

  def render_error(message, status)
    render json: { error: message }, status: status
  end
end
