require "rails_helper"

RSpec.describe TakeHome do
  describe "nurse in Chicago (gross 97,550, Illinois 4.95%)" do
    subject(:take_home) { described_class.new(97_550, 0.0495) }

    it "shows each tax" do
      expect(take_home.federal.round(2).to_f).to eq 12_631.0
      expect(take_home.payroll.round(2).to_f).to eq 7_462.58
      expect(take_home.state.round(2).to_f).to eq 4_828.73
    end

    it "subtracts all three taxes from gross" do
      expect(take_home.total_tax.round(2).to_f).to eq 24_922.30
      expect(take_home.annual.round(2).to_f).to eq 72_627.70
    end

    it "is about 6,052 per month" do
      expect(take_home.monthly.round(2).to_f).to eq 6_052.31
      expect(take_home.monthly.round).to eq 6_052
    end
  end

  it "gives all zeros for gross 0" do
    take_home = described_class.new(0, 0.0495)

    expect([take_home.federal, take_home.payroll, take_home.state, take_home.total_tax, take_home.annual, take_home.monthly]).to all(eq 0)
  end

  it "gives nil, not an error, when gross is unknown" do
    take_home = described_class.new(nil, 0.0495)

    expect([take_home.federal, take_home.payroll, take_home.state, take_home.total_tax, take_home.annual, take_home.monthly]).to all(be_nil)
  end

  it "has no take-home when the state rate is unknown, but still shows federal and payroll" do
    take_home = described_class.new(97_550, nil)

    expect(take_home.federal.round).to eq 12_631
    expect(take_home.state).to be_nil
    expect(take_home.annual).to be_nil
    expect(take_home.monthly).to be_nil
  end

  it "stops adding Social Security above the cap" do
    below = described_class.new(184_500, 0).payroll
    above = described_class.new(194_500, 0).payroll

    # 10,000 more pay adds only Medicare (1.45%), no Social Security
    expect((above - below).round(2).to_f).to eq 145.0
  end

  it "has the 24% bracket and extra Medicare at high pay" do
    take_home = described_class.new(250_000, 0)

    expect(take_home.payroll).to eq 15_514
    expect(take_home.annual).to eq 250_000 - take_home.federal - 15_514
  end

  it "keeps a low income earner's take-home above zero" do
    take_home = described_class.new(15_000, 0.0495) # no federal tax: under the standard deduction

    expect(take_home.federal).to eq 0
    expect(take_home.annual.round(2).to_f).to eq 13_110.0 # 15,000 - 1,147.50 - 742.50
  end

  it "does not raise on something that is not a number" do
    expect(described_class.new("abc", 0.05).annual).to be_nil
  end
end
