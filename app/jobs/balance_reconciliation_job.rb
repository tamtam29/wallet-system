class BalanceReconciliationJob < ApplicationJob
  queue_as :default

  def perform(wallet_id = nil)
    if wallet_id
      # Reconcile specific wallet
      wallet = Wallet.find(wallet_id)
      reconcile_wallet(wallet)
    else
      # Reconcile all wallets in batches for better performance
      reconcile_all_wallets
    end
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "Wallet not found: #{e.message}"
  rescue StandardError => e
    Rails.logger.error "Balance reconciliation failed: #{e.message}"
    raise
  end

  private

  def reconcile_all_wallets
    total_wallets = Wallet.count
    corrected_count = 0
    error_count = 0

    Rails.logger.info "Starting balance reconciliation for #{total_wallets} wallets"

    Wallet.find_in_batches(batch_size: 100) do |wallet_batch|
      wallet_batch.each do |wallet|
        begin
          if reconcile_wallet(wallet)
            corrected_count += 1
          end
        rescue StandardError => e
          error_count += 1
          Rails.logger.error "Failed to reconcile wallet #{wallet.id}: #{e.message}"
        end
      end
    end

    Rails.logger.info "Balance reconciliation complete. Corrected: #{corrected_count}, Errors: #{error_count}"
  end

  def reconcile_wallet(wallet)
    return false if wallet.balance_correct?

    old_balance = wallet.current_balance
    
    # Use database transaction for consistency
    ActiveRecord::Base.transaction do
      calculated_balance = wallet.calculated_balance
      wallet.balance = calculated_balance
      wallet.save!
      
      Rails.logger.warn "Balance mismatch corrected for wallet #{wallet.id} (Owner: #{wallet.walletable_type}##{wallet.walletable_id}). Old: #{old_balance}, New: #{calculated_balance}"
    end
    
    true
  rescue StandardError => e
    Rails.logger.error "Failed to recalculate balance for wallet #{wallet.id}: #{e.message}"
    raise
  end
end
