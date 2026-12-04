# A heading of "Vámi nejčastěji kladené dotazy" on the home page (Admin >
# Časté dotazy), with its questions.
class FaqCategory < ApplicationRecord
  include Translatable
  translates :name

  has_many :questions, -> { ordered }, class_name: "FaqQuestion", dependent: :destroy, inverse_of: :category

  validates :name, presence: true

  scope :ordered, -> { order(:position, :id) }

  # Fills an empty database with the texts in db/faq_questions.yml (the seeds).
  def self.seed!
    YAML.load_file(Rails.root.join("db/faq_questions.yml")).each_with_index do |data, index|
      category = create!(name: data["name"], name_de: data["name_de"], position: index)
      data["questions"].each_with_index do |question, position|
        category.questions.create!(question.merge("position" => position))
      end
    end
  end
end
