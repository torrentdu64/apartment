class ApplicationController < ActionController::Base
  include Authentication

  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :set_current_tenant

  private

  def set_current_tenant
    @current_tenant = Tenant.find_by(subdomain: current_subdomain)
  end

  def current_subdomain
    request.subdomain.presence
  end
end
