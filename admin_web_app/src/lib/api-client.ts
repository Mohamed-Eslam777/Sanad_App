import "server-only";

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
    let errorBody: string;
    try {
      const json = await response.json();
      errorBody = JSON.stringify(json);
    } catch {
      errorBody = await response.text();
    }

    throw new Error(
      `API error ${response.status}: ${errorBody}`
    );
  }

  return response.json() as Promise<T>;
}
