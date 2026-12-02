require "rails_helper"

RSpec.describe SimulatorChoices do
  before { load_seeds_with_pinned_numbers }

  it "uses the defaults when there are no params" do
    choices = described_class.new({})

    expect(choices.career.name).to eq "Registered nurse"
    expect(choices.city.display_name).to eq "Chicago, IL"
    expect(choices.education_level.name).to eq "Bachelor's degree"
    expect(choices.borrow).to eq 40_000
    expect(choices.savings).to eq 15
    expect(choices.months).to eq 3
  end

  it "reads choices from params" do
    electrician = Career.find_by!(name: "Electrician")
    austin = City.find_by!(slug: "austin")
    trade = EducationLevel.find_by!(name: "Trade school or certificate")

    choices = described_class.new({career_id: electrician.id, city_id: austin.id, education_level_id: trade.id,
      borrow: "25000", savings: "20", months: "5"})

    expect(choices.career).to eq electrician
    expect(choices.city).to eq austin
    expect(choices.education_level).to eq trade
    expect(choices.borrow).to eq 25_000
    expect(choices.savings).to eq 20
    expect(choices.months).to eq 5
  end

  it "falls back to defaults for ids that do not exist" do
    choices = described_class.new({career_id: "0", city_id: "abc", education_level_id: "-1"})

    expect(choices.career.name).to eq "Registered nurse"
    expect(choices.city.display_name).to eq "Chicago, IL"
    expect(choices.education_level.name).to eq "Bachelor's degree"
  end

  it "keeps sliders inside their ranges and on their steps" do
    choices = described_class.new({borrow: "999999", savings: "-5", months: "9"})
    expect([choices.borrow, choices.savings, choices.months]).to eq [100_000, 0, 6]

    choices = described_class.new({borrow: "12000", savings: "12", months: "oops"})
    expect([choices.borrow, choices.savings, choices.months]).to eq [10_000, 10, 3]
  end

  it "starts borrow at the education level's typical amount when no borrow param is sent" do
    master = EducationLevel.find_by!(name: "Master's degree")

    expect(described_class.new({education_level_id: master.id}).borrow).to eq 70_000
  end

  it "looks up the salary and rent for the chosen career and city" do
    choices = described_class.new({})

    expect(choices.annual_salary).to eq 97_550
    expect(choices.monthly_rent).to eq 1581
  end

  it "returns nil for salary and rent when they are unknown" do
    WageEstimate.update_all(annual_median: nil)
    Career.update_all(median: nil) # no local pay and no national pay to fall back on
    City.update_all(rent_1br_monthly: nil)
    choices = described_class.new({})

    expect(choices.annual_salary).to be_nil
    expect(choices.monthly_rent).to be_nil
  end

  it "reads the loan terms and fixed costs from the assumptions table" do
    choices = described_class.new({})

    expect(choices.loan_rate).to eq BigDecimal("0.0652")
    expect(choices.loan_years).to eq 10
    expect(choices.fixed_costs).to eq(food: 600, utilities: 200, transport: 300, fun: 400)
  end

  it "uses changed assumptions, nothing is hard-coded" do
    Assumption.find_by!(key: "food").update!(value: 750)
    Assumption.find_by!(key: "loan_rate").update!(value: 0.05)

    choices = described_class.new({})

    expect(choices.fixed_costs[:food]).to eq 750
    expect(choices.loan_rate).to eq BigDecimal("0.05")
  end

  it "has nil for assumptions that are missing" do
    Assumption.delete_all
    choices = described_class.new({})

    expect([choices.loan_rate, choices.loan_years]).to all(be_nil)
    expect(choices.fixed_costs.values).to all(be_nil)
  end

  it "does not crash with an empty database" do
    [WageEstimate, Career, City, EducationLevel].each(&:delete_all)
    choices = described_class.new({})

    expect([choices.career, choices.city, choices.annual_salary, choices.monthly_rent]).to all(be_nil)
    expect(choices.borrow).to eq 0
  end

  it "falls back to the national median when the local one is unknown" do
    nurse = Career.find_by!(slug: "registered-nurse")
    WageEstimate.find_by!(career: nurse, city: City.find_by!(slug: "chicago")).update!(annual_median: nil)
    choices = described_class.new({})

    expect(choices.annual_salary).to eq nurse.median
    expect(choices.local_salary?).to be false
  end

  describe "pay label, range and small sample flag" do
    let(:nurse) { Career.find_by!(slug: "registered-nurse") }
    let(:chicago) { City.find_by!(slug: "chicago") }

    it "describes local pay" do
      choices = described_class.new({})

      expect(choices.pay_label).to eq "Local pay, Chicago-Naperville-Elgin, IL-IN"
      expect(choices.national_salary?).to be false
      expect(choices.pay_range).to eq [77_410, 119_260]
      expect(choices.small_sample?).to be false
    end

    it "describes the national fallback" do
      WageEstimate.find_by!(career: nurse, city: chicago).update!(annual_median: nil)
      choices = described_class.new({})

      expect(choices.pay_label).to eq "National data"
      expect(choices.national_salary?).to be true
      expect(choices.pay_range).to eq [nurse.p10, nurse.p90]
    end

    it "flags small samples only for local pay" do
      row = WageEstimate.find_by!(data_reliability: "lower")
      choices = described_class.new({career_id: row.career_id, city_id: row.city_id})

      expect(choices.small_sample?).to be true
    end
  end
end
