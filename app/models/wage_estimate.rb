# == Schema Information
#
# Table name: wage_estimates
#
#  id            :bigint           not null, primary key
#  annual_median :integer
#  as_of         :date             not null
#  source        :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  career_id     :bigint           not null
#  city_id       :bigint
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
