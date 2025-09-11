class WalletTransactionService
  class InsufficientFundsError < StandardError; end
  class InvalidTransactionError < StandardError; end

  def self.deposit(target_wallet:, amount:, description: nil)
    ActiveRecord::Base.transaction do
      transaction = Transaction.new(target_wallet: target_wallet, amount: amount, description: description)
      unless transaction.save
        if transaction.errors[:base].any? { |error| error.include?('Insufficient balance') }
          raise InsufficientFundsError, transaction.errors[:base].join(', ')
        else
          raise InvalidTransactionError, transaction.errors.full_messages.join(', ')
        end
      end
      transaction
    end
  end

  def self.withdraw(source_wallet:, amount:, description: nil)
    ActiveRecord::Base.transaction do
      transaction = Transaction.new(source_wallet: source_wallet, amount: amount, description: description)
      unless transaction.save
        if transaction.errors[:base].any? { |error| error.include?('Insufficient balance') }
          raise InsufficientFundsError, transaction.errors[:base].join(', ')
        else
          raise InvalidTransactionError, transaction.errors.full_messages.join(', ')
        end
      end
      transaction
    end
  end

  def self.transfer(source_wallet:, target_wallet:, amount:, description: nil)
    ActiveRecord::Base.transaction do
      transaction = Transaction.new(source_wallet: source_wallet, target_wallet: target_wallet, amount: amount, description: description)
      unless transaction.save
        if transaction.errors[:base].any? { |error| error.include?('Insufficient balance') }
          raise InsufficientFundsError, transaction.errors[:base].join(', ')
        else
          raise InvalidTransactionError, transaction.errors.full_messages.join(', ')
        end
      end
      transaction
    end
  end
end
