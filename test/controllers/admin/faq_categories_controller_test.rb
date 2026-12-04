require "test_helper"

class Admin::FaqCategoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "index lists categories with their questions" do
    get admin_faq_categories_path
    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(faq_categories(:palivove))} td strong", faq_questions(:skladovani).question
  end

  test "home page shows categories that have questions, in the visitor's language" do
    get root_path
    assert_select ".faq-category-title", count: 1
    assert_select ".faq-category-title", "Palivové dřevo"
    assert_equal ["Jak správně skladovat dřevo?", "Je dřevo připravené k topení?"], css_select(".faq-item .accordion-title").map(&:text)

    get root_path(locale: "at")
    assert_select ".faq-category-title", "Brennholz"
    assert_equal ["Wie lagert man Brennholz richtig?", "Je dřevo připravené k topení?"], css_select(".faq-item .accordion-title").map(&:text)
  end

  test "create, rename and delete a category" do
    post admin_faq_categories_path, params: { faq_category: { name: "Kamenivo", name_de: "Ziersteine" } }
    category = FaqCategory.ordered.last
    assert_equal "Kamenivo", category.name
    assert_redirected_to admin_faq_categories_path(anchor: "faq_category_#{category.id}")

    patch admin_faq_category_path(category), params: { faq_category: { name: "Okrasné kamenivo" } }
    assert_equal "Okrasné kamenivo", category.reload.name

    question_id = faq_questions(:skladovani).id
    delete admin_faq_category_path(faq_categories(:palivove))
    assert_not FaqQuestion.exists?(question_id)
  end

  test "a category needs a name" do
    post admin_faq_categories_path, params: { faq_category: { name: "" } }
    assert_response :unprocessable_entity
  end

  test "move_down swaps categories" do
    patch move_down_admin_faq_category_path(faq_categories(:palivove))
    assert_equal [faq_categories(:doprava), faq_categories(:palivove)], FaqCategory.ordered.to_a
  end
end
