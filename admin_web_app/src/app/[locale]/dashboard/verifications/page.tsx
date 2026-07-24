import { getTranslations } from "next-intl/server";
import { IdentityCompareModal } from "@/components/identity-compare-modal";
import { VerificationActions } from "./verification-actions";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, VolunteerAdminView } from "@/lib/types";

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

export default async function VerificationsPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  const t = await getTranslations("VerificationsPage");

  const result = await fetchWithPermission<PaginatedResponse<VolunteerAdminView>>(
    locale,
    "/admin/verifications/pending?skip=0&limit=20"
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

  const { items } = result.data;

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
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colVolunteer")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colPhone")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDetails")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDisability")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colIdentity")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colActions")}
                  </th>
                </tr>
              </thead>
              <tbody>
                {items.map((volunteer) => {
                  const selfieUrl = getImageUrl(volunteer.selfie_path);
                  const idCardUrl = getImageUrl(volunteer.id_card_path);
                  const initial = volunteer.name?.charAt(0)?.toUpperCase() ?? "?";

                  return (
                    <tr
                      key={volunteer.id}
                      className="border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0"
                    >
                      <td className="py-3 pe-4">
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
                              {volunteer.name}
                            </p>
                            <p className="text-xs text-gray-500 dark:text-gray-400 truncate">
                              {volunteer.email}
                            </p>
                          </div>
                        </div>
                      </td>
                      <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                        {volunteer.phone}
                      </td>
                      <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                        {volunteer.gender} · {volunteer.age}
                      </td>
                      <td className="py-3 pe-4">
                        {volunteer.disability_type ? (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                            {volunteer.disability_type}
                          </span>
                        ) : (
                          <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-500 dark:bg-white/5 dark:text-gray-400">
                            {t("noneLabel")}
                          </span>
                        )}
                      </td>
                      <td className="py-3 pe-4">
                        {idCardUrl ? (
                          <IdentityCompareModal
                            idCardSrc={idCardUrl}
                            idCardAlt=""
                            idCardLabel={t("modalIdCardLabel")}
                            selfieSrc={selfieUrl}
                            selfieAlt=""
                            selfieLabel={t("modalSelfieLabel")}
                            noImageLabel={t("noneLabel")}
                          />
                        ) : (
                          <span className="text-gray-400">{t("noIdentity")}</span>
                        )}
                      </td>
                      <td className="py-3">
                        <VerificationActions
                          locale={locale}
                          volunteerId={volunteer.id}
                          approveLabel={t("approveLabel")}
                          rejectLabel={t("rejectLabel")}
                          confirmApproveTitle={t("confirmApproveTitle")}
                          confirmApproveBody={t("confirmApproveBody", { name: volunteer.name })}
                          confirmLabel={t("confirmLabel")}
                          cancelLabel={t("cancelLabel")}
                          rejectReasonLabel={t("rejectReasonLabel")}
                          rejectReasonPlaceholder={t("rejectReasonPlaceholder")}
                          confirmRejectLabel={t("confirmRejectLabel")}
                        />
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </>
  );
}
