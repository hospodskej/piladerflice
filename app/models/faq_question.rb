# One question and answer of "Vámi nejčastěji kladené dotazy".
class FaqQuestion < ApplicationRecord
  include Translatable
  translates :question, :answer

  belongs_to :category, class_name: "FaqCategory", foreign_key: :faq_category_id, inverse_of: :questions

  validates :question, presence: true

  scope :ordered, -> { order(:position, :id) }
end
