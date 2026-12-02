# == Schema Information
#
# Table name: cities
#
#  id                          :bigint           not null, primary key
#  as_of                       :date             not null
#  bls_area_code               :string
#  hud_fmr_area                :string
#  median_home_price           :integer
#  metro_area                  :string
#  name                        :string           not null
#  rent_0br_monthly            :integer
#  rent_1br_monthly            :integer
#  rent_2br_monthly            :integer
#  rent_as_of                  :string
#  rent_roommate_share_monthly :integer
#  rent_source                 :string
#  rent_source_url             :string
#  slug                        :string
#  source                      :string           not null
#  state                       :string           not null
#  state_income_tax_rate       :decimal(6, 4)
#  state_tax_as_of             :string
#  state_tax_note              :text
#  state_tax_source            :string
#  state_tax_source_url        :string
#  typical_rent                :integer
#  zillow_as_of                :string
#  zillow_source               :string
#  zillow_source_url           :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#
# Indexes
#
#  index_cities_on_name  (name) UNIQUE
#  index_cities_on_slug  (slug) UNIQUE
#
class City < ApplicationRecord
  has_many :wage_estimates, dependent: :destroy

  validates :name, presence: true, uniqueness: true
  validates :slug, uniqueness: true, allow_nil: true
  validates :state, :source, :as_of, presence: true
  validates :state_income_tax_rate, numericality: {greater_than_or_equal_to: 0, less_than_or_equal_to: 1}, allow_nil: true
  validates :rent_1br_monthly, numericality: {greater_than_or_equal_to: 0}, allow_nil: true

  # "Chicago, IL"
  def display_name
    "#{name}, #{state}"
  end
end
