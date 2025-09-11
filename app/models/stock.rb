class Stock < ApplicationRecord
	belongs_to :user
	has_one :wallet, as: :walletable, dependent: :destroy

	validates :name, presence: true, 
	                 length: { minimum: 1, maximum: 20 },
	                 uniqueness: { scope: :user_id, case_sensitive: false },
	                 format: { 
	                   with: /\A[A-Z0-9\s&.-]+\z/i, 
	                   message: 'can only contain letters, numbers, spaces, &, ., and -' 
	                 }
	validates :user_id, presence: true

	# Automatically create wallet after stock creation
	after_create :ensure_wallet_exists

	before_validation :normalize_name

	private
	
	def ensure_wallet_exists
		create_wallet! unless wallet
	end

	def normalize_name
		self.name = name.strip.upcase if name.present?
	end
end
