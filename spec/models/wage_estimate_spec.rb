require "rails_helper"

RSpec.describe WageEstimate, type: :model do
  subject { build(:wage_estimate) }

  it { is_expected.to belong_to(:career) }
  it { is_expected.to belong_to(:city).optional }
  it { is_expected.to validate_presence_of(:source) }
  it { is_expected.to validate_presence_of(:as_of) }
  it { is_expected.to validate_numericality_of(:annual_median).is_greater_than_or_equal_to(0).allow_nil }

  it "allows only one estimate per career and city" do
    existing = create(:wage_estimate)
    duplicate = build(:wage_estimate, career: existing.career, city: existing.city)
    expect(duplicate).not_to be_valid
  end

  it "allows a national estimate with no city" do
    expect(build(:wage_estimate, city: nil)).to be_valid
  end
end
