require "rails_helper"

RSpec.describe City, type: :model do
  subject { build(:city) }

  it { is_expected.to have_many(:wage_estimates).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name) }
  it { is_expected.to validate_presence_of(:state) }
  it { is_expected.to validate_presence_of(:source) }
  it { is_expected.to validate_presence_of(:as_of) }
  it { is_expected.to validate_numericality_of(:state_income_tax_rate).is_greater_than_or_equal_to(0).is_less_than_or_equal_to(1).allow_nil }
  it { is_expected.to validate_numericality_of(:rent_1br_monthly).is_greater_than_or_equal_to(0).allow_nil }

  it "shows the name and state together" do
    expect(build(:city, name: "Chicago", state: "IL").display_name).to eq "Chicago, IL"
  end
end
