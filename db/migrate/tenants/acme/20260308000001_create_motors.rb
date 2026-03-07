class CreateMotors < ActiveRecord::Migration[8.1]
  def change
    create_table :motors do |t|
      t.string  :name,          null: false
      t.string  :serial_number
      t.integer :horsepower
      t.string  :status, default: "active"
      t.timestamps
    end
  end
end
