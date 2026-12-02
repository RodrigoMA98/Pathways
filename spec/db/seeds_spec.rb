require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def run_seeds
    load Rails.root.join("db/seeds.rb")
  end

  def wage(career_slug, city_slug)
    WageEstimate.find_by!(career: Career.find_by!(slug: career_slug), city: City.find_by!(slug: city_slug))
  end

  it "loads the real data" do
    run_seeds

    expect(Career.count).to eq 20
    expect(City.count).to eq 7
    expect(WageEstimate.count).to eq 140
    expect(EducationLevel.count).to eq 5
    expect(Assumption.count).to eq 7
  end

  it "gives the same counts when run twice" do
    run_seeds
    expect { run_seeds }.not_to change { [Career.count, City.count, WageEstimate.count, EducationLevel.count, Assumption.count] }
  end

  it "keeps no DUMMY rows in careers, cities or wage estimates" do
    run_seeds

    [Career, City, WageEstimate].each do |model|
      expect(model.where(source: "DUMMY")).to be_empty
    end
  end

  it "seeds education levels and assumptions as ESTIMATE with a fixed date" do
    run_seeds

    [EducationLevel, Assumption].each do |model|
      expect(model.where.not(source: "ESTIMATE")).to be_empty
      expect(model.pluck(:as_of).uniq).to eq [Date.new(2026, 12, 2)]
    end
  end

  it "has no utilities assumption, and removes an old one" do
    Assumption.create!(key: "utilities", value: 200, source: "DUMMY", as_of: Date.current)

    run_seeds

    expect(Assumption.find_by(key: "utilities")).to be_nil
    expect(Assumption.pluck(:key)).to match_array %w[savings_rate safety_net_months loan_rate loan_years food transport fun]
  end

  it "turns old DUMMY education and assumption rows into ESTIMATE rows" do
    EducationLevel.create!(name: "Bachelor's degree", typical_borrow: 1, source: "DUMMY", as_of: Date.new(2026, 1, 1))
    Assumption.create!(key: "food", value: 1, source: "DUMMY", as_of: Date.new(2026, 1, 1))

    run_seeds

    expect(EducationLevel.find_by!(name: "Bachelor's degree")).to have_attributes(source: "ESTIMATE", typical_borrow: 40_000)
    expect(Assumption.find_by!(key: "food")).to have_attributes(source: "ESTIMATE", value: 600)
  end

  it "updates the old dummy rows in place and removes the unmatched teacher" do
    nurse = Career.create!(name: "Registered Nurse", source: "DUMMY", as_of: Date.current)
    chicago = City.create!(name: "Chicago, IL", state: "IL", source: "DUMMY", as_of: Date.current)
    teacher = Career.create!(name: "High School Teacher", source: "DUMMY", as_of: Date.current)
    WageEstimate.create!(career: teacher, city: chicago, annual_median: 72_000, source: "DUMMY", as_of: Date.current)

    run_seeds

    expect(nurse.reload.slug).to eq "registered-nurse"
    expect(nurse.name).to eq "Registered nurse"
    expect(chicago.reload.slug).to eq "chicago"
    expect(chicago.display_name).to eq "Chicago, IL"
    expect(Career.exists?(teacher.id)).to be false
    expect(WageEstimate.where(career_id: teacher.id)).to be_empty
  end

  it "stores the dates and the original date text" do
    run_seeds

    nurse = Career.find_by!(slug: "registered-nurse")
    expect(nurse.as_of).to eq Date.new(2026, 5, 15)
    expect(nurse.as_of_label).to eq "May 2025 (released May 15, 2026)"
    expect(wage("registered-nurse", "chicago").as_of_label).to eq nurse.as_of_label
    expect(City.find_by!(slug: "chicago").as_of).to eq Date.new(2025, 10, 1)
    expect(City.find_by!(slug: "chicago").state_tax_as_of).to eq "2026"
  end

  it "imports JSON null as nil, never 0" do
    run_seeds

    teacher = Career.find_by!(slug: "elementary-teacher")
    expect(teacher.hourly_median_national).to be_nil
    expect(wage("elementary-teacher", "chicago").hourly_median).to be_nil
  end

  it "marks 5 wage rows as lower reliability" do
    run_seeds

    expect(WageEstimate.where(data_reliability: "lower").count).to eq 5
  end

  it "has the local nurse wages" do
    run_seeds

    expect(wage("registered-nurse", "chicago").annual_median).to eq 100_490
    expect(wage("registered-nurse", "austin").annual_median).to eq 97_890
  end

  it "has the city rent and state tax numbers" do
    run_seeds

    expect(City.find_by!(slug: "chicago").rent_1br_monthly).to eq 1581
    expect(City.find_by!(slug: "atlanta").state_income_tax_rate).to eq 0.0519
  end
end
