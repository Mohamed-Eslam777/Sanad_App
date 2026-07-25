import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, UserAdminView } from "@/lib/types";
import { FilterSelect } from "@/components/filter-select";
import { UserStatusAction } from "./user-status-action";
import { UserMessageAction } from "./user-message-action";
import { UserDeleteAction } from "./user-delete-action";

function isDeletedUser(name: string | null | undefined): boolean {
  return typeof name === "string" && name.startsWith("[محذوف-");
}

function getBasename(path: string | null | undefined): string | null {
  if (!path) return null;
  const parts = path.split("/");
  return parts[parts.length - 1] || null;
}

function getImageUrl(path: string | null | undefined): string | null {
  const basename = getBasename(path);
  if (!basename) return null;
  return `/api/admin-images/${encodeURIComponent(basename)}`;
}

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

  // --- helpers for filter link preservation ---
  function paginationHref(newSkip: number) {
    const lp = new URLSearchParams();
    if (sp.search) lp.set("search", sp.search);
    if (sp.role) lp.set("role", sp.role);
    if (sp.status) lp.set("status", sp.status);
    if (newSkip > 0) lp.set("skip", String(newSkip));
    const qs = lp.toString();
    return qs ? `?${qs}` : "?";
  }

  const showPrev = skip > 0;
  const showNext = skip + LIMIT < total;
  const rangeStart = total === 0 ? 0 : skip + 1;
  const rangeEnd = Math.min(skip + LIMIT, total);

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
            htmlFor="filter-search"
            className="text-xs font-medium text-gray-600 dark:text-gray-400"
          >
            {t("searchLabel")}
          </label>
          <input
            id="filter-search"
            type="text"
            name="search"
            defaultValue={sp.search ?? ""}
            placeholder={t("searchPlaceholder")}
            maxLength={100}
            className="rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 placeholder:text-gray-400 dark:placeholder:text-gray-500 min-w-[220px]"
          />
        </div>

        <div className="flex flex-col gap-1">
          <label
            className="text-xs font-medium text-gray-600 dark:text-gray-400"
          >
            {t("filterRoleLabel")}
          </label>
          <FilterSelect
            name="role"
            defaultValue={sp.role ?? ""}
            placeholder={t("filterAllLabel")}
            options={[
              { value: "individual", label: t("roleIndividual") },
              { value: "volunteer", label: t("roleVolunteer") },
              { value: "admin", label: t("roleAdmin") },
            ]}
          />
        </div>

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
              { value: "active", label: t("statusActive") },
              { value: "inactive", label: t("statusInactive") },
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
                    {t("colUser")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colRole")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colPhone")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colStatus")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colActions")}
                  </th>
                </tr>
              </thead>
              <tbody>
                {items.map((user) => {
                  const deleted = isDeletedUser(user.name);
                  const selfieUrl = getImageUrl(user.selfie_path);
                  const initial = user.name?.charAt(0)?.toUpperCase() ?? "?";

                  return (
                    <tr
                      key={user.id}
                      className={`border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 even:bg-gray-50 dark:even:bg-white/[0.02]${
                        deleted ? " opacity-50" : ""
                      }`}
                    >
                      {/* User */}
                      <td className="py-3 pe-4">
                        {deleted ? (
                          <div className="flex items-center gap-3">
                            <div className="h-10 w-10 rounded-full bg-gray-200 dark:bg-white/5 flex items-center justify-center text-sm font-medium flex-shrink-0 text-gray-400 dark:text-gray-600">
                              ✕
                            </div>
                            <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-500 dark:bg-white/5 dark:text-gray-500">
                              {t("deletedUserLabel")}
                            </span>
                          </div>
                        ) : (
                          <div className="flex items-center gap-3">
                            {selfieUrl ? (
                              <img
                                src={selfieUrl}
                                alt=""
                                className="h-10 w-10 rounded-full object-cover border border-[var(--color-border-light)] dark:border-white/10 flex-shrink-0"
                              />
                            ) : (
                              <div className="h-10 w-10 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)] flex items-center justify-center text-sm font-medium flex-shrink-0">
                                {initial}
                              </div>
                            )}
                            <div className="min-w-0">
                              <p className="font-medium text-gray-800 dark:text-gray-200 truncate">
                                {user.name}
                              </p>
                              <p className="text-xs text-gray-500 dark:text-gray-400 truncate">
                                {user.email}
                              </p>
                            </div>
                          </div>
                        )}
                      </td>

                      {/* Role pill */}
                      <td className="py-3 pe-4">
                        {user.role === "admin" ? (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-purple-100 text-purple-700 dark:bg-purple-500/10 dark:text-purple-400">
                            {t("roleAdmin")}
                          </span>
                        ) : user.role === "volunteer" ? (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                            {t("roleVolunteer")}
                          </span>
                        ) : (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-600 dark:bg-white/5 dark:text-gray-400">
                            {t("roleIndividual")}
                          </span>
                        )}
                      </td>

                      {/* Phone */}
                      <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                        {user.phone}
                      </td>

                      {/* Status pill */}
                      <td className="py-3 pe-4">
                        {user.is_active ? (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-green-100 text-green-700 dark:bg-green-500/10 dark:text-green-400">
                            {t("statusActive")}
                          </span>
                        ) : (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-red-100 text-red-700 dark:bg-red-500/10 dark:text-red-400">
                            {t("statusInactive")}
                          </span>
                        )}
                      </td>

                      {/* Actions */}
                      <td className="py-3">
                        {deleted || user.role === "admin" ? (
                          <span className="text-gray-400">-</span>
                        ) : (
                          <div className="flex items-center gap-2">
                            <UserMessageAction
                              locale={locale}
                              userId={user.id}
                              messageLabel={t("messageLabel")}
                              modalTitle={t("messageModalTitle")}
                              placeholderLabel={t("messagePlaceholder")}
                              sendLabel={t("sendLabel")}
                              cancelLabel={t("cancelLabel")}
                            />
                            <UserStatusAction
                              locale={locale}
                              userId={user.id}
                              isActive={user.is_active}
                              banLabel={t("banLabel")}
                              unbanLabel={t("unbanLabel")}
                              confirmBanTitle={t("confirmBanTitle")}
                              confirmUnbanTitle={t("confirmUnbanTitle")}
                              confirmBanBody={t("confirmBanBody", { name: user.name })}
                              confirmUnbanBody={t("confirmUnbanBody", { name: user.name })}
                              confirmLabel={t("confirmLabel")}
                              cancelLabel={t("cancelLabel")}
                            />
                            <UserDeleteAction
                              locale={locale}
                              userId={user.id}
                              userName={user.name}
                              deleteLabel={t("deleteLabel")}
                              modalTitle={t("deleteModalTitle")}
                              warningText={t("deleteWarningText")}
                              confirmInputLabel={t("deleteConfirmInputLabel")}
                              confirmLabel={t("confirmLabel")}
                              cancelLabel={t("cancelLabel")}
                            />
                          </div>
                        )}
                      </td>
                    </tr>
                  );
                })}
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
