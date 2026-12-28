# Encrypts the personal data already in the database (see
# config/initializers/active_record_encryption.rb). New rows are encrypted
# when saved. Running it again does nothing to rows already encrypted.
class EncryptCustomerData < ActiveRecord::Migration[8.1]
  def up
    [User, Order, Inquiry].each do |model|
      model.reset_column_information
      model.find_each(&:encrypt)
    end
  end

  def down
    [User, Order, Inquiry].each do |model|
      model.find_each(&:decrypt)
    end
  end
end
