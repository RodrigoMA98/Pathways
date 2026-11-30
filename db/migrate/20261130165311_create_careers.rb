class CreateCareers < ActiveRecord::Migration[8.1]
  def change
    create_table :careers do |t|
      t.string :name, null: false
      t.string :category
      t.text :plain_description
      t.integer :p10
      t.integer :median
      t.integer :p90
      t.string :source, null: false
      t.date :as_of, null: false

      t.timestamps
    end
    add_index :careers, :name, unique: true
  end
end
