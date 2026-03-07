class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create

  def new; end

  def create
    # Always authenticate against the public schema
    user = Apartment::Tenant.switch("public") do
      User.find_by(email: params[:email].to_s.strip.downcase)
    end

    if user&.authenticate(params[:password])
      start_new_session_for(user)

      # Redirect to the user's tenant subdomain
      if user.tenant
        redirect_to "#{request.protocol}#{user.tenant.subdomain}.#{request.domain}",
                    allow_other_host: true
      else
        redirect_to root_path, notice: "Signed in, but no workspace found."
      end
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    terminate_session
    redirect_to sign_in_path, notice: "Signed out successfully."
  end
end
