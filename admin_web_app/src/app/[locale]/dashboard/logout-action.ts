"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { apiFetch } from "@/lib/api-client";

export async function logoutAction(locale: string) {
  const cookieStore = await cookies();
  const accessToken = cookieStore.get("access_token")?.value;
  const refreshToken = cookieStore.get("refresh_token")?.value;

  // Best-effort backend logout — must never block the redirect
  if (refreshToken) {
    try {
      await apiFetch("/auth/logout", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ refresh_token: refreshToken }),
      });
    } catch {
      // swallow — token may already be expired
    }
  }

  cookieStore.delete("access_token");
  cookieStore.delete("refresh_token");

  redirect(`/${locale}/login`);
}
