class RegistrationsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]

  def new
    @user   = User.new
    @tenant = Tenant.new
  end

  def create
    # All user/tenant creation happens in the PUBLIC schema
    Apartment::Tenant.switch("public") do
      @user = User.new(user_params)

      if @user.save
        # Create tenant — this triggers after_create → provision_tenant_schema
        # which calls Apartment::Tenant.create(schema_name) under the hood
        @tenant = @user.build_tenant(tenant_params)

        if @tenant.save
          start_new_session_for(@user)
          redirect_to tenant_root_path,
                      notice: "Welcome! Your workspace '#{@tenant.name}' is ready."
        else
          render :new, status: :unprocessable_entity
        end
      else
        render :new, status: :unprocessable_entity
      end
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end

  def tenant_params
    params.require(:tenant).permit(:name, :subdomain)
  end
endlass RegistrationsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]

  def new
    @user   = User.new
    @tenant = Tenant.new
  end

  def create
    # All user/tenant creation happens in the PUBLIC schema
    Apartment::Tenant.switch("public") do
      @user = User.new(user_params)

      if @user.save
        # Create tenant — this triggers after_create → provision_tenant_schema
        # which calls Apartment::Tenant.create(schema_name) under the hood
        @tenant = @user.build_tenant(tenant_params)

        if @tenant.save
          start_new_session_for(@user)
          redirect_to tenant_root_path,
                      notice: "Welcome! Your workspace '#{@tenant.name}' is ready."
        else
          render :new, status: :unprocessable_entity
        end
      else
        render :new, status: :unprocessable_entity
      end
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end

  def tenant_params
    params.require(:tenant).permit(:name, :subdomain)
  end
end
