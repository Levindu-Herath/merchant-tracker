/**
 * Seeds Firebase Auth and Firestore from orders.json.
 *
 * Creates (or updates) the demo merchant and admin accounts with their custom claims,
 * writes users/{uid}, orders/{id} and the sample remarks. Safe to run more than once:
 * accounts are updated in place and documents are overwritten by id.
 *
 *   npm run seed          seed or refresh everything
 *   npm run seed:reset    also deletes status events and notifications created during
 *                         testing, so the demo starts from the seeded statuses again
 *
 * Credentials come from GOOGLE_APPLICATION_CREDENTIALS (path to the service-account key),
 * which must live outside the repository.
 */
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

interface SeedRemark {
  id: string;
  text: string;
  tags: string[];
  authorName: string;
  authorKind: 'admin' | 'merchant';
  createdAt: string;
  readByCount: number;
}

interface SeedOrder {
  id: string;
  status: string;
  updatedAt: string;
  remarks: SeedRemark[];
}

interface SeedFile {
  merchant: { id: string; code: string; name: string };
  orders: SeedOrder[];
}

/** Reads a required environment variable or stops with a clear message. */
function requireEnv(name: string): string {
  const value = process.env[name]?.trim();
  if (!value) {
    console.error(`Missing ${name}. Copy .env.example to .env and fill it in.`);
    process.exit(1);
  }
  return value;
}

const here = dirname(fileURLToPath(import.meta.url));
const seed = JSON.parse(readFileSync(join(here, 'orders.json'), 'utf8')) as SeedFile;

requireEnv('GOOGLE_APPLICATION_CREDENTIALS');
const merchantEmail = requireEnv('SEED_MERCHANT_EMAIL');
const merchantPassword = requireEnv('SEED_MERCHANT_PASSWORD');
const adminEmail = requireEnv('SEED_ADMIN_EMAIL');
const adminPassword = requireEnv('SEED_ADMIN_PASSWORD');
const reset = process.argv.includes('--reset');

initializeApp({ credential: applicationDefault() });
const auth = getAuth();
const db = getFirestore();

const ts = (iso: string) => Timestamp.fromDate(new Date(iso));

/** Creates the account if it is missing, otherwise updates it, then sets its custom claims. */
async function upsertUser(
  email: string,
  password: string,
  displayName: string,
  claims: Record<string, string>,
): Promise<string> {
  let uid: string;
  try {
    const existing = await auth.getUserByEmail(email);
    await auth.updateUser(existing.uid, { password, displayName, emailVerified: true });
    uid = existing.uid;
  } catch (error) {
    if ((error as { code?: string }).code !== 'auth/user-not-found') throw error;
    const created = await auth.createUser({ email, password, displayName, emailVerified: true });
    uid = created.uid;
  }
  await auth.setCustomUserClaims(uid, claims);
  return uid;
}

async function main(): Promise<void> {
  const merchant = seed.merchant;

  const merchantUid = await upsertUser(merchantEmail, merchantPassword, merchant.name, {
    role: 'merchant',
    merchantId: merchant.id,
  });
  const adminUid = await upsertUser(adminEmail, adminPassword, 'Demo Admin', { role: 'admin' });
  console.log(`Accounts ready: merchant ${merchantUid}, admin ${adminUid}`);

  if (reset) {
    for (const order of seed.orders) {
      await db.recursiveDelete(db.collection(`orders/${order.id}/events`));
    }
    await db.recursiveDelete(db.collection(`users/${merchantUid}/notifications`));
    console.log('Reset: removed status events and notifications from earlier tests');
  }

  const writer = db.bulkWriter();

  writer.set(db.doc(`users/${merchantUid}`), {
    email: merchantEmail,
    name: merchant.name,
    role: 'merchant',
    merchantId: merchant.id,
    merchantCode: merchant.code,
    logoUrl: null,
  });
  writer.set(db.doc(`users/${adminUid}`), {
    email: adminEmail,
    name: 'Demo Admin',
    role: 'admin',
    merchantId: null,
    merchantCode: null,
    logoUrl: null,
  });

  let remarkCount = 0;
  for (const order of seed.orders) {
    writer.set(db.doc(`orders/${order.id}`), {
      merchantId: merchant.id,
      status: order.status,
      updatedAt: ts(order.updatedAt),
      updatedBy: 'seed',
    });
    for (const remark of order.remarks) {
      writer.set(db.doc(`orders/${order.id}/remarks/${remark.id}`), {
        text: remark.text,
        tags: remark.tags,
        authorUid: remark.authorKind === 'merchant' ? merchantUid : adminUid,
        authorName: remark.authorName,
        createdAt: ts(remark.createdAt),
        readBy: Array.from({ length: remark.readByCount }, (_, i) => `seed-reader-${i + 1}`),
      });
      remarkCount++;
    }
  }

  await writer.close();
  console.log(`Seeded ${seed.orders.length} orders and ${remarkCount} remarks for ${merchant.code}`);
  console.log('Sign out and back in on the phone so the app picks up the new claims.');
}

main().catch((error) => {
  console.error('Seeding failed:', error);
  process.exit(1);
});
