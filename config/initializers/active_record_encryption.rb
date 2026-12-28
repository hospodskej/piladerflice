# Personal data of customers (names, e-mails, phones, addresses, notes) is
# stored encrypted (Active Record Encryption), so a copied database file or a
# backup shows ciphertext instead. The running app decrypts it as usual.
#
# The three keys Rails needs come from one secret, ACTIVE_RECORD_ENCRYPTION_KEY
# (a GitHub Actions secret, passed to the server by Kamal). LOSING IT MAKES THE
# ENCRYPTED DATA UNREADABLE, backups included: keep a copy outside GitHub.
# Generate one with: ruby -rsecurerandom -e 'puts SecureRandom.hex(32)'
#
# Development and tests use a fixed, public key.
master = ENV["ACTIVE_RECORD_ENCRYPTION_KEY"].presence
if master.nil?
  raise "ACTIVE_RECORD_ENCRYPTION_KEY is not set: the customer data can't be decrypted without it" if Rails.env.production? && !ENV["SECRET_KEY_BASE_DUMMY"]

  master = "piladerflice-development-only-not-a-secret"
end

keys = ActiveSupport::KeyGenerator.new(master, hash_digest_class: OpenSSL::Digest::SHA256, iterations: 1)
Rails.application.config.active_record.encryption.tap do |encryption|
  encryption.primary_key = keys.generate_key("active_record_encryption.primary_key", 32).unpack1("H*")
  encryption.deterministic_key = keys.generate_key("active_record_encryption.deterministic_key", 32).unpack1("H*")
  encryption.key_derivation_salt = keys.generate_key("active_record_encryption.key_derivation_salt", 32).unpack1("H*")
  # Rows written before encryption was switched on stay readable, and a login
  # looks a user up by the encrypted and the plain e-mail alike.
  encryption.support_unencrypted_data = true
  encryption.extend_queries = true
end
