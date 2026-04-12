class CreatePrismUserSettings < ActiveRecord::Migration[7.0]
  def change
    create_table :prism_user_settings do |t|
      t.integer :user_id, null: false
      t.string  :dark_mode, default: 'auto'   # 'light', 'dark', 'auto'
      t.boolean :compact_view, default: false
      t.string  :font_size_scale, default: 'default'
      t.timestamps null: false
    end
    add_index :prism_user_settings, :user_id, unique: true
  end
end
