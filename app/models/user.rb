class User < ApplicationRecord
	has_secure_password
	
	has_one :wallet, as: :walletable, dependent: :destroy
	has_many :teams, dependent: :destroy
	has_many :stocks, dependent: :destroy
	has_many :auth_tokens, dependent: :destroy

	validates :email, presence: true, 
	                  uniqueness: { case_sensitive: false },
	                  format: { 
	                    with: /\A[a-zA-Z0-9]+(?:[._+-][a-zA-Z0-9]+)*@[a-zA-Z0-9]+(?:[.-][a-zA-Z0-9]+)*\.[a-zA-Z]{2,}\z/, 
	                    message: 'must be a valid email address' 
	                  }
	validates :name, presence: true, length: { minimum: 2, maximum: 100 }
	
	# Automatically create wallet after user creation
	after_create :ensure_wallet_exists
	
	# Generate new auth token (revokes previous ones)
	def generate_auth_token(device_info: nil)
		auth_tokens.generate_for_user(self, device_info: device_info)
	end
	
	# Revoke all active tokens
	def revoke_all_tokens!
		auth_tokens.active.find_each(&:revoke!)
	end

	before_validation :normalize_email

	private
	
	def ensure_wallet_exists
		create_wallet! unless wallet
	end

	def normalize_email
		self.email = email.downcase.strip if email.present?
	end
end
