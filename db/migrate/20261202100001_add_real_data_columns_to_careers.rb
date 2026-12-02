class AddRealDataColumnsToCareers < ActiveRecord::Migration[8.1]
  def change
    change_table :careers, bulk: true do |t|
      t.string :slug
      t.string :soc_code
      t.string :bls_title
      t.integer :national_employment
      t.integer :wage_p25_national
      t.integer :wage_p75_national
      t.decimal :hourly_median_national, precision: 8, scale: 2
      t.text :pay_basis_note
      t.string :source_url
      t.string :most_concentrated_cities
      t.string :as_of_label # original text, for example "May 2025 (released May 15, 2026)"
    end
    add_index :careers, :slug, unique: true
  end
end
