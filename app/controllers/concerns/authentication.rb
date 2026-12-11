module Authentication
  extend ActiveSupport::Concern
  include CurrentSession

  included do
    before_action :require_authentication
  end

  private

  def require_authentication
    resume_session || request_authentication
  end

  def request_authentication
    session[:return_to_after_authenticating] = request.url
    redirect_to login_path
  end
end
