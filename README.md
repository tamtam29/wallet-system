# Wallet System API

## Tech Stack
- **Ruby on Rails** 8.0+
- **PostgreSQL** for database
- **solid_queue** for background job processing (built into Rails)
- **whenever gem** for cron job scheduling
- **RapidAPI** for real-time stock prices
- **SimpleCov** for test coverage analysis

## Features
- **Polymorphic wallets** for User, Team, and Stock entities
- **Deposit, withdraw, and transfer** operations with ACID compliance
- **Wallet Balance** that stores computed balances in database columns for instant retrieval
- **Background jobs** with solid_queue for balance reconciliation and integrity checks
- **Automated scheduling** with whenever gem for daily balance maintenance
- **Token-based authentication** with automatic token generation and management
- **Error handling** with global error catching and clean JSON responses
- **CRUD operations** for User, Team, Stock with transaction history
- **Stock price integration** via RapidAPI with intelligent caching
- **Unit Tests** with coverage reporting
- **Performance optimizations** with database indexing, caching, pagination and efficient queries

## Architecture Overview

### Models & Relationships
- **User**: Has many teams and stocks, and one wallet
- **Team**: Belongs to user, has one wallet
- **Stock**: Belongs to user, has one wallet  
- **Wallet**: Polymorphic association to User, Team, or Stock with wallet balance
- **Transaction**: Records money movement with automatic balance updates

### Authentication System
**Token-based authentication** with secure session management:
- **AuthToken model** with automatic expiration
- **Token generation** on login with automatic previous token revocation
- **Bearer token authentication** for all API endpoints

### Error Handling Architecture
- **Global Error Handler**: `ApiResponseHandler` concern catches all exceptions
- **Custom HTTP Errors**: `BadRequestError`, `NotFoundError`, `UnauthorizedError`, etc.
- **Automatic Model Validation**: Uses `save!`/`update!` with global error catching

### Balance System Architecture
The system uses a **dual-balance approach** for optimal performance:
1. **Wallet Balance** (`wallet.balance`): Fast column lookup for real-time operations
2. **Calculated Balance** (`wallet.calculated_balance`): Real-time SUM calculation for verification
3. **Automatic Updates**: Transaction callbacks automatically maintain wallet balance consistency
4. **Background Reconciliation**: Jobs ensure data integrity across large datasets

## Quick Start

### Authentication
Token-based authentication with secure session management:
- Login via `POST /api/v1/session` 
- All API endpoints require Bearer token authentication
- Automatic token generation and expiration management

### Basic API Usage

**Login:**
```bash
POST /api/v1/session
{
  "email": "user@example.com",
  "password": "password"
}
```

**Response:**
```json
{
  "token": "auth_token_here",
  "expires_at": "2025-09-12T19:53:33.000Z",
  "user": {
    "id": 1,
    "email": "user@example.com",
    "name": "John Doe"
  }
}
```

**Use Bearer Token for all other requests:**
```bash
Authorization: Bearer auth_token_here
```

## API Documentation

### Users
- `GET /api/v1/users` - List all users
- `GET /api/v1/users/:id` - Get user details
- `POST /api/v1/users` - Create new user
- `PUT /api/v1/users/:id` - Update user
- `DELETE /api/v1/users/:id` - Delete user

### Teams
- `GET /api/v1/teams` - List all teams
- `GET /api/v1/teams/:id` - Get team details
- `POST /api/v1/teams` - Create new team
- `PUT /api/v1/teams/:id` - Update team
- `DELETE /api/v1/teams/:id` - Delete team

### Stocks
- `GET /api/v1/stocks` - List all stocks
- `GET /api/v1/stocks/:id` - Get stock details
- `POST /api/v1/stocks` - Create new stock
- `PUT /api/v1/stocks/:id` - Update stock
- `DELETE /api/v1/stocks/:id` - Delete stock

### Stock Prices
- `GET /api/v1/stock_prices/price` - Get single stock price
- `GET /api/v1/stock_prices/prices` - Get multiple stock prices
- `GET /api/v1/stock_prices/all` - Get all stock prices

