# == Schema Information
#
# Table name: cities
#
#  id                    :bigint           not null, primary key
#  as_of                 :date             not null
#  name                  :string           not null
#  rent_1br_monthly      :integer
#  source                :string           not null
#  state                 :string           not null
#  state_income_tax_rate :decimal(6, 4)
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_cities_on_name  (name) UNIQUE
#
class City < ApplicationRecord
  has_many :wage_estimates, dependent: :destroy

  validates :name, presence: true, uniqueness: true
  validates :state, :source, :as_of, presence: true
  validates :state_income_tax_rate, numericality: {greater_than_or_equal_to: 0, less_than_or_equal_to: 1}, allow_nil: true
  validates :rent_1br_monthly, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
end
