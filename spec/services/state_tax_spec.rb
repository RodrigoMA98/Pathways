require "rails_helper"

RSpec.describe StateTax do
  it "is a flat rate times gross for the nurse in Chicago (Illinois 4.95%)" do
    expect(described_class.new(97_550, 0.0495).tax.round(2).to_f).to eq 4_828.73 # 4,828.725
  end

  it "accepts a BigDecimal rate like the cities table gives" do
    expect(described_class.new(97_550, BigDecimal("0.0495")).tax.round(2).to_f).to eq 4_828.73
  end

  it "is 0 in a state with no income tax (Texas)" do
    expect(described_class.new(89_000, 0).tax).to eq 0
  end

  it "is 0 for gross 0" do
    expect(described_class.new(0, 0.0495).tax).to eq 0
  end

  it "is nil, not an error, when gross or the rate is unknown" do
    expect(described_class.new(nil, 0.0495).tax).to be_nil
    expect(described_class.new(97_550, nil).tax).to be_nil
    expect(described_class.new(nil, nil).tax).to be_nil
  end

  it "does not raise on something that is not a number" do
    expect(described_class.new("abc", 0.05).tax).to be_nil
  end
end
