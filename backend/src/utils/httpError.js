// Error with an HTTP status code, handled by the central error handler in app.js
class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}
module.exports = HttpError;