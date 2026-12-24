require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "shows total, this-month, and last-month order counts" do
    get admin_root_path
    assert_response :success

    assert_select ".admin-dashboard-card-number", text: Order.count.to_s
    assert_select ".admin-dashboard-card-number", text: Order.where(created_at: Time.current.beginning_of_month..).count.to_s
    assert_select ".admin-dashboard-card-number",
      text: Order.where(created_at: 1.month.ago.beginning_of_month..1.month.ago.end_of_month).count.to_s
  end

  test "this-month and last-month counts only include orders from their respective month" do
    get admin_root_path

    assert_select ".admin-dashboard-card-label", text: "objednávky tento měsíc"
    assert_select ".admin-dashboard-card-label", text: "objednávky minulý měsíc"

    assert_equal 1, Order.where(created_at: Time.current.beginning_of_month..).count
    assert_equal 2, Order.where(created_at: 1.month.ago.beginning_of_month..1.month.ago.end_of_month).count
  end

  test "shows inquiry counts and the latest inquiries" do
    items = { "palivove" => [{ "druh" => "Dub", "mnozstvi" => "5" }] }.to_json
    contact = { email: "iva@example.com", phone: "777123456", items_snapshot: items }
    Inquiry.create!(contact.merge(first_name: "Iva", last_name: "Valová"))
    Inquiry.create!(contact.merge(first_name: "Petr", last_name: "Starý", created_at: 1.month.ago.beginning_of_month + 1.day))
    Inquiry.create!(contact.merge(first_name: "Jan", last_name: "Dávný", created_at: 1.year.ago))

    get admin_root_path

    { "poptávek celkem" => 3, "poptávky tento měsíc" => 1, "poptávky minulý měsíc" => 1 }.each do |label, count|
      assert_select ".admin-dashboard-card", text: /#{count}\s+#{label}/
    end
    assert_select "td", "Iva Valová"
    assert_select "a[href=?]", admin_inquiries_path, text: "Zobrazit všechny poptávky →"
  end

  test "shows how many customers registered, without counting admins" do
    customers = User.where(role: "customer").count
    User.create!(email_address: "novy@example.com", password: "supersecret", role: "customer")
    get admin_root_path
    assert_select ".admin-dashboard-card", text: /#{customers + 1}\s*registrovaných zákazníků/
  end
end
