require "rails_helper"

RSpec.describe EducationLevel, type: :model do
  subject { build(:education_level) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name) }
  it { is_expected.to validate_presence_of(:source) }
  it { is_expected.to validate_presence_of(:as_of) }
  it { is_expected.to validate_numericality_of(:typical_borrow).is_greater_than_or_equal_to(0).allow_nil }
end
