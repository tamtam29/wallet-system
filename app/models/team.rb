class Team < ApplicationRecord
	belongs_to :user
	has_one :wallet, as: :walletable, dependent: :destroy

	validates :name, presence: true, 
	                 length: { minimum: 2, maximum: 100 },
	                 uniqueness: { scope: :user_id, case_sensitive: false }
	validates :user_id, presence: true

	# Automatically create wallet after team creation
	after_create :ensure_wallet_exists

	before_validation :normalize_name

	private
	
	def ensure_wallet_exists
		create_wallet! unless wallet
	end

	def normalize_name
		self.name = name.strip.titleize if name.present?
	end
end
