class Transaction < ApplicationRecord
  belongs_to :source_wallet, class_name: 'Wallet', optional: true
  belongs_to :target_wallet, class_name: 'Wallet', optional: true

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :description, length: { maximum: 255 }
  validates :transaction_type, presence: true, inclusion: { in: %w[credit debit transfer] }
  validate :validate_transaction_type_consistency
  validate :validate_sufficient_balance
  validate :validate_wallet_ownership

  before_validation :set_transaction_type, on: :create
  after_create :update_wallet_balances

  # Scopes for transaction types
  scope :credits, -> { where(transaction_type: 'credit') }
  scope :debits, -> { where(transaction_type: 'debit') }
  scope :transfers, -> { where(transaction_type: 'transfer') }

  # Transaction type helper methods
  def credit?
    transaction_type == 'credit'
  end

  def debit?
    transaction_type == 'debit'
  end

  def transfer?
    transaction_type == 'transfer'
  end

  private

  def set_transaction_type
    return if transaction_type.present?
    
    if source_wallet.nil? && target_wallet.present?
      self.transaction_type = 'credit'
    elsif source_wallet.present? && target_wallet.nil?
      self.transaction_type = 'debit'
    elsif source_wallet.present? && target_wallet.present?
      self.transaction_type = 'transfer'
    end
  end

  def validate_transaction_type_consistency
    case transaction_type
    when 'credit'
      if source_wallet.present?
        errors.add(:source_wallet, 'must be nil for credit transactions')
      end
      if target_wallet.nil?
        errors.add(:target_wallet, 'must be present for credit transactions')
      end
    when 'debit'
      if source_wallet.nil?
        errors.add(:source_wallet, 'must be present for debit transactions')
      end
      if target_wallet.present?
        errors.add(:target_wallet, 'must be nil for debit transactions')
      end
    when 'transfer'
      if source_wallet.nil?
        errors.add(:source_wallet, 'must be present for transfer transactions')
      end
      if target_wallet.nil?
        errors.add(:target_wallet, 'must be present for transfer transactions')
      end
      if source_wallet && target_wallet && source_wallet == target_wallet
        errors.add(:base, 'source and target wallet cannot be the same')
      end
    end
  end

  def validate_sufficient_balance
    if source_wallet && source_wallet.current_balance < amount
      errors.add(:base, 'Insufficient balance in source wallet')
    end
  end

  def validate_wallet_ownership
    # Prevent transfers between the same wallet
    if source_wallet && target_wallet && source_wallet == target_wallet
      errors.add(:base, 'Source and target wallet cannot be the same')
    end
  end

  def update_wallet_balances
    # Update cached balance for both wallets using proper model methods
    ActiveRecord::Base.transaction do
      if source_wallet
        source_wallet.update_balance!(-amount)
      end
      
      if target_wallet
        target_wallet.update_balance!(amount)
      end
    end
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error "Failed to update wallet balances for transaction #{id}: #{e.message}"
    raise
  end
end
