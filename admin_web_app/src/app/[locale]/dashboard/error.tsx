"use client";

import { useEffect } from "react";
import { useTranslations } from "next-intl";
import { AlertTriangle } from "lucide-react";

export default function DashboardError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  const t = useTranslations("DashboardStates");

  useEffect(() => {
    console.error(error);
  }, [error]);

  return (
    <div className="flex flex-col items-center justify-center min-h-[60vh] gap-6 text-center px-4">
      {/* Icon */}
      <div className="flex h-16 w-16 items-center justify-center rounded-full bg-red-100 dark:bg-red-900/30">
        <AlertTriangle className="h-8 w-8 text-red-500 dark:text-red-400" />
      </div>

      {/* Heading */}
      <h2 className="text-2xl font-bold text-[var(--color-primary)] dark:text-white">
        {t("errorHeading")}
      </h2>

      {/* Description */}
      <p className="text-gray-600 dark:text-gray-400 max-w-md">
        {t("errorDescription")}
      </p>

      {/* Try Again button */}
      <button
        type="button"
        onClick={reset}
        className="rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white text-sm font-medium px-6 py-2.5 hover:opacity-90 transition-opacity"
      >
        {t("errorRetryLabel")}
      </button>
    </div>
  );
}
