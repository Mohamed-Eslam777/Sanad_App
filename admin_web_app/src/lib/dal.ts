import "server-only";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { apiFetch, ApiError } from "./api-client";

export type PermissionResult<T> =
  | { ok: true; data: T }
  | { ok: false; forbidden: true };

/**
 * Data Access Layer — the real authorization boundary.
 *
 * Reads the access_token cookie and calls the backend's RBAC-protected
 * /admin/dashboard endpoint. If the token is missing, expired, or the
 * backend rejects it (401/403), the user is redirected to login.
 *
 * proxy.ts does a fast cookie-presence check for UX, but this function
 * is the authoritative gate — defense in depth.
 */
export async function requireAdminSession(
  locale: string
): Promise<unknown> {
  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;

  if (!token) {
    redirect(`/${locale}/login`);
  }

  try {
    const data = await apiFetch("/admin/dashboard", {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    });

    return data;
  } catch {
    // Backend rejected the token (401, 403, expired, etc.)
    redirect(`/${locale}/login`);
  }
}

/**
 * fetchWithPermission — per-resource authorization gate.
 *
 * Calls a backend endpoint that is itself protected by require_permission().
 * - Missing cookie, or backend 401 (invalid/expired token) -> redirect to /login,
 *   same behavior as requireAdminSession.
 * - Backend 403 (valid admin, but lacks this specific permission) -> returns
 *   { ok: false, forbidden: true } so the calling page can render an
 *   access-denied UI instead of being bounced to login.
 * - Any other error is rethrown as-is.
 */
export async function fetchWithPermission<T>(
  locale: string,
  path: string
): Promise<PermissionResult<T>> {
  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;
  if (!token) {
    redirect(`/${locale}/login`);
  }
  try {
    const data = await apiFetch<T>(path, {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    });
    return { ok: true, data };
  } catch (err) {
    if (err instanceof ApiError) {
      if (err.status === 401) {
        redirect(`/${locale}/login`);
      }
      if (err.status === 403) {
        return { ok: false, forbidden: true };
      }
    }
    throw err;
  }
}
