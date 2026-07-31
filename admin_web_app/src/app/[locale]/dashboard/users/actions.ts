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

export async function toggleUserStatusAction(
  locale: string,
  userId: number,
  newIsActive: boolean
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/admin/users/${userId}/status`, {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ is_active: newIsActive }),
    });
  } catch (err) {
    return {
      ok: false,
      error: extractDetail(err, "حدث خطأ أثناء تحديث حالة المستخدم."),
    };
  }

  revalidatePath(`/${locale}/dashboard/users`);
  return { ok: true };
}

export async function sendUserMessageAction(
  locale: string,
  userId: number,
  message: string
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/admin/users/${userId}/message`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ message }),
    });
  } catch (err) {
    return {
      ok: false,
      error: extractDetail(err, "حدث خطأ أثناء إرسال الرسالة."),
    };
  }

  revalidatePath(`/${locale}/dashboard/users`);
  return { ok: true };
}

export async function deleteUserAction(
  locale: string,
  userId: number
): Promise<ActionResult> {
  const token = await getToken();
  if (!token) {
    return { ok: false, error: "انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى." };
  }

  try {
    await apiFetch(`/admin/users/${userId}`, {
      method: "DELETE",
      headers: {
        Authorization: `Bearer ${token}`,
      },
    });
  } catch (err) {
    return {
      ok: false,
      error: extractDetail(err, "حدث خطأ أثناء حذف المستخدم."),
    };
  }

  revalidatePath(`/${locale}/dashboard/users`);
  return { ok: true };
}
