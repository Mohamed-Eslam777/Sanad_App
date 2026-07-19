import "server-only";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { apiFetch } from "./api-client";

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
