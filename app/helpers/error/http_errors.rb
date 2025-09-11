# Custom HTTP Error classes similar to Express.js HttpError
class HttpError < StandardError
  attr_reader :status, :code

  def initialize(message, status = :internal_server_error, code = nil)
    @status = status
    @code = code
    super(message)
  end
end

class BadRequestError < HttpError
  def initialize(message = 'Bad Request')
    super(message, :bad_request, 400)
  end
end

class UnauthorizedError < HttpError
  def initialize(message = 'Unauthorized')
    super(message, :unauthorized, 401)
  end
end

class ForbiddenError < HttpError
  def initialize(message = 'Forbidden')
    super(message, :forbidden, 403)
  end
end

class NotFoundError < HttpError
  def initialize(message = 'Not Found')
    super(message, :not_found, 404)
  end
end

class UnprocessableEntityError < HttpError
  def initialize(message = 'Unprocessable Entity')
    super(message, :unprocessable_entity, 422)
  end
end

class InternalServerError < HttpError
  def initialize(message = 'Internal Server Error')
    super(message, :internal_server_error, 500)
  end
end
