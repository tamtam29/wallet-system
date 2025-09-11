# Load HTTP error classes
require_relative '../../helpers/error/http_errors'

module ApiResponseHandler
  extend ActiveSupport::Concern

  included do
    # Custom HTTP Errors (like Express.js HttpError)
    rescue_from HttpError, with: :handle_http_error
    rescue_from BadRequestError, with: :handle_http_error
    rescue_from UnauthorizedError, with: :handle_http_error
    rescue_from ForbiddenError, with: :handle_http_error
    rescue_from NotFoundError, with: :handle_http_error
    rescue_from UnprocessableEntityError, with: :handle_http_error
    rescue_from InternalServerError, with: :handle_http_error
    
    # Rails built-in errors
    rescue_from StandardError, with: :handle_standard_error
    rescue_from ActiveRecord::RecordNotFound, with: :handle_record_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_record_invalid
    rescue_from ActionController::ParameterMissing, with: :handle_parameter_missing
    
    # Application-specific errors
    rescue_from WalletTransactionService::InsufficientFundsError, with: :handle_insufficient_balance_exception
    rescue_from WalletTransactionService::InvalidTransactionError, with: :handle_invalid_transaction_exception
    
    # Stock price API errors
    rescue_from LatestStockPrice::ConfigurationError, with: :handle_stock_configuration_error
    rescue_from LatestStockPrice::ApiError, with: :handle_stock_api_error
  end

  private

  # Handle custom HTTP errors (like Express.js)
  def handle_http_error(exception)
    Rails.logger.error "HTTP Error: #{exception.message}"
    
    render json: {
      error: true,
      message: exception.message
    }, status: exception.status
  end

  def handle_standard_error(exception)
    Rails.logger.error "Standard Error: #{exception.message}"
    Rails.logger.error exception.backtrace.join("\n")
    
    render json: {
      error: true,
      message: Rails.env.development? ? exception.message : 'server error'
    }, status: :internal_server_error
  end

  def handle_record_not_found(exception)
    render json: {
      error: true,
      message: exception.message
    }, status: :not_found
  end

  def handle_record_invalid(exception)
    render json: {
      error: true,
      message: exception.record.errors.full_messages.join(', '),
      details: exception.record.errors.as_json
    }, status: :unprocessable_entity
  end

  def handle_parameter_missing(exception)
    render json: {
      error: true,
      message: exception.message
    }, status: :bad_request
  end

  def handle_insufficient_balance_exception(exception)
    render json: {
      error: true,
      message: exception.message
    }, status: :unprocessable_entity
  end

  def handle_invalid_transaction_exception(exception)
    render json: {
      error: true,
      message: exception.message
    }, status: :unprocessable_entity
  end

  def handle_stock_configuration_error(exception)
    Rails.logger.error "Stock Configuration Error: #{exception.message}"
    render json: {
      error: true,
      message: "Configuration error: #{exception.message}"
    }, status: :service_unavailable
  end

  def handle_stock_api_error(exception)
    Rails.logger.error "Stock API Error: #{exception.message}"
    render json: {
      error: true,
      message: "API error: #{exception.message}"
    }, status: :bad_gateway
  end

  # Helper methods for success responses
  def success_response(message, data = {}, status = :ok, meta = {})
    response = {
      error: false,
      message: message,
      data: data
    }
    response[:meta] = meta if meta.present?
    render json: response, status: status
  end

  def created_response(message, data = {}, meta = {})
    success_response(message, data, :created, meta)
  end
end
