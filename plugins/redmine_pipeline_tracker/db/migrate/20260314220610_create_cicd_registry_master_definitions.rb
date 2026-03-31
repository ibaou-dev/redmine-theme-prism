class CreateCicdRegistryMasterDefinitions < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_product_types do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :cicd_component_types do |t|
      t.string :name, null: false
      t.references :cicd_product_type, null: false, foreign_key: true
      t.timestamps
    end

    create_table :cicd_environment_types do |t|
      t.string :name, null: false
      t.timestamps
    end
  end
end
