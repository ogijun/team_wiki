class CreateAchievements < ActiveRecord::Migration[8.1]
  def change
    create_table :achievements do |t|
      t.references :user, null: false, foreign_key: true
      t.string :key, null: false
      t.datetime :achieved_at, null: false

      t.timestamps
    end

    add_index :achievements, %i[user_id key], unique: true
  end
end
