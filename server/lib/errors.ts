import type { VercelResponse } from '@vercel/node';

/**
 * An error that maps to one HTTP response in the doc's error envelope:
 * `{ "error": { "code": "...", "message": "..." } }`.
 *
 * Messages are written for the caller and never include tokens, keys or
 * stack traces.
 */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
  ) {
    super(message);
    this.name = 'ApiError';
  }
}

/** Writes [error] as the error envelope. */
export function sendError(res: VercelResponse, error: ApiError): void {
  res.status(error.status).json({ error: { code: error.code, message: error.message } });
}

/** The response for anything unexpected. */
export const internalError = (): ApiError =>
  new ApiError(500, 'INTERNAL', 'Something went wrong on our side. Try again shortly.');
