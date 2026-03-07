module Acme
  class PostsController < Api::BaseController
    # Acme has motors, not posts — but override here for any custom logic
    def index
      # Acme-specific: only show active motors
      render_json Motor.where(status: "active")
    end

    def create
      motor = Motor.create!(params.require(:motor).permit(:name, :serial_number, :horsepower))
      render_json motor, status: :created
    end
  end
end
