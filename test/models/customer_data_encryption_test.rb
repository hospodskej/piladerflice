require "test_helper"

class CustomerDataEncryptionTest < ActiveSupport::TestCase
  def stored(record, column)
    record.class.connection.select_value("SELECT #{column} FROM #{record.class.table_name} WHERE id = #{record.id}")
  end

  test "personal data of inquiries, orders and users is stored encrypted and read back plain" do
    inquiry = Inquiry.create!(first_name: "Jana", last_name: "Nováková", email: "jana@example.com", phone: "777123456",
                              street: "Hlavní", city: "Brno", notes: "Zavolat předem",
                              items_snapshot: { palivove: [{ druh: "Dub" }] }.to_json)
    user = User.create!(email_address: "Novy@Example.com ", password: "supersecret", role: "customer", phone: "777000111")

    %w[first_name email phone street notes].each do |column|
      refute_includes stored(inquiry, column), inquiry.public_send(column), "#{column} is stored in the clear"
    end
    refute_includes stored(user, "email_address"), "novy@example.com"
    refute_includes stored(user, "phone"), "777000111"

    assert_equal "Nováková", inquiry.reload.last_name
    assert_equal "novy@example.com", user.reload.email_address
  end

  test "a user is found by e-mail for logging in, and a second account with it is refused" do
    User.create!(email_address: "zakaznik@example.com", password: "supersecret", role: "customer")

    assert User.authenticate_by(email_address: "zakaznik@example.com", password: "supersecret")
    assert User.find_by(email_address: "zakaznik@example.com")
    refute User.new(email_address: "ZAKAZNIK@example.com", password: "supersecret", role: "customer").valid?
  end

  test "rows saved before encryption stay readable" do
    order = orders(:this_month)
    Order.connection.execute("UPDATE orders SET first_name = 'Plain' WHERE id = #{order.id}")
    assert_equal "Plain", order.reload.first_name
  end
end
