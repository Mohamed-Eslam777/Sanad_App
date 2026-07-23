import { requireAdminSession } from "@/lib/dal";
import { DashboardSidebar } from "@/components/dashboard-sidebar";
import { ThemeToggle } from "@/components/theme-toggle";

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
    <div className="flex min-h-screen bg-white dark:bg-[#121212]">
      <DashboardSidebar locale={locale} />
      <div className="flex-1 flex flex-col">
        <header className="flex items-center justify-end p-4 border-b border-[var(--color-border-light)] dark:border-white/10">
          <ThemeToggle />
        </header>
        <main className="flex-1 p-8">{children}</main>
      </div>
    </div>
  );
}
