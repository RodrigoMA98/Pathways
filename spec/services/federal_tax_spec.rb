require "rails_helper"

RSpec.describe FederalTax do
  def tax_for(gross) = described_class.new(gross)

  describe "nurse in Chicago (gross 97,550)" do
    subject(:federal) { tax_for(97_550) }

    it "takes the standard deduction first" do
      expect(federal.taxable_income).to eq 81_450
    end

    it "adds up the brackets" do
      expect(federal.tax.round(2).to_f).to eq 12_631.0
    end

    it "is in the 22% bracket" do
      expect(federal.marginal_rate).to eq BigDecimal("0.22")
    end

    it "has an average rate of about 12.9%" do
      expect(federal.average_rate.round(3).to_f).to eq 0.129
    end
  end

  describe "zero and unknown income" do
    it "gives all zeros for gross 0" do
      federal = tax_for(0)

      expect([federal.taxable_income, federal.tax, federal.marginal_rate, federal.average_rate]).to all(eq 0)
    end

    it "gives nil, not an error, for a nil gross" do
      federal = tax_for(nil)

      expect([federal.taxable_income, federal.tax, federal.marginal_rate, federal.average_rate]).to all(be_nil)
    end

    it "treats a negative gross as 0" do
      expect(tax_for(-5_000).tax).to eq 0
    end

    it "does not raise on something that is not a number" do
      expect(tax_for("abc").tax).to be_nil
    end
  end

  describe "low income" do
    it "pays no federal tax at or under the standard deduction" do
      federal = tax_for(15_000)

      expect(federal.taxable_income).to eq 0
      expect(federal.tax).to eq 0
      expect(federal.marginal_rate).to eq 0
      expect(tax_for(16_100).tax).to eq 0
    end

    it "pays 10% on the first slice" do
      federal = tax_for(25_000) # taxable 8,900

      expect(federal.tax).to eq 890
      expect(federal.marginal_rate).to eq BigDecimal("0.10")
    end
  end

  describe "crossing from the 22% to the 24% bracket" do
    it "stays at 22% exactly on the edge (gross 121,800, taxable 105,700)" do
      federal = tax_for(121_800)

      expect(federal.tax).to eq 17_966 # 1,240 + 4,560 + 12,166
      expect(federal.marginal_rate).to eq BigDecimal("0.22")
    end

    it "moves to 24% above the edge (gross 130,000, taxable 113,900)" do
      federal = tax_for(130_000)

      expect(federal.tax).to eq 19_934 # 17,966 + 8,200 x 24%
      expect(federal.marginal_rate).to eq BigDecimal("0.24")
    end
  end

  describe "bracket edges" do
    {
      66_500 => "0.12", # taxable 50,400 is still the 12% bracket
      66_501 => "0.22",
      28_500 => "0.10", # taxable 12,400 is still the 10% bracket
      28_501 => "0.12"
    }.each do |gross, rate|
      it "gross #{gross} has marginal rate #{rate}" do
        expect(tax_for(gross).marginal_rate).to eq BigDecimal(rate)
      end
    end

    it "uses the top 37% rate for very high pay" do
      federal = tax_for(1_000_000)

      expect(federal.marginal_rate).to eq BigDecimal("0.37")
      expect(federal.tax).to be > 0
    end
  end
end
