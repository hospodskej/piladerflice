require "test_helper"

class Admin::FaqItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "index lists the slides" do
    get admin_faq_items_path
    assert_response :success
    assert_select "td strong", faq_items(:one).title
  end

  test "create adds a slide with an uploaded background at the end" do
    assert_difference -> { FaqItem.count }, 1 do
      post admin_faq_items_path, params: { faq_item: {
        title: "Nová pila", content: "První řádek\nDruhý řádek",
        image: fixture_file_upload("sample.png", "image/png")
      } }
    end
    slide = FaqItem.ordered.last
    assert_equal "Nová pila", slide.title
    assert slide.image.attached?
    assert_redirected_to admin_faq_items_path

    get root_path
    assert_select ".carousel-slide h3", "Nová pila"
    assert_select ".carousel-text p", text: /První řádek\s*Druhý řádek/
    assert_match "První řádek<br>Druhý řádek", response.body
  end

  test "create without a picture is refused" do
    assert_no_difference -> { FaqItem.count } do
      post admin_faq_items_path, params: { faq_item: { title: "Bez fotky" } }
    end
    assert_response :unprocessable_entity
  end

  test "update replaces the background picture" do
    slide = faq_items(:one)
    patch admin_faq_item_path(slide), params: { faq_item: { title: "Sušení", image: fixture_file_upload("sample.png", "image/png") } }
    assert_redirected_to admin_faq_items_path
    assert slide.reload.image.attached?
    assert_equal "Sušení", slide.title
  end

  test "destroy removes the slide and the section disappears without slides" do
    delete admin_faq_item_path(faq_items(:one))
    assert_redirected_to admin_faq_items_path
    assert_equal 0, FaqItem.count

    get root_path
    assert_select "#zajimatCarousel", count: 0
  end

  test "move_down swaps the order" do
    second = FaqItem.create!(title: "Druhý", image_path: "co-by-vas-mohlo-zajimat/scania.webp", position: 5)
    patch move_down_admin_faq_item_path(faq_items(:one))
    assert_equal [second, faq_items(:one)], FaqItem.ordered.to_a
  end
end
