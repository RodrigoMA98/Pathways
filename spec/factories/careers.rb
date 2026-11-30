FactoryBot.define do
  factory :career do
    sequence(:name) { |n| "Career #{n}" }
    category { "Healthcare" }
    plain_description { "A sample career." }
    source { "DUMMY" }
    as_of { Date.current }
  end
end
