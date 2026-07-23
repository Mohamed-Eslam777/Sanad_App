import { getTranslations } from "next-intl/server";
import { fetchWithPermission } from "@/lib/dal";
import type { PaginatedResponse, VolunteerAdminView } from "@/lib/types";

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
                    {t("colName")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colEmail")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colPhone")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colAge")}
                  </th>
                  <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colGender")}
                  </th>
                  <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300">
                    {t("colDisability")}
                  </th>
                </tr>
              </thead>
              <tbody>
                {items.map((volunteer) => (
                  <tr
                    key={volunteer.id}
                    className="border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0"
                  >
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {volunteer.name}
                    </td>
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {volunteer.email}
                    </td>
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {volunteer.phone}
                    </td>
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {volunteer.age}
                    </td>
                    <td className="py-3 pe-4 text-gray-800 dark:text-gray-200">
                      {volunteer.gender}
                    </td>
                    <td className="py-3 text-gray-800 dark:text-gray-200">
                      {volunteer.disability_type ?? "-"}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </>
  );
}
