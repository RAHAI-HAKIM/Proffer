import type { SyncRepository } from "../src/sync/sync_repository.js";
import { ApiError } from "../src/errors.js";
import type {
  IntakeLeadInput,
  IntakeLeadResult,
  PushResult,
  StoredChange,
  SyncMutation,
} from "../src/sync/types.js";

export class FakeSyncRepository implements SyncRepository {
  readonly tokens = new Map<string, Map<string, string>>();
  readonly pushed: Array<{ uid: string; mutations: SyncMutation[] }> = [];
  readonly readUsers: string[] = [];
  private readonly entitiesByUser = new Map<string, Map<string, StoredChange>>();
  private readonly intakeTokens = new Map<string, string>();
  private readonly intakeTokenByUser = new Map<string, string>();
  private readonly intakeSubmissions = new Map<
    string,
    Map<string, { fingerprint: string; result: IntakeLeadResult }>
  >();
  private readonly mutationRevisions = new Map<string, Map<string, number>>();
  private readonly revisions = new Map<string, number>();
  private intakeLeadSequence = 0;

  async getServerRevision(uid: string): Promise<number> {
    return this.revisions.get(uid) ?? 0;
  }

  async getChanges(
    uid: string,
    since: number,
  ): Promise<{ changes: StoredChange[]; serverRevision: number; hasMore: boolean }> {
    this.readUsers.push(uid);
    const serverRevision = this.revisions.get(uid) ?? 0;
    return {
      changes: [...(this.entitiesByUser.get(uid)?.values() ?? [])].filter(
        (change) => change.revision > since,
      ),
      serverRevision,
      hasMore: false,
    };
  }

  async applyMutations(uid: string, mutations: SyncMutation[]): Promise<PushResult> {
    this.pushed.push({ uid, mutations });
    const entities = this.entitiesByUser.get(uid) ?? new Map();
    const knownMutations = this.mutationRevisions.get(uid) ?? new Map();
    let serverRevision = this.revisions.get(uid) ?? 0;
    const acceptedMutationIds: string[] = [];
    const newMutationIds: string[] = [];
    const entityRevisions: Record<string, number> = {};
    for (const mutation of mutations) {
      const existingRevision = knownMutations.get(mutation.mutationId);
      if (existingRevision !== undefined) {
        acceptedMutationIds.push(mutation.mutationId);
        entityRevisions[`${mutation.entityType}:${mutation.entityId}`] =
          existingRevision;
        continue;
      }
      serverRevision++;
      acceptedMutationIds.push(mutation.mutationId);
      newMutationIds.push(mutation.mutationId);
      knownMutations.set(mutation.mutationId, serverRevision);
      const key = `${mutation.entityType}:${mutation.entityId}`;
      entityRevisions[key] = serverRevision;
      entities.set(key, {
        entityType: mutation.entityType,
        entityId: mutation.entityId,
        operation: mutation.operation,
        payload: mutation.payload,
        revision: serverRevision,
        updatedAt: new Date(0).toISOString(),
      });
    }
    this.entitiesByUser.set(uid, entities);
    this.mutationRevisions.set(uid, knownMutations);
    this.revisions.set(uid, serverRevision);
    return {
      acceptedMutationIds,
      newMutationIds,
      serverRevision,
      updatedAt: new Date(0).toISOString(),
      entityRevisions,
    };
  }

  async registerDeviceToken(
    uid: string,
    token: string,
    deviceId: string,
  ): Promise<void> {
    let userTokens = this.tokens.get(uid);
    if (!userTokens) {
      userTokens = new Map();
      this.tokens.set(uid, userTokens);
    }
    userTokens.set(token, deviceId);
  }

  async removeDeviceToken(uid: string, token: string): Promise<void> {
    this.tokens.get(uid)?.delete(token);
  }

  async getDeviceTokens(uid: string): Promise<Array<{ token: string; deviceId: string }>> {
    return [...(this.tokens.get(uid) ?? new Map()).entries()].map(
      ([token, deviceId]) => ({ token, deviceId }),
    );
  }

  async rotateIntakeLink(uid: string, token: string): Promise<void> {
    const previousToken = this.intakeTokenByUser.get(uid);
    if (previousToken) this.intakeTokens.delete(previousToken);
    this.intakeTokenByUser.set(uid, token);
    this.intakeTokens.set(token, uid);
  }

  async revokeIntakeLink(uid: string): Promise<void> {
    const token = this.intakeTokenByUser.get(uid);
    if (token) this.intakeTokens.delete(token);
    this.intakeTokenByUser.delete(uid);
  }

  async getIntakeLinkOwner(token: string): Promise<string | undefined> {
    return this.intakeTokens.get(token);
  }

  async createIntakeLead(
    uid: string,
    submissionId: string,
    input: IntakeLeadInput,
  ): Promise<IntakeLeadResult> {
    const submissions = this.intakeSubmissions.get(uid) ?? new Map();
    const fingerprint = JSON.stringify({
      name: input.name,
      email: input.email,
      phone: input.phone,
      service: input.service,
      note: input.note ?? null,
    });
    const existing = submissions.get(submissionId);
    if (existing) {
      if (existing.fingerprint !== fingerprint) {
        throw new ApiError(
          409,
          "submission_id_reused",
          "A submissionId cannot be reused for different lead data",
        );
      }
      return { ...existing.result, created: false };
    }

    const revision = (this.revisions.get(uid) ?? 0) + 1;
    const timestamp = new Date(0).toISOString();
    const lead = {
      id: `intake-lead-${++this.intakeLeadSequence}`,
      type: "lead" as const,
      name: input.name,
      company: null,
      email: input.email,
      phone: input.phone,
      service: input.service,
      budget_cents: null,
      stage: "newLead" as const,
      planned_status: null,
      notes: input.note ?? null,
      created_at: timestamp,
      updated_at: timestamp,
    };
    const result: IntakeLeadResult = { lead, revision, created: true };
    const entities = this.entitiesByUser.get(uid) ?? new Map();
    entities.set(`contacts:${lead.id}`, {
      entityType: "contacts",
      entityId: lead.id,
      operation: "upsert",
      payload: lead,
      revision,
      updatedAt: timestamp,
    });
    submissions.set(submissionId, { fingerprint, result });
    this.intakeSubmissions.set(uid, submissions);
    this.entitiesByUser.set(uid, entities);
    this.revisions.set(uid, revision);
    return result;
  }
}
