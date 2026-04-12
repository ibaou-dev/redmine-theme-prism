class PrismUserSetting < ApplicationRecord
  belongs_to :user
  validates :user_id, uniqueness: true
  validates :dark_mode, inclusion: { in: %w[light dark auto] }
  validates :font_size_scale, inclusion: { in: %w[compact default comfortable large] }

  def self.for_user(user)
    find_or_initialize_by(user_id: user.id)
  end
end
