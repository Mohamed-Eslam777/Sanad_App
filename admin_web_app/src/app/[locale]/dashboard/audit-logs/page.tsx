import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, AuditLogView } from "@/lib/types";
import { Pagination } from "@/components/ui/pagination";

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
            <table className="w-full text-sm text-start">
              <thead>
                <tr className="border-b border-[var(--color-border-light)] dark:border-white/10">
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">{t("colAdmin")}</th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">{t("colAction")}</th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">{t("colTargetUser")}</th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">{t("colDetails")}</th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">{t("colDate")}</th>
                </tr>
              </thead>
              <tbody>
                {items.map((log) => (
                  <tr key={log.id} className="border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0">
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 font-medium">#{log.admin_id}</td>
                    <td className="py-3 pe-4">
                      <span className="inline-block rounded-full px-3 py-1 text-xs font-medium bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                        {t(ACTION_TYPE_KEYS[log.action_type] ?? "actionUnknown")}
                      </span>
                    </td>
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {log.target_user_id != null ? `#${log.target_user_id}` : "-"}
                    </td>
                    <td
                      className="py-3 pe-4 text-gray-600 dark:text-gray-400 max-w-xs truncate"
                      title={log.details ? JSON.stringify(log.details) : ""}
                    >
                      {log.details ? JSON.stringify(log.details) : "-"}
                    </td>
                    <td className="py-3 text-gray-600 dark:text-gray-400 whitespace-nowrap">
                      {log.created_at ? new Date(log.created_at).toLocaleString(locale) : "-"}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        {total > 0 && <Pagination total={total} skip={skip} limit={limit} />}
      </div>
    </>
  );
}
