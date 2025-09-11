class CreateStocks < ActiveRecord::Migration[7.0]
  def change
    create_table :stocks do |t|
      t.string :name, null: false
      t.references :user, null: false, foreign_key: true, index: true
      t.timestamps
    end
    
    add_index :stocks, [:user_id, :name], unique: true
  end
end
