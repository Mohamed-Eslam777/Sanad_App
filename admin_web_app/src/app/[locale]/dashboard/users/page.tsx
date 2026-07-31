import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, UserAdminView } from "@/lib/types";
import { Pagination } from "@/components/ui/pagination";
import { UsersClientFilters } from "./users-client-filters";
import { UsersTableWithDrawer } from "./users-table-with-drawer";

const VALID_ROLES = ["individual", "volunteer", "admin"] as const;
const LIMIT = 20;

export default async function UsersPage({
  params,
  searchParams,
}: {
  params: Promise<{ locale: string }>;
  searchParams: Promise<{ role?: string; status?: string; skip?: string; search?: string }>;
}) {
  const { locale } = await params;
  const sp = await searchParams;
  const t = await getTranslations("UsersPage");

  // --- build query string ---
  const qp = new URLSearchParams();

  const role = VALID_ROLES.includes(sp.role as (typeof VALID_ROLES)[number])
    ? sp.role!
    : undefined;
  if (role) qp.set("role", role);

  if (sp.status === "active") qp.set("is_active", "true");
  else if (sp.status === "inactive") qp.set("is_active", "false");

  const searchTerm = typeof sp.search === "string" ? sp.search.trim().slice(0, 100) : "";
  if (searchTerm) qp.set("search", searchTerm);

  const skip = Math.max(0, parseInt(sp.skip ?? "0", 10) || 0);
  qp.set("skip", String(skip));
  qp.set("limit", String(LIMIT));

  const result = await fetchWithPermission<PaginatedResponse<UserAdminView>>(
    locale,
    `/admin/users?${qp.toString()}`
  );

  if (!result.ok) {
    return (
      <>
        <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
          {t("title")}
        </h1>
        <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6">
          <p className="text-gray-600 dark:text-gray-400">{t("accessDenied")}</p>
        </div>
      </>
    );
  }

  const { items, total } = result.data;

  const dict = {
    empty: t("empty"),
    colUser: t("colUser"),
    colRole: t("colRole"),
    colPhone: t("colPhone"),
    colStatus: t("colStatus"),
    colActions: t("colActions"),
    deletedUserLabel: t("deletedUserLabel"),
    roleAdmin: t("roleAdmin"),
    roleVolunteer: t("roleVolunteer"),
    roleIndividual: t("roleIndividual"),
    statusActive: t("statusActive"),
    statusInactive: t("statusInactive"),
    messageLabel: t("messageLabel"),
    messageModalTitle: t("messageModalTitle"),
    messagePlaceholder: t("messagePlaceholder"),
    sendLabel: t("sendLabel"),
    banLabel: t("banLabel"),
    unbanLabel: t("unbanLabel"),
    confirmBanTitle: t("confirmBanTitle"),
    confirmUnbanTitle: t("confirmUnbanTitle"),
    confirmBanBody: t("confirmBanBody", { name: "{name}" }),
    confirmUnbanBody: t("confirmUnbanBody", { name: "{name}" }),
    deleteLabel: t("deleteLabel"),
    deleteModalTitle: t("deleteModalTitle"),
    deleteWarningText: t("deleteWarningText"),
    deleteConfirmInputLabel: t("deleteConfirmInputLabel"),
    confirmLabel: t("confirmLabel"),
    cancelLabel: t("cancelLabel"),
  };

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-6">
        {t("title")}
      </h1>

      {/* ── Real-time Filters ── */}
      <UsersClientFilters
        searchLabel={t("searchLabel")}
        searchPlaceholder={t("searchPlaceholder")}
        filterRoleLabel={t("filterRoleLabel")}
        filterAllLabel={t("filterAllLabel")}
        roleIndividual={t("roleIndividual")}
        roleVolunteer={t("roleVolunteer")}
        roleAdmin={t("roleAdmin")}
        tabAll={locale === "ar" ? "الكل" : "All"}
        tabActive={t("statusActive")}
        tabInactive={t("statusInactive")}
      />

      {/* ── Table & Drawer ── */}
      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6">
        <UsersTableWithDrawer locale={locale} items={items} t={dict} />
        {/* ── Pagination ── */}
        {total > 0 && (
          <div className="mt-4 border-t border-[var(--color-border-light)] dark:border-white/10 pt-4">
            <Pagination total={total} skip={skip} limit={LIMIT} />
          </div>
        )}
      </div>
    </>
  );
}
