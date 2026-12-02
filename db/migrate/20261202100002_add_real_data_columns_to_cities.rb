class AddRealDataColumnsToCities < ActiveRecord::Migration[8.1]
  def change
    change_table :cities, bulk: true do |t|
      t.string :slug
      t.string :metro_area
      t.string :bls_area_code
      t.string :hud_fmr_area
      t.integer :rent_0br_monthly
      t.integer :rent_2br_monthly
      t.integer :rent_roommate_share_monthly
      t.string :rent_source
      t.string :rent_source_url
      t.string :rent_as_of
      t.integer :median_home_price
      t.integer :typical_rent
      t.string :zillow_as_of
      t.string :zillow_source
      t.string :zillow_source_url
      t.text :state_tax_note
      t.string :state_tax_source
      t.string :state_tax_source_url
      t.string :state_tax_as_of
    end
    add_index :cities, :slug, unique: true
  end
end
