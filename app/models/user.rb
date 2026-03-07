class User < ApplicationRecord
  # Rails 8 native authentication
  has_secure_password

  has_one :tenant, foreign_key: :owner_id, dependent: :destroy

  validates :email_address, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  # validates :name, presence: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  # Ensure this model always queries the public schema
  # Apartment excludes it, but this makes intent explicit
  def self.current_schema
    "public"
  end

  # Generate a simple API token on create
  before_create :generate_api_token

  private

  def generate_api_token
    self.api_token = SecureRandom.hex(32)
  end
end
