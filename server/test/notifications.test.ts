import assert from "node:assert/strict";
import { describe, it } from "node:test";
import request from "supertest";
import { createApp } from "../src/app.js";
import {
  FirebasePushNotifier,
  type DevicePushSender,
} from "../src/notifications/push_notifier.js";
import { FakeSyncRepository } from "./fakes.js";

class FakePushSender implements DevicePushSender {
  calls: Array<{ tokens: string[]; message: { title: string; body: string; route: string } }> = [];
  invalidTokens: string[] = [];
  fail = false;

  async send(
    tokens: string[],
    message: { title: string; body: string; route: string },
  ): Promise<string[]> {
    this.calls.push({ tokens, message });
    if (this.fail) throw new Error("FCM is unavailable");
    return this.invalidTokens;
  }
}

describe("server-generated push notifications", () => {
  it("excludes the source device and never reads another account's tokens", async () => {
    const repository = new FakeSyncRepository();
    await repository.registerDeviceToken("user-a", "source-token", "device-a");
    await repository.registerDeviceToken("user-a", "target-token", "device-b");
    await repository.registerDeviceToken("user-b", "other-user-token", "device-c");
    const sender = new FakePushSender();
    sender.invalidTokens = ["target-token"];
    const notifier = new FirebasePushNotifier(repository, sender);

    await notifier.notify("user-a", new Set(["device-a"]));

    assert.deepEqual(sender.calls, [
      {
        tokens: ["target-token"],
        message: {
          title: "Proffer updated",
          body: "Your data has been synced on another device",
          route: "/overview",
        },
      },
    ]);
    assert.deepEqual(await repository.getDeviceTokens("user-a"), [
      { token: "source-token", deviceId: "device-a" },
    ]);
    assert.deepEqual(await repository.getDeviceTokens("user-b"), [
      { token: "other-user-token", deviceId: "device-c" },
    ]);
  });

  it("does not fail a successful sync push when FCM is unavailable", async () => {
    const repository = new FakeSyncRepository();
    const sender = new FakePushSender();
    sender.fail = true;
    const notifier = new FirebasePushNotifier(repository, sender);
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
      notifier,
    });

    const response = await request(app)
      .post("/api/v1/sync/push")
      .set("Authorization", "Bearer valid")
      .send({
        mutations: [
          {
            mutationId: "mutation-1",
            entityType: "contacts",
            entityId: "contact-1",
            operation: "upsert",
            payload: {
              id: "contact-1",
              type: "lead",
              name: "A. Example",
              created_at: "2026-01-01T00:00:00.000",
              updated_at: "2026-01-01T00:00:00.000",
            },
            baseRevision: 0,
            clientUpdatedAt: "2026-01-01T00:00:00.000Z",
            sourceDeviceId: "device-a",
          },
        ],
      });

    assert.equal(response.status, 200);
    assert.deepEqual(response.body.acceptedMutationIds, ["mutation-1"]);
  });
});
