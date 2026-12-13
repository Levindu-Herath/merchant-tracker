import { cert, getApp, getApps, initializeApp, type ServiceAccount } from 'firebase-admin/app';
import { getAuth, type Auth } from 'firebase-admin/auth';
import { getFirestore, type Firestore } from 'firebase-admin/firestore';
import { getMessaging, type Messaging } from 'firebase-admin/messaging';

/** The Admin SDK services the status function uses. */
export interface Admin {
  auth: Auth;
  db: Firestore;
  messaging: Messaging;
}

/**
 * Thrown when FIREBASE_SERVICE_ACCOUNT is missing or unreadable. The message
 * never repeats the variable's value.
 */
export class ConfigError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ConfigError';
  }
}

let cached: Admin | undefined;

/**
 * Returns the Admin SDK services, initialising the app once per warm
 * instance from FIREBASE_SERVICE_ACCOUNT: the service-account JSON,
 * base64-encoded. Initialising lazily keeps a bad config a clean 500 instead
 * of a crash at import time.
 */
export function getAdmin(): Admin {
  if (cached) return cached;
  const app = getApps().length > 0 ? getApp() : initializeApp({ credential: cert(readServiceAccount()) });
  cached = { auth: getAuth(app), db: getFirestore(app), messaging: getMessaging(app) };
  return cached;
}

function readServiceAccount(): ServiceAccount {
  const encoded = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!encoded) throw new ConfigError('FIREBASE_SERVICE_ACCOUNT is not set.');
  let parsed: unknown;
  try {
    parsed = JSON.parse(Buffer.from(encoded, 'base64').toString('utf8'));
  } catch {
    throw new ConfigError('FIREBASE_SERVICE_ACCOUNT is not base64-encoded JSON.');
  }
  const account = parsed as Record<string, unknown> | null;
  if (
    typeof account?.project_id !== 'string' ||
    typeof account.client_email !== 'string' ||
    typeof account.private_key !== 'string'
  ) {
    throw new ConfigError('FIREBASE_SERVICE_ACCOUNT is missing project_id, client_email or private_key.');
  }
  return {
    projectId: account.project_id,
    clientEmail: account.client_email,
    privateKey: account.private_key,
  };
}
