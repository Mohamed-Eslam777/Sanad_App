"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { apiFetch } from "@/lib/api-client";
import { routing } from "@/i18n/routing";

interface LoginResponse {
  status: string;
  user_id: number;
  name: string;
  role: string;
  phone: string;
  selfie_path: string;
  is_active: boolean;
  access_token: string;
  refresh_token: string;
  token_type: string;
}

export async function loginAction(formData: FormData) {
  const email = formData.get("email");
  const password = formData.get("password");

  const rawLocale = formData.get("locale");
  const locale =
    typeof rawLocale === "string" &&
    routing.locales.includes(rawLocale as "ar" | "en")
      ? rawLocale
      : routing.defaultLocale;

  if (!email || typeof email !== "string" || !email.trim()) {
    throw new Error("Email is required.");
  }

  if (!password || typeof password !== "string" || !password.trim()) {
    throw new Error("Password is required.");
  }

  const body = new URLSearchParams({
    email: email.trim(),
    password,
  });

  const data = await apiFetch<LoginResponse>("/login/", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: body.toString(),
  });

  if (data.role !== "admin") {
    throw new Error("Access denied: this account does not have admin access.");
  }

  const cookieStore = await cookies();

  cookieStore.set("access_token", data.access_token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "lax",
    path: "/",
    maxAge: 86400,
  });

  cookieStore.set("refresh_token", data.refresh_token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "lax",
    path: "/",
    maxAge: 2592000,
  });

  redirect(`/${locale}/dashboard`);
}
