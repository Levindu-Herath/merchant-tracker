/**
 * One-line JSON logs for Vercel's log viewer.
 *
 * Callers pass only counts, IDs and error codes. Never pass an ID token, an
 * FCM token, a request header or anything from FIREBASE_SERVICE_ACCOUNT.
 */
export type LogFields = Record<string, string | number | boolean | null | undefined>;

/** Where log lines go; tests swap in a recorder. */
export interface Logger {
  info(message: string, fields?: LogFields): void;
  error(message: string, fields?: LogFields): void;
}

/** Writes to stdout and stderr, which Vercel collects. */
export const consoleLogger: Logger = {
  info: (message, fields) => console.log(JSON.stringify({ level: 'info', message, ...fields })),
  error: (message, fields) => console.error(JSON.stringify({ level: 'error', message, ...fields })),
};

/** The `code` of a Firebase error, or the error's name, without its message. */
export function errorCode(error: unknown): string {
  if (error && typeof error === 'object') {
    const code = (error as { code?: unknown }).code;
    if (typeof code === 'string') return code;
    const name = (error as { name?: unknown }).name;
    if (typeof name === 'string') return name;
  }
  return 'unknown';
}
