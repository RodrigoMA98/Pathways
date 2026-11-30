require "rails_helper"

RSpec.describe MonthlyBudget do
  def cents(value) = value.round(2).to_f

  # Nurse in Chicago: take-home 72,627.70 a year, rent 1,581, 15% savings.
  def nurse_budget(loan_payment: 0, **overrides)
    described_class.new(take_home: TakeHome.new(97_550, 0.0495).monthly, rent: 1_581, loan_payment: loan_payment,
      savings_rate: 0.15, food: 600, utilities: 200, transport: 300, fun: 400, **overrides)
  end

  describe "nurse in Chicago with no loan" do
    subject(:budget) { nurse_budget }

    it "figures savings, expenses and money left" do
      expect(cents(budget.monthly_savings)).to eq 907.85
      expect(budget.total_expenses).to eq 3_081
      expect(cents(budget.money_left)).to eq 2_063.46
      expect(budget.over_budget?).to be false
    end

    it "lists the lines in order" do
      expect(budget.lines.map(&:name)).to eq [
        "Take-home pay", "Rent", "Student loan payment", "Food", "Utilities",
        "Transportation", "Fun", "Savings", "Money left"
      ]
    end

    it "gives each line's dollars and share of take-home" do
      lines = budget.lines.index_by(&:key)

      expect(lines[:rent].amount).to eq 1_581
      expect(lines[:loan_payment].amount).to eq 0
      expect(cents(lines[:take_home].share)).to eq 1.0
      expect(lines[:rent].share.round(3).to_f).to eq 0.261
      expect(lines[:savings].share.round(2).to_f).to eq 0.15
    end

    it "adds up: expenses, savings and money left make the take-home pay" do
      expect(budget.total_expenses + budget.monthly_savings + budget.money_left).to eq budget.lines.first.amount
    end
  end

  describe "nurse in Chicago with a $40,000 loan" do
    subject(:budget) { nurse_budget(loan_payment: StudentLoan.new(40_000, 0.0652, 10).monthly_payment) }

    it "adds the loan payment to expenses" do
      expect(cents(budget.lines.find { |line| line.key == :loan_payment }.amount)).to eq 454.60
      expect(cents(budget.total_expenses)).to eq 3_535.60
    end

    it "has less money left" do
      expect(cents(budget.monthly_savings)).to eq 907.85
      expect(cents(budget.money_left)).to eq 1_608.86
      expect(budget.over_budget?).to be false
    end
  end

  describe "spending and savings more than take-home" do
    subject(:budget) { nurse_budget(rent: 5_000) }

    it "has a negative money left, and is over budget" do
      expect(cents(budget.money_left)).to eq(-1_355.54) # 6,052.31 - 6,500 - 907.85
      expect(budget.over_budget?).to be true
    end

    it "keeps the true negative amount on the money left line" do
      expect(budget.lines.last.amount).to be < 0
      expect(budget.lines.last.share).to be < 0
    end

    it "is not over budget when money left is exactly 0" do
      budget = described_class.new(take_home: 1_000, rent: 850, loan_payment: 0, savings_rate: 0.15,
        food: 0, utilities: 0, transport: 0, fun: 0)

      expect(budget.money_left).to eq 0
      expect(budget.over_budget?).to be false
    end
  end

  describe "0% savings" do
    it "saves nothing" do
      budget = nurse_budget(savings_rate: 0)

      expect(budget.monthly_savings).to eq 0
      expect(cents(budget.money_left)).to eq 2_971.31
    end
  end

  describe "zero take-home pay" do
    subject(:budget) { nurse_budget(take_home: 0) }

    it "still adds things up, with no shares and a negative money left" do
      expect(budget.money_left).to eq(-3_081)
      expect(budget.over_budget?).to be true
      expect(budget.lines.map(&:share)).to all(be_nil)
    end
  end

  describe "unknown (nil) inputs" do
    %i[take_home rent loan_payment savings_rate food utilities transport fun].each do |name|
      it "has no lines or totals when #{name} is nil" do
        budget = nurse_budget(name => nil)

        expect([budget.lines, budget.monthly_savings, budget.total_expenses, budget.money_left]).to all(be_nil)
        expect(budget.over_budget?).to be false
      end
    end

    it "does not raise on something that is not a number" do
      expect(nurse_budget(rent: "abc").lines).to be_nil
    end
  end
end
