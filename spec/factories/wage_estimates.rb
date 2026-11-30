FactoryBot.define do
  factory :wage_estimate do
    career
    city
    annual_median { 80_000 }
    source { "DUMMY" }
    as_of { Date.current }
  end
end
