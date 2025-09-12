module Api
  module V1
    class TransactionsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_transaction, only: [:show]

      # GET /api/v1/transactions
      def index
        page = params[:page]&.to_i || 1
        per_page = params[:per_page]&.to_i || 10
        per_page = [per_page, 100].min # Cap at 100 per page
        
        transactions = user_transactions
        transactions = filter_by_type(transactions) if params[:type].present?
        transactions = filter_by_wallet(transactions) if params[:wallet_id].present?
        
        paginated_transactions = transactions.order(created_at: :desc).page(page).per(per_page)
        
        render json: {
          data: paginated_transactions,
          meta: {
            current_page: paginated_transactions.current_page,
            per_page: paginated_transactions.limit_value,
            total_pages: paginated_transactions.total_pages,
            total_count: paginated_transactions.total_count,
            next_page: paginated_transactions.next_page,
            prev_page: paginated_transactions.prev_page
          }
        }
      end

      # GET /api/v1/transactions/:id
      def show
        render json: transaction_with_details(@transaction)
      end

      # GET /api/v1/transactions/summary
      def summary
        transactions = user_transactions
        
        render json: {
          total_credits: transactions.credits.sum(:amount),
          total_debits: transactions.debits.sum(:amount),
          total_transfers: transactions.transfers.sum(:amount),
          credit_count: transactions.credits.count,
          debit_count: transactions.debits.count,
          transfer_count: transactions.transfers.count
        }
      end

      private

      def set_transaction
        @transaction = user_transactions.find(params[:id])
      end

      def user_transactions
        # Get all transactions for wallets owned by current user
        user_wallet_ids = current_user_wallet_ids
        Transaction.where(
          '(source_wallet_id IN (?) OR target_wallet_id IN (?))',
          user_wallet_ids, user_wallet_ids
        )
      end

      def current_user_wallet_ids
        [current_user.wallet&.id].compact +
        current_user.teams.includes(:wallet).map(&:wallet).compact.map(&:id) +
        current_user.stocks.includes(:wallet).map(&:wallet).compact.map(&:id)
      end

      def filter_by_type(transactions)
        valid_types = %w[credit credits debit debits transfer transfers]
        type_param = params[:type].downcase
        
        unless valid_types.include?(type_param)
          raise BadRequestError, "Invalid transaction type '#{params[:type]}'. Valid types are: credit, debit, transfer"
        end
        
        case type_param
        when 'credit', 'credits'
          transactions.credits
        when 'debit', 'debits'
          transactions.debits
        when 'transfer', 'transfers'
          transactions.transfers
        end
      end

      def filter_by_wallet(transactions)
        wallet_id = params[:wallet_id]
        user_wallet_ids = current_user_wallet_ids
        
        # Ensure the user can only filter by wallets they own
        unless user_wallet_ids.include?(wallet_id.to_i)
          raise NotFoundError, "Wallet with ID #{wallet_id} not found or you don't have access to it"
        end
        
        transactions.where(
          '(source_wallet_id = ? OR target_wallet_id = ?)',
          wallet_id, wallet_id
        )
      end

      def transaction_with_details(transaction)
        {
          id: transaction.id,
          amount: transaction.amount,
          description: transaction.description,
          type: transaction_type(transaction),
          source_wallet: wallet_info(transaction.source_wallet),
          target_wallet: wallet_info(transaction.target_wallet),
          user: user_info(transaction),
          created_at: transaction.created_at
        }
      end

      def transaction_type(transaction)
        return 'credit' if transaction.credit?
        return 'debit' if transaction.debit?
        return 'transfer' if transaction.transfer?
        'unknown'
      end

      def wallet_info(wallet)
        return nil unless wallet
        
        {
          id: wallet.id,
          owner_type: wallet.walletable_type,
          owner_id: wallet.walletable_id,
          owner_name: wallet_owner_name(wallet)
        }
      end

      def wallet_owner_name(wallet)
        case wallet.walletable_type
        when 'User'
          wallet.walletable.name || wallet.walletable.email
        when 'Team', 'Stock'
          wallet.walletable.name
        else
          'Unknown'
        end
      end

      def user_info(transaction)
        case transaction_type(transaction)
        when 'credit'
          wallet_owner_user_info(transaction.target_wallet)
        when 'debit'
          wallet_owner_user_info(transaction.source_wallet)
        when 'transfer'
          {
            source_user: wallet_owner_user_info(transaction.source_wallet),
            target_user: wallet_owner_user_info(transaction.target_wallet)
          }
        else
          nil
        end
      end

      def wallet_owner_user_info(wallet)
        return nil unless wallet

        case wallet.walletable_type
        when 'User'
          user = wallet.walletable
          {
            id: user.id,
            name: user.name,
            email: user.email,
            type: 'User'
          }
        when 'Team'
          team = wallet.walletable
          {
            id: team.user.id,
            name: team.user.name,
            email: team.user.email,
            type: 'User',
            via: {
              type: 'Team',
              id: team.id,
              name: team.name
            }
          }
        when 'Stock'
          stock = wallet.walletable
          {
            id: stock.user.id,
            name: stock.user.name,
            email: stock.user.email,
            type: 'User',
            via: {
              type: 'Stock',
              id: stock.id,
              name: stock.name
            }
          }
        else
          nil
        end
      end
    end
  end
end
