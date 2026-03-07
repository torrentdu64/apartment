class CreateTenants < ActiveRecord::Migration[8.1]
  def change
    return unless Apartment::Tenant.current == "public"

    create_table :tenants do |t|
      t.string :name,        null: false
      t.string :schema_name, null: false
      t.string :subdomain,   null: false
      t.references :owner,   null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :tenants, :schema_name, unique: true
    add_index :tenants, :subdomain,   unique: true
  end
end
