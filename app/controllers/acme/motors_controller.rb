module Acme
  class MotorsController < Api::BaseController
    def index
      render_json Motor.order(created_at: :desc)
    end

    def show
      render_json Motor.find(params[:id])
    end

    def create
      motor = Motor.create!(motor_params)
      render_json motor, status: :created
    end

    def update
      motor = Motor.find(params[:id])
      motor.update!(motor_params)
      render_json motor
    end

    def destroy
      Motor.find(params[:id]).destroy!
      render json: { tenant: Apartment::Tenant.current, deleted: true }
    end

    private

    def motor_params
      params.require(:motor).permit(:name, :serial_number, :horsepower, :status)
    end
  end
end
