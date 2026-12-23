import assert from "node:assert/strict";
import { describe, it } from "node:test";
import request from "supertest";
import { createApp } from "../src/app.js";
import { FakeSyncRepository } from "./fakes.js";

describe("Firebase authentication middleware", () => {
  it("derives the caller uid from a verified bearer token", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: {
        verifyIdToken: async (token) => {
          assert.equal(token, "valid-token");
          return { uid: "verified-user" };
        },
      },
      repository,
    });

    const response = await request(app)
      .get("/api/v1/users/me")
      .set("Authorization", "Bearer valid-token");

    assert.equal(response.status, 200);
    assert.deepEqual(response.body, { uid: "verified-user", serverRevision: 0 });
  });

  it("rejects missing and invalid bearer tokens consistently", async () => {
    const app = createApp({
      verifier: {
        verifyIdToken: async () => {
          throw new Error("invalid token");
        },
      },
      repository: new FakeSyncRepository(),
    });

    const missing = await request(app).get("/api/v1/users/me");
    const invalid = await request(app)
      .get("/api/v1/users/me")
      .set("Authorization", "Bearer invalid-token");

    for (const response of [missing, invalid]) {
      assert.equal(response.status, 401);
      assert.equal(response.body.error.code, "unauthenticated");
    }
  });

  it("does not accept a user ID supplied by the caller", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
    });

    const response = await request(app)
      .post("/api/v1/sync/push")
      .set("Authorization", "Bearer valid-token")
      .send({ uid: "user-b", mutations: [] });

    assert.equal(response.status, 400);
    assert.equal(repository.pushed.length, 0);
  });

  it("uses the verified uid for sync reads and writes", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: {
        verifyIdToken: async (token) => ({
          uid: token === "account-a-token" ? "user-a" : "user-b",
        }),
      },
      repository,
    });

    const pull = await request(app)
      .get("/api/v1/sync?since=0&uid=user-b")
      .set("Authorization", "Bearer account-a-token");
    const push = await request(app)
      .post("/api/v1/sync/push")
      .set("Authorization", "Bearer account-a-token")
      .send({
        mutations: [
          {
            mutationId: "mutation-a",
            entityType: "contacts",
            entityId: "contact-a",
            operation: "upsert",
            payload: {
              id: "contact-a",
              type: "lead",
              name: "A. Example",
              created_at: "2026-01-01T00:00:00",
              updated_at: "2026-01-01T00:00:00",
            },
            baseRevision: 0,
            clientUpdatedAt: "2026-01-01T00:00:00Z",
            sourceDeviceId: "device-a",
          },
        ],
      });

    assert.equal(pull.status, 200);
    assert.equal(push.status, 200);
    assert.deepEqual(repository.readUsers, ["user-a"]);
    assert.equal(repository.pushed[0].uid, "user-a");
  });

  it("rejects a payload whose ID differs from the mutation entity ID", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
    });

    const response = await request(app)
      .post("/api/v1/sync/push")
      .set("Authorization", "Bearer valid")
      .send({
        mutations: [
          {
            mutationId: "mutation-a",
            entityType: "contacts",
            entityId: "contact-a",
            operation: "upsert",
            payload: {
              id: "contact-b",
              type: "lead",
              name: "A. Example",
              created_at: "2026-01-01T00:00:00",
              updated_at: "2026-01-01T00:00:00",
            },
            baseRevision: 0,
            clientUpdatedAt: "2026-01-01T00:00:00Z",
            sourceDeviceId: "device-a",
          },
        ],
      });

    assert.equal(response.status, 400);
    assert.equal(repository.pushed.length, 0);
  });

  it("isolates the same entity ID between authenticated accounts", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: {
        verifyIdToken: async (token) => ({
          uid: token === "account-a-token" ? "user-a" : "user-b",
        }),
      },
      repository,
    });
    const pushContact = (token: string, mutationId: string, name: string) =>
      request(app)
        .post("/api/v1/sync/push")
        .set("Authorization", `Bearer ${token}`)
        .send({
          mutations: [
            {
              mutationId,
              entityType: "contacts",
              entityId: "shared-contact-id",
              operation: "upsert",
              payload: {
                id: "shared-contact-id",
                type: "lead",
                name,
                created_at: "2026-01-01T00:00:00",
                updated_at: "2026-01-01T00:00:00",
              },
              baseRevision: 0,
              clientUpdatedAt: "2026-01-01T00:00:00Z",
              sourceDeviceId: "device-a",
            },
          ],
        });

    assert.equal(
      (await pushContact("account-a-token", "mutation-a", "Account A")).status,
      200,
    );
    const accountB = await request(app)
      .get("/api/v1/sync?since=0")
      .set("Authorization", "Bearer account-b-token");
    assert.deepEqual(accountB.body.changes, []);

    assert.equal(
      (await pushContact("account-b-token", "mutation-b", "Account B")).status,
      200,
    );
    const accountA = await request(app)
      .get("/api/v1/sync?since=0")
      .set("Authorization", "Bearer account-a-token");
    assert.equal(accountA.body.changes[0].payload.name, "Account A");
  });

  it("acknowledges an idempotent replay without a second notification", async () => {
    const repository = new FakeSyncRepository();
    let notificationCount = 0;
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
      notifier: {
        notify: async () => {
          notificationCount++;
        },
      },
    });
    const mutation = {
      mutationId: "stable-mutation",
      entityType: "contacts",
      entityId: "contact-a",
      operation: "upsert",
      payload: {
        id: "contact-a",
        type: "lead",
        name: "A. Example",
        created_at: "2026-01-01T00:00:00",
        updated_at: "2026-01-01T00:00:00",
      },
      baseRevision: 0,
      clientUpdatedAt: "2026-01-01T00:00:00Z",
      sourceDeviceId: "device-a",
    };
    const push = () =>
      request(app)
        .post("/api/v1/sync/push")
        .set("Authorization", "Bearer valid")
        .send({ mutations: [mutation] });

    const first = await push();
    const replay = await push();

    assert.equal(first.status, 200);
    assert.equal(replay.status, 200);
    assert.equal(first.body.serverRevision, 1);
    assert.equal(replay.body.serverRevision, 1);
    assert.equal(notificationCount, 1);
  });
});
