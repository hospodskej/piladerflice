require "test_helper"

class Admin::InquiriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    @inquiry = Inquiry.create!(
      first_name: "Lukáš", last_name: "Novák", email: "lukas@example.com", phone: "777123456", locale: "cs",
      items_snapshot: {
        "palivove" => [{ "druh" => "Dub", "delka" => "33 cm", "mnozstvi" => "5" }, { "druh" => "Buk", "delka" => "50 cm", "mnozstvi" => "3" }],
        "stavebni" => [{ "varianta" => "Trámy", "mnozstvi" => "10" }]
      }.to_json
    )
  end

  test "lists the inquiries with how many rows each asks for" do
    get admin_inquiries_path
    assert_response :success
    assert_select "td", "Lukáš Novák"
    assert_select "td", "3"
  end

  test "shows one inquiry" do
    get admin_inquiry_path(@inquiry)
    assert_response :success
    assert_select "h1", "Poptávka ##{@inquiry.id}"
  end

  test "an inquiry can be deleted" do
    assert_difference -> { Inquiry.count }, -1 do
      delete admin_inquiry_path(@inquiry)
    end
    assert_redirected_to admin_inquiries_path
    follow_redirect!
    assert_select "td", { text: "Lukáš Novák", count: 0 }
  end
end
