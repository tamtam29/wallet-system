class CreateAuthTokens < ActiveRecord::Migration[8.0]
  def change
    create_table :auth_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token, null: false
      t.datetime :expires_at, null: false
      t.boolean :active, null: false, default: true
      t.datetime :revoked_at
      t.string :device_info # Optional: track device/IP
      
      t.timestamps
    end
    
    add_index :auth_tokens, :token, unique: true
    add_index :auth_tokens, [:user_id, :active]
    add_index :auth_tokens, :expires_at
  end
end
