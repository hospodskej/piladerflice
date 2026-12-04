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

  test "saving translates German texts that are missing or out of date" do
    slide = FaqItem.create!(title: "Nákladní auto", content: "Vozíme dřevo.", content_de: "Wir liefern Holz.",
                            image_path: "co-by-vas-mohlo-zajimat/scania.webp")
    assert_equal "DE(Nákladní auto)", slide.title_de
    assert_equal "Wir liefern Holz.", slide.content_de, "a German text given in the same save stays"

    slide.update!(title: "Jiný nadpis")
    assert_equal "DE(Jiný nadpis)", slide.title_de
    assert_equal "Wir liefern Holz.", slide.content_de, "an unchanged text isn't sent again"
    assert_equal 2, @requests.size

    slide.update!(content: "")
    assert_nil slide.content_de
    assert_equal 2, @requests.size
  end

  test "existing records with an empty German text are found" do
    category = FaqCategory.new(name: "Doprava")
    category.save!(validate: false) # translated on create
    category.update_column(:name_de, nil)
    assert_equal ["name"], category.reload.untranslated_attributes
    category.save!
    assert_equal "DE(Doprava)", category.name_de
  end

  test "saving still works when DeepL fails" do
    DeeplTranslator.poster = ->(*) { raise "down" }
    category = FaqCategory.create!(name: "Kamenivo")
    assert_nil category.name_de
  end
end
