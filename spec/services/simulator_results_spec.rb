require "rails_helper"

RSpec.describe SimulatorResults do
  def cents(value) = value.round(2).to_f

  # The loan and fixed cost numbers match the dummy assumptions in db/seeds.rb.
  def build_results(**overrides)
    described_class.new(borrow: 40_000, savings_percent: 15, loan_rate: 0.0652, loan_years: 10,
      fixed_costs: {food: 600, transport: 300, fun: 400},
      safety_net_months: 3, **overrides)
  end

  describe "nurse in Chicago (gross 97,550, rent 1,581, Illinois 4.95%)" do
    subject(:results) { build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581) }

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
    breakdown = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581).breakdown

    expect(breakdown.parts.map(&:key)).to eq %i[state_tax student_loan payroll_tax federal_tax rent left_after_rent]
    expect(breakdown.parts.sum(&:amount)).to eq 97_550
  end

  it "uses 12 times the loan payment for the student loan part, and no loan part amount when nothing is borrowed" do
    with_loan = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581)
    no_loan = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581, borrow: 0)

    expect(with_loan.breakdown.parts.find { |part| part.key == :student_loan }.amount).to eq with_loan.monthly_loan_payment * 12
    expect(no_loan.breakdown.parts.find { |part| part.key == :student_loan }.amount).to eq 0
  end

  it "passes the student loan numbers through from StudentLoan" do
    results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581)

    expect(results.loan_amount).to eq 40_000
    expect([results.loan_rate, results.loan_years]).to eq [0.0652, 10]
    expect(cents(results.loan_total_repaid)).to eq 54_551.89
    expect(cents(results.loan_total_interest)).to eq 14_551.89
  end

  it "has no loan interest when the loan rate is unknown but money is borrowed" do
    results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581, loan_rate: nil)

    expect([results.loan_total_repaid, results.loan_total_interest]).to all(be_nil)
    expect(results.breakdown.parts).to be_nil
  end

  it "has no salary breakdown when something is unknown" do
    expect(build_results(gross: nil, state_rate: 0.0495, monthly_rent: 1_581).breakdown.parts).to be_nil
    expect(build_results(gross: 97_550, state_rate: nil, monthly_rent: 1_581).breakdown.parts).to be_nil
    expect(build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: nil).breakdown.parts).to be_nil
  end

  describe "monthly loan payment and budget (nurse in Chicago, $40,000 loan)" do
    subject(:results) { build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581) }

    it "figures the loan payment" do
      expect(cents(results.monthly_loan_payment)).to eq 454.60
    end

    it "builds the monthly budget from take-home, rent, loan and fixed costs" do
      budget = results.budget

      expect(cents(budget.total_expenses)).to eq 3_335.60
      expect(budget.monthly_savings).to eq BigDecimal("1219.375") # 15% of 97,550 / 12
      expect(cents(budget.money_left)).to eq 1_497.33
    end

    it "has no loan payment when nothing is borrowed" do
      results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581, borrow: 0)

      expect(results.monthly_loan_payment).to eq 0
      expect(cents(results.budget.money_left)).to eq 1_951.93
    end

    it "has no budget when a loan assumption is missing but money is borrowed" do
      results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581, loan_rate: nil)

      expect(results.monthly_loan_payment).to be_nil
      expect(results.budget.lines).to be_nil
    end

    it "has no budget when a fixed cost is missing" do
      results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: 1_581,
        fixed_costs: {food: nil, transport: 300, fun: 400})

      expect(results.budget.lines).to be_nil
    end

    it "has no budget without take-home pay" do
      expect(build_results(gross: nil, state_rate: 0.0495, monthly_rent: 1_581).budget.lines).to be_nil
      expect(build_results(gross: 97_550, state_rate: nil, monthly_rent: 1_581).budget.lines).to be_nil
    end
  end

  it "gives zeros for gross 0 (and no rent label)" do
    results = build_results(gross: 0, state_rate: 0.0495, monthly_rent: 1_581)

    expect([results.annual_salary, results.monthly_salary, results.annual_take_home, results.monthly_take_home,
      results.average_federal_rate, results.top_bracket_rate]).to all(eq 0)
    expect(results.rent_label).to be_nil
    expect(results.left_after_rent).to eq(-18_972)
  end

  it "gives nil for everything when gross is unknown" do
    results = build_results(gross: nil, state_rate: 0.0495, monthly_rent: 1_581)

    expect([results.annual_salary, results.monthly_salary, results.annual_take_home, results.average_federal_rate,
      results.top_bracket_rate, results.rent_share, results.rent_label, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(results.annual_rent).to eq 18_972
  end

  it "has no take-home or left after rent when the state rate is unknown" do
    results = build_results(gross: 97_550, state_rate: nil, monthly_rent: 1_581)

    expect([results.annual_take_home, results.monthly_take_home, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(results.monthly_salary).not_to be_nil
    expect(results.rent_label).to eq "Affordable"
    expect(results.top_bracket_rate).to eq BigDecimal("0.22")
  end

  it "has no rent numbers or left after rent when rent is unknown" do
    results = build_results(gross: 97_550, state_rate: 0.0495, monthly_rent: nil)

    expect([results.annual_rent, results.rent_share, results.rent_label, results.left_after_rent,
      results.monthly_left_after_rent]).to all(be_nil)
    expect(cents(results.annual_take_home)).to eq 72_627.70
  end

  it "does not raise on something that is not a number" do
    results = build_results(gross: "abc", state_rate: "x", monthly_rent: "y")

    expect(results.annual_salary).to be_nil
    expect(results.left_after_rent).to be_nil
  end
end
