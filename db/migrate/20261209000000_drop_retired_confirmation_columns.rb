class DropRetiredConfirmationColumns < ActiveRecord::Migration[8.1]
  def change
    remove_index :materials, :confidence
    remove_column :materials, :confidence, :string, null: false, default: "unconfirmed"
    remove_column :stat_snapshots, :unconfirmed_materials_count, :integer, null: false, default: 0
  end
end
