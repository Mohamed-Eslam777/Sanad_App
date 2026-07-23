import { getTranslations } from "next-intl/server";

export default async function DashboardPage() {
  const t = await getTranslations("DashboardPage");
  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
        {t("title")}
      </h1>
      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6">
        <p className="text-gray-600 dark:text-gray-400">
          {t("subtitle")}
        </p>
      </div>
    </>
  );
}
