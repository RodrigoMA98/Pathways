# The app specs below were checked by hand with round test numbers (nurse in
# Chicago at 97,550, rent 1,581, and so on). The real seeds have different
# numbers, so this helper sets just the values those specs use after seeding.
# The real values are checked in spec/db/seeds_spec.rb.
module PinnedNumbers
  WAGES = {
    ["registered-nurse", "chicago"] => 97_550, ["registered-nurse", "austin"] => 89_000,
    ["electrician", "denver"] => 66_000, ["electrician", "atlanta"] => 60_000,
    ["electrician", "austin"] => 62_000, ["electrician", "chicago"] => 78_000
  }.freeze
  CITIES = {
    "chicago" => {rent_1br_monthly: 1_581, state_income_tax_rate: 0.0495},
    "austin" => {rent_1br_monthly: 1_650, state_income_tax_rate: 0},
    "atlanta" => {rent_1br_monthly: 1_600, state_income_tax_rate: 0.05},
    "denver" => {rent_1br_monthly: 1_800, state_income_tax_rate: 0.044}
  }.freeze

  def load_seeds_with_pinned_numbers
    # Safety: this rewrites city and wage rows, so it must never touch development or production data.
    raise "load_seeds_with_pinned_numbers is for the test database only" unless Rails.env.test?

    load Rails.root.join("db/seeds.rb")
    CITIES.each { |slug, attrs| City.find_by!(slug: slug).update!(attrs) }
    WAGES.each do |(career_slug, city_slug), amount|
      WageEstimate.find_by!(career: Career.find_by!(slug: career_slug), city: City.find_by!(slug: city_slug))
        .update!(annual_median: amount)
    end
  end
end

RSpec.configure { |config| config.include PinnedNumbers }
