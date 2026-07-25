"use server";

import { revalidatePath } from "next/cache";
import { cookies } from "next/headers";
import { apiFetch, ApiError } from "@/lib/api-client";

export type ActionResult = { ok: true } | { ok: false; error: string };

async function getToken(): Promise<string | null> {
  const cookieStore = await cookies();
  return cookieStore.get("access_token")?.value ?? null;
}

function extractDetail(err: unknown, fallback: string): string {
  if (err instanceof ApiError) {
    const body = err.body;
    if (typeof body === "object" && body !== null && "detail" in body) {
      return String((body as { detail: unknown }).detail);
    }
  }
  return fallback;
}

export async function resolveReportAction(
  locale: string,
  reportId: number,
  adminNotes: string
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/reports/${reportId}/resolve`, {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ admin_notes: adminNotes || null }),
    });
  } catch (err) {
    return {
      ok: false,
      error: extractDetail(err, "حدث خطأ أثناء تحديد البلاغ كمحلول."),
    };
  }

  revalidatePath(`/${locale}/dashboard/reports`);
  return { ok: true };
}

export async function dismissReportAction(
  locale: string,
  reportId: number,
  adminNotes: string
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/reports/${reportId}/dismiss`, {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ admin_notes: adminNotes || null }),
    });
  } catch (err) {
    return {
      ok: false,
      error: extractDetail(err, "حدث خطأ أثناء رفض البلاغ."),
    };
  }

  revalidatePath(`/${locale}/dashboard/reports`);
  return { ok: true };
}
