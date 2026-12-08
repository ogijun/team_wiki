class CreateMaterialFieldConfirmations < ActiveRecord::Migration[8.1]
  def change
    create_table :material_field_confirmations do |t|
      t.references :material, null: false, foreign_key: true
      t.string :field, null: false
      t.references :confirmed_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :material_field_confirmations, %i[material_id field], unique: true

    remove_index :materials, :confidence
    remove_column :materials, :confidence, :string, null: false, default: "unconfirmed"
    remove_column :stat_snapshots, :unconfirmed_materials_count, :integer, null: false, default: 0
  end
end
