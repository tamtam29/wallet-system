namespace :wallet do
  desc "Reconcile all wallet balances using job (immediate execution)"
  task reconcile_job: :environment do
    puts "Starting wallet balance reconciliation job..."
    BalanceReconciliationJob.perform_now
    puts "Balance reconciliation job completed!"
  end
  
  desc "Queue wallet balance reconciliation job for background processing"
  task reconcile_job_later: :environment do
    puts "Queueing wallet balance reconciliation job..."
    BalanceReconciliationJob.perform_later
    puts "Balance reconciliation job queued for background processing!"
  end
  
  desc "Reconcile all wallet balances (direct implementation)"
  task reconcile: :environment do
    puts "Starting wallet balance reconciliation..."
    
    total_wallets = Wallet.count
    corrected_count = 0
    
    Wallet.find_each.with_index do |wallet, index|
      print "\rProcessing wallet #{index + 1}/#{total_wallets}"
      
      unless wallet.balance_correct?
        wallet.recalculate_balance!
        corrected_count += 1
      end
    end
    
    puts "\nReconciliation complete!"
    puts "Total wallets: #{total_wallets}"
    puts "Corrected wallets: #{corrected_count}"
  end
  
  desc "Check wallet balance integrity"
  task check: :environment do
    puts "Checking wallet balance integrity..."
    
    incorrect_wallets = []
    
    Wallet.find_each do |wallet|
      unless wallet.balance_correct?
        incorrect_wallets << {
          id: wallet.id,
          cached: wallet.current_balance,
          calculated: wallet.calculated_balance
        }
      end
    end
    
    if incorrect_wallets.empty?
      puts "✅ All wallet balances are correct!"
    else
      puts "❌ Found #{incorrect_wallets.count} wallets with incorrect balances:"
      incorrect_wallets.each do |wallet|
        puts "  Wallet #{wallet[:id]}: Cached=#{wallet[:cached]}, Calculated=#{wallet[:calculated]}"
      end
    end
  end
end
