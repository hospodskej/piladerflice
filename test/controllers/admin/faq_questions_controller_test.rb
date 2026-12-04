require "test_helper"

class Admin::FaqQuestionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "new preselects the category" do
    get new_admin_faq_question_path(faq_category_id: faq_categories(:doprava).id)
    assert_response :success
    assert_select "select#faq_question_faq_category_id option[selected][value=?]", faq_categories(:doprava).id.to_s
  end

  test "create adds a question at the end of its category and shows it on the home page" do
    post admin_faq_questions_path, params: { faq_question: {
      faq_category_id: faq_categories(:doprava).id, question: "Jak platit?", answer: "Hotově\nnebo převodem."
    } }
    question = FaqQuestion.find_by!(question: "Jak platit?")
    assert_redirected_to admin_faq_categories_path(anchor: "faq_category_#{faq_categories(:doprava).id}")

    get root_path
    assert_select ".faq-category-title", "Doprava"
    assert_match "Hotově<br>nebo převodem.", response.body
    assert_equal 1, question.position
  end

  test "a question needs text" do
    post admin_faq_questions_path, params: { faq_question: { faq_category_id: faq_categories(:doprava).id, question: "" } }
    assert_response :unprocessable_entity
  end

  test "update moves a question to another category" do
    patch admin_faq_question_path(faq_questions(:vlhkost)), params: { faq_question: { faq_category_id: faq_categories(:doprava).id } }
    assert_equal faq_categories(:doprava), faq_questions(:vlhkost).reload.category
  end

  test "destroy and reorder" do
    patch move_up_admin_faq_question_path(faq_questions(:vlhkost))
    assert_equal [faq_questions(:vlhkost), faq_questions(:skladovani)], faq_categories(:palivove).questions.reload.to_a

    delete admin_faq_question_path(faq_questions(:vlhkost))
    assert_equal [faq_questions(:skladovani)], faq_categories(:palivove).questions.reload.to_a
  end
end
