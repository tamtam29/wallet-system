class AuthToken < ApplicationRecord
  belongs_to :user
  
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true
  
  scope :active, -> { where(active: true) }
  scope :expired, -> { where('expires_at < ?', Time.current) }
  scope :valid, -> { active.where('expires_at > ?', Time.current) }
  
  before_validation :generate_token, on: :create
  before_validation :set_expiration, on: :create
  
  # When creating a new token, revoke all previous active tokens for the user
  after_create :revoke_previous_tokens
  
  def self.authenticate(token_string)
    token = find_by(token: token_string)
    return nil unless token&.valid_token?
    
    token.user
  end
  
  def valid_token?
    active? && expires_at > Time.current
  end
  
  def revoke!
    self.active = false
    self.revoked_at = Time.current
    save!
  end
  
  def expired?
    expires_at <= Time.current
  end
  
  # Generate new token for user (revokes previous ones)
  def self.generate_for_user(user, device_info: nil)
    token = new
    token.user = user
    token.device_info = device_info
    token.save!
    token
  end
  
  private
  
  def generate_token
    self.token = SecureRandom.hex(32) # 64 character token
  end
  
  def set_expiration
    self.expires_at = 24.hours.from_now # Token expires in 24 hours
  end
  
  def revoke_previous_tokens
    # Revoke all other active tokens for this user using proper model methods
    user.auth_tokens.active.where.not(id: id).find_each do |token|
      token.revoke!
    end
  end
end
