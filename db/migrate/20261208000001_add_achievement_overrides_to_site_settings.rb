class AddAchievementOverridesToSiteSettings < ActiveRecord::Migration[8.1]
  def change
    add_column :site_settings, :achievement_overrides, :json, default: {}, null: false
  end
end
