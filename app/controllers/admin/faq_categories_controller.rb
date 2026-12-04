module Admin
  # "Vámi nejčastěji kladené dotazy" on the home page: the categories, and on
  # the index page also their questions (Admin::FaqQuestionsController).
  class FaqCategoriesController < BaseController
    before_action :set_category, only: [:edit, :update, :destroy, :move_up, :move_down]

    def index
      @categories = FaqCategory.ordered.includes(:questions)
    end

    def new
      @category = FaqCategory.new
    end

    def create
      @category = FaqCategory.new(category_params)
      @category.position = FaqCategory.maximum(:position).to_i + 1

      if @category.save
        redirect_to admin_faq_categories_path(anchor: helpers.dom_id(@category)), notice: "Kategorie byla přidána."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @category.update(category_params)
        redirect_to admin_faq_categories_path(anchor: helpers.dom_id(@category)), notice: "Kategorie byla uložena."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @category.destroy
      redirect_to admin_faq_categories_path, notice: "Kategorie i s jejími dotazy byla smazána."
    end

    def move_up
      move(-1)
    end

    def move_down
      move(1)
    end

    private

    def set_category
      @category = FaqCategory.find(params[:id])
    end

    def category_params
      params.require(:faq_category).permit(:name, :name_de)
    end

    def move(direction)
      Reorder.move(FaqCategory.ordered.to_a, @category, direction)
      redirect_to admin_faq_categories_path(anchor: helpers.dom_id(@category))
    end
  end
end
