# == Schema Information
#
# Table name: education_levels
#
#  id             :bigint           not null, primary key
#  as_of          :date             not null
#  name           :string           not null
#  source         :string           not null
#  typical_borrow :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
# Indexes
#
#  index_education_levels_on_name  (name) UNIQUE
#
class EducationLevel < ApplicationRecord
  validates :name, presence: true, uniqueness: true
  validates :source, :as_of, presence: true
  validates :typical_borrow, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
end
