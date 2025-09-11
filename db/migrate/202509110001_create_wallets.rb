class CreateWallets < ActiveRecord::Migration[7.0]
  def change
    create_table :wallets do |t|
      t.references :walletable, polymorphic: true, null: false
      t.timestamps
    end
    add_index :wallets, [:walletable_type, :walletable_id], unique: true
  end
end
