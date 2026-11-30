FactoryBot.define do
  factory :city do
    sequence(:name) { |n| "City #{n}, IL" }
    state { "IL" }
    rent_1br_monthly { 1500 }
    state_income_tax_rate { 0.0495 }
    source { "DUMMY" }
    as_of { Date.current }
  end
end
