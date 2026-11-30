FactoryBot.define do
  factory :education_level do
    sequence(:name) { |n| "Education level #{n}" }
    typical_borrow { 10_000 }
    source { "DUMMY" }
    as_of { Date.current }
  end
end
