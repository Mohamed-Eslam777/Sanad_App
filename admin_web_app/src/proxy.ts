import { NextRequest, NextResponse } from "next/server";
import createMiddleware from "next-intl/middleware";
import { routing } from "./i18n/routing";

const handleI18nRouting = createMiddleware(routing);

/**
 * Segments that require an access_token cookie to be present.
 * This is a fast UX redirect only — real authorization happens in the
 * Data Access Layer (dal.ts) which calls the backend with the token.
 */
const PROTECTED_SEGMENTS = ["dashboard"];

export default function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // Extract locale from the first path segment (e.g. /ar/dashboard -> "ar")
  const segments = pathname.split("/").filter(Boolean);
  const locale =
    segments.length > 0 &&
    routing.locales.includes(segments[0] as "ar" | "en")
      ? segments[0]
      : routing.defaultLocale;

  // The segment after the locale (e.g. /ar/dashboard -> "dashboard")
  const firstContentSegment = segments.length > 1 ? segments[1] : "";

  if (
    PROTECTED_SEGMENTS.includes(firstContentSegment) &&
    !request.cookies.has("access_token")
  ) {
    const loginUrl = new URL(`/${locale}/login`, request.url);
    return NextResponse.redirect(loginUrl);
  }

  return handleI18nRouting(request);
}

export const config = {
  matcher: ["/((?!api|_next|_vercel|.*\\..*).*)"],
};
