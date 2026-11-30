require "rails_helper"

RSpec.describe ComparisonChoices do
  before { load Rails.root.join("db/seeds.rb") }

  def city(name) = City.find_by!(name: name)

  it "defaults to the nurse, Chicago and Austin" do
    choices = described_class.new({})

    expect(choices.career.name).to eq "Registered Nurse"
    expect(choices.city_a.name).to eq "Chicago, IL"
    expect(choices.city_b.name).to eq "Austin, TX"
    expect(choices.education_level.name).to eq "Bachelor's degree"
    expect([choices.borrow, choices.savings, choices.months]).to eq [40_000, 15, 3]
  end

  it "reads the choices from params" do
    electrician = Career.find_by!(name: "Electrician")
    trade = EducationLevel.find_by!(name: "Trade school or certificate")

    choices = described_class.new(career_id: electrician.id, city_a_id: city("Denver, CO").id, city_b_id: city("Atlanta, GA").id,
      education_level_id: trade.id, borrow: 15_000, savings: 25, months: 6)

    expect(choices.career).to eq electrician
    expect([choices.city_a.name, choices.city_b.name]).to eq ["Denver, CO", "Atlanta, GA"]
    expect(choices.education_level).to eq trade
    expect([choices.borrow, choices.savings, choices.months]).to eq [15_000, 25, 6]
  end

  it "uses the same career and choices for both cities" do
    choices = described_class.new(career_id: Career.find_by!(name: "Electrician").id, borrow: 5_000)

    expect(choices.choices_a.career).to eq choices.choices_b.career
    expect([choices.choices_a.borrow, choices.choices_b.borrow]).to eq [5_000, 5_000]
  end

  it "uses Chicago for City B when City A is already Austin" do
    choices = described_class.new(city_a_id: city("Austin, TX").id)

    expect(choices.city_a.name).to eq "Austin, TX"
    expect(choices.city_b.name).to eq "Chicago, IL"
  end

  it "keeps the same city on both sides when asked" do
    choices = described_class.new(city_a_id: city("Denver, CO").id, city_b_id: city("Denver, CO").id)

    expect(choices.city_a).to eq choices.city_b
  end

  it "falls back to the defaults for ids that do not exist" do
    choices = described_class.new(career_id: "0", city_a_id: "abc", city_b_id: "-1")

    expect(choices.career.name).to eq "Registered Nurse"
    expect([choices.city_a.name, choices.city_b.name]).to eq ["Chicago, IL", "Austin, TX"]
  end

  it "gives each city its own numbers" do
    choices = described_class.new({})

    expect(choices.choices_a.results.annual_salary).to eq 97_550
    expect(choices.choices_b.results.annual_salary).to eq 89_000
  end

  it "does not crash with an empty database" do
    [WageEstimate, Career, City, EducationLevel, Assumption].each(&:delete_all)
    choices = described_class.new({})

    expect([choices.career, choices.city_a, choices.city_b]).to all(be_nil)
    expect(choices.choices_a.results.annual_salary).to be_nil
  end
end
