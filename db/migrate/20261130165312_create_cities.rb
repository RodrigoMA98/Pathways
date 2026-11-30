class CreateCities < ActiveRecord::Migration[8.1]
  def change
    create_table :cities do |t|
      t.string :name, null: false
      t.string :state, null: false
      t.integer :rent_1br_monthly
      t.decimal :state_income_tax_rate, precision: 6, scale: 4
      t.string :source, null: false
      t.date :as_of, null: false

      t.timestamps
    end
    add_index :cities, :name, unique: true
  end
end
