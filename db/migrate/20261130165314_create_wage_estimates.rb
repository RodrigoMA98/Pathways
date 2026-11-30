class CreateWageEstimates < ActiveRecord::Migration[8.1]
  def change
    create_table :wage_estimates do |t|
      t.references :career, null: false, foreign_key: true
      t.references :city, foreign_key: true # nil means national
      t.integer :annual_median
      t.string :source, null: false
      t.date :as_of, null: false

      t.timestamps
    end
    add_index :wage_estimates, [:career_id, :city_id], unique: true
  end
end
