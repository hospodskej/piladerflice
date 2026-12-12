require "test_helper"

# Every admin page that lists or shows something opens without an error,
# with at least one record of each kind in the database.
class AdminPagesSmokeTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    Inquiry.create!(first_name: "Iva", last_name: "Valová", email: "iva@example.com", phone: "777123456",
                    items_snapshot: { "palivove" => [{ "druh" => "Dub", "mnozstvi" => "5" }] }.to_json)
  end

  test "every admin page without parameters opens" do
    paths = Rails.application.routes.routes.filter_map do |route|
      path = route.path.spec.to_s.sub("(.:format)", "")
      path if route.verb == "GET" && path.start_with?("/admin") && !path.include?(":")
    end

    assert_operator paths.size, :>, 10
    paths.uniq.each do |path|
      get path
      assert_includes [200, 302], response.status, "#{path} responded #{response.status}"
    end
  end

  test "every record's admin page opens" do
    {
      Inquiry => ->(r) { admin_inquiry_path(r) },
      Order => ->(r) { admin_order_path(r) },
      CatalogProduct => ->(r) { edit_admin_catalog_product_path(r) }
    }.each do |model, path|
      model.find_each do |record|
        get path.(record)
        assert_response :success, "#{model.name} ##{record.id}"
      end
    end
  end
end
