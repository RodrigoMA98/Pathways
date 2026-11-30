class CreateEducationLevels < ActiveRecord::Migration[8.1]
  def change
    create_table :education_levels do |t|
      t.string :name, null: false
      t.integer :typical_borrow
      t.string :source, null: false
      t.date :as_of, null: false

      t.timestamps
    end
    add_index :education_levels, :name, unique: true
  end
end
