import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, AuditLogView } from "@/lib/types";
import { Pagination } from "@/components/ui/pagination";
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
  searchParams: Promise<{ skip?: string }>;
}) {
  const { locale } = await params;
  const sp = await searchParams;
  const t = await getTranslations("AuditLogsPage");

  const skip = Math.max(0, parseInt(sp.skip ?? "0", 10) || 0);
  const limit = 20;

  const result = await fetchWithPermission<PaginatedResponse<AuditLogView>>(
    locale,
    `/admin/audit-logs?skip=${skip}&limit=${limit}`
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

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
        {t("title")}
      </h1>

      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6">
        {items.length === 0 ? (
          <p className="text-gray-600 dark:text-gray-400">{t("empty")}</p>
        ) : (
          <div className="overflow-x-auto">
            {/* Requirement 5 — table-fixed + fixed column widths */}
            <table className="w-full table-fixed text-sm text-start">
              <colgroup>
                <col className="w-28" />
                <col className="w-36" />
                <col className="w-28" />
                <col />
                <col className="w-44" />
              </colgroup>
              <thead>
                <tr className="border-b border-[var(--color-border-light)] dark:border-white/10">
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colAdmin")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colAction")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colTargetUser")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDetails")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDate")}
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

                  // Requirement 3 — zebra striping: light bg on even rows
                  const zebraClass =
                    idx % 2 === 0
                      ? "bg-[var(--color-border-light)]/20 dark:bg-white/[0.02]"
                      : "";

                  return (
                    <tr
                      key={log.id}
                      className={`border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 ${zebraClass}`}
                    >
                      {/* Admin */}
                      <td className="py-4 pe-4 text-gray-800 dark:text-gray-200 font-medium whitespace-nowrap">
                        #{log.admin_id}
                      </td>

                      {/* Action badge — Requirement 2 */}
                      <td className="py-4 pe-4">
                        <span
                          className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-medium ${badgeCls}`}
                        >
                          <ActionIcon actionType={log.action_type} />
                          {t(ACTION_TYPE_KEYS[log.action_type] ?? "actionUnknown")}
                        </span>
                      </td>

                      {/* Target user */}
                      <td className="py-4 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                        {log.target_user_id != null ? `#${log.target_user_id}` : "-"}
                      </td>

                      {/* Details — Requirement 1 + truncate + title */}
                      <td
                        className="py-4 pe-4 text-gray-600 dark:text-gray-400 truncate max-w-0"
                        title={detailText !== "-" ? detailText : undefined}
                      >
                        {detailText}
                      </td>

                      {/* Date — Requirement 4 */}
                      <td className="py-4 text-gray-600 dark:text-gray-400 whitespace-nowrap text-xs">
                        {formatDate(log.created_at, locale)}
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
