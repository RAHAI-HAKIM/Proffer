import { createHash, randomUUID } from "node:crypto";
import {
  FieldPath,
  FieldValue,
  Timestamp,
  type Firestore,
  type QueryDocumentSnapshot,
} from "firebase-admin/firestore";
import { ApiError } from "../errors.js";
import type { SyncRepository } from "./sync_repository.js";
import {
  entityRevisionKey,
  entityTypes,
  intakeLeadSchema,
  type EntityType,
  type IntakeLeadInput,
  type IntakeLeadResult,
  type PushResult,
  type StoredChange,
  type SyncMutation,
} from "./types.js";

const pullPageSize = 100;
const legacyMigrationBatchSize = 200;
const legacyMigrationOrder: readonly EntityType[] = [
  "contacts",
  "quotes",
  "projects",
  "followUps",
  "payments",
];

export class FirestoreSyncRepository implements SyncRepository {
  constructor(private readonly firestore: Firestore) {}

  async getServerRevision(uid: string): Promise<number> {
    await this._migrateLegacyEntities(uid);
    const snapshot = await this._revisionDocument(uid).get();
    return snapshot.data()?.revision ?? 0;
  }

  async getChanges(uid: string, since: number) {
    await this._migrateLegacyEntities(uid);
    return this.firestore.runTransaction(async (transaction) => {
      const revisionRef = this._revisionDocument(uid);
      const queries = entityTypes.map((entityType) =>
        this._entityCollection(uid, entityType)
          .where("revision", ">", since)
          .orderBy("revision")
          .limit(pullPageSize),
      );
      const [revisionSnapshot, ...changeSnapshots] = await Promise.all([
        transaction.get(revisionRef),
        ...queries.map((query) => transaction.get(query)),
      ]);
      const allChanges = changeSnapshots.flatMap((snapshot, index) =>
        snapshot.docs.map((document) => {
          const data = document.data();
          const deleted = data.deleted === true;
          return {
            entityType: entityTypes[index],
            entityId: document.id,
            operation: deleted ? "delete" : "upsert",
            payload: deleted
              ? { id: document.id }
              : payloadFromDocument(data, document.id),
            revision: data.revision as number,
            updatedAt: (data.updatedAt as Timestamp).toDate().toISOString(),
          } satisfies StoredChange;
        }),
      );
      allChanges.sort((left, right) => left.revision - right.revision);
      const changes = allChanges.slice(0, pullPageSize);
      const hasMore =
        allChanges.length > pullPageSize ||
        changeSnapshots.some((snapshot) => snapshot.size === pullPageSize);
      const currentRevision = revisionSnapshot.data()?.revision ?? 0;
      return {
        changes,
        serverRevision: hasMore
          ? (changes.at(-1)?.revision ?? since)
          : currentRevision,
        hasMore,
      };
    });
  }

