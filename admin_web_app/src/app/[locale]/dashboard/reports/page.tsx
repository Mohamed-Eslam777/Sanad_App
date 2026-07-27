import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, ReportAdminView } from "@/lib/types";
import { FilterSelect } from "@/components/filter-select";
import { ReportActionButtons } from "./report-action-buttons";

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

  // --- helpers for filter link preservation ---
  function paginationHref(newSkip: number) {
    const lp = new URLSearchParams();
    if (sp.status) lp.set("status", sp.status);
    if (newSkip > 0) lp.set("skip", String(newSkip));
    const qs = lp.toString();
    return qs ? `?${qs}` : "?";
  }

  const showPrev = skip > 0;
  const showNext = skip + LIMIT < total;
  const rangeStart = total === 0 ? 0 : skip + 1;
  const rangeEnd = Math.min(skip + LIMIT, total);

  // --- status badge helper ---
  function statusBadge(s: string) {
    switch (s) {
      case "pending":
        return (
          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-amber-100 text-amber-700 dark:bg-amber-500/10 dark:text-amber-400">
            {t("statusPending")}
          </span>
        );
      case "resolved":
        return (
          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-green-100 text-green-700 dark:bg-green-500/10 dark:text-green-400">
            {t("statusResolved")}
          </span>
        );
      case "dismissed":
        return (
          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-600 dark:bg-white/5 dark:text-gray-400">
            {t("statusDismissed")}
          </span>
        );
      default:
        return (
          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-600 dark:bg-white/5 dark:text-gray-400">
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

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
        {t("title")}
      </h1>

      {/* ── Filter form ── */}
      <form
        method="get"
        className="flex flex-wrap items-end gap-4 mt-4 mb-6"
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

      {/* ── Table ── */}
      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6">
        {items.length === 0 ? (
          <p className="text-gray-600 dark:text-gray-400">{t("empty")}</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-start">
              <thead>
                <tr className="border-b border-[var(--color-border-light)] dark:border-white/10">
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colReporter")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colReporterCount")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colReported")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colReportedCount")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colReason")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colStatus")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colCreatedAt")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colActions")}
                  </th>
                </tr>
              </thead>
              <tbody>
                {items.map((report) => (
                  <tr
                    key={report.id}
                    className="border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 even:bg-gray-50 dark:even:bg-white/[0.02]"
                  >
                    {/* Reporter */}
                    <td className="py-3 pe-4">
                      <div className="min-w-0">
                        <p className="font-medium text-gray-800 dark:text-gray-200 truncate">
                          {report.reporter_name}
                        </p>
                        <p className="text-xs text-gray-500 dark:text-gray-400 truncate">
                          {report.reporter_email}
                        </p>
                      </div>
                    </td>

                    {/* Reporter report count */}
                    <td className="py-3 pe-4">
                      {report.reporter_report_count > 1 ? (
                        <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-red-100 text-red-700 dark:bg-red-500/10 dark:text-red-400">
                          {report.reporter_report_count}
                        </span>
                      ) : (
                        <span className="text-gray-800 dark:text-gray-200">
                          {report.reporter_report_count}
                        </span>
                      )}
                    </td>

                    {/* Reported user */}
                    <td className="py-3 pe-4">
                      <div className="min-w-0">
                        <p className="font-medium text-gray-800 dark:text-gray-200 truncate">
                          {report.reported_user_name}
                        </p>
                        <p className="text-xs text-gray-500 dark:text-gray-400 truncate">
                          {report.reported_user_email}
                        </p>
                      </div>
                    </td>

                    {/* Reported user report count */}
                    <td className="py-3 pe-4">
                      {report.reported_user_report_count > 1 ? (
                        <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-red-100 text-red-700 dark:bg-red-500/10 dark:text-red-400">
                          {report.reported_user_report_count}
                        </span>
                      ) : (
                        <span className="text-gray-800 dark:text-gray-200">
                          {report.reported_user_report_count}
                        </span>
                      )}
                    </td>

                    {/* Reason */}
                    <td className="py-3 pe-4">
                      <span
                        className="truncate max-w-xs block text-gray-800 dark:text-gray-200"
                        title={report.reason}
                      >
                        {report.reason}
                      </span>
                    </td>

                    {/* Status pill */}
                    <td className="py-3 pe-4">
                      {statusBadge(report.status)}
                    </td>

                    {/* Date */}
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                      {formatDate(report.created_at)}
                    </td>

                    {/* Actions */}
                    <td className="py-3">
                      {report.status !== "pending" ? (
                        <span className="text-gray-400">-</span>
                      ) : (
                        <ReportActionButtons
                          locale={locale}
                          reportId={report.id}
                          resolveLabel={t("resolveLabel")}
                          dismissLabel={t("dismissLabel")}
                          confirmResolveTitle={t("confirmResolveTitle")}
                          confirmDismissTitle={t("confirmDismissTitle")}
                          notesPlaceholder={t("notesPlaceholder")}
                          confirmLabel={t("confirmLabel")}
                          cancelLabel={t("cancelLabel")}
                        />
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        {/* ── Pagination ── */}
        {total > 0 && (
          <div className="flex items-center justify-between mt-4 pt-4 border-t border-[var(--color-border-light)] dark:border-white/10">
            <p className="text-xs text-gray-500 dark:text-gray-400">
              {rangeStart}–{rangeEnd} / {total}
            </p>
            <div className="flex gap-2">
              {showPrev ? (
                <a
                  href={paginationHref(Math.max(0, skip - LIMIT))}
                  className="text-sm font-medium px-3 py-1 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10 transition-colors"
                >
                  {t("prevLabel")}
                </a>
              ) : (
                <span className="text-sm font-medium px-3 py-1 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-400 dark:text-gray-600 cursor-not-allowed">
                  {t("prevLabel")}
                </span>
              )}
              {showNext ? (
                <a
                  href={paginationHref(skip + LIMIT)}
                  className="text-sm font-medium px-3 py-1 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10 transition-colors"
                >
                  {t("nextLabel")}
                </a>
              ) : (
                <span className="text-sm font-medium px-3 py-1 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-400 dark:text-gray-600 cursor-not-allowed">
                  {t("nextLabel")}
                </span>
              )}
            </div>
          </div>
        )}
      </div>
    </>
  );
}
