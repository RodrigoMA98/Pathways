# Real data for careers, cities and wage_estimates (from db/data/*.json).
# Education levels and assumptions are ESTIMATE rows (see CLAUDE.md, "Real data").
# Safe to run more than once: rows are found by slug and updated.

require "json"

# Education costs and monthly spending are our own estimates, not real data. The date is fixed
# (written once), so running the seeds again never changes it.
estimate_fields = {source: "ESTIMATE", as_of: Date.new(2026, 12, 2)}

# Dates for the real rows. The JSON has the same facts as text; that text is kept
# in the as_of_label and *_as_of string columns.
career_as_of = Date.new(2026, 5, 15) # BLS OEWS May 2025 estimates, released May 15, 2026
city_as_of = Date.new(2025, 10, 1) # HUD Fair Market Rent FY2026 starts Oct 1, 2025
city_source = "HUD Fair Market Rent FY2026; Zillow ZHVI and ZORI; Tax Foundation 2026 state income tax rates"

def read_json(name)
  JSON.parse(Rails.root.join("db/data/#{name}.json").read)
end

# Find the row by slug. If it does not have one yet, take over the old dummy row with the same name.
def find_row(model, slug, old_names)
  model.find_by(slug: slug) ||
    model.where(slug: nil).detect { |row| old_names.include?(row.name.downcase) } ||
    model.new(slug: slug)
end

education_levels = [
  {name: "High school diploma", typical_borrow: 0},
  {name: "Trade school or certificate", typical_borrow: 10_000},
  {name: "Associate degree", typical_borrow: 20_000},
  {name: "Bachelor's degree", typical_borrow: 40_000},
  {name: "Master's degree", typical_borrow: 70_000}
]

# Monthly dollars for food, transport and fun are the same in every city for now.
# There is no utilities line: HUD Fair Market Rent already includes basic utilities.
assumptions = [
  {key: "savings_rate", value: 0.15, min: 0.05, max: 0.30},
  {key: "safety_net_months", value: 3, min: 1, max: 6},
  {key: "loan_rate", value: 0.0652},
  {key: "loan_years", value: 10},
  {key: "food", value: 600},
  {key: "transport", value: 300},
  {key: "fun", value: 400}
]

careers_json = read_json("careers")
cities_json = read_json("cities")

cities_json.each do |data|
  city = find_row(City, data["id"], [data["name"].downcase, "#{data["name"]}, #{data["state"]}".downcase])
  city.update!(
    slug: data["id"],
    name: data["name"],
    state: data["state"],
    metro_area: data["bls_metro_area"],
    bls_area_code: data["bls_area_code"],
    hud_fmr_area: data["hud_fmr_area"],
    rent_0br_monthly: data["rent_0br_monthly"],
    rent_1br_monthly: data["rent_1br_monthly"],
    rent_2br_monthly: data["rent_2br_monthly"],
    rent_roommate_share_monthly: data["rent_roommate_share_monthly"],
    rent_source: data["rent_source"],
    rent_source_url: data["rent_source_url"],
    rent_as_of: data["rent_as_of"],
    median_home_price: data["median_home_price"],
    typical_rent: data["typical_rent"],
    zillow_as_of: data["median_home_price_as_of"],
    zillow_source: data["zillow_source"],
    zillow_source_url: data["zillow_source_url"],
    state_income_tax_rate: data["state_income_tax_rate"],
    state_tax_note: data["state_tax_note"],
    state_tax_source: data["state_tax_source"],
    state_tax_source_url: data["state_tax_source_url"],
    state_tax_as_of: data["state_tax_as_of"],
    source: city_source,
    as_of: city_as_of
  )
end

careers_json.each do |data|
  career = find_row(Career, data["id"], [data["name"].downcase])
  career.update!(
    slug: data["id"],
    name: data["name"],
    category: data["category"],
    plain_description: data["description"],
    soc_code: data["soc_code"],
    bls_title: data["bls_title"],
    national_employment: data["national_employment"],
    p10: data["wage_p10_national"],
    wage_p25_national: data["wage_p25_national"],
    median: data["wage_median_national"],
    wage_p75_national: data["wage_p75_national"],
    p90: data["wage_p90_national"],
    hourly_median_national: data["hourly_median_national"],
    pay_basis_note: data["pay_basis_note"],
    most_concentrated_cities: data["most_concentrated_cities"],
    source: data["source"],
    source_url: data["source_url"],
    as_of: career_as_of,
    as_of_label: data["as_of"]
  )

  data["local"].each do |city_slug, local|
    city = City.find_by!(slug: city_slug)
    estimate = WageEstimate.find_or_initialize_by(career: career, city: city)
    estimate.update!(
      annual_median: local["wage_median_local"],
      wage_p10: local["wage_p10_local"],
      wage_p25: local["wage_p25_local"],
      wage_p75: local["wage_p75_local"],
      wage_p90: local["wage_p90_local"],
      hourly_p10: local["hourly_p10_local"],
      hourly_median: local["hourly_median_local"],
      hourly_p90: local["hourly_p90_local"],
      local_employment: local["local_employment"],
      jobs_per_1000: local["jobs_per_1000"],
      location_quotient: local["location_quotient"],
      employment_rse_pct: local["employment_rse_pct"],
      wage_rse_pct: local["wage_rse_pct"],
      data_reliability: local["data_reliability"],
      source: data["source"],
      source_url: data["source_url"],
      as_of: career_as_of,
      as_of_label: data["as_of"]
    )
  end
end

# Dummy rows with no match in the JSON (High School Teacher) go away, with their wage rows.
WageEstimate.where(source: "DUMMY").destroy_all
Career.where(source: "DUMMY").destroy_all
City.where(source: "DUMMY").destroy_all

education_levels.each do |attrs|
  EducationLevel.find_or_initialize_by(name: attrs[:name]).update!(attrs.merge(estimate_fields))
end

# Old databases still have a utilities row from before this fix. Remove it.
Assumption.where(key: "utilities").destroy_all

assumptions.each do |attrs|
  Assumption.find_or_initialize_by(key: attrs[:key]).update!(attrs.merge(estimate_fields))
end
