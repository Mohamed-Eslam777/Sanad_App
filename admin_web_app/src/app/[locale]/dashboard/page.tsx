import { getTranslations } from "next-intl/server";
import { ThemeToggle } from "@/components/theme-toggle";
import { requireAdminSession } from "@/lib/dal";

export default async function DashboardPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  await requireAdminSession(locale);

  const t = await getTranslations("DashboardPage");

  return (
    <main className="relative min-h-screen p-8 bg-white dark:bg-[#121212]">
      <div className="absolute top-4 end-4">
        <ThemeToggle />
      </div>

      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
        {t("title")}
      </h1>

      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6">
        <p className="text-gray-600 dark:text-gray-400">
          {t("subtitle")}
        </p>
      </div>

    </main>
  );
}
