require "test_helper"

class Admin::SiteImagesControllerTest < ActionDispatch::IntegrationTest
  KEY = "sortiment/vyrobni-zbytky.webp".freeze

  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "lists the pictures built into the pages" do
    get admin_site_images_path
    assert_response :success
    assert_select ".admin-site-image", count: SiteImage::KEYS.size
    assert_select "#img-#{KEY.parameterize} strong", "Výrobní zbytky (i dlaždice na hlavní stránce)"
  end

  test "an uploaded picture replaces the built-in one on the site, and can be undone" do
    patch admin_site_image_path(key: KEY), params: { site_image: { image: fixture_file_upload("sample.png", "image/png") } }
    assert_redirected_to admin_site_images_path(anchor: "img-#{KEY.parameterize}")
    assert SiteImage.find_by!(key: KEY).image.attached?

    get root_path
    assert_select ".top-categories-image[alt=?]", "Výrobní zbytky" do |images|
      assert_match %r{/rails/active_storage/}, images.first["src"]
    end

    delete admin_site_image_path(key: KEY)
    assert_not SiteImage.exists?(key: KEY)
    get root_path
    assert_select ".top-categories-image[alt=?]", "Výrobní zbytky" do |images|
      assert_match "vyrobni-zbytky", images.first["src"]
    end
  end

  test "photos in lists (sortiment, services) are replaced too" do
    SiteImage.create!(key: "sluzby/doprava1.webp").image.attach(io: file_fixture("sample.png").open, filename: "x.png", content_type: "image/png")
    get sluzby_path
    assert_match %r{/rails/active_storage/}, response.body
  end

  test "only known pictures, and only with a file" do
    patch admin_site_image_path(key: "something/else.webp"), params: { site_image: { image: fixture_file_upload("sample.png", "image/png") } }
    assert_equal 0, SiteImage.count

    patch admin_site_image_path(key: KEY)
    assert_equal "Vyberte prosím obrázek.", flash[:alert]
  end

  test "visitors can't change pictures" do
    delete session_path rescue nil
    reset!
    patch admin_site_image_path(key: KEY), params: { site_image: { image: fixture_file_upload("sample.png", "image/png") } }
    assert_equal 0, SiteImage.count
  end
end
