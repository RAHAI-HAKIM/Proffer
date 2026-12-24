import type { PushResult, StoredChange, SyncMutation } from "./types.js";

export interface SyncRepository {
  getServerRevision(uid: string): Promise<number>;
  getChanges(
    uid: string,
    since: number,
  ): Promise<{ changes: StoredChange[]; serverRevision: number; hasMore: boolean }>;
  applyMutations(uid: string, mutations: SyncMutation[]): Promise<PushResult>;
  registerDeviceToken(
    uid: string,
    token: string,
    deviceId: string,
  ): Promise<void>;
  removeDeviceToken(uid: string, token: string): Promise<void>;
  getDeviceTokens(
    uid: string,
  ): Promise<Array<{ token: string; deviceId: string }>>;
}
