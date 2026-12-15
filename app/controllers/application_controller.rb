class ApplicationController < ActionController::Base
  helper Openseadragon::OpenseadragonHelper
  # Adds a few additional behaviors into the application controller
  include Blacklight::Controller
  skip_after_action :discard_flash_if_xhr
  include Hydra::Controller::ControllerBehavior

  # Adds Hyrax behaviors into the application controller
  include Hyrax::Controller
  include Hyrax::ThemedLayoutController
  with_themed_layout '1_column'

  protect_from_forgery with: :exception
  skip_before_action :verify_authenticity_token, only: :saml
  before_action :require_human_verification!

  rescue_from Cloudflare::Turnstile::Rails::ConfigurationError, with: :turnstile_unavailable

  private

    # override devise helper and route to CC.new when parameter is set
    def after_sign_in_path_for(_resource)
      cookies[:login_type] = "local"
      return root_path unless parameter_set?
      dashboard_works_path
    end

    def after_sign_out_path_for(_resource_or_scope)
      root_path
    end

    def parameter_set?
      session['user_return_to'] == '/'
    end

    def append_info_to_payload(payload)
      super
      payload[:host] = request.host
      payload[:remote_ip] = request.remote_ip
      payload[:user_id] = current_user.try(:id)
      payload[:referer] = request.referer.to_s
      payload[:request_id] = request.uuid
      payload[:user_agent] = request.user_agent
      payload[:xhr] = request.xhr? ? 'true' : 'false'
    end

    def require_human_verification!
      return if user_signed_in?
      return if turnstile_session_valid?

      # Only store GET requests so we can safely redirect back to them
      session[:return_to_after_turnstile] = request.fullpath if request.get?
      redirect_to main_app.turnstile_challenge_path
    end

    def turnstile_session_valid?
      verified_at = session[:turnstile_verified_at]
      verified_at.present? && Time.zone.parse(verified_at) > 3.hours.ago
    end

    def turnstile_unavailable(error)
      redirect_to turnstile_error_path, alert: "We couldn't complete verification right now. Please try again."
    end
end
