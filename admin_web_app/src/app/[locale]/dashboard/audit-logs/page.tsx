import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, AuditLogView, UserAdminView, AuditLogsListResponse } from "@/lib/types";
import { StatCard } from "@/components/dashboard/stat-card";
import { Pagination } from "@/components/ui/pagination";
import { FilterSelect } from "@/components/filter-select";
import { DatePicker } from "@/components/date-picker";
import { ClearFiltersLink } from "./audit-logs-filters";
import { AuditLogDetailCell } from "./audit-log-detail-cell";
import { ExportCsvButton } from "./export-csv-button";
import {
  CheckCircle,
  ShieldCheck,
  CheckCircle2,
  UserPlus,
  Ban,
  Trash2,
  XCircle,
  UserMinus,
  AlertTriangle,
  MessageSquare,
  Eye,
  XSquare,
  TrendingUp,
  UserCog,
} from "lucide-react";

// ─────────────────────────────────────────────
// Action → i18n key map
// ─────────────────────────────────────────────
const ACTION_TYPE_KEYS: Record<string, string> = {
  approve: "actionApprove",
  reject: "actionReject",
  suspend: "actionSuspend",
  unsuspend: "actionUnsuspend",
  delete: "actionDelete",
  warn: "actionWarn",
  message: "actionMessage",
  verify: "actionVerify",
  resolve: "actionResolve",
  dismiss: "actionDismiss",
  assign_role: "actionAssignRole",
  revoke_role: "actionRevokeRole",
  view_chat: "actionViewChat",
};

// ─────────────────────────────────────────────
// Badge category + icon
// ─────────────────────────────────────────────
type BadgeCategory = "positive" | "negative" | "informational";

const ACTION_CATEGORY: Record<string, BadgeCategory> = {
  unsuspend: "positive",
  verify: "positive",
  resolve: "positive",
  assign_role: "positive",
  approve: "positive",
  suspend: "negative",
  delete: "negative",
  reject: "negative",
  revoke_role: "negative",
  warn: "negative",
  message: "informational",
  view_chat: "informational",
  dismiss: "informational",
};

const BADGE_CLASSES: Record<BadgeCategory, string> = {
  positive:
    "bg-green-100 text-green-700 dark:bg-green-500/10 dark:text-green-400",
  negative: "bg-red-100 text-red-700 dark:bg-red-500/10 dark:text-red-400",
  informational:
    "bg-blue-100 text-blue-700 dark:bg-blue-900/30 dark:text-blue-400",
};

function ActionIcon({
  actionType,
}: {
  actionType: string;
}): React.ReactElement | null {
  const cls = "w-3.5 h-3.5 flex-shrink-0";
  switch (actionType) {
    case "unsuspend":
      return <CheckCircle className={cls} />;
    case "verify":
      return <ShieldCheck className={cls} />;
    case "resolve":
      return <CheckCircle2 className={cls} />;
    case "assign_role":
      return <UserPlus className={cls} />;
    case "approve":
      return <CheckCircle className={cls} />;
    case "suspend":
      return <Ban className={cls} />;
    case "delete":
      return <Trash2 className={cls} />;
    case "reject":
      return <XCircle className={cls} />;
    case "revoke_role":
      return <UserMinus className={cls} />;
    case "warn":
      return <AlertTriangle className={cls} />;
    case "message":
      return <MessageSquare className={cls} />;
    case "view_chat":
      return <Eye className={cls} />;
    case "dismiss":
      return <XSquare className={cls} />;
    default:
      return null;
  }
}

// ─────────────────────────────────────────────
// Requirement 1 — readable details
// ─────────────────────────────────────────────
function formatAuditDetails(
  actionType: string,
  details: Record<string, unknown> | null,
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  t: any
): string {
  if (!details) return "-";

  switch (actionType) {
    case "suspend":
    case "unsuspend":
      return details.is_active
        ? t("details.accountActive")
        : t("details.accountSuspended");

    case "delete":
      if (details.role != null)
        return t("details.deletedRole", { role: String(details.role) });
      return "-";

    case "message":
      if (details.message_length != null)
        return t("details.messageSent", { length: details.message_length });
      return "-";

    case "verify":
      if (details.volunteer_id != null)
        return t("details.verifiedVolunteer", { id: details.volunteer_id });
      return "-";

    case "reject":
      if (details.reason != null)
        return t("details.rejectionReason", { reason: String(details.reason) });
      return "-";

    case "view_chat":
      if (details.help_request_id != null && details.report_id != null)
        return t("details.viewedChat", {
          requestId: details.help_request_id,
          reportId: details.report_id,
        });
      return "-";

    case "resolve":
      if (details.report_id != null)
        return t("details.resolvedReport", { id: details.report_id });
      return "-";

    case "dismiss":
      if (details.report_id != null)
        return t("details.dismissedReport", { id: details.report_id });
      return "-";

    case "assign_role":
      if (details.role_id != null)
        return t("details.assignedRole", { role: String(details.role_id) });
      return "-";

    case "revoke_role":
      if (details.role_id != null)
        return t("details.revokedRole", { role: String(details.role_id) });
      return t("details.revokedAllRoles");

    default:
      return "-";
  }
}

