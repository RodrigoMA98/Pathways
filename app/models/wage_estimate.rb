# == Schema Information
#
# Table name: wage_estimates
#
#  id                 :bigint           not null, primary key
#  annual_median      :integer
#  as_of              :date             not null
#  as_of_label        :string
#  data_reliability   :string
#  employment_rse_pct :decimal(5, 1)
#  hourly_median      :decimal(8, 2)
#  hourly_p10         :decimal(8, 2)
#  hourly_p90         :decimal(8, 2)
#  jobs_per_1000      :decimal(8, 3)
#  local_employment   :integer
#  location_quotient  :decimal(6, 2)
#  source             :string           not null
#  source_url         :string
#  wage_p10           :integer
#  wage_p25           :integer
#  wage_p75           :integer
#  wage_p90           :integer
#  wage_rse_pct       :decimal(5, 1)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  career_id          :bigint           not null
#  city_id            :bigint
#
# Indexes
#
#  index_wage_estimates_on_career_id              (career_id)
#  index_wage_estimates_on_career_id_and_city_id  (career_id,city_id) UNIQUE
#  index_wage_estimates_on_city_id                (city_id)
#
# Foreign Keys
#
#  fk_rails_...  (career_id => careers.id)
#  fk_rails_...  (city_id => cities.id)
#
class WageEstimate < ApplicationRecord
  belongs_to :career
  belongs_to :city, optional: true # no city means a national number

  validates :source, :as_of, presence: true
  validates :career_id, uniqueness: {scope: :city_id}
  validates :annual_median, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
end
