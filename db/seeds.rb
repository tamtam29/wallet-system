# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "🌱 Starting database seeding..."

# Clear existing data in development
if Rails.env.development?
  puts "🧹 Cleaning existing data..."
  AuthToken.destroy_all
  Transaction.destroy_all
  Wallet.destroy_all
  Stock.destroy_all
  Team.destroy_all
  User.destroy_all
  puts "✅ Existing data cleared"
end

# Create Users
puts "👥 Creating users..."

users = [
  {
    name: "John Doe",
    email: "john@example.com",
    password: "password123"
  },
  {
    name: "Jane Smith", 
    email: "jane@example.com",
    password: "password123"
  },
  {
    name: "Bob Johnson",
    email: "bob@example.com", 
    password: "password123"
  },
  {
    name: "Alice Brown",
    email: "alice@example.com",
    password: "password123"
  }
]

created_users = users.map do |user_data|
  user = User.find_or_create_by(email: user_data[:email]) do |u|
    u.name = user_data[:name]
    u.password = user_data[:password]
  end
  puts "  ✓ Created user: #{user.name} (#{user.email})"
  user
end

# Create Teams for each user
puts "🏢 Creating teams..."

team_names = [
  "Development Team",
  "Marketing Squad", 
  "Sales Force",
  "Design Studio",
  "QA Heroes",
  "DevOps Warriors"
]

created_teams = []
created_users.each do |user|
  # Each user gets 1-3 teams
  sample_teams = team_names.sample(rand(1..3))
  
  sample_teams.each do |team_name|
    team = user.teams.find_or_create_by(name: team_name)
    created_teams << team
    puts "  ✓ Created team: #{team.name} for #{user.name}"
  end
end

# Create Stocks for each user
puts "📈 Creating stocks..."

stock_symbols = [
  "NIFTY 50",
  "SENSEX", 
  "BANKNIFTY",
  "RELIANCE",
  "TCS",
  "INFY",
  "HDFC",
  "ICICIBANK",
  "SBIN",
  "ITC"
]

created_stocks = []
created_users.each do |user|
  # Each user gets 2-5 stocks
  sample_stocks = stock_symbols.sample(rand(2..5))
  
  sample_stocks.each do |stock_name|
    stock = user.stocks.find_or_create_by(name: stock_name)
    created_stocks << stock
    puts "  ✓ Created stock: #{stock.name} for #{user.name}"
  end
end

# Add initial deposits to user wallets
puts "💰 Adding initial deposits to user wallets..."

created_users.each do |user|
  # Ensure wallet exists (create if needed)
  wallet = user.wallet || user.create_wallet!
  initial_amount = [1000, 2500, 5000, 7500, 10000].sample
  
  wallet.update_balance!(initial_amount)
  
  # Create deposit transaction
  Transaction.create!(
    transaction_type: 'credit',
    target_wallet: wallet,
    amount: initial_amount,
    description: "Initial deposit - seed data"
  )
  
  puts "  ✓ Added $#{initial_amount} to #{user.name}'s wallet"
end

# Add deposits to team wallets
puts "🏢 Adding deposits to team wallets..."

created_teams.each do |team|
  # Ensure wallet exists (create if needed)
  wallet = team.wallet || team.create_wallet!
  team_amount = [500, 1000, 1500, 2000, 3000].sample
  
  wallet.update_balance!(team_amount)
  
  # Create deposit transaction
  Transaction.create!(
    transaction_type: 'credit',
    target_wallet: wallet,
    amount: team_amount,
    description: "Team funding - seed data"
  )
  
  puts "  ✓ Added $#{team_amount} to team '#{team.name}' wallet"
end

# Add deposits to stock wallets
puts "📊 Adding deposits to stock wallets..."

created_stocks.each do |stock|
  # Ensure wallet exists (create if needed)
  wallet = stock.wallet || stock.create_wallet!
  stock_amount = [250, 500, 750, 1000, 1500].sample
  
  wallet.update_balance!(stock_amount)
  
  # Create deposit transaction
  Transaction.create!(
    transaction_type: 'credit',
    target_wallet: wallet,
    amount: stock_amount,
    description: "Stock investment - seed data"
  )
  
  puts "  ✓ Added $#{stock_amount} to stock '#{stock.name}' wallet"
end

# Create some transfer transactions between wallets
puts "🔄 Creating transfer transactions..."

5.times do |i|
  source_user = created_users.sample
  
  # Get all available wallets for this user (user + teams + stocks)
  available_wallets = [source_user.wallet]
  available_wallets += source_user.teams.map(&:wallet)
  available_wallets += source_user.stocks.map(&:wallet)
  
  # Pick source and target wallets (must be different)
  source_wallet = available_wallets.sample
  target_wallet = (available_wallets - [source_wallet]).sample
  
  next unless target_wallet && source_wallet.current_balance > 100
  
  transfer_amount = rand(50..200)
  next if source_wallet.current_balance < transfer_amount
  
  # Perform transfer
  ActiveRecord::Base.transaction do
    source_wallet.update_balance!(-transfer_amount)
    target_wallet.update_balance!(transfer_amount)
    
    Transaction.create!(
      transaction_type: 'transfer',
      source_wallet: source_wallet,
      target_wallet: target_wallet,
      amount: transfer_amount,
      description: "Internal transfer - seed data"
    )
  end
  
  puts "  ✓ Transferred $#{transfer_amount} from #{source_wallet.walletable_type} to #{target_wallet.walletable_type}"
end

# Create some withdrawal transactions
puts "💸 Creating withdrawal transactions..."

3.times do
  user = created_users.sample
  # Ensure wallet exists
  wallet = user.wallet || user.create_wallet!
  
  next if wallet.current_balance < 200
  
  withdrawal_amount = rand(50..150)
  next if wallet.current_balance < withdrawal_amount
  
  wallet.update_balance!(-withdrawal_amount)
  
  Transaction.create!(
    transaction_type: 'debit',
    source_wallet: wallet,
    amount: withdrawal_amount,
    description: "Cash withdrawal - seed data"
  )
  
  puts "  ✓ Withdrew $#{withdrawal_amount} from #{user.name}'s wallet"
end

# Generate some auth tokens for testing
puts "🔑 Creating authentication tokens..."

created_users.first(2).each do |user|
  token = user.generate_auth_token(device_info: "Seed Data - Test Device")
  puts "  ✓ Generated auth token for #{user.name}: #{token.token[0..10]}..."
end

# Summary
puts "\n📊 Seeding Summary:"
puts "=" * 50

puts "Users created: #{User.count}"
puts "Teams created: #{Team.count}" 
puts "Stocks created: #{Stock.count}"
puts "Wallets created: #{Wallet.count}"
puts "Transactions created: #{Transaction.count}"
puts "Auth tokens created: #{AuthToken.count}"

puts "\n💰 Wallet Balances:"
puts "=" * 30

User.includes(:wallet).each do |user|
  puts "#{user.name}: $#{user.wallet.current_balance}"
end

puts "\n🏢 Team Balances:"
puts "=" * 20

Team.includes(:wallet).each do |team|
  puts "#{team.name}: $#{team.wallet.current_balance}"
end

puts "\n📈 Stock Balances:"
puts "=" * 20

Stock.includes(:wallet).each do |stock|
  puts "#{stock.name}: $#{stock.wallet.current_balance}"
end

puts "\n🧪 Test Credentials:"
puts "=" * 20
puts "Email: john@example.com"
puts "Password: password123"
puts ""
puts "Email: jane@example.com" 
puts "Password: password123"

puts "\n✅ Database seeding completed successfully!"
puts "🚀 You can now start using the application!"
