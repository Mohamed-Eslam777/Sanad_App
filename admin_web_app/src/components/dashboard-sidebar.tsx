import { Suspense } from "react";
import { LayoutDashboard, UserCheck, Users } from "lucide-react";
import { getTranslations } from "next-intl/server";
import { NavLink } from "@/components/nav-link";
import { LocaleSwitcher } from "@/components/locale-switcher";
import { LogoutButton } from "@/components/logout-button";

const NAV_ITEMS = [
  { key: "dashboard", href: "/dashboard", icon: LayoutDashboard },
  { key: "verifications", href: "/dashboard/verifications", icon: UserCheck },
  { key: "users", href: "/dashboard/users", icon: Users },
] as const;

const BASE_CLASS =
  "flex items-center gap-3 rounded-[var(--radius-card)] px-3 py-2 text-sm font-medium text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10 transition-colors";
const ACTIVE_CLASS =
  "flex items-center gap-3 rounded-[var(--radius-card)] px-3 py-2 text-sm font-semibold bg-[var(--color-primary)]/10 text-[var(--color-primary)] transition-colors";

export async function DashboardSidebar({ locale }: { locale: string }) {
  const t = await getTranslations("Sidebar");

  return (
    <aside className="w-64 shrink-0 border-e border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] p-4 flex flex-col">
      <div className="mb-8 px-2">
        <span className="text-lg font-bold text-[var(--color-primary)] dark:text-white">
          {t("appName")}
        </span>
      </div>
      <nav className="flex flex-col gap-1">
        {NAV_ITEMS.map(({ key, href, icon: Icon }) => (
          <NavLink
            key={key}
            href={`/${locale}${href}`}
            className={BASE_CLASS}
            activeClassName={ACTIVE_CLASS}
          >
            <Icon className="h-5 w-5" />
            {t(key)}
          </NavLink>
        ))}
      </nav>

      {/* Bottom section — pushed to the end of the sidebar */}
      <div className="mt-auto pt-4 border-t border-[var(--color-border-light)] dark:border-white/10 flex flex-col gap-3">
        <Suspense fallback={null}>
          <LocaleSwitcher currentLocale={locale} />
        </Suspense>
        <LogoutButton locale={locale} label={t("logout")} />
      </div>
    </aside>
  );
}

