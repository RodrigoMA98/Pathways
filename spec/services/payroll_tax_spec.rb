require "rails_helper"

RSpec.describe PayrollTax do
  def payroll_for(gross) = described_class.new(gross)

  it "adds Social Security and Medicare for the nurse in Chicago (gross 97,550)" do
    payroll = payroll_for(97_550)

    expect(payroll.social_security.round(2).to_f).to eq 6_048.1
    expect(payroll.medicare.round(2).to_f).to eq 1_414.48
    expect(payroll.additional_medicare).to eq 0
    expect(payroll.total.round(2).to_f).to eq 7_462.58 # 7,462.575
  end

  it "gives all zeros for gross 0" do
    payroll = payroll_for(0)

    expect([payroll.social_security, payroll.medicare, payroll.additional_medicare, payroll.total]).to all(eq 0)
  end

  it "gives nil, not an error, for a nil gross" do
    payroll = payroll_for(nil)

    expect([payroll.social_security, payroll.medicare, payroll.additional_medicare, payroll.total]).to all(be_nil)
  end

  it "does not raise on something that is not a number" do
    expect(payroll_for("abc").total).to be_nil
  end

  describe "Social Security cap (184,500)" do
    it "stops adding the 6.2% above the cap" do
      expect(payroll_for(184_500).social_security).to eq 11_439
      expect(payroll_for(200_000).social_security).to eq 11_439
      expect(payroll_for(1_000_000).social_security).to eq 11_439
    end

    it "still adds Medicare on all pay above the cap" do
      expect(payroll_for(200_000).medicare).to eq 2_900
    end
  end

  describe "additional Medicare (0.9% above 200,000)" do
    it "does not apply at exactly 200,000" do
      payroll = payroll_for(200_000)

      expect(payroll.additional_medicare).to eq 0
      expect(payroll.total).to eq 14_339 # 11,439 + 2,900
    end

    it "applies only to the pay above 200,000" do
      payroll = payroll_for(250_000)

      expect(payroll.additional_medicare).to eq 450 # 50,000 x 0.9%
      expect(payroll.total).to eq 15_514 # 11,439 + 3,625 + 450
    end
  end
end
