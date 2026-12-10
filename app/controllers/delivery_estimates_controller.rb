# "Kam vozíme?" in the e-shop: the approximate delivery price before checkout.
class DeliveryEstimatesController < ApplicationController
  # Every new place is a lookup at openrouteservice (a daily quota).
  rate_limit to: 20, within: 10.minutes, only: :create, with: -> { too_many_attempts }

  def create
    query = params[:query].to_s.squish
    country = params[:country].presence || default_delivery_country
    # After a failed lookup the box shows what the customer typed, not the
    # address from their account.
    @delivery_estimate_query = query
    @delivery_estimate_country = country

    if query.blank?
      @delivery_estimate_error = t("delivery_estimate.blank")
    elsif !DeliveryEstimate.lookup!(session, query: query, country: country)
      @delivery_estimate_error = t("delivery_estimate.not_found", query: query)
    end

    respond
  end

  def destroy
    DeliveryEstimate.clear(session)
    respond
  end

  private

  def respond
    respond_to do |format|
      format.turbo_stream { render :update }
      format.html do
        flash[:delivery_estimate_error] = @delivery_estimate_error
        if @delivery_estimate_error
          flash[:delivery_estimate_query] = @delivery_estimate_query
          flash[:delivery_estimate_country] = @delivery_estimate_country
        end
        redirect_back fallback_location: eshop_path
      end
    end
  end
end
