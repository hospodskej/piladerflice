module Admin
  class DashboardController < BaseController
    def index
      @catalog_product_count = CatalogProduct.count
      @recent_orders = Order.order(created_at: :desc).limit(5)
      @order_counts = counts(Order)
      @recent_inquiries = Inquiry.order(created_at: :desc).limit(5)
      @inquiry_counts = counts(Inquiry)
      @customer_counts = counts(User.where(role: "customer"))
    end

    private

    # Total, this month and last month.
    def counts(model)
      last_month = 1.month.ago
      {
        total: model.count,
        this_month: model.where(created_at: Time.current.beginning_of_month..).count,
        last_month: model.where(created_at: last_month.beginning_of_month..last_month.end_of_month).count
      }
    end
  end
end
