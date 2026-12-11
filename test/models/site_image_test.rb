require "test_helper"

class SiteImageTest < ActiveSupport::TestCase
  test "every replaceable picture exists in the app" do
    SiteImage::KEYS.each do |key|
      assert Rails.root.join("app/assets/images", key).exist?, "#{key} is not an image of the app"
    end
  end
end
