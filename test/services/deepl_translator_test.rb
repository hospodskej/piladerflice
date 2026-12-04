require "test_helper"

class DeeplTranslatorTest < ActiveSupport::TestCase
  setup do
    @key = Rails.application.config.x.deepl_api_key
    @poster = DeeplTranslator.poster
    Rails.application.config.x.deepl_api_key = "test-key:fx"
    @requests = []
    DeeplTranslator.poster = lambda { |url, key, body|
      @requests << { url: url, key: key, body: body }
      { "translations" => body[:text].map { |text| { "text" => "DE(#{text})" } } }
    }
  end

  teardown do
    Rails.application.config.x.deepl_api_key = @key
    DeeplTranslator.poster = @poster
  end

  test "translates Czech to German, keeping blanks and line breaks" do
    assert_equal ["DE(Ahoj)", "", "DE(Řádek 1\nŘádek 2)"],
                 DeeplTranslator.translate(["Ahoj", "", "Řádek 1\nŘádek 2"])

    request = @requests.sole
    assert_equal "https://api-free.deepl.com/v2/translate", request[:url]
    assert_equal "test-key:fx", request[:key]
    assert_equal ["Ahoj", %(Řádek 1<br class="nl">Řádek 2)], request[:body][:text]
    assert_equal "CS", request[:body][:source_lang]
    assert_equal "DE", request[:body][:target_lang]
  end

  test "a paid key uses the paid address" do
    Rails.application.config.x.deepl_api_key = "paid-key"
    DeeplTranslator.translate(["Ahoj"])
    assert_equal "https://api.deepl.com/v2/translate", @requests.sole[:url]
  end

  test "returns nil without a key or when DeepL fails" do
    DeeplTranslator.poster = ->(*) { raise "DeepL answered 456" }
    assert_nil DeeplTranslator.translate(["Ahoj"])

    Rails.application.config.x.deepl_api_key = nil
    assert_nil DeeplTranslator.translate(["Ahoj"])
  end

  test "saving fills only the empty German texts" do
    slide = FaqItem.create!(title: "Nákladní auto", content: "Vozíme dřevo.", content_de: "Wir liefern Holz.",
                            image_path: "co-by-vas-mohlo-zajimat/scania.webp")
    assert_equal "DE(Nákladní auto)", slide.title_de
    assert_equal "Wir liefern Holz.", slide.content_de

    slide.update!(title: "Jiný nadpis")
    assert_equal "DE(Nákladní auto)", slide.title_de, "a German text that's already there stays"
  end

  test "saving still works when DeepL fails" do
    DeeplTranslator.poster = ->(*) { raise "down" }
    category = FaqCategory.create!(name: "Kamenivo")
    assert_nil category.name_de
  end
end
