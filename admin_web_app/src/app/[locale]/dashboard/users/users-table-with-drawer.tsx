"use client";

import { useState } from "react";
import type { UserAdminView } from "@/lib/types";
import { UserActionsDropdown } from "./user-actions-dropdown";
import { UserProfileDrawer } from "./user-profile-drawer";

interface UsersTableWithDrawerProps {
  locale: string;
  items: UserAdminView[];
  
  // Translations
  t: Record<string, string>;
}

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

export function UsersTableWithDrawer({ locale, items, t }: UsersTableWithDrawerProps) {
  const [selectedUser, setSelectedUser] = useState<UserAdminView | null>(null);

  if (items.length === 0) {
    return <p className="text-gray-600 dark:text-gray-400">{t.empty}</p>;
  }

  return (
    <>
      <div className="overflow-x-auto">
        <table className="w-full text-sm text-start">
          <thead>
            <tr className="border-b border-[var(--color-border-light)] dark:border-white/10">
              <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                {t.colUser}
              </th>
              <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                {t.colRole}
              </th>
              <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                {t.colPhone}
              </th>
              <th className="pb-3 pe-4 text-start font-semibold text-gray-700 dark:text-gray-300">
                {t.colStatus}
              </th>
              <th className="pb-3 text-start font-semibold text-gray-700 dark:text-gray-300 w-16">
                {t.colActions}
              </th>
            </tr>
          </thead>
          <tbody>
            {items.map((user) => {
              const deleted = isDeletedUser(user.name);
              const selfieUrl = getImageUrl(user.selfie_path);
              const initial = user.name?.charAt(0)?.toUpperCase() ?? "?";
              const isAdmin = user.role === "admin";

              return (
                <tr
                  key={user.id}
                  className={`border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 even:bg-gray-50 dark:even:bg-white/[0.02] hover:bg-gray-100 dark:hover:bg-white/5 transition-colors ${
                    deleted ? "opacity-50" : ""
                  }`}
                >
                  {/* User */}
                  <td className="py-3 pe-4">
                    {deleted ? (
                      <div className="flex items-center gap-3 cursor-not-allowed">
                        <div className="h-10 w-10 rounded-full bg-gray-200 dark:bg-white/5 flex items-center justify-center text-sm font-medium flex-shrink-0 text-gray-400 dark:text-gray-600">
                          ✕
                        </div>
                        <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-gray-100 text-gray-500 dark:bg-white/5 dark:text-gray-500">
                          {t.deletedUserLabel}
                        </span>
                      </div>
                    ) : (
                      <div 
                        className="flex items-center gap-3 cursor-pointer group"
                        onClick={() => setSelectedUser(user)}
                        title="View Profile"
                      >
                        {selfieUrl ? (
                          <img
                            src={selfieUrl}
                            alt=""
                            className="h-10 w-10 rounded-full object-cover border border-[var(--color-border-light)] dark:border-white/10 flex-shrink-0 group-hover:ring-2 group-hover:ring-[var(--color-primary)] transition-all"
                          />
                        ) : (
                          <div className="h-10 w-10 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)] flex items-center justify-center text-sm font-medium flex-shrink-0 group-hover:ring-2 group-hover:ring-[var(--color-primary)] transition-all">
                            {initial}
                          </div>
                        )}
                        <div className="min-w-0">
                          <p className="font-medium text-gray-800 dark:text-gray-200 truncate group-hover:text-[var(--color-primary)] transition-colors">
                            {user.name}
                          </p>
                          <p className="text-xs text-gray-500 dark:text-gray-400 truncate">
                            {user.email}
                          </p>
                        </div>
                      </div>
                    )}
                  </td>

                  {/* Role */}
                  <td className="py-3 pe-4">
                    {isAdmin ? (
                      <span className="text-sm font-semibold text-purple-600 dark:text-purple-400">
                        {t.roleAdmin}
                      </span>
                    ) : user.role === "volunteer" ? (
                      <span className="text-sm font-semibold text-[var(--color-primary)]">
                        {t.roleVolunteer}
                      </span>
                    ) : (
                      <span className="text-sm font-semibold text-blue-600 dark:text-blue-400">
                        {t.roleIndividual}
                      </span>
                    )}
                  </td>

                  {/* Phone */}
                  <td className="py-3 pe-4 text-gray-800 dark:text-gray-200 whitespace-nowrap">
                    <div className="text-start">
                      <span dir="ltr" className="inline-block text-end">
                        {user.phone}
                      </span>
                    </div>
                  </td>

                  {/* Status */}
                  <td className="py-3 pe-4">
                    {user.is_active ? (
                      <span className="text-sm font-semibold text-green-600 dark:text-green-400">
                        {t.statusActive}
                      </span>
                    ) : (
                      <span className="text-sm font-semibold text-red-600 dark:text-red-400">
                        {t.statusInactive}
                      </span>
                    )}
                  </td>

                  {/* Actions */}
                  <td className="py-3 text-center">
                    {deleted ? (
                      <span className="text-gray-400">-</span>
                    ) : (
                      <UserActionsDropdown
                        locale={locale}
                        userId={user.id}
                        userName={user.name!}
                        isActive={user.is_active}
                        isAdmin={isAdmin}
                        messageLabel={t.messageLabel}
                        messageModalTitle={t.messageModalTitle}
                        messagePlaceholder={t.messagePlaceholder}
                        sendLabel={t.sendLabel}
                        banLabel={t.banLabel}
                        unbanLabel={t.unbanLabel}
                        confirmBanTitle={t.confirmBanTitle}
                        confirmUnbanTitle={t.confirmUnbanTitle}
                        confirmBanBody={t.confirmBanBody?.replace("{name}", user.name ?? "") ?? ""}
                        confirmUnbanBody={t.confirmUnbanBody?.replace("{name}", user.name ?? "") ?? ""}
                        deleteLabel={t.deleteLabel}
                        deleteModalTitle={t.deleteModalTitle}
                        deleteWarningText={t.deleteWarningText}
                        deleteConfirmInputLabel={t.deleteConfirmInputLabel}
                        confirmLabel={t.confirmLabel}
                        cancelLabel={t.cancelLabel}
                      />
                    )}
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      <UserProfileDrawer
        user={selectedUser}
        onClose={() => setSelectedUser(null)}
        locale={locale}
        closeLabel="Close"
        roleLabel={t.colRole}
        statusLabel={t.colStatus}
        phoneLabel={t.colPhone}
        emailLabel="Email"
        roleAdmin={t.roleAdmin}
        roleVolunteer={t.roleVolunteer}
        roleIndividual={t.roleIndividual}
        statusActive={t.statusActive}
        statusInactive={t.statusInactive}
      />
    </>
  );
}
