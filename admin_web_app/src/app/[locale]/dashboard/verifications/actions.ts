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

export async function approveVolunteerAction(
  locale: string,
  volunteerId: number
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/admin/verifications/${volunteerId}/approve`, {
      method: "PATCH",
      headers: { Authorization: `Bearer ${token}` },
    });
  } catch (err) {
    return { ok: false, error: extractDetail(err, "حدث خطأ أثناء التوثيق.") };
  }

  revalidatePath(`/${locale}/dashboard/verifications`);
  return { ok: true };
}

export async function rejectVolunteerAction(
  locale: string,
  volunteerId: number,
  reason: string
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  const trimmed = reason.trim();
  if (!trimmed) {
    return { ok: false, error: "سبب الرفض مطلوب." };
  }
  if (trimmed.length > 500) {
    return { ok: false, error: "سبب الرفض طويل جدًا (الحد الأقصى 500 حرف)." };
  }

  try {
    await apiFetch(`/admin/verifications/${volunteerId}/reject`, {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ reason: trimmed }),
    });
  } catch (err) {
    return { ok: false, error: extractDetail(err, "حدث خطأ أثناء الرفض.") };
  }

  revalidatePath(`/${locale}/dashboard/verifications`);
  return { ok: true };
}
