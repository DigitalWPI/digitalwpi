class TurnstileChallengesController < ApplicationController
  skip_before_action :require_human_verification!

  def new
    render layout: 'turnstile'
  end

  def create
    if valid_turnstile?
      session[:turnstile_verified_at] = Time.current.iso8601
      destination = session.delete(:return_to_after_turnstile) || root_path
      redirect_to destination
    else
      flash.now[:alert] = "Verification failed. Please try again."
      render :new, status: :unprocessable_entity
    end
  end

  def error
    if flash[:alert].blank?
      redirect_to root_path
    else
      render layout: 'turnstile'
    end
  end
end
