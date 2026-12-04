# "Vámi nejčastěji kladené dotazy" on the home page moves from the locale
# files to the database, so the admin can add categories and questions.
# The current texts come from db/faq_questions.yml.
class CreateFaqCategoriesAndQuestions < ActiveRecord::Migration[8.1]
  class Category < ActiveRecord::Base
    self.table_name = "faq_categories"
  end

  class Question < ActiveRecord::Base
    self.table_name = "faq_questions"
  end

  def up
    create_table :faq_categories do |t|
      t.string :name, null: false
      t.string :name_de
      t.integer :position, default: 0, null: false
      t.timestamps
    end

    create_table :faq_questions do |t|
      t.references :faq_category, null: false, foreign_key: true
      t.string :question, null: false
      t.string :question_de
      t.text :answer
      t.text :answer_de
      t.integer :position, default: 0, null: false
      t.timestamps
    end

    YAML.load_file(Rails.root.join("db/faq_questions.yml")).each_with_index do |data, index|
      category = Category.create!(name: data["name"], name_de: data["name_de"], position: index)
      data["questions"].each_with_index do |question, position|
        Question.create!(question.merge("faq_category_id" => category.id, "position" => position))
      end
    end
  end

  def down
    drop_table :faq_questions
    drop_table :faq_categories
  end
end
