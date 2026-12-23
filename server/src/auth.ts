import type { NextFunction, Request, Response } from "express";
import { ApiError } from "./errors.js";

declare global {
  namespace Express {
    interface Request {
      authenticatedUid?: string;
    }
  }
}

export interface TokenVerifier {
  verifyIdToken(token: string): Promise<{ uid: string }>;
}

export function authenticatedUid(request: Request): string {
  if (!request.authenticatedUid) {
    throw new ApiError(401, "unauthenticated", "A Firebase ID token is required");
  }
  return request.authenticatedUid;
}

export function requireAuth(verifier: TokenVerifier) {
  return async (
    request: Request,
    _response: Response,
    next: NextFunction,
  ): Promise<void> => {
    const authorization = request.header("authorization");
    const match = authorization?.match(/^Bearer\s+(\S+)$/i);
    if (!match) {
      next(new ApiError(401, "unauthenticated", "A Firebase ID token is required"));
      return;
    }

    try {
      const decoded = await verifier.verifyIdToken(match[1]);
      if (!decoded.uid) {
        throw new Error("Verified token did not include a uid");
      }
      request.authenticatedUid = decoded.uid;
      next();
    } catch {
      next(new ApiError(401, "unauthenticated", "The Firebase ID token is invalid"));
    }
  };
}