  async applyMutations(
    uid: string,
    mutations: SyncMutation[],
  ): Promise<PushResult> {
    const now = Timestamp.now();
    return this.firestore.runTransaction(async (transaction) => {
      const revisionRef = this._revisionDocument(uid);
      const mutationRefs = mutations.map((mutation) =>
        this._mutationCollection(uid).doc(mutation.mutationId),
      );
      const mutationFingerprints = mutations.map(mutationFingerprint);
      const entityRefs = mutations.map((mutation) =>
        this._entityCollection(uid, mutation.entityType).doc(mutation.entityId),
      );
      const allReferences = referenceDocumentIds(mutations);
      const referenceChecks = allReferences.map(
        ({ entityType, entityId }) =>
          this._entityCollection(uid, entityType).doc(entityId),
      );
      const snapshots = await transaction.getAll(
        revisionRef,
        ...mutationRefs,
        ...entityRefs,
        ...referenceChecks,
      );
      const initialRevision = snapshots[0].data()?.revision ?? 0;
      const mutationSnapshots = snapshots.slice(1, 1 + mutations.length);
      const entitySnapshots = snapshots.slice(
        1 + mutations.length,
        1 + mutations.length * 2,
      );
      const newMutations = mutations.filter(
        (_mutation, index) => !mutationSnapshots[index].exists,
      );
      const latestNewMutationByEntity = new Map<string, SyncMutation>();
      mutations.forEach((mutation, index) => {
        if (!mutationSnapshots[index].exists) {
          latestNewMutationByEntity.set(
            entityRevisionKey(mutation.entityType, mutation.entityId),
            mutation,
          );
        }
      });
      const createdInBatch = new Set(
        [...latestNewMutationByEntity.entries()]
          .filter(([, mutation]) => mutation.operation === "upsert")
          .map(([key]) => key),
      );
      const references = referenceDocumentIds(newMutations);
      const referenceSnapshotByKey = new Map(
        allReferences.map((reference, index) => [
          entityRevisionKey(reference.entityType, reference.entityId),
          snapshots[1 + mutations.length * 2 + index],
        ]),
      );
      for (const reference of references) {
        const referenceSnapshot = referenceSnapshotByKey.get(
          entityRevisionKey(reference.entityType, reference.entityId),
        );
        const referenceData = referenceSnapshot?.data();
        if (
          (!referenceSnapshot?.exists || referenceData?.deleted) &&
          !createdInBatch.has(entityRevisionKey(reference.entityType, reference.entityId))
        ) {
          throw new ApiError(
            400,
            "invalid_reference",
            `Referenced ${reference.entityType} entity does not exist for this account`,
          );
        }
      }

      let serverRevision = initialRevision;
      const acceptedMutationIds: string[] = [];
      const newMutationIds: string[] = [];
      const entityRevisions: Record<string, number> = {};
      for (let index = 0; index < mutations.length; index++) {
        const mutation = mutations[index];
        const existingMutation = mutationSnapshots[index].data();
        const key = entityRevisionKey(mutation.entityType, mutation.entityId);
        if (existingMutation) {
          if (existingMutation.fingerprint !== mutationFingerprints[index]) {
            throw new ApiError(
              409,
              "mutation_id_reused",
              "A mutationId cannot be reused for different mutation data",
            );
          }
          const revision =
            (entitySnapshots[index].data()?.revision as number | undefined) ??
            (existingMutation.revision as number);
          acceptedMutationIds.push(mutation.mutationId);
          entityRevisions[key] = revision;
          continue;
        }

        serverRevision++;
        acceptedMutationIds.push(mutation.mutationId);
        newMutationIds.push(mutation.mutationId);
        entityRevisions[key] = serverRevision;
        const entityRef = entityRefs[index];
        transaction.set(entityRef, {
          ...mutation.payload,
          id: mutation.entityId,
          deleted: mutation.operation === "delete",
          deletedAt:
            mutation.operation === "delete" ? now : FieldValue.delete(),
          revision: serverRevision,
          updatedAt: now,
          sourceDeviceId: mutation.sourceDeviceId,
          clientUpdatedAt: Timestamp.fromDate(new Date(mutation.clientUpdatedAt)),
        });
        transaction.set(mutationRefs[index], {
          entityType: mutation.entityType,
          entityId: mutation.entityId,
          fingerprint: mutationFingerprints[index],
          revision: serverRevision,
          updatedAt: now,
        });
      }

      if (serverRevision !== initialRevision) {
        transaction.set(revisionRef, {
          revision: serverRevision,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }
      return {
        acceptedMutationIds,
        newMutationIds,
        serverRevision,
        updatedAt: now.toDate().toISOString(),
        entityRevisions,
      };
    });
  }

  async registerDeviceToken(
    uid: string,
    token: string,
    deviceId: string,
  ): Promise<void> {
    await this._deviceTokenCollection(uid).doc(tokenHash(token)).set({
      token,
      deviceId,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }

  async removeDeviceToken(uid: string, token: string): Promise<void> {
    await this._deviceTokenCollection(uid).doc(tokenHash(token)).delete();
  }

  async getDeviceTokens(
    uid: string,
  ): Promise<Array<{ token: string; deviceId: string }>> {
    const snapshot = await this._deviceTokenCollection(uid).get();
    return snapshot.docs.flatMap((document) => {
      const data = document.data();
      return typeof data.token === "string" && typeof data.deviceId === "string"
        ? [{ token: data.token, deviceId: data.deviceId }]
        : [];
    });
  }

  async rotateIntakeLink(uid: string, token: string): Promise<void> {
    const tokenDigest = tokenHash(token);
    const linkRef = this._intakeLinkDocument(uid);
    const tokenRef = this._intakeTokenCollection().doc(tokenDigest);
    await this.firestore.runTransaction(async (transaction) => {
      const [linkSnapshot, tokenSnapshot] = await transaction.getAll(
        linkRef,
        tokenRef,
      );
      const currentTokenHash = linkSnapshot.data()?.tokenHash;
      if (tokenSnapshot.exists && tokenSnapshot.data()?.uid !== uid) {
        throw new ApiError(
          409,
          "intake_link_conflict",
          "Could not create an intake link",
        );
      }
      if (
        typeof currentTokenHash === "string" &&
        currentTokenHash !== tokenDigest
      ) {
        transaction.delete(this._intakeTokenCollection().doc(currentTokenHash));
      }
      transaction.set(tokenRef, {
        uid,
        createdAt: FieldValue.serverTimestamp(),
      });
      transaction.set(linkRef, {
        tokenHash: tokenDigest,
        updatedAt: FieldValue.serverTimestamp(),
      });
    });
  }

  async revokeIntakeLink(uid: string): Promise<void> {
    const linkRef = this._intakeLinkDocument(uid);
    await this.firestore.runTransaction(async (transaction) => {
      const linkSnapshot = await transaction.get(linkRef);
      const tokenDigest = linkSnapshot.data()?.tokenHash;
      if (!linkSnapshot.exists || typeof tokenDigest !== "string") return;
      transaction.delete(this._intakeTokenCollection().doc(tokenDigest));
      transaction.delete(linkRef);
    });
  }

  async getIntakeLinkOwner(token: string): Promise<string | undefined> {
    const snapshot = await this._intakeTokenCollection()
      .doc(tokenHash(token))
      .get();
    const uid = snapshot.data()?.uid;
    return typeof uid === "string" && uid.length > 0 ? uid : undefined;
  }

  async createIntakeLead(
    uid: string,
    submissionId: string,
    input: IntakeLeadInput,
  ): Promise<IntakeLeadResult> {
    const now = Timestamp.now();
    const timestamp = now.toDate().toISOString();
    const lead = intakeLeadSchema.parse({
      id: randomUUID(),
      type: "lead",
      name: input.name,
      company: null,
      email: input.email,
      phone: input.phone,
      service: input.service,
      budget_cents: null,
      stage: "newLead",
      planned_status: null,
      notes: input.note ?? null,
      created_at: timestamp,
      updated_at: timestamp,
    });
    const fingerprint = createHash("sha256")
      .update(
        stableStringify({
          name: input.name,
          email: input.email,
          phone: input.phone,
          service: input.service,
          note: input.note ?? null,
        }),
      )
      .digest("hex");
    const submissionRef = this._intakeSubmissionCollection(uid).doc(
      tokenHash(submissionId),
    );
    const revisionRef = this._revisionDocument(uid);
    const leadRef = this._entityCollection(uid, "contacts").doc(lead.id);

    return this.firestore.runTransaction(async (transaction) => {
      const [submissionSnapshot, revisionSnapshot] = await transaction.getAll(
        submissionRef,
        revisionRef,
      );
      if (submissionSnapshot.exists) {
        const submission = submissionSnapshot.data();
        if (submission?.fingerprint !== fingerprint) {
          throw new ApiError(
            409,
            "submission_id_reused",
            "A submissionId cannot be reused for different lead data",
          );
        }
        const existingLead = intakeLeadSchema.parse(submission.lead);
        const revision = submission.revision;
        if (
          typeof revision !== "number" ||
          !Number.isSafeInteger(revision) ||
          revision < 1
        ) {
          throw new Error("Stored intake submission has an invalid revision");
        }
        return {
          lead: existingLead,
          revision,
          created: false,
        };
      }

      const currentRevision = revisionSnapshot.data()?.revision ?? 0;
      if (
        typeof currentRevision !== "number" ||
        !Number.isSafeInteger(currentRevision) ||
        currentRevision < 0
      ) {
        throw new Error("Stored server revision is invalid");
      }
      const revision = currentRevision + 1;
      transaction.create(leadRef, {
        ...lead,
        revision,
        updatedAt: now,
        sourceDeviceId: "intake",
        clientUpdatedAt: now,
      });
      transaction.create(submissionRef, {
        fingerprint,
        lead,
        revision,
        createdAt: now,
      });
      transaction.set(revisionRef, {
        revision,
        updatedAt: FieldValue.serverTimestamp(),
      });
      return { lead, revision, created: true };
    });
  }

  private _userDocument(uid: string) {
    return this.firestore.collection("users").doc(uid);
  }

  private _intakeLinkDocument(uid: string) {
    return this._userDocument(uid).collection("metadata").doc("intakeLink");
  }

  private _intakeSubmissionCollection(uid: string) {
    return this._userDocument(uid).collection("intakeSubmissions");
  }

  private _intakeTokenCollection() {
    return this.firestore.collection("intakeLinkTokens");
  }

  private _revisionDocument(uid: string) {
    return this._userDocument(uid).collection("metadata").doc("sync");
  }

  private _entityCollection(uid: string, entityType: EntityType) {
    return this._userDocument(uid).collection(entityType);
  }

  private _legacyMigrationDocument(uid: string) {
    return this._userDocument(uid).collection("metadata").doc("legacyMigration");
  }

  private async _migrateLegacyEntities(uid: string): Promise<void> {
    const migration = this._legacyMigrationDocument(uid);
    if ((await migration.get()).exists) return;

    for (const entityType of legacyMigrationOrder) {
      let lastDocument: QueryDocumentSnapshot | undefined;
      while (true) {
        let query = this._entityCollection(uid, entityType)
          .orderBy(FieldPath.documentId())
          .limit(legacyMigrationBatchSize);
        if (lastDocument) query = query.startAfter(lastDocument);
        const page = await query.get();
        if (page.empty) break;
        const legacyDocuments = page.docs.filter(
          (document) => !Number.isInteger(document.data().revision),
        );
        for (
          let offset = 0;
          offset < legacyDocuments.length;
          offset += legacyMigrationBatchSize
        ) {
          const batch = legacyDocuments.slice(
            offset,
            offset + legacyMigrationBatchSize,
          );
          await this.firestore.runTransaction(async (transaction) => {
            const revisionRef = this._revisionDocument(uid);
            const snapshots = await transaction.getAll(
              revisionRef,
              ...batch.map((document) => document.ref),
            );
            let revision = snapshots[0].data()?.revision ?? 0;
            const now = Timestamp.now();
            for (const [index, document] of batch.entries()) {
              const data = snapshots[index + 1].data();
              if (!data || Number.isInteger(data.revision)) continue;
              revision++;
              transaction.set(
                document.ref,
                {
                  id: document.id,
                  revision,
                  updatedAt:
                    data.updatedAt instanceof Timestamp ? data.updatedAt : now,
                },
                { merge: true },
              );
            }
            if (revision !== (snapshots[0].data()?.revision ?? 0)) {
              transaction.set(revisionRef, {
                revision,
                updatedAt: FieldValue.serverTimestamp(),
              });
            }
          });
        }
        lastDocument = page.docs.at(-1);
        if (page.size < legacyMigrationBatchSize) break;
      }
    }
    await migration.set({
      migratedAt: FieldValue.serverTimestamp(),
    });
  }

  private _mutationCollection(uid: string) {
    return this._userDocument(uid).collection("syncMutations");
  }

  private _deviceTokenCollection(uid: string) {
    return this._userDocument(uid).collection("deviceTokens");
  }
}

function tokenHash(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

function mutationFingerprint(mutation: SyncMutation): string {
  return createHash("sha256")
    .update(
      stableStringify({
        entityType: mutation.entityType,
        entityId: mutation.entityId,
        operation: mutation.operation,
        payload: mutation.payload,
        baseRevision: mutation.baseRevision,
        clientUpdatedAt: mutation.clientUpdatedAt,
        sourceDeviceId: mutation.sourceDeviceId,
      }),
    )
    .digest("hex");
}

function stableStringify(value: unknown): string {
  if (Array.isArray(value)) {
    return `[${value.map(stableStringify).join(",")}]`;
  }
  if (value !== null && typeof value === "object") {
    const entries = Object.entries(value).sort(([left], [right]) =>
      left < right ? -1 : left > right ? 1 : 0,
    );
    return `{${entries
      .map(([key, child]) => `${JSON.stringify(key)}:${stableStringify(child)}`)
      .join(",")}}`;
  }
  const serialized = JSON.stringify(value);
  if (serialized === undefined) {
    throw new TypeError("Mutation contains a non-JSON value");
  }
  return serialized;
}

function referenceDocumentIds(
  mutations: SyncMutation[],
): Array<{ entityType: EntityType; entityId: string }> {
  const references: Array<{ entityType: EntityType; entityId: string }> = [];
  const seen = new Set<string>();
  for (const mutation of mutations) {
    if (mutation.operation !== "upsert") continue;
    const payload = mutation.payload;
    const referenced: Array<{ entityType: EntityType; entityId: string }> = [];
    const contactId = payload.contact_id;
    if (
      (mutation.entityType === "followUps" ||
        mutation.entityType === "quotes" ||
        mutation.entityType === "projects") &&
      typeof contactId === "string"
    ) {
      referenced.push({ entityType: "contacts", entityId: contactId });
    }
    const quoteId = payload.quote_id;
    if (mutation.entityType === "projects" && typeof quoteId === "string") {
      referenced.push({ entityType: "quotes", entityId: quoteId });
    }
    const projectId = payload.project_id;
    if (mutation.entityType === "payments" && typeof projectId === "string") {
      referenced.push({ entityType: "projects", entityId: projectId });
    }
    for (const reference of referenced) {
      const key = entityRevisionKey(reference.entityType, reference.entityId);
      if (seen.has(key)) continue;
      seen.add(key);
      references.push(reference);
    }
  }
  return references;
}

function payloadFromDocument(
  data: Record<string, unknown>,
  documentId: string,
): Record<string, unknown> {
  const payload: Record<string, unknown> = { ...data, id: documentId };
  for (const key of [
    "revision",
    "updatedAt",
    "deleted",
    "deletedAt",
    "sourceDeviceId",
    "clientUpdatedAt",
  ]) {
    delete payload[key];
  }
  return payload;
}
