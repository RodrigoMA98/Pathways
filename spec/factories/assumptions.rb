FactoryBot.define do
  factory :assumption do
    sequence(:key) { |n| "assumption_#{n}" }
    value { 1 }
    source { "DUMMY" }
    as_of { Date.current }
  end
end
