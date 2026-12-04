module Admin
  # The "Co by Vás mohlo zajímat?" carousel on the home page.
  class FaqItemsController < BaseController
    before_action :set_faq_item, only: [:edit, :update, :destroy, :move_up, :move_down]

    def index
      @faq_items = FaqItem.ordered.with_attached_image
    end

    def new
      @faq_item = FaqItem.new
    end

    def create
      @faq_item = FaqItem.new(faq_item_params)
      @faq_item.position = FaqItem.maximum(:position).to_i + 1

      if @faq_item.save
        redirect_to admin_faq_items_path, notice: "Snímek byl přidán."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @faq_item.update(faq_item_params)
        redirect_to admin_faq_items_path, notice: "Snímek byl uložen."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @faq_item.destroy
      redirect_to admin_faq_items_path, notice: "Snímek byl smazán."
    end

    def move_up
      move(-1)
    end

    def move_down
      move(1)
    end

    private

    def set_faq_item
      @faq_item = FaqItem.find(params[:id])
    end

    def faq_item_params
      params.require(:faq_item).permit(:title, :content, :title_de, :content_de, :image)
    end

    # Renumbers all slides while swapping, so slides sharing a position still move.
    def move(direction)
      slides = FaqItem.ordered.to_a
      index = slides.index(@faq_item)
      target = index + direction

      if target.between?(0, slides.size - 1)
        slides[index], slides[target] = slides[target], slides[index]
        FaqItem.transaction do
          slides.each_with_index { |slide, position| slide.update_column(:position, position) }
        end
      end

      redirect_to admin_faq_items_path
    end
  end
end
