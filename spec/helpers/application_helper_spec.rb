require "rails_helper"

RSpec.describe ApplicationHelper, type: :helper do
  describe "#build_time_phrase" do
    it "rounds to the nearest whole month" do
      expect(helper.build_time_phrase(BigDecimal("10.2"))).to eq "About <em>10 months</em>"
      expect(helper.build_time_phrase(BigDecimal("11.7"))).to eq "About <em>12 months</em>"
    end

    it "says 1 month, singular" do
      expect(helper.build_time_phrase(BigDecimal("1.0"))).to eq "About <em>1 month</em>"
      expect(helper.build_time_phrase(BigDecimal("1.4"))).to eq "About <em>1 month</em>"
    end

    it "says less than 1 month when it takes under a month" do
      expect(helper.build_time_phrase(BigDecimal("0.7"))).to eq "<em>Less than 1 month</em>"
      expect(helper.build_time_phrase(BigDecimal(0))).to eq "<em>Less than 1 month</em>"
    end
  end

  describe "#months_wanted_text" do
    it "uses singular and plural" do
      expect(helper.months_wanted_text(BigDecimal(1))).to eq "1 month"
      expect(helper.months_wanted_text(BigDecimal(6))).to eq "6 months"
    end
  end

  describe "#safety_net_dot_count" do
    it "is one dot per month" do
      expect(helper.safety_net_dot_count(BigDecimal("10.2"))).to eq 10
    end

    it "is at least 1 dot, even for under a month" do
      expect(helper.safety_net_dot_count(BigDecimal("0.3"))).to eq 1
    end

    it "stops at 36 dots" do
      expect(helper.safety_net_dot_count(BigDecimal(80))).to eq 36
    end
  end

  describe "#safety_net_dots_label" do
    it "carries the same information as the dots" do
      expect(helper.safety_net_dots_label(BigDecimal("10.2"))).to eq "Each dot is one month of saving: about 10 months in all."
    end

    it "says when the dots are cut off" do
      expect(helper.safety_net_dots_label(BigDecimal(48))).to eq "Each dot is one month of saving: about 48 months in all. The first 36 dots are shown."
    end

    it "explains the single dot for under a month" do
      expect(helper.safety_net_dots_label(BigDecimal("0.4"))).to eq "One dot stands for less than 1 month of saving."
    end
  end
end
