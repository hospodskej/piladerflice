module Admin
  class InquiriesController < BaseController
    def index
      @inquiries = Inquiry.order(created_at: :desc)
    end

    def show
      @inquiry = Inquiry.find(params[:id])
    end

    def destroy
      Inquiry.find(params[:id]).destroy
      redirect_to admin_inquiries_path, notice: "Poptávka byla smazána."
    end
  end
end
