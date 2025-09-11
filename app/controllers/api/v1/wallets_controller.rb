module Api
  module V1
    class WalletsController < ApplicationController
      before_action :authenticate_user!

      def my_all_balances
        balances = {
          user: current_user.wallet&.current_balance || 0,
          teams: current_user.teams.includes(:wallet).map { |team| { id: team.id, name: team.name, balance: team.wallet&.current_balance || 0 } },
          stocks: current_user.stocks.includes(:wallet).map { |stock| { id: stock.id, name: stock.name, balance: stock.wallet&.current_balance || 0 } }
        }
        render json: balances
      end

      # My Wallet (User) Operations
      def my_wallet_balance
        wallet = current_user.wallet
        render json: { balance: wallet&.current_balance || 0 }
      end

      def my_wallet_deposit
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        wallet = current_user.wallet || current_user.create_wallet!
        WalletTransactionService.deposit(target_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      def my_wallet_withdraw
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        wallet = current_user.wallet
        raise NotFoundError, 'Wallet not found' unless wallet
        
        WalletTransactionService.withdraw(source_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      # My Team Wallet Operations
      def my_teams_wallet_balance
        team = find_user_team(params[:team_id])
        wallet = team.wallet
        render json: { balance: wallet&.current_balance || 0 }
      end

      def my_teams_wallet_deposit
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        team = find_user_team(params[:team_id])
        wallet = team.wallet || team.create_wallet!
        WalletTransactionService.deposit(target_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      def my_teams_wallet_withdraw
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        team = find_user_team(params[:team_id])
        wallet = team.wallet
        raise NotFoundError, 'Team wallet not found' unless wallet
        
        WalletTransactionService.withdraw(source_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      # My Stock Wallet Operations
      def my_stocks_wallet_balance
        stock = find_user_stock(params[:stock_id])
        wallet = stock.wallet
        render json: { balance: wallet&.current_balance || 0 }
      end

      def my_stocks_wallet_deposit
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        stock = find_user_stock(params[:stock_id])
        wallet = stock.wallet || stock.create_wallet!
        WalletTransactionService.deposit(target_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      def my_stocks_wallet_withdraw
        raise BadRequestError, 'Invalid amount provided' unless valid_amount?(params[:amount])
        
        stock = find_user_stock(params[:stock_id])
        wallet = stock.wallet
        raise NotFoundError, 'Stock wallet not found' unless wallet
        
        WalletTransactionService.withdraw(source_wallet: wallet, amount: params[:amount], description: params[:description])
        render json: { balance: wallet.current_balance }
      end

      # Transfer between any wallets
      def transfer
        raise BadRequestError, 'Source wallet ID is required' unless params[:source_wallet_id].present?
        raise BadRequestError, 'Target wallet ID is required' unless params[:target_wallet_id].present?
        
        source_wallet = find_wallet_by_id(params[:source_wallet_id])
        target_wallet = find_wallet_by_id(params[:target_wallet_id])
        
        WalletTransactionService.transfer(
          source_wallet: source_wallet, 
          target_wallet: target_wallet, 
          amount: params[:amount], 
          description: params[:description]
        )
        render json: { 
          source_balance: source_wallet.current_balance, 
          target_balance: target_wallet.current_balance 
        }
      end

      private

      def find_user_team(team_id)
        current_user.teams.find(team_id)
      end

      def find_user_stock(stock_id)
        current_user.stocks.find(stock_id)
      end

      def find_wallet_by_id(wallet_id)
        # Ensure the wallet belongs to current user's entities
        user_wallet_ids = [current_user.wallet&.id].compact +
                         current_user.teams.includes(:wallet).map(&:wallet).compact.map(&:id) +
                         current_user.stocks.includes(:wallet).map(&:wallet).compact.map(&:id)
        
        wallet = Wallet.find(wallet_id)
        raise ActiveRecord::RecordNotFound, "Wallet not accessible" unless user_wallet_ids.include?(wallet.id)
        wallet
      end

      def valid_amount?(amount)
        return false unless amount.present?
        
        begin
          parsed_amount = BigDecimal(amount.to_s)
          parsed_amount > 0
        rescue ArgumentError, TypeError
          false
        end
      end
    end
  end
end
