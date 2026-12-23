export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export function errorHandler(
  error: unknown,
  _request: import("express").Request,
  response: import("express").Response,
  _next: import("express").NextFunction,
): void {
  if (error instanceof ApiError) {
    response.status(error.status).json({
      error: { code: error.code, message: error.message },
    });
    return;
  }

  if (errorType(error) === "entity.too.large") {
    response.status(413).json({
      error: { code: "payload_too_large", message: "Request body is too large" },
    });
    return;
  }

  if (errorType(error) === "encoding.unsupported") {
    response.status(415).json({
      error: { code: "unsupported_encoding", message: "Request encoding is unsupported" },
    });
    return;
  }

  if (errorType(error) === "entity.parse.failed") {
    response.status(400).json({
      error: { code: "invalid_json", message: "Request body must be valid JSON" },
    });
    return;
  }

  console.error("Unhandled API error", error);
  response.status(500).json({
    error: { code: "internal", message: "An unexpected server error occurred" },
  });
}

function errorType(error: unknown): string | undefined {
  return (
    typeof error === "object" &&
    error !== null &&
    "type" in error &&
    typeof error.type === "string"
  )
    ? error.type
    : undefined;
}
