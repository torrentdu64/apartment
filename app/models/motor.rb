class Motor < ApplicationRecord
  # Only exists in tenants that have the motors migration
  validates :name, presence: true
end
