require "rails_helper"

RSpec.describe StudentLoan do
  def cents(value) = value.round(2).to_f

  describe "with interest (6.52% over 10 years)" do
    it "figures the monthly payment for $30,000" do
      expect(cents(described_class.new(30_000, 0.0652, 10).monthly_payment)).to eq 340.95
    end

    it "figures the monthly payment for $40,000" do
      expect(cents(described_class.new(40_000, 0.0652, 10).monthly_payment)).to eq 454.60
    end

    it "pays back more than was borrowed" do
      loan = described_class.new(40_000, 0.0652, 10)

      expect(loan.total_repaid).to eq loan.monthly_payment * 120
      expect(cents(loan.total_repaid)).to eq 54_551.89
      expect(loan.total_repaid).to be > 40_000
    end

    it "figures the total interest: total repaid minus the amount borrowed" do
      loan = described_class.new(40_000, 0.0652, 10)

      expect(loan.total_interest).to eq loan.total_repaid - 40_000
      expect(cents(loan.total_interest)).to eq 14_551.89
    end

    it "exposes the amount borrowed" do
      expect(described_class.new(40_000, 0.0652, 10).amount).to eq 40_000
    end

    it "accepts a BigDecimal rate like the assumptions table gives" do
      expect(cents(described_class.new(40_000, BigDecimal("0.0652"), BigDecimal(10)).monthly_payment)).to eq 454.60
    end
  end

  describe "0% interest" do
    it "is the amount divided by the number of months" do
      loan = described_class.new(12_000, 0, 10)

      expect(loan.monthly_payment).to eq 100
      expect(loan.total_repaid).to eq 12_000
    end
  end

  describe "borrowing nothing" do
    it "costs 0 for an amount of 0" do
      loan = described_class.new(0, 0.0652, 10)

      expect(loan.monthly_payment).to eq 0
      expect(loan.total_repaid).to eq 0
    end

    it "costs 0 for a nil amount" do
      loan = described_class.new(nil, 0.0652, 10)

      expect(loan.monthly_payment).to eq 0
      expect(loan.total_repaid).to eq 0
    end

    it "costs 0 even when the rate and years are unknown" do
      expect(described_class.new(0, nil, nil).monthly_payment).to eq 0
    end

    it "treats a negative amount as 0" do
      expect(described_class.new(-5_000, 0.0652, 10).monthly_payment).to eq 0
    end
  end

  describe "unknown terms" do
    it "is nil when money is borrowed but the rate is unknown" do
      loan = described_class.new(40_000, nil, 10)

      expect(loan.monthly_payment).to be_nil
      expect(loan.total_repaid).to be_nil
    end

    it "is nil when money is borrowed but the years are unknown, zero or negative" do
      expect(described_class.new(40_000, 0.0652, nil).monthly_payment).to be_nil
      expect(described_class.new(40_000, 0.0652, 0).monthly_payment).to be_nil
      expect(described_class.new(40_000, 0.0652, -3).total_repaid).to be_nil
    end

    it "does not raise on something that is not a number" do
      expect(described_class.new("abc", "x", "y").monthly_payment).to eq 0
      expect(described_class.new(40_000, "x", 10).monthly_payment).to be_nil
    end
  end

  it "handles a 1 year loan" do
    expect(cents(described_class.new(1_200, 0, 1).monthly_payment)).to eq 100.0
  end

  describe "total interest" do
    it "is 0 at a 0% rate" do
      expect(described_class.new(12_000, 0, 10).total_interest).to eq 0
    end

    it "is 0 when nothing is borrowed, even if the rate and years are unknown" do
      expect(described_class.new(0, nil, nil).total_interest).to eq 0
      expect(described_class.new(nil, 0.0652, 10).total_interest).to eq 0
    end

    it "is nil when money is borrowed but the rate or years are unknown" do
      expect(described_class.new(40_000, nil, 10).total_interest).to be_nil
      expect(described_class.new(40_000, 0.0652, nil).total_interest).to be_nil
    end
  end
end
