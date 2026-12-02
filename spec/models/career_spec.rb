require "rails_helper"

RSpec.describe Career, type: :model do
  subject { build(:career) }

  it { is_expected.to have_many(:wage_estimates).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name) }
  it { is_expected.to validate_presence_of(:source) }
  it { is_expected.to validate_presence_of(:as_of) }

  it "allows unknown national wages" do
    expect(build(:career, p10: nil, median: nil, p90: nil)).to be_valid
  end

  describe "#salary_for" do
    let(:career) { create(:career, median: 90_000) }
    let(:city) { create(:city) }

    it "uses the local median and says it is local" do
      create(:wage_estimate, career: career, city: city, annual_median: 100_000)

      expect(career.salary_for(city)).to have_attributes(amount: 100_000, local: true)
    end

    it "falls back to the national median when the local median is nil" do
      create(:wage_estimate, career: career, city: city, annual_median: nil)

      expect(career.salary_for(city)).to have_attributes(amount: 90_000, local: false)
    end

    it "falls back to the national median when the city has no wage row" do
      expect(career.salary_for(city)).to have_attributes(amount: 90_000, local: false)
    end

    it "returns a nil amount when there is no data at all" do
      career.update!(median: nil)

      expect(career.salary_for(city)).to have_attributes(amount: nil, local: false)
    end
  end

  describe ".grouped_for_select" do
    it "groups name and id pairs by category, sorted by name" do
      b = create(:career, name: "B job", category: "Trades")
      a = create(:career, name: "A job", category: "Trades")
      h = create(:career, name: "H job", category: "Health")

      expect(described_class.grouped_for_select).to eq(
        "Health" => [["H job", h.id]], "Trades" => [["A job", a.id], ["B job", b.id]]
      )
    end
  end
end