### Wallets
- `GET /api/v1/wallet/my_all_balances` - Get all wallet balances
- `GET /api/v1/wallet/my_wallet_balance` - Get user wallet balance
- `POST /api/v1/wallet/my_wallet_deposit` - Deposit to user wallet
- `POST /api/v1/wallet/my_wallet_withdraw` - Withdraw from user wallet
- `GET /api/v1/wallet/teams/:team_id/balance` - Get team wallet balance
- `POST /api/v1/wallet/teams/:team_id/deposit` - Deposit to team wallet
- `POST /api/v1/wallet/teams/:team_id/withdraw` - Withdraw from team wallet
- `GET /api/v1/wallet/stocks/:stock_id/balance` - Get stock wallet balance
- `POST /api/v1/wallet/stocks/:stock_id/deposit` - Deposit to stock wallet
- `POST /api/v1/wallet/stocks/:stock_id/withdraw` - Withdraw from stock wallet
- `POST /api/v1/wallet/transfer` - Transfer between wallets

### Transactions
- `GET /api/v1/transactions` - List all transactions
- `GET /api/v1/transactions/:id` - Get transaction details
- `GET /api/v1/transactions/summary` - Get transaction summary

## Setup & Installation

#### Using Docker (Recomended)
```bash
docker-compose up
```

#### Using Rails Directory

1. **Clone and install dependencies:**
   ```bash
   git clone <repository>
   cd wallet-system
   bundle install
   ```

2. **Database setup:**
   ```bash
   rails db:create
   rails db:migrate
   rails db:seed
   ```

3. **Environment variables:**
   ```bash
   export RAILS_MASTER_KEY=your_master_key_here
   export RAPIDAPI_KEY=your_rapidapi_key_here
   export RAPIDAPI_HOST=your_rapidapi_host_here
   export DATABASE_HOST=your_database_host
   export DATABASE_USERNAME=your_database_username
   export DATABASE_PASSWORD=your_database_password
   export DATABASE_NAME=your_database_name
   ```

4. **Start server:**
   ```bash
   rails server
   ```

5. **Setup background jobs:**
   ```bash
   # Start solid_queue workers (production)
   bundle exec rails solid_queue:start
   ```

6. **Setup automated scheduling:**
   ```bash
   # Install cron jobs for automated balance reconciliation
   whenever --update-crontab
   
   # View current cron jobs
   whenever --show-crontab
   
   # Clear cron jobs (if needed)
   whenever --clear-crontab
   ```

7. **Administrative tools:**
   ```bash
   # Check balance integrity
   rake wallet:check
   
   # Fix any balance inconsistencies using jobs
   rake wallet:reconcile_job
   
   # Queue background reconciliation
   rake wallet:reconcile_job_later
   ```

## Database Schema
```sql
-- Users table
users: id, email (unique), name, password_digest, timestamps

-- Teams table  
teams: id, name, user_id (foreign key), timestamps
-- Index: [user_id] [user_id, name] (unique)

-- Stocks table
stocks: id, name, user_id (foreign key), timestamps  
-- Index: [user_id] [user_id, name] (unique)

-- Wallets table
wallets: id, walletable_type, walletable_id, balance (decimal), timestamps
-- Index: [balance] [walletable_type, walletable_id] (unique)

-- Transactions table (performance optimized)
transactions: id, transaction_type, source_wallet_id, target_wallet_id, amount, description, timestamps
-- Indexes: [source_wallet_id], [target_wallet_id]
```

## Testing (Comprehensive Coverage)
Run all tests:
```bash
rails test
```

View coverage report:
```bash
open coverage/index.html
```

## Background Jobs & Administrative Tools

### Balance Reconciliation Job
The system uses `BalanceReconciliationJob` for automated balance maintenance:
```ruby
# Process specific wallet (immediate execution)
BalanceReconciliationJob.perform_now(wallet_id)

# Process all wallets (immediate execution)  
BalanceReconciliationJob.perform_now

# Queue for background processing
BalanceReconciliationJob.perform_later(wallet_id)
BalanceReconciliationJob.perform_later
```

### Rake Tasks for Balance Management

**Job-based tasks (recommended):**
```bash
# Reconcile using job (immediate execution)
rake wallet:reconcile_job

# Queue reconciliation job for background processing
rake wallet:reconcile_job_later
```

**Direct implementation tasks:**
```bash
# Check all wallet balance integrity
rake wallet:check

# Reconcile all incorrect balances (direct, no job)
rake wallet:reconcile
```

## LatestStockPrice Library

### Usage
```ruby
# Get all stock prices (5-minute cache)
all_prices = LatestStockPrice.price_all

# Get multiple stock prices
prices = LatestStockPrice.prices(['NIFTY', 'SENSEX'])

# Get single stock price
price = LatestStockPrice.price('NIFTY')
```
