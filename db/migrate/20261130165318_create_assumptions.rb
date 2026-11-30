class CreateAssumptions < ActiveRecord::Migration[8.1]
  def change
    create_table :assumptions do |t|
      t.string :key, null: false
      t.decimal :value, precision: 12, scale: 4
      t.decimal :min, precision: 12, scale: 4
      t.decimal :max, precision: 12, scale: 4
      t.string :source, null: false
      t.date :as_of, null: false

      t.timestamps
    end
    add_index :assumptions, :key, unique: true
  end
end
