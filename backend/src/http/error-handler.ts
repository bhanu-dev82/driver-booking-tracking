import type { ErrorRequestHandler, RequestHandler } from 'express';
import { ApiError } from './api-error.js';

export const notFoundHandler: RequestHandler = () => {
  throw new ApiError(404, 'route_not_found', 'This endpoint does not exist.');
};

/** Turns every error into the same JSON shape. Unexpected ones are logged, not exposed. */
export const errorHandler: ErrorRequestHandler = (error, _req, res, next) => {
  if (res.headersSent) return next(error);

  if (error instanceof ApiError) {
    res.status(error.status).json({
      error: { code: error.code, message: error.message, fields: error.fields },
    });
    return;
  }
  if (typeof error?.type === 'string' && error.status >= 400 && error.status < 500) {
    // Raised by express.json(), for example on malformed JSON.
    res.status(error.status).json({
      error: { code: 'invalid_body', message: 'The request body could not be read.' },
    });
    return;
  }

  console.error(error);
  res.status(500).json({
    error: { code: 'internal_error', message: 'Something went wrong. Please try again.' },
  });
};
