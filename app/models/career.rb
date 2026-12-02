# == Schema Information
#
# Table name: careers
#
#  id                       :bigint           not null, primary key
#  as_of                    :date             not null
#  as_of_label              :string
#  bls_title                :string
#  category                 :string
#  hourly_median_national   :decimal(8, 2)
#  median                   :integer
#  most_concentrated_cities :string
#  name                     :string           not null
#  national_employment      :integer
#  p10                      :integer
#  p90                      :integer
#  pay_basis_note           :text
#  plain_description        :text
#  slug                     :string
#  soc_code                 :string
#  source                   :string           not null
#  source_url               :string
#  wage_p25_national        :integer
#  wage_p75_national        :integer
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  index_careers_on_name  (name) UNIQUE
#  index_careers_on_slug  (slug) UNIQUE
#
class Career < ApplicationRecord
  has_many :wage_estimates, dependent: :destroy

  # The pay we show for a career in a city, and whether it is local (true) or the national median (false).
  Salary = Struct.new(:amount, :local)

  validates :name, presence: true, uniqueness: true
  validates :slug, uniqueness: true, allow_nil: true
  validates :source, :as_of, presence: true

  # Careers for a grouped dropdown: {"Healthcare" => [["Registered nurse", 1], ...], ...}
  def self.grouped_for_select
    order(:category, :name).group_by { |career| career.category || "Other" }
      .transform_values { |careers| careers.map { |career| [career.name, career.id] } }
  end

  # A salary is the middle (median) pay. Use the city's own median when we have it.
  # If not, fall back to the national median and say so. nil amount means no data at all.
  def salary_for(city)
    local = wage_estimates.find_by(city: city)&.annual_median if city
    return Salary.new(local, true) if local

    Salary.new(median, false)
  end
end
