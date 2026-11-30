require "rails_helper"

RSpec.describe SalaryBreakdown do
  def breakdown_for(gross, rent, state_rate = 0.0495)
    described_class.new(gross: gross, state_rate: state_rate, monthly_rent: rent)
  end

  def cents(value) = value.round(2).to_f

  describe "nurse in Chicago (gross 97,550, rent 1,581, Illinois 4.95%)" do
    subject(:breakdown) { breakdown_for(97_550, 1_581) }

    let(:parts) { breakdown.parts.index_by(&:key) }

    it "has five parts in order" do
      expect(breakdown.parts.map(&:key)).to eq %i[federal_tax payroll_tax state_tax rent left_after_rent]
      expect(breakdown.parts.map(&:name)).to eq ["Federal tax", "Payroll tax", "State tax", "Rent", "Left after rent"]
    end

    it "gives each part's dollars for the year" do
      expect(cents(parts[:federal_tax].amount)).to eq 12_631.0
      expect(cents(parts[:payroll_tax].amount)).to eq 7_462.58
      expect(cents(parts[:state_tax].amount)).to eq 4_828.73
      expect(cents(parts[:rent].amount)).to eq 18_972.0
      expect(cents(parts[:left_after_rent].amount)).to eq 53_655.70
    end

    it "adds up to the whole salary" do
      expect(breakdown.parts.sum(&:amount)).to eq 97_550
      expect(breakdown.parts.sum(&:share)).to eq 1
    end

    it "gives each part's share of salary" do
      shares = breakdown.parts.map { |part| part.share.round(4).to_f }

      expect(shares).to eq [0.1295, 0.0765, 0.0495, 0.1945, 0.55]
    end

    it "gives bar widths that match the shares and add up to 100%" do
      expect(breakdown.parts.map(&:bar_share)).to eq breakdown.parts.map(&:share)
      expect(breakdown.parts.sum(&:bar_share)).to eq 1
    end

    it "does not say rent is more than take-home" do
      expect(breakdown.rent_exceeds_take_home?).to be false
    end

    it "gives whole dollars out of every $100 that add up to 100" do
      expect(breakdown.dollars_per_100).to eq(federal_tax: 13, payroll_tax: 8, state_tax: 5, rent: 19, left_after_rent: 55)
    end
  end

  describe "rent more than take-home (Austin electrician, rent 5,000 a month)" do
    subject(:breakdown) { breakdown_for(62_000, 5_000, 0) }

    let(:left) { breakdown.parts.last }

    it "keeps the true negative amount left after rent" do
      expect(left.key).to eq :left_after_rent
      expect(cents(left.amount)).to eq(-8_003.0) # 62,000 - 5,260 - 4,743 - 0 - 60,000
      expect(left.share).to be < 0
    end

    it "draws the left part with 0 width and fills the bar with the rest" do
      expect(left.bar_share).to eq 0
      expect(breakdown.parts.sum(&:bar_share)).to eq 1
      expect(breakdown.parts.map(&:bar_share)).to all(be >= 0)
    end

    it "says rent is more than take-home" do
      expect(breakdown.rent_exceeds_take_home?).to be true
    end

    it "still adds up to the whole salary" do
      expect(breakdown.parts.sum(&:amount)).to eq 62_000
    end
  end

  describe "zero or unknown values" do
    it "has no parts for gross 0" do
      breakdown = breakdown_for(0, 1_581)

      expect(breakdown.parts).to be_nil
      expect(breakdown.dollars_per_100).to be_nil
      expect(breakdown.rent_exceeds_take_home?).to be false
    end

    it "has no parts for a nil gross" do
      expect(breakdown_for(nil, 1_581).parts).to be_nil
    end

    it "has no parts for a nil rent" do
      expect(breakdown_for(97_550, nil).parts).to be_nil
    end

    it "has no parts for a nil state rate" do
      expect(breakdown_for(97_550, 1_581, nil).parts).to be_nil
    end

    it "does not raise on something that is not a number" do
      expect(breakdown_for("abc", "x", "y").parts).to be_nil
    end

    it "treats zero rent as all of it left after taxes" do
      breakdown = breakdown_for(97_550, 0)

      expect(breakdown.parts.find { |part| part.key == :rent }.amount).to eq 0
      expect(breakdown.dollars_per_100[:rent]).to eq 0
    end
  end
end
