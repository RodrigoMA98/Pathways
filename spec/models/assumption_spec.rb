require "rails_helper"

RSpec.describe Assumption, type: :model do
  subject { build(:assumption) }

  it { is_expected.to validate_presence_of(:key) }
  it { is_expected.to validate_uniqueness_of(:key) }
  it { is_expected.to validate_presence_of(:source) }
  it { is_expected.to validate_presence_of(:as_of) }
end
