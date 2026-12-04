module Admin
  # The questions of "Vámi nejčastěji kladené dotazy"; they're listed on the
  # categories' index page.
  class FaqQuestionsController < BaseController
    before_action :set_question, only: [:edit, :update, :destroy, :move_up, :move_down]

    def new
      @question = FaqQuestion.new(faq_category_id: params[:faq_category_id])
    end

    def create
      @question = FaqQuestion.new(question_params)
      @question.position = FaqQuestion.where(faq_category_id: @question.faq_category_id).maximum(:position).to_i + 1

      if @question.save
        redirect_to back_to_category, notice: "Dotaz byl přidán."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @question.update(question_params)
        redirect_to back_to_category, notice: "Dotaz byl uložen."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @question.destroy
      redirect_to back_to_category, notice: "Dotaz byl smazán."
    end

    def move_up
      move(-1)
    end

    def move_down
      move(1)
    end

    private

    def set_question
      @question = FaqQuestion.find(params[:id])
    end

    def question_params
      params.require(:faq_question).permit(:faq_category_id, :question, :answer, :question_de, :answer_de)
    end

    def back_to_category
      admin_faq_categories_path(anchor: helpers.dom_id(@question.category))
    end

    def move(direction)
      Reorder.move(@question.category.questions.to_a, @question, direction)
      redirect_to back_to_category
    end
  end
end
