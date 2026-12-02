require "rails_helper"

RSpec.describe SalaryBreakdown do
  def loan_40k = StudentLoan.new(40_000, 0.0652, 10).monthly_payment

  def breakdown_for(gross, rent, state_rate = 0.0495, loan_payment = loan_40k)
    described_class.new(gross: gross, state_rate: state_rate, monthly_rent: rent, loan_payment: loan_payment)
  end

  def cents(value) = value.round(2).to_f

  def amounts(breakdown) = breakdown.parts.to_h { |part| [part.key, cents(part.amount)] }

  def percents(breakdown) = breakdown.parts.map { |part| (part.share * 100).round(1).to_f }

  describe "nurse in Chicago (gross 100,490, rent 1,581, Illinois 4.95%, $40,000 loan)" do
    subject(:breakdown) { breakdown_for(100_490, 1_581) }

    it "puts the parts from smallest to largest, with left after rent and loan last" do
      expect(breakdown.parts.map(&:key)).to eq %i[state_tax student_loan payroll_tax federal_tax rent left_after_rent]
      expect(breakdown.parts.map(&:name)).to eq [
        "State tax", "Student loan", "Payroll tax", "Federal tax", "Rent", "Left after rent and loan"
      ]
    end

    it "gives each part's dollars for the year" do
      expect(amounts(breakdown).values).to eq [4_974.26, 5_455.19, 7_687.49, 13_277.80, 18_972.00, 50_123.27]
    end

    it "makes the student loan 12 times the monthly payment from StudentLoan" do
      expect(cents(loan_40k)).to eq 454.60
      expect(breakdown.parts.find { |part| part.key == :student_loan }.amount).to eq loan_40k * 12
    end

    it "gives each part's share of salary" do
      expect(percents(breakdown)).to eq [5.0, 5.4, 7.7, 13.2, 18.9, 49.9]
    end

    it "adds up to the whole salary, and the bar widths add up to 100%" do
      expect(breakdown.parts.sum(&:amount)).to eq 100_490
      expect(breakdown.parts.sum(&:share)).to be_within(1e-12).of(1)
      expect(breakdown.parts.map { |part| part.bar_share.round(10) }).to eq breakdown.parts.map { |part| part.share.round(10) }
      expect(breakdown.parts.sum(&:bar_share)).to be_within(1e-12).of(1)
    end

    it "does not say spending is more than take-home" do
      expect(breakdown.rent_and_loan_exceed_take_home?).to be false
      expect(breakdown.loan?).to be true
    end

    it "gives whole dollars out of every $100 that add up to 100" do
      expect(breakdown.dollars_per_100).to eq(
        federal_tax: 13, payroll_tax: 8, state_tax: 5, rent: 19, student_loan: 5, left_after_rent: 50
      )
      expect(breakdown.dollars_per_100.values.sum).to eq 100
    end
  end

  describe "nurse in Austin (gross 97,890, rent 1,562, no state tax, $40,000 loan)" do
    subject(:breakdown) { breakdown_for(97_890, 1_562, 0) }

    it "keeps the $0 state tax part first, with 0 width" do
      expect(breakdown.parts.map(&:key)).to eq %i[state_tax student_loan payroll_tax federal_tax rent left_after_rent]
      state = breakdown.parts.first
      expect(state.amount).to eq 0
      expect(state.bar_share).to eq 0
    end

    it "gives each part's dollars for the year" do
      expect(amounts(breakdown).values).to eq [0.0, 5_455.19, 7_488.59, 12_705.80, 18_744.00, 53_496.43]
    end
  end

  describe "no student loan ($0 borrowed)" do
    subject(:breakdown) { breakdown_for(100_490, 1_581, 0.0495, 0) }

    it "keeps a $0 student loan part first, with 0 width" do
      expect(breakdown.parts.map(&:key)).to eq %i[student_loan state_tax payroll_tax federal_tax rent left_after_rent]
      loan = breakdown.parts.first
      expect([loan.amount, loan.share, loan.bar_share]).to eq [0, 0, 0]
      expect(breakdown.loan?).to be false
    end

    it "leaves the same amount as before the loan was added" do
      expect(cents(breakdown.parts.last.amount)).to eq 55_578.46
      expect(breakdown.parts.sum(&:amount)).to eq 100_490
    end

    it "has a $0 loan in the dollars out of every $100" do
      expect(breakdown.dollars_per_100).to include(student_loan: 0, left_after_rent: 55)
    end
  end

  describe "rent and loan more than take-home (gross 62,000, rent 5,000 a month, $40,000 loan)" do
    subject(:breakdown) { breakdown_for(62_000, 5_000, 0) }

    let(:left) { breakdown.parts.last }

    it "keeps the true negative amount left" do
      expect(left.key).to eq :left_after_rent
      expect(left.amount).to be < 0
      expect(left.share).to be < 0
    end

    it "draws the left part with 0 width and fills the bar with the rest" do
      expect(left.bar_share).to eq 0
      expect(breakdown.parts.sum(&:bar_share)).to be_within(1e-12).of(1)
      expect(breakdown.parts.map(&:bar_share)).to all(be >= 0)
    end

    it "says rent and loan are more than take-home, and still adds up" do
      expect(breakdown.rent_and_loan_exceed_take_home?).to be true
      expect(breakdown.parts.sum(&:amount)).to eq 62_000
    end
  end

  describe "the loan alone pushes spending over take-home" do
    it "is flagged even when rent alone would fit" do
      with_loan = breakdown_for(62_000, 2_900, 0, 2_000)
      without_loan = breakdown_for(62_000, 2_900, 0, 0)

      expect(without_loan.rent_and_loan_exceed_take_home?).to be false
      expect(with_loan.rent_and_loan_exceed_take_home?).to be true
    end
  end

  describe "zero or unknown values" do
    it "has no parts for gross 0" do
      breakdown = breakdown_for(0, 1_581)

      expect(breakdown.parts).to be_nil
      expect(breakdown.dollars_per_100).to be_nil
      expect(breakdown.rent_and_loan_exceed_take_home?).to be false
      expect(breakdown.loan?).to be false
    end

    it "has no parts for a nil gross, rent, state rate or loan payment" do
      expect(breakdown_for(nil, 1_581).parts).to be_nil
      expect(breakdown_for(97_550, nil).parts).to be_nil
      expect(breakdown_for(97_550, 1_581, nil).parts).to be_nil
      expect(breakdown_for(97_550, 1_581, 0.0495, nil).parts).to be_nil
    end

    it "does not raise on something that is not a number" do
      expect(breakdown_for("abc", "x", "y", "z").parts).to be_nil
    end

    it "treats zero rent as a $0 rent part" do
      breakdown = breakdown_for(97_550, 0)

      expect(breakdown.parts.find { |part| part.key == :rent }.amount).to eq 0
      expect(breakdown.dollars_per_100[:rent]).to eq 0
    end
  end
end
