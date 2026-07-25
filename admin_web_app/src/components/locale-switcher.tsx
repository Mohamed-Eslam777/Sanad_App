"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { routing } from "@/i18n/routing";

interface LocaleSwitcherProps {
  currentLocale: string;
}

export function LocaleSwitcher({ currentLocale }: LocaleSwitcherProps) {
  const pathname = usePathname();
  const searchParams = useSearchParams();

  function buildHref(targetLocale: string): string {
    // Replace only the first segment (the locale) in the pathname
    const segments = pathname.split("/");
    if (
      segments.length >= 2 &&
      routing.locales.includes(segments[1] as "ar" | "en")
    ) {
      segments[1] = targetLocale;
    }
    const newPath = segments.join("/");
    const qs = searchParams.toString();
    return qs ? `${newPath}?${qs}` : newPath;
  }

  return (
    <div className="flex items-center gap-2 px-3">
      {routing.locales.map((loc) => {
        const label = loc === "ar" ? "العربية" : "English";
        const isActive = loc === currentLocale;

        if (isActive) {
          return (
            <span
              key={loc}
              className="text-xs font-semibold text-[var(--color-primary)]"
            >
              {label}
            </span>
          );
        }

        return (
          <Link
            key={loc}
            href={buildHref(loc)}
            className="text-xs text-gray-500 dark:text-gray-400 hover:text-gray-700 dark:hover:text-gray-200 transition-colors"
          >
            {label}
          </Link>
        );
      })}
    </div>
  );
}
