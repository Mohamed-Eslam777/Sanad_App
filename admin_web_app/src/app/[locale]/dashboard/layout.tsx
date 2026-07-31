import { Suspense } from "react";
import { requireAdminSession } from "@/lib/dal";
import { DashboardSidebar } from "@/components/dashboard-sidebar";
import { ThemeToggle } from "@/components/theme-toggle";
import { LocaleSwitcher } from "@/components/locale-switcher";

export default async function DashboardLayout({
  children,
  params,
}: {
  children: React.ReactNode;
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  await requireAdminSession(locale);

  return (
    <div className="flex h-screen overflow-hidden bg-white dark:bg-[#121212]">
      <DashboardSidebar locale={locale} />
      <div className="flex-1 w-full overflow-hidden flex flex-col min-h-0">
        <header className="flex items-center justify-end p-4 border-b border-[var(--color-border-light)] dark:border-white/10">
          <div className="flex items-center gap-3">
            <Suspense fallback={null}>
              <LocaleSwitcher currentLocale={locale} />
            </Suspense>
            <ThemeToggle />
          </div>
        </header>
        <main className="flex-1 min-w-0 overflow-y-auto p-8">{children}</main>
      </div>
    </div>
  );
}
