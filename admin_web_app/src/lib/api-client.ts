import "server-only";

export class ApiError extends Error {
  status: number;
  body: unknown;
  constructor(status: number, body: unknown) {
    super(`API error ${status}: ${JSON.stringify(body)}`);
    this.name = "ApiError";
    this.status = status;
    this.body = body;
  }
}

/**
 * Minimal server-side API client wrapper for the FastAPI backend.
 * No auth/cookie logic yet — that will be layered on in a later step.
 */
export async function apiFetch<T>(
  path: string,
  options?: RequestInit
): Promise<T> {
  const baseUrl = process.env.BACKEND_API_URL;

  if (!baseUrl) {
    throw new Error(
      "BACKEND_API_URL is not defined. Check your .env.local file."
    );
  }

  const isFormData = options?.body instanceof FormData;

  const headers: HeadersInit = {
    ...(isFormData ? {} : { "Content-Type": "application/json" }),
    ...options?.headers,
  };

  const response = await fetch(`${baseUrl}${path}`, {
    ...options,
    headers,
  });

  if (!response.ok) {
    let errorBody: unknown;
    try {
      errorBody = await response.json();
    } catch {
      errorBody = await response.text();
    }

    throw new ApiError(response.status, errorBody);
  }

  return response.json() as Promise<T>;
}
