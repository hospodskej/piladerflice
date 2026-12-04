require "test_helper"

class Admin::TranslationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @key = Rails.application.config.x.deepl_api_key
    @poster = DeeplTranslator.poster
    DeeplTranslator.poster = ->(_, _, body) { { "translations" => body[:text].map { |text| { "text" => "DE(#{text})" } } } }
  end

  teardown do
    Rails.application.config.x.deepl_api_key = @key
    DeeplTranslator.poster = @poster
  end

  test "translates the texts for an admin" do
    Rails.application.config.x.deepl_api_key = "test-key:fx"
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    post admin_translations_path, params: { texts: ["Dub", ""] }, as: :json
    assert_response :success
    assert_equal ["DE(Dub)", ""], response.parsed_body["translations"]
  end

  test "says when the translator isn't set up" do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    post admin_translations_path, params: { texts: ["Dub"] }, as: :json
    assert_response :service_unavailable
    assert_match "DEEPL_API_KEY", response.parsed_body["error"]
  end

  test "visitors can't use it" do
    Rails.application.config.x.deepl_api_key = "test-key:fx"
    post admin_translations_path, params: { texts: ["Dub"] }, as: :json
    assert_response :redirect
  end

  test "the forms have the button" do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    get new_admin_faq_item_path
    assert_select "[data-controller=translate] button", "Přeložit do němčiny"
  end
end
