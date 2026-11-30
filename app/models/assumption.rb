# == Schema Information
#
# Table name: assumptions
#
#  id         :bigint           not null, primary key
#  as_of      :date             not null
#  key        :string           not null
#  max        :decimal(12, 4)
#  min        :decimal(12, 4)
#  source     :string           not null
#  value      :decimal(12, 4)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_assumptions_on_key  (key) UNIQUE
#
class Assumption < ApplicationRecord
  validates :key, presence: true, uniqueness: true
  validates :source, :as_of, presence: true

  # The number stored under a key (like "loan_rate"), or nil if there is none.
  def self.value_of(key)
    find_by(key: key)&.value
  end
end
