class AddBalanceToWallets < ActiveRecord::Migration[7.0]
  def change
    add_column :wallets, :balance, :decimal, precision: 15, scale: 2, default: 0.00, null: false
    add_index :wallets, :balance
  end
end
