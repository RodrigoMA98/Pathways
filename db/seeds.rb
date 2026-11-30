# Dummy data only. Every row is fake: source is "DUMMY" and as_of is today.
# Safe to run more than once (find_or_create_by).
# Replace with real data one table at a time (see CLAUDE.md, step 10).

dummy = {source: "DUMMY", as_of: Date.current}

careers = [
  {name: "Registered Nurse", category: "Healthcare", plain_description: "Cares for patients in hospitals and clinics."},
  {name: "Electrician", category: "Skilled Trades", plain_description: "Installs and repairs electrical wiring in buildings."},
  {name: "Software Developer", category: "Technology", plain_description: "Designs and builds computer programs and apps."},
  {name: "High School Teacher", category: "Education", plain_description: "Teaches students in grades 9 to 12."}
]

cities = [
  {name: "Chicago, IL", state: "IL", rent_1br_monthly: 1581, state_income_tax_rate: 0.0495},
  {name: "Austin, TX", state: "TX", rent_1br_monthly: 1650, state_income_tax_rate: 0},
  {name: "Atlanta, GA", state: "GA", rent_1br_monthly: 1600, state_income_tax_rate: 0.05},
  {name: "Denver, CO", state: "CO", rent_1br_monthly: 1800, state_income_tax_rate: 0.044}
]

# Annual median pay for each career, in the same city order as above.
wages = {
  "Registered Nurse" => {"Chicago, IL" => 97_550, "Austin, TX" => 89_000, "Atlanta, GA" => 84_000, "Denver, CO" => 95_000},
  "Electrician" => {"Chicago, IL" => 78_000, "Austin, TX" => 62_000, "Atlanta, GA" => 60_000, "Denver, CO" => 66_000},
  "Software Developer" => {"Chicago, IL" => 125_000, "Austin, TX" => 128_000, "Atlanta, GA" => 120_000, "Denver, CO" => 130_000},
  "High School Teacher" => {"Chicago, IL" => 72_000, "Austin, TX" => 60_000, "Atlanta, GA" => 62_000, "Denver, CO" => 63_000}
}

education_levels = [
  {name: "High school diploma", typical_borrow: 0},
  {name: "Trade school or certificate", typical_borrow: 10_000},
  {name: "Associate degree", typical_borrow: 20_000},
  {name: "Bachelor's degree", typical_borrow: 40_000},
  {name: "Master's degree", typical_borrow: 70_000}
]

# Monthly dollars for food, utilities, transport and fun are the same in every city for now.
assumptions = [
  {key: "savings_rate", value: 0.15, min: 0.05, max: 0.30},
  {key: "safety_net_months", value: 3, min: 1, max: 6},
  {key: "loan_rate", value: 0.0652},
  {key: "loan_years", value: 10},
  {key: "food", value: 600},
  {key: "utilities", value: 200},
  {key: "transport", value: 300},
  {key: "fun", value: 400}
]

careers.each do |attrs|
  Career.find_or_create_by!(name: attrs[:name]) { |career| career.assign_attributes(attrs.merge(dummy)) }
end

cities.each do |attrs|
  City.find_or_create_by!(name: attrs[:name]) { |city| city.assign_attributes(attrs.merge(dummy)) }
end

wages.each do |career_name, by_city|
  career = Career.find_by!(name: career_name)
  by_city.each do |city_name, annual_median|
    city = City.find_by!(name: city_name)
    WageEstimate.find_or_create_by!(career: career, city: city) do |estimate|
      estimate.assign_attributes(dummy.merge(annual_median: annual_median))
    end
  end
end

education_levels.each do |attrs|
  EducationLevel.find_or_create_by!(name: attrs[:name]) { |level| level.assign_attributes(attrs.merge(dummy)) }
end

assumptions.each do |attrs|
  Assumption.find_or_create_by!(key: attrs[:key]) { |assumption| assumption.assign_attributes(attrs.merge(dummy)) }
end
