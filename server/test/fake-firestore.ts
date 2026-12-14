/**
 * A tiny in-memory stand-in for the parts of the Admin Firestore API the
 * status function uses: collection/doc paths, equality `where`, `get`,
 * `delete` and `runTransaction` with `get`, `update` and `create`.
 *
 * Transaction writes are buffered and applied only when the callback
 * succeeds, so a thrown 404 or 409 leaves the data untouched, as it would in
 * Firestore.
 */
type Data = Record<string, unknown>;

let autoId = 0;

/** The fake database: documents keyed by their full path. */
export class FakeDb {
  readonly docs = new Map<string, Data>();
  transactions = 0;

  collection(path: string): FakeCollection {
    return new FakeCollection(this, path);
  }

  doc(path: string): FakeDocRef {
    return new FakeDocRef(this, path);
  }

  /** Documents directly inside [collectionPath]. */
  children(collectionPath: string): Array<[string, Data]> {
    const prefix = `${collectionPath}/`;
    return [...this.docs].filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'));
  }

  async runTransaction<T>(fn: (tx: FakeTransaction) => Promise<T>): Promise<T> {
    this.transactions += 1;
    const writes: Array<() => void> = [];
    const tx: FakeTransaction = {
      get: (target) => target.get() as never,
      update: (ref, data) => {
        writes.push(() => {
          const existing = this.docs.get(ref.path);
          if (!existing) throw new Error(`update of missing ${ref.path}`);
          this.docs.set(ref.path, { ...existing, ...data });
        });
        return tx;
      },
      create: (ref, data) => {
        writes.push(() => {
          if (this.docs.has(ref.path)) throw new Error(`create of existing ${ref.path}`);
          this.docs.set(ref.path, { ...data });
        });
        return tx;
      },
    };
    const result = await fn(tx);
    for (const write of writes) write();
    return result;
  }
}

/** The transaction surface the function uses. */
export interface FakeTransaction {
  get(target: FakeDocRef): Promise<FakeDocSnapshot>;
  get(target: FakeCollection): Promise<FakeQuerySnapshot>;
  update(ref: FakeDocRef, data: Data): FakeTransaction;
  create(ref: FakeDocRef, data: Data): FakeTransaction;
}

export class FakeCollection {
  constructor(
    private readonly db: FakeDb,
    readonly path: string,
    private readonly filters: ReadonlyArray<[string, unknown]> = [],
  ) {}

  doc(id: string = `auto${++autoId}`): FakeDocRef {
    return new FakeDocRef(this.db, `${this.path}/${id}`);
  }

  where(field: string, op: '==', value: unknown): FakeCollection {
    if (op !== '==') throw new Error(`unsupported operator ${op}`);
    return new FakeCollection(this.db, this.path, [...this.filters, [field, value]]);
  }

  async get(): Promise<FakeQuerySnapshot> {
    const docs = this.db
      .children(this.path)
      .filter(([, data]) => this.filters.every(([field, value]) => data[field] === value))
      .map(([path, data]) => new FakeDocSnapshot(new FakeDocRef(this.db, path), data));
    return { docs, empty: docs.length === 0, size: docs.length };
  }
}

export class FakeDocRef {
  constructor(
    private readonly db: FakeDb,
    readonly path: string,
  ) {}

  get id(): string {
    return this.path.slice(this.path.lastIndexOf('/') + 1);
  }

  collection(name: string): FakeCollection {
    return new FakeCollection(this.db, `${this.path}/${name}`);
  }

  async get(): Promise<FakeDocSnapshot> {
    return new FakeDocSnapshot(this, this.db.docs.get(this.path));
  }

  async delete(): Promise<void> {
    this.db.docs.delete(this.path);
  }
}

export class FakeDocSnapshot {
  constructor(
    readonly ref: FakeDocRef,
    private readonly value: Data | undefined,
  ) {}

  get id(): string {
    return this.ref.id;
  }

  get exists(): boolean {
    return this.value !== undefined;
  }

  get(field: string): unknown {
    return this.value?.[field];
  }

  data(): Data | undefined {
    return this.value;
  }
}

export interface FakeQuerySnapshot {
  docs: FakeDocSnapshot[];
  empty: boolean;
  size: number;
}
