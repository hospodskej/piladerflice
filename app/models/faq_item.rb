# A slide of the "Doprava a vozový park" carousel on the home page,
# edited in Admin > Doprava a vozový park.
class FaqItem < ApplicationRecord
  include Translatable
  has_one_attached :image
  include OptimizesUploadedImage
  translates :title, :content

  validates :title, presence: true
  validate :has_picture

  scope :ordered, -> { order(:position, :id) }

  # The uploaded photo, else the picture the slide came with (an asset path).
  def background
    image.attached? ? image : image_path.presence
  end

  private

  def has_picture
    errors.add(:image, "musí být nahrán") unless image.attached? || image_path.present?
  end
end
