class Wallet < ApplicationRecord
  belongs_to :walletable, polymorphic: true
  has_many :transactions_as_source, class_name: 'Transaction', foreign_key: 'source_wallet_id'
  has_many :transactions_as_target, class_name: 'Transaction', foreign_key: 'target_wallet_id'

  validates :walletable, presence: true
  validates :balance, presence: true, numericality: { greater_than_or_equal_to: 0 }

  before_validation :set_default_balance, on: :create

  # Fast balance (from cached column)
  def current_balance
    read_attribute(:balance) || 0
  end

  # Slow balance (calculated from transactions) - for verification
  def calculated_balance
    Transaction.where('source_wallet_id = ? OR target_wallet_id = ?', id, id)
      .sum("CASE WHEN target_wallet_id = #{id} THEN amount ELSE -amount END")
  end

  # Update cached balance
  def update_balance!(amount_change)
    self.balance = (current_balance + amount_change)
    save!
  end

  # Recalculate and fix balance if needed (expensive operation)
  def recalculate_balance!
    ActiveRecord::Base.transaction do
      calculated = calculated_balance
      old_balance = current_balance
      
      # Only update if there's actually a difference
      if old_balance != calculated
        self.balance = calculated
        save!
        Rails.logger.info "Wallet #{id} balance updated from #{old_balance} to #{calculated}"
      end
      
      calculated
    end
  end

  # Verify balance integrity
  def balance_correct?
    current_balance == calculated_balance
  end

  private

  def set_default_balance
    self.balance ||= 0
  end
end
