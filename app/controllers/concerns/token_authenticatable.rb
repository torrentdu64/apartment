module TokenAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_token!
    before_action :switch_tenant_schema!
    attr_reader :current_api_user, :current_tenant
  end

  private

  def authenticate_token!
    token = request.headers["Authorization"]&.sub(/\ABearer /, "")

    render json: { error: "Missing token" }, status: :unauthorized and return unless token.present?

    # Always look up in public schema
    @current_api_user = Apartment::Tenant.switch("public") do
      User.find_by(api_token: token)
    end

    render json: { error: "Invalid token" }, status: :unauthorized unless @current_api_user
  end

  def switch_tenant_schema!
    return unless @current_api_user

    @current_tenant = Apartment::Tenant.switch("public") do
      @current_api_user.tenant
    end

    unless @current_tenant
      render json: { error: "No tenant for this user" }, status: :unprocessable_entity and return
    end

    # Switch the connection for all subsequent queries in this request
    Apartment::Tenant.switch!(@current_tenant.schema_name)
  end
end
