# == Schema Information
#
# Table name: careers
#
#  id                :bigint           not null, primary key
#  as_of             :date             not null
#  category          :string
#  median            :integer
#  name              :string           not null
#  p10               :integer
#  p90               :integer
#  plain_description :text
#  source            :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_careers_on_name  (name) UNIQUE
#
class Career < ApplicationRecord
  has_many :wage_estimates, dependent: :destroy

  validates :name, presence: true, uniqueness: true
  validates :source, :as_of, presence: true
end
