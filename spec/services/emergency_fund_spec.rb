require "rails_helper"

RSpec.describe EmergencyFund do
  def cents(value) = value.round(2).to_f

  # Nurse in Chicago: 15% savings of monthly take-home. Expenses from MonthlyBudget.
  def nurse_budget(loan_payment: 0)
    MonthlyBudget.new(
      take_home: TakeHome.new(97_550, 0.0495).monthly, rent: 1_581, loan_payment: loan_payment,
      savings_rate: 0.15, food: 600, utilities: 200, transport: 300, fun: 400
    )
  end

  def fund_for(budget, months = 3)
    described_class.new(monthly_expenses: budget.total_expenses, monthly_savings: budget.monthly_savings, months: months)
  end

  describe "nurse in Chicago with no loan (15% savings, 3 months)" do
    subject(:fund) { fund_for(nurse_budget) }

    it "has a target of 3 months of expenses" do
      expect(fund.target).to eq 9_243
    end

    it "takes about 10.2 months to build" do
      expect(fund.months_to_build.round(1).to_f).to eq 10.2
    end

    it "is saving" do
      expect(fund.not_saving?).to be false
      expect(fund.months).to eq 3
    end
  end

  describe "nurse in Chicago with a $40,000 loan" do
    subject(:fund) { fund_for(nurse_budget(loan_payment: StudentLoan.new(40_000, 0.0652, 10).monthly_payment)) }

    it "has a bigger target, because the loan payment raises expenses" do
      expect(cents(fund.target)).to eq 10_606.80
    end

    it "takes about 11.7 months to build" do
      expect(fund.months_to_build.round(1).to_f).to eq 11.7
    end
  end

  describe "months wanted" do
    it "scales the target for 1 month" do
      fund = fund_for(nurse_budget, 1)

      expect(fund.target).to eq 3_081
      expect(fund.months_to_build.round(1).to_f).to eq 3.4
    end

    it "scales the target for 6 months" do
      fund = fund_for(nurse_budget, 6)

      expect(fund.target).to eq 18_486
      expect(fund.months_to_build.round(1).to_f).to eq 20.4
    end

    it "takes twice as long for twice the months" do
      expect(fund_for(nurse_budget, 6).months_to_build).to be_within(0.0001).of(fund_for(nurse_budget, 3).months_to_build * 2)
    end
  end

  describe "savings of 0" do
    subject(:fund) { described_class.new(monthly_expenses: 3_081, monthly_savings: 0, months: 3) }

    it "flags it and has no months to build, not infinity or NaN" do
      expect(fund.not_saving?).to be true
      expect(fund.months_to_build).to be_nil
    end

    it "still knows the target" do
      expect(fund.target).to eq 9_243
    end
  end

  describe "negative savings" do
    subject(:fund) { described_class.new(monthly_expenses: 3_081, monthly_savings: -200, months: 3) }

    it "is flagged like no savings, with no months to build" do
      expect(fund.not_saving?).to be true
      expect(fund.months_to_build).to be_nil
    end
  end

  describe "zero expenses" do
    it "has a target of 0 and builds in 0 months" do
      fund = described_class.new(monthly_expenses: 0, monthly_savings: 500, months: 3)

      expect(fund.target).to eq 0
      expect(fund.months_to_build).to eq 0
    end
  end

  describe "unknown (nil) inputs" do
    it "has nothing when expenses are nil" do
      fund = described_class.new(monthly_expenses: nil, monthly_savings: 900, months: 3)

      expect([fund.target, fund.months_to_build]).to all(be_nil)
      expect(fund.not_saving?).to be false
    end

    it "has no months to build when savings are nil, but still knows the target" do
      fund = described_class.new(monthly_expenses: 3_081, monthly_savings: nil, months: 3)

      expect(fund.target).to eq 9_243
      expect(fund.months_to_build).to be_nil
      expect(fund.not_saving?).to be false
    end

    it "has nothing when months are nil" do
      fund = described_class.new(monthly_expenses: 3_081, monthly_savings: 900, months: nil)

      expect([fund.target, fund.months_to_build, fund.months]).to all(be_nil)
    end

    it "does not raise on something that is not a number" do
      fund = described_class.new(monthly_expenses: "abc", monthly_savings: "x", months: "y")

      expect([fund.target, fund.months_to_build]).to all(be_nil)
    end
  end

  it "has no months to build from an unknown budget" do
    budget = MonthlyBudget.new(take_home: nil, rent: 1_581, loan_payment: 0, savings_rate: 0.15,
      food: 600, utilities: 200, transport: 300, fun: 400)

    expect(fund_for(budget).target).to be_nil
    expect(fund_for(budget).months_to_build).to be_nil
  end
end