// ─────────────────────────────────────────────
// Requirement 4 — readable date
// ─────────────────────────────────────────────
function formatDate(isoString: string | null | undefined, locale: string): string {
  if (!isoString) return "-";
  try {
    return new Intl.DateTimeFormat(locale === "ar" ? "ar-EG" : "en-US", {
      day: "numeric",
      month: "long",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    }).format(new Date(isoString));
  } catch {
    return isoString;
  }
}

// ─────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────
export default async function AuditLogsPage({
  params,
  searchParams,
}: {
  params: Promise<{ locale: string }>;
  searchParams: Promise<{
    skip?: string;
    admin_id?: string;
    action_type?: string;
    date_from?: string;
    date_to?: string;
  }>;
}) {
  const { locale } = await params;
  const sp = await searchParams;
  const t = await getTranslations("AuditLogsPage");

  const skip = Math.max(0, parseInt(sp.skip ?? "0", 10) || 0);
  const limit = 20;

  // ── Requirement 1: build query string with optional filters ──────────────
  const qp = new URLSearchParams();
  qp.set("skip", String(skip));
  qp.set("limit", String(limit));

  const adminIdRaw = sp.admin_id?.trim();
  if (adminIdRaw && /^\d+$/.test(adminIdRaw)) qp.set("admin_id", adminIdRaw);

  const VALID_ACTION_TYPES = new Set(Object.keys(ACTION_TYPE_KEYS));
  const actionTypeRaw = sp.action_type?.trim();
  if (actionTypeRaw && VALID_ACTION_TYPES.has(actionTypeRaw))
    qp.set("action_type", actionTypeRaw);

  const dateFromRaw = sp.date_from?.trim();
  if (dateFromRaw) qp.set("date_from", dateFromRaw);

  const dateToRaw = sp.date_to?.trim();
  if (dateToRaw) qp.set("date_to", dateToRaw);

  // ── Requirement 2: fetch admin list (server-side, graceful fallback) ──────
  const adminsResult = await fetchWithPermission<PaginatedResponse<UserAdminView>>(
    locale,
    "/admin/users?role=admin&limit=100"
  );
  const adminOptions: { id: number; name: string }[] = adminsResult.ok
    ? adminsResult.data.items.map((u) => ({ id: u.id, name: u.name }))
    : [];

  // ── Main data fetch ───────────────────────────────────────────────────────
  const result = await fetchWithPermission<AuditLogsListResponse>(
    locale,
    `/admin/audit-logs?${qp.toString()}`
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

  const { items, total, stats } = result.data;

  const criticalPercent =
    total > 0 ? Math.round((stats.critical_actions_count / total) * 100) : 0;

  const statsCards =
    total > 0
      ? [
          {
            key: "frequentAction",
            value: stats.most_frequent_action?.count ?? 0,
            label: stats.most_frequent_action
              ? t("statsFrequentActionLabel", {
                  action: t(
                    (ACTION_TYPE_KEYS[stats.most_frequent_action.action_type] ??
                      "actionUnknown") as Parameters<typeof t>[0]
                  ),
                })
              : t("statsNoData"),
            icon: <TrendingUp className="h-5 w-5" />,
            color: "#3B82F6",
          },
          {
            key: "activeAdmin",
            value: stats.most_active_admin?.count ?? 0,
            label: stats.most_active_admin
              ? t("statsActiveAdminLabel", {
                  admin:
                    stats.most_active_admin.admin_name ??
                    `#${stats.most_active_admin.admin_id}`,
                })
              : t("statsNoData"),
            icon: <UserCog className="h-5 w-5" />,
            color: "#008080",
          },
          {
            key: "criticalActions",
            value: stats.critical_actions_count,
            label: t("statsCriticalActionsLabel", { percent: criticalPercent }),
            icon: <AlertTriangle className="h-5 w-5" />,
            color: "#EF4444",
          },
        ]
      : [];

  // ── Requirement 3: build action type options with translated labels ────────
  const actionTypeOptions = Object.entries(ACTION_TYPE_KEYS).map(
    ([value, i18nKey]) => ({ value, label: t(i18nKey as Parameters<typeof t>[0]) })
  );

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-6">
        {t("title")}
      </h1>

      {/* ── Filters bar ── */}
      <form method="get" className="flex flex-wrap items-end gap-4 mb-6">
        {/* Admin */}
        <div className="flex flex-col gap-1">
          <label className="text-xs font-medium text-gray-600 dark:text-gray-400">
            {t("filterAdminLabel")}
          </label>
          <FilterSelect
            name="admin_id"
            defaultValue={qp.get("admin_id") ?? ""}
            placeholder={t("filterAllAdmins")}
            options={adminOptions.map((a) => ({ value: String(a.id), label: a.name }))}
          />
        </div>

        {/* Action type */}
        <div className="flex flex-col gap-1">
          <label className="text-xs font-medium text-gray-600 dark:text-gray-400">
            {t("filterActionLabel")}
          </label>
          <FilterSelect
            name="action_type"
            defaultValue={qp.get("action_type") ?? ""}
            placeholder={t("filterAllActions")}
            options={actionTypeOptions}
          />
        </div>

        {/* Date from */}
        <div className="flex flex-col gap-1">
          <label className="text-xs font-medium text-gray-600 dark:text-gray-400">
            {t("filterDateFromLabel")}
          </label>
          <DatePicker
            name="date_from"
            defaultValue={qp.get("date_from") ?? ""}
            placeholder={t("filterDateFromLabel")}
            clearLabel={t("dateClearLabel")}
            locale={locale}
          />
        </div>

        {/* Date to */}
        <div className="flex flex-col gap-1">
          <label className="text-xs font-medium text-gray-600 dark:text-gray-400">
            {t("filterDateToLabel")}
          </label>
          <DatePicker
            name="date_to"
            defaultValue={qp.get("date_to") ?? ""}
            placeholder={t("filterDateToLabel")}
            clearLabel={t("dateClearLabel")}
            locale={locale}
          />
        </div>

        {/* Apply */}
        <button
          type="submit"
          className="rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white text-sm font-medium px-5 py-2 hover:opacity-90 transition-opacity"
        >
          {t("filterApplyButton")}
        </button>

        {/* Clear — only when at least one filter is active */}
        {(qp.has("admin_id") || qp.has("action_type") || qp.has("date_from") || qp.has("date_to")) && (
          <ClearFiltersLink label={t("filterResetButton")} />
        )}

        {/* Export CSV */}
        {total > 0 && <ExportCsvButton />}
      </form>

      {statsCards.length > 0 && (
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-6">
          {statsCards.map((card, i) => (
            <StatCard
              key={card.key}
              value={card.value}
              label={card.label}
              icon={card.icon}
              accentColor={card.color}
              locale={locale}
              index={i}
            />
          ))}
        </div>
      )}

      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6">
        {items.length === 0 ? (
          <p className="text-gray-600 dark:text-gray-400">{t("empty")}</p>
        ) : (
          <div className="overflow-x-auto">
            {/* table-fixed + fixed column widths */}
            <table className="w-full table-fixed text-sm text-start">
              <colgroup>
                <col className="w-44" />
                <col className="w-28" />
                <col className="w-36" />
                <col />
              </colgroup>
              <thead>
                <tr className="border-b border-[var(--color-border-light)] dark:border-white/10">
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDate")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colAdmin")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colAction")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDetails")}
                  </th>
                </tr>
              </thead>
              <tbody>
                {items.map((log, idx) => {
                  const category: BadgeCategory =
                    ACTION_CATEGORY[log.action_type] ?? "informational";
                  const badgeCls = BADGE_CLASSES[category];
                  const detailText = formatAuditDetails(
                    log.action_type,
                    log.details as Record<string, unknown> | null,
                    t
                  );

                  // Zebra striping: light bg on even rows
                  const zebraClass =
                    idx % 2 === 0
                      ? "bg-[var(--color-border-light)]/20 dark:bg-white/[0.02]"
                      : "";

                  return (
                    <tr
                      key={log.id}
                      className={`border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 ${zebraClass}`}
                    >
                      {/* Date */}
                      <td className="py-4 pe-4 text-gray-600 dark:text-gray-400 whitespace-nowrap text-xs">
                        {formatDate(log.created_at, locale)}
                      </td>

                      {/* Admin */}
                      <td className="py-4 pe-4 text-gray-800 dark:text-gray-200 font-medium whitespace-nowrap">
                        {log.admin_name ?? `#${log.admin_id}`}
                      </td>

                      {/* Action badge */}
                      <td className="py-4 pe-4">
                        <span
                          className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-medium ${badgeCls}`}
                        >
                          <ActionIcon actionType={log.action_type} />
                          {t(ACTION_TYPE_KEYS[log.action_type] ?? "actionUnknown")}
                        </span>
                      </td>

                      {/* Details */}
                      <td className="py-4 text-gray-600 dark:text-gray-400 max-w-0">
                        <AuditLogDetailCell
                          formattedText={detailText}
                          rawDetails={log.details as Record<string, unknown> | null}
                          viewLabel={t("detailsViewButton")}
                          modalTitle={t("detailsModalTitle")}
                          closeLabel={t("detailsCloseButton")}
                        />
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}

        {total > 0 && <Pagination total={total} skip={skip} limit={limit} />}
      </div>
    </>
  );
}
