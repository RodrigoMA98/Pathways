require "rails_helper"

RSpec.describe RentAffordability do
  # gross 60,000: rent 1,500 a month is 18,000 a year, exactly 30%
  def rent_for(monthly_rent, gross = 60_000) = described_class.new(gross, monthly_rent)

  describe "nurse in Chicago (gross 97,550, rent 1,581)" do
    subject(:rent) { rent_for(1_581, 97_550) }

    it "is 12 times the monthly rent a year" do
      expect(rent.monthly_rent).to eq 1_581
      expect(rent.annual_rent).to eq 18_972
    end

    it "is 19.4% of gross" do
      expect(rent.rent_share.round(3).to_f).to eq 0.194
    end

    it "is Affordable, with a check icon" do
      expect(rent.label).to eq "Affordable"
      expect(rent.icon).to eq "check"
    end
  end

  describe "boundaries" do
    it "treats exactly 30% as Affordable" do
      rent = rent_for(1_500)

      expect(rent.rent_share).to eq BigDecimal("0.30")
      expect(rent.label).to eq "Affordable"
      expect(rent.icon).to eq "check"
    end

    it "treats just over 30% as Cost-burdened" do
      rent = rent_for(1_501)

      expect(rent.label).to eq "Cost-burdened"
      expect(rent.icon).to eq "warning"
    end

    it "treats exactly 50% as Cost-burdened" do
      rent = rent_for(2_500)

      expect(rent.rent_share).to eq BigDecimal("0.50")
      expect(rent.label).to eq "Cost-burdened"
    end

    it "treats just over 50% as Severely burdened" do
      rent = rent_for(2_501)

      expect(rent.label).to eq "Severely burdened"
      expect(rent.icon).to eq "cross"
    end
  end

  describe "unknown or zero values" do
    it "has no share, label or icon for gross 0, but still knows the annual rent" do
      rent = rent_for(1_500, 0)

      expect([rent.rent_share, rent.label, rent.icon]).to all(be_nil)
      expect(rent.annual_rent).to eq 18_000
    end

    it "has no share, label or icon for a nil gross" do
      rent = rent_for(1_500, nil)

      expect([rent.rent_share, rent.label, rent.icon]).to all(be_nil)
    end

    it "has nothing for a nil rent" do
      rent = rent_for(nil)

      expect([rent.annual_rent, rent.rent_share, rent.label, rent.icon]).to all(be_nil)
    end

    it "is Affordable with zero rent" do
      rent = rent_for(0)

      expect(rent.rent_share).to eq 0
      expect(rent.label).to eq "Affordable"
    end

    it "does not raise on something that is not a number" do
      expect(rent_for("abc").label).to be_nil
      expect(rent_for(1_500, "abc").label).to be_nil
    end
  end
end
