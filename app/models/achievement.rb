class Achievement < ApplicationRecord
  belongs_to :user

  validates :key, presence: true, uniqueness: { scope: :user_id }
  validates :achieved_at, presence: true
end
