import type { SyncRepository } from "../src/sync/sync_repository.js";
import type {
  PushResult,
  StoredChange,
  SyncMutation,
} from "../src/sync/types.js";

export class FakeSyncRepository implements SyncRepository {
  readonly tokens = new Map<string, Map<string, string>>();
  readonly pushed: Array<{ uid: string; mutations: SyncMutation[] }> = [];
  readonly readUsers: string[] = [];
  private readonly entitiesByUser = new Map<string, Map<string, StoredChange>>();
  private readonly mutationRevisions = new Map<string, Map<string, number>>();
  private readonly revisions = new Map<string, number>();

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
}
