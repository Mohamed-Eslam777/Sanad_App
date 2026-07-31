import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, ReportAdminView } from "@/lib/types";
import { FilterSelect } from "@/components/filter-select";
import { ReportActionButtons } from "./report-action-buttons";
import { ReasonCell } from "./reason-cell";
import { Pagination } from "@/components/ui/pagination";
import { ReportsMasterDetailLayout } from "./reports-master-detail";

const VALID_STATUSES = ["pending", "resolved", "dismissed"] as const;
const LIMIT = 20;

export default async function ReportsPage({
  params,
  searchParams,
}: {
  params: Promise<{ locale: string }>;
  searchParams: Promise<{ status?: string; skip?: string }>;
}) {
  const { locale } = await params;
  const sp = await searchParams;
  const t = await getTranslations("ReportsPage");

  // --- build query string ---
  const qp = new URLSearchParams();

  const status = VALID_STATUSES.includes(sp.status as (typeof VALID_STATUSES)[number])
    ? sp.status!
    : undefined;
  if (status) qp.set("status", status);

  const skip = Math.max(0, parseInt(sp.skip ?? "0", 10) || 0);
  qp.set("skip", String(skip));
  qp.set("limit", String(LIMIT));

  const result = await fetchWithPermission<PaginatedResponse<ReportAdminView>>(
    locale,
    `/reports/?${qp.toString()}`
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

  // --- status badge helper ---
  function statusBadge(s: string) {
    switch (s) {
      case "pending":
        return (
          <span className="font-semibold text-orange-500 dark:text-orange-400">
            {t("statusPending")}
          </span>
        );
      case "resolved":
        return (
          <span className="font-semibold text-green-600 dark:text-green-400">
            {t("statusResolved")}
          </span>
        );
      case "dismissed":
        return (
          <span className="font-semibold text-gray-500 dark:text-gray-400">
            {t("statusDismissed")}
          </span>
        );
      default:
        return (
          <span className="font-semibold text-gray-500 dark:text-gray-400">
            {s}
          </span>
        );
    }
  }

  function formatDate(isoString: string) {
    try {
      return new Date(isoString).toLocaleDateString(
        locale === "ar" ? "ar-EG" : "en-US",
        { year: "numeric", month: "short", day: "numeric" }
      );
    } catch {
      return isoString;
    }
  }

  const dict = {
    empty: t("empty"),
    statusPending: t("statusPending"),
    statusResolved: t("statusResolved"),
    statusDismissed: t("statusDismissed"),
    colReporter: t("colReporter"),
    colReported: t("colReported"),
    colReason: t("colReason"),
    colCreatedAt: t("colCreatedAt"),
    resolveLabel: t("resolveLabel"),
    dismissLabel: t("dismissLabel"),
    confirmResolveTitle: t("confirmResolveTitle"),
    confirmDismissTitle: t("confirmDismissTitle"),
    notesPlaceholder: t("notesPlaceholder"),
    confirmLabel: t("confirmLabel"),
    cancelLabel: t("cancelLabel"),
    selectPlaceholder: locale === "ar" ? "اختر بلاغاً من القائمة لعرض التفاصيل" : "Select a report from the list to view details",
  };

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
        {t("title")}
      </h1>

      {/* ── Filter form ── */}
      <form
        method="get"
        className="flex flex-wrap items-end gap-4 mt-4 mb-2"
      >
        <div className="flex flex-col gap-1">
          <label
            className="text-xs font-medium text-gray-600 dark:text-gray-400"
          >
            {t("filterStatusLabel")}
          </label>
          <FilterSelect
            name="status"
            defaultValue={sp.status ?? ""}
            placeholder={t("filterAllLabel")}
            options={[
              { value: "pending", label: t("statusPending") },
              { value: "resolved", label: t("statusResolved") },
              { value: "dismissed", label: t("statusDismissed") },
            ]}
          />
        </div>

        <button
          type="submit"
          className="rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white text-sm font-medium px-5 py-2 hover:opacity-90 transition-opacity"
        >
          {t("applyFilterLabel")}
        </button>
      </form>

      {/* ── Master-Detail Layout ── */}
      <ReportsMasterDetailLayout
        locale={locale}
        items={items}
        t={dict}
        paginationNode={total > 0 ? <Pagination total={total} skip={skip} limit={LIMIT} /> : null}
      />
    </>
  );
}
