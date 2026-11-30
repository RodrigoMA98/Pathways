require "rails_helper"

RSpec.describe SimulatorResults do
  def cents(value) = value.round(2).to_f

  describe "nurse in Chicago (gross 97,550, rent 1,581, Illinois 4.95%)" do
    subject(:results) { described_class.new(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581) }

    it "shows the salary on paper" do
      expect(results.annual_salary).to eq 97_550
      expect(cents(results.monthly_salary)).to eq 8_129.17
    end

    it "shows take-home after taxes" do
      expect(cents(results.annual_take_home)).to eq 72_627.70
      expect(cents(results.monthly_take_home)).to eq 6_052.31
    end

    it "shows the federal tax stats" do
      expect(results.average_federal_rate.round(3).to_f).to eq 0.129
      expect(results.top_bracket_rate).to eq BigDecimal("0.22")
    end

    it "checks the rent" do
      expect(results.annual_rent).to eq 18_972
      expect(results.rent_share.round(3).to_f).to eq 0.194
      expect(results.rent_label).to eq "Affordable"
      expect(results.rent_icon).to eq "check"
    end

    it "shows what is left after rent" do
      expect(cents(results.left_after_rent)).to eq 53_655.70
      expect(cents(results.monthly_left_after_rent)).to eq 4_471.31
    end
  end

  it "builds the salary breakdown from the same numbers" do
    breakdown = described_class.new(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581).breakdown

    expect(breakdown.parts.map(&:key)).to eq %i[federal_tax payroll_tax state_tax rent left_after_rent]
    expect(breakdown.parts.sum(&:amount)).to eq 97_550
  end

  it "has no salary breakdown when something is unknown" do
    expect(described_class.new(gross: nil, state_rate: 0.0495, monthly_rent: 1_581).breakdown.parts).to be_nil
    expect(described_class.new(gross: 97_550, state_rate: nil, monthly_rent: 1_581).breakdown.parts).to be_nil
    expect(described_class.new(gross: 97_550, state_rate: 0.0495, monthly_rent: nil).breakdown.parts).to be_nil
  end

  it "gives zeros for gross 0 (and no rent label)" do
    results = described_class.new(gross: 0, state_rate: 0.0495, monthly_rent: 1_581)

    expect([results.annual_salary, results.monthly_salary, results.annual_take_home, results.monthly_take_home,
      results.average_federal_rate, results.top_bracket_rate]).to all(eq 0)
    expect(results.rent_label).to be_nil
    expect(results.left_after_rent).to eq(-18_972)
  end

  it "gives nil for everything when gross is unknown" do
    results = described_class.new(gross: nil, state_rate: 0.0495, monthly_rent: 1_581)

    expect([results.annual_salary, results.monthly_salary, results.annual_take_home, results.average_federal_rate,
      results.top_bracket_rate, results.rent_share, results.rent_label, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(results.annual_rent).to eq 18_972
  end

  it "has no take-home or left after rent when the state rate is unknown" do
    results = described_class.new(gross: 97_550, state_rate: nil, monthly_rent: 1_581)

    expect([results.annual_take_home, results.monthly_take_home, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(results.monthly_salary).not_to be_nil
    expect(results.rent_label).to eq "Affordable"
    expect(results.top_bracket_rate).to eq BigDecimal("0.22")
  end

  it "has no rent numbers or left after rent when rent is unknown" do
    results = described_class.new(gross: 97_550, state_rate: 0.0495, monthly_rent: nil)

    expect([results.annual_rent, results.rent_share, results.rent_label, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(cents(results.annual_take_home)).to eq 72_627.70
  end

  it "does not raise on something that is not a number" do
    results = described_class.new(gross: "abc", state_rate: "x", monthly_rent: "y")

    expect(results.annual_salary).to be_nil
    expect(results.left_after_rent).to be_nil
  end
end
