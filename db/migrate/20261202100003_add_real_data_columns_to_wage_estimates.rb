class AddRealDataColumnsToWageEstimates < ActiveRecord::Migration[8.1]
  def change
    change_table :wage_estimates, bulk: true do |t|
      t.integer :wage_p10
      t.integer :wage_p25
      t.integer :wage_p75
      t.integer :wage_p90
      t.decimal :hourly_p10, precision: 8, scale: 2
      t.decimal :hourly_median, precision: 8, scale: 2
      t.decimal :hourly_p90, precision: 8, scale: 2
      t.integer :local_employment
      t.decimal :jobs_per_1000, precision: 8, scale: 3
      t.decimal :location_quotient, precision: 6, scale: 2
      t.decimal :employment_rse_pct, precision: 5, scale: 1
      t.decimal :wage_rse_pct, precision: 5, scale: 1
      t.string :data_reliability
      t.string :source_url
      t.string :as_of_label
    end
  end
end
