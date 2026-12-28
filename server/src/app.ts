import { randomBytes } from "node:crypto";
import express, { type Express } from "express";
import {
  authenticatedUid,
  requireAuth,
  type TokenVerifier,
} from "./auth.js";
import { ApiError, errorHandler } from "./errors.js";
import type { SyncRepository } from "./sync/sync_repository.js";
import { intakeSubmissionSchema, pushBodySchema } from "./sync/types.js";
import type { PushNotifier } from "./notifications/push_notifier.js";
import { renderPublicIntakeForm } from "./intake/public_form.js";
import { z } from "zod";

interface AppDependencies {
  verifier: TokenVerifier;
  repository: SyncRepository;
  notifier?: PushNotifier;
}

const deviceTokenSchema = z.strictObject({
  token: z.string().min(1).max(4096),
  deviceId: z.string().min(1).max(128).regex(/^[^/]+$/),
});

export function createApp({
  verifier,
  repository,
  notifier,
}: AppDependencies): Express {
  const app = express();
  app.disable("x-powered-by");
  app.use(express.json({ limit: "1mb", strict: true }));
  app.post("/v1/intake", async (request, response, next) => {
    const input = intakeSubmissionSchema.safeParse(request.body);
    if (!input.success) {
      next(
        new ApiError(
          400,
          "invalid_request",
          input.error.issues.map((issue) => issue.message).join("; "),
        ),
      );
      return;
    }
    try {
      const uid = await repository.getIntakeLinkOwner(input.data.shareToken);
      if (!uid) {
        throw new ApiError(
          401,
          "invalid_intake_link",
          "The intake link is invalid or expired",
        );
      }
      const { shareToken: _shareToken, submissionId, ...lead } = input.data;
      const result = await repository.createIntakeLead(
        uid,
        submissionId,
        lead,
      );
      response.status(result.created ? 201 : 200).json({
        lead: result.lead,
        revision: result.revision,
        duplicate: !result.created,
      });
    } catch (error) {
      next(error);
    }
  });
  app.get("/v1/intake-form", (_request, response) => {
    const nonce = randomBytes(18).toString("base64url");
    response
      .set({
        "Cache-Control": "no-store",
        "Content-Security-Policy": [
          "default-src 'none'",
          "style-src 'unsafe-inline'",
          `script-src 'nonce-${nonce}'`,
          "connect-src 'self'",
          "form-action 'none'",
          "base-uri 'none'",
          "frame-ancestors 'none'",
        ].join("; "),
        "Referrer-Policy": "no-referrer",
        "X-Content-Type-Options": "nosniff",
        "X-Frame-Options": "DENY",
      })
      .type("html")
      .send(renderPublicIntakeForm(nonce));
  });
  app.use("/v1", requireAuth(verifier));
  app.post("/v1/intake-links", async (request, response, next) => {
    try {
      const token = randomBytes(32).toString("base64url");
      await repository.rotateIntakeLink(authenticatedUid(request), token);
      response.status(201).json({ shareToken: token });
    } catch (error) {
      next(error);
    }
  });
  app.delete("/v1/intake-links", async (request, response, next) => {
    try {
      await repository.revokeIntakeLink(authenticatedUid(request));
      response.status(204).end();
    } catch (error) {
      next(error);
    }
  });
  app.get("/v1/users/me", async (request, response, next) => {
    try {
      const uid = authenticatedUid(request);
      response.json({
        uid,
        serverRevision: await repository.getServerRevision(uid),
      });
    } catch (error) {
      next(error);
    }
  });
  app.get("/v1/sync", async (request, response, next) => {
    const since = z.coerce.number().int().nonnegative().safeParse(request.query.since ?? "0");
    if (!since.success) {
      next(new ApiError(400, "invalid_since", "since must be a non-negative integer"));
      return;
    }
    try {
      response.json(
        await repository.getChanges(
          authenticatedUid(request),
          since.data,
        ),
      );
    } catch (error) {
      next(error);
    }
  });
  app.post("/v1/sync/push", async (request, response, next) => {
    const body = pushBodySchema.safeParse(request.body);
    if (!body.success) {
      next(
        new ApiError(
          400,
          "invalid_request",
          body.error.issues.map((issue) => issue.message).join("; "),
        ),
      );
      return;
    }
    const mutationIds = body.data.mutations.map((mutation) => mutation.mutationId);
    if (new Set(mutationIds).size !== mutationIds.length) {
      next(
        new ApiError(
          400,
          "duplicate_mutation",
          "A push may contain each mutationId only once",
        ),
      );
      return;
    }
    try {
      const uid = authenticatedUid(request);
      const result = await repository.applyMutations(uid, body.data.mutations);
      if (result.newMutationIds.length > 0 && notifier) {
        try {
          await notifier.notify(
            uid,
            new Set(
              body.data.mutations
                .filter((mutation) =>
                  result.newMutationIds.includes(mutation.mutationId),
                )
                .map((mutation) => mutation.sourceDeviceId),
            ),
          );
        } catch (error) {
          console.error("Sync notification failed", error);
        }
      }
      response.json({
        acceptedMutationIds: result.acceptedMutationIds,
        serverRevision: result.serverRevision,
        updatedAt: result.updatedAt,
        entityRevisions: result.entityRevisions,
      });
    } catch (error) {
      next(error);
    }
  });
  app.post("/v1/device-tokens", async (request, response, next) => {
    const input = deviceTokenSchema.safeParse(request.body);
    if (!input.success) {
      next(new ApiError(400, "invalid_request", "token and deviceId are required"));
      return;
    }
    try {
      await repository.registerDeviceToken(
        authenticatedUid(request),
        input.data.token,
        input.data.deviceId,
      );
      response.status(204).end();
    } catch (error) {
      next(error);
    }
  });
  app.delete("/v1/device-tokens/:token", async (request, response, next) => {
    const token = z.string().min(1).max(4096).safeParse(request.params.token);
    if (!token.success) {
      next(new ApiError(400, "invalid_token", "A valid device token is required"));
      return;
    }
    try {
      await repository.removeDeviceToken(
        authenticatedUid(request),
        token.data,
      );
      response.status(204).end();
    } catch (error) {
      next(error);
    }
  });
  app.use((_request, _response, next) => {
    next(new ApiError(404, "not_found", "Route not found"));
  });
  app.use(errorHandler);
  return app;
}
