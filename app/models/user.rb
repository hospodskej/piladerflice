class User < ApplicationRecord
  ROLES = %w[admin customer].freeze

  PROFILE_ATTRIBUTES = %w[
    first_name last_name phone
    billing_street billing_city billing_zip billing_country
    company_purchase company_name company_ico company_dic
    delivery_address_different delivery_street delivery_city delivery_zip delivery_country
  ].freeze

  PHONE_PREFIXES = %w[+420 +43].freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :orders, dependent: :nullify

  # Only ever holds the sanitized WebP from AvatarSanitizer, see AvatarsController.
  has_one_attached :avatar

  normalizes :email_address, with: ->(email) { email.strip.downcase }
  # Stored encrypted: config/initializers/active_record_encryption.rb. The
  # e-mail the same way every time (deterministic), so logging in, password
  # resets and the uniqueness check can still look it up.
  encrypts :email_address, deterministic: true
  encrypts :first_name, :last_name, :phone, :company_name, :company_ico, :company_dic,
    :billing_street, :billing_city, :billing_zip, :delivery_street, :delivery_city, :delivery_zip

  validates :email_address, presence: true, uniqueness: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :role, inclusion: { in: ROLES }
  validates :theme, inclusion: { in: %w[light dark] }, allow_nil: true

  def admin?
    role == "admin"
  end

  def phone_prefix
    PHONE_PREFIXES.find { |prefix| phone.to_s.start_with?(prefix) } || PHONE_PREFIXES.first
  end

  def phone_number
    phone.to_s.delete_prefix(phone_prefix).strip
  end
end
