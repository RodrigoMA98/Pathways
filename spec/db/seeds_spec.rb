require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def run_seeds
    load Rails.root.join("db/seeds.rb")
  end

  it "loads the dummy data" do
    run_seeds

    expect(Career.count).to eq 4
    expect(City.count).to eq 4
    expect(WageEstimate.count).to eq 16
    expect(EducationLevel.count).to eq 5
    expect(Assumption.count).to eq 8
  end

  it "marks every row as DUMMY" do
    run_seeds

    [Career, City, WageEstimate, EducationLevel, Assumption].each do |model|
      expect(model.where.not(source: "DUMMY")).to be_empty
    end
  end

  it "is safe to run twice" do
    run_seeds
    expect { run_seeds }.not_to change { [Career.count, City.count, WageEstimate.count, EducationLevel.count, Assumption.count] }
  end

  it "has the Chicago nurse numbers from CLAUDE.md" do
    run_seeds
    nurse = Career.find_by!(name: "Registered Nurse")
    chicago = City.find_by!(name: "Chicago, IL")

    expect(WageEstimate.find_by!(career: nurse, city: chicago).annual_median).to eq 97_550
    expect(chicago.rent_1br_monthly).to eq 1581
    expect(chicago.state_income_tax_rate).to eq 0.0495
  end
end
