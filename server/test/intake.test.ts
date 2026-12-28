import assert from "node:assert/strict";
import { describe, it } from "node:test";
import request from "supertest";
import { createApp } from "../src/app.js";
import { FakeSyncRepository } from "./fakes.js";

describe("public lead intake", () => {
  it("creates one lead for a stable submission ID and returns it on replay", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
    });
    const link = await request(app)
      .post("/v1/intake-links")
      .set("Authorization", "Bearer valid")
      .expect(201);
    const submission = {
      shareToken: link.body.shareToken,
      submissionId: "submission-123",
      name: "Ada Example",
      email: "ada@example.com",
      phone: "+1 555 0100",
      service: "Website design",
      note: "Please call in the afternoon",
    };

    const first = await request(app)
      .post("/v1/intake")
      .send(submission)
      .expect(201);
    const replay = await request(app)
      .post("/v1/intake")
      .send(submission)
      .expect(200);

    assert.equal(first.body.duplicate, false);
    assert.equal(replay.body.duplicate, true);
    assert.deepEqual(replay.body.lead, first.body.lead);
    assert.equal(replay.body.revision, first.body.revision);
    assert.equal(
      (await repository.getChanges("user-a", 0)).changes.length,
      1,
    );
  });

  it("rejects an invalid share token and malformed lead data", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
    });
    const link = await request(app)
      .post("/v1/intake-links")
      .set("Authorization", "Bearer valid")
      .expect(201);
    const submission = {
      shareToken: link.body.shareToken,
      submissionId: "submission-456",
      name: "Ada Example",
      email: "not-an-email",
      phone: "+1 555 0100",
      service: "Website design",
    };

    await request(app)
      .post("/v1/intake")
      .send({
        ...submission,
        email: "ada@example.com",
        shareToken: "A".repeat(43),
      })
      .expect(401);
    await request(app).post("/v1/intake").send(submission).expect(400);
    assert.equal(
      (await repository.getChanges("user-a", 0)).changes.length,
      0,
    );
  });

  it("rejects reusing a submission ID with different data", async () => {
    const repository = new FakeSyncRepository();
    const app = createApp({
      verifier: { verifyIdToken: async () => ({ uid: "user-a" }) },
      repository,
    });
    const link = await request(app)
      .post("/v1/intake-links")
      .set("Authorization", "Bearer valid")
      .expect(201);
    const submission = {
      shareToken: link.body.shareToken,
      submissionId: "submission-789",
      name: "Ada Example",
      email: "ada@example.com",
      phone: "+1 555 0100",
      service: "Website design",
    };

    await request(app).post("/v1/intake").send(submission).expect(201);
    const response = await request(app)
      .post("/v1/intake")
      .send({ ...submission, email: "other@example.com" })
      .expect(409);

    assert.equal(response.body.error.code, "submission_id_reused");
    assert.equal(
      (await repository.getChanges("user-a", 0)).changes.length,
      1,
    );
  });
});
