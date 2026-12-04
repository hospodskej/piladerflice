require "test_helper"

class FaqItemTest < ActiveSupport::TestCase
  test "title_i18n falls back to the Czech title when there is no German translation" do
    faq_item = faq_items(:one)
    I18n.with_locale(:de) { assert_equal faq_item.title, faq_item.title_i18n }
  end
end

class FaqItemValidationTest < ActiveSupport::TestCase
  test "a slide needs a title and a picture" do
    slide = FaqItem.new
    assert_not slide.valid?
    assert slide.errors.of_kind?(:title, :blank)
    assert slide.errors.key?(:image)

    slide.image.attach(io: file_fixture("sample.png").open, filename: "sample.png", content_type: "image/png")
    slide.title = "Nový snímek"
    assert slide.valid?
  end
end
