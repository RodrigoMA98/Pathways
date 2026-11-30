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
end
