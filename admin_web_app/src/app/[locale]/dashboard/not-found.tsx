import { getTranslations } from "next-intl/server";
import Link from "next/link";
import { SearchX } from "lucide-react";

export default async function DashboardNotFound() {
  const t = await getTranslations("DashboardStates");

  return (
    <div className="flex flex-col items-center justify-center min-h-[60vh] gap-6 text-center px-4">
      {/* Icon */}
      <div className="flex h-16 w-16 items-center justify-center rounded-full bg-gray-100 dark:bg-white/10">
        <SearchX className="h-8 w-8 text-gray-500 dark:text-gray-400" />
      </div>

      {/* Heading */}
      <h2 className="text-2xl font-bold text-[var(--color-primary)] dark:text-white">
        {t("notFoundHeading")}
      </h2>

      {/* Description */}
      <p className="text-gray-600 dark:text-gray-400 max-w-md">
        {t("notFoundDescription")}
      </p>

      {/* Back-to-dashboard link */}
      <Link
        href="/dashboard"
        className="rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white text-sm font-medium px-6 py-2.5 hover:opacity-90 transition-opacity"
      >
        {t("notFoundBackLabel")}
      </Link>
    </div>
  );
}
