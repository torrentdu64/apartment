# app/controllers/tenant_gateway_controller.rb
class TenantGatewayController < ApplicationController
  include TokenAuthenticatable
  skip_before_action :require_authentication
  skip_before_action :verify_authenticity_token

  def route
    resource         = params[:resource]
    controller_const = "#{resource.camelize}Controller"
    target           = resolve_controller(controller_const)

    unless target
      render json: {
        error: "Resource '#{resource}' not available for tenant '#{@current_tenant.schema_name}'"
      }, status: :not_found
      return
    end

    target.dispatch(resolve_action, request, self.response)
  end

  private

  def resolve_controller(controller_const)
    namespace = @current_tenant.controller_namespace

    "#{namespace}::#{controller_const}".constantize
  rescue NameError
    "Api::#{controller_const}".constantize rescue nil
  end

  def resolve_action
    case request.method.upcase
    when "GET"    then params[:id] ? "show"    : "index"
    when "POST"   then "create"
    when "PATCH"  then "update"
    when "DELETE" then "destroy"
    end
  end
end
