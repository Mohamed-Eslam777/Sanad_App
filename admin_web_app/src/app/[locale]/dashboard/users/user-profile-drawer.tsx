"use client";

import { useEffect } from "react";
import type { UserAdminView } from "@/lib/types";

interface UserProfileDrawerProps {
  user: UserAdminView | null;
  onClose: () => void;
  // Translation strings
  locale: string;
  closeLabel: string;
  roleLabel: string;
  statusLabel: string;
  phoneLabel: string;
  emailLabel: string;
  roleAdmin: string;
  roleVolunteer: string;
  roleIndividual: string;
  statusActive: string;
  statusInactive: string;
}



export function UserProfileDrawer({
  user,
  onClose,
  locale,
  closeLabel,
  roleLabel,
  statusLabel,
  phoneLabel,
  emailLabel,
  roleAdmin,
  roleVolunteer,
  roleIndividual,
  statusActive,
  statusInactive,
}: UserProfileDrawerProps) {
  
  // Close on Escape key
  useEffect(() => {
    if (!user) return;
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, [user, onClose]);

  // Prevent background scrolling when open
  useEffect(() => {
    if (user) {
      document.body.style.overflow = "hidden";
    } else {
      document.body.style.overflow = "";
    }
    return () => { document.body.style.overflow = ""; };
  }, [user]);

  if (!user) return null;

  const initial = user.name?.charAt(0)?.toUpperCase() ?? "?";
  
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

  const selfieUrl = getImageUrl(user.selfie_path);

  return (
    <>
      {/* Backdrop */}
      <div 
        className="fixed inset-0 bg-black/50 z-40 transition-opacity"
        onClick={onClose}
        aria-hidden="true"
      />

      {/* Drawer */}
      <div
        className="fixed inset-y-0 start-0 z-50 w-full max-w-sm bg-white dark:bg-[var(--color-surface-dark)] shadow-xl overflow-y-auto transform transition-transform"
        role="dialog"
        aria-modal="true"
      >
        <div className="p-6">
          {/* Header */}
          <div className="flex items-center justify-between mb-8">
            <button
              onClick={onClose}
              className="p-2 -ms-2 text-gray-500 hover:text-gray-700 hover:bg-gray-100 dark:text-gray-400 dark:hover:text-gray-200 dark:hover:bg-white/10 rounded-full transition-colors"
              title={closeLabel}
            >
              <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
          </div>

          {/* Profile Header */}
          <div className="flex flex-col items-center text-center mb-8">
            {selfieUrl ? (
              <img
                src={selfieUrl}
                alt={user.name}
                className="w-24 h-24 rounded-full object-cover border-4 border-white dark:border-[var(--color-surface-dark)] shadow-lg mb-4"
              />
            ) : (
              <div className="w-24 h-24 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)] flex items-center justify-center text-3xl font-medium shadow-sm mb-4">
                {initial}
              </div>
            )}
            <h2 className="text-xl font-bold text-gray-900 dark:text-white mb-1">
              {user.name}
            </h2>
            <p className="text-sm text-gray-500 dark:text-gray-400 mb-3">
              {user.email}
            </p>
            
            <div className="flex items-center gap-2">
              {user.is_active ? (
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-green-100 text-green-700 dark:bg-green-500/10 dark:text-green-400">
                  {statusActive}
                </span>
              ) : (
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-red-100 text-red-700 dark:bg-red-500/10 dark:text-red-400">
                  {statusInactive}
                </span>
              )}
              {user.role === "admin" ? (
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-purple-100 text-purple-700 dark:bg-purple-500/10 dark:text-purple-400">
                  {roleAdmin}
                </span>
              ) : user.role === "volunteer" ? (
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                  {roleVolunteer}
                </span>
              ) : (
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-blue-100 text-blue-800 dark:bg-blue-900/30 dark:text-blue-300">
                  {roleIndividual}
                </span>
              )}
            </div>
          </div>

          {/* Details List */}
          <div className="space-y-4">
            <div className="bg-gray-50 dark:bg-white/[0.02] rounded-xl p-4 border border-[var(--color-border-light)] dark:border-white/10">
              <h3 className="text-xs font-semibold text-gray-500 dark:text-gray-400 uppercase tracking-wider mb-4">
                Profile Details
              </h3>
              
              <div className="space-y-3 text-sm">
                <div className="flex justify-between items-center">
                  <span className="text-gray-500 dark:text-gray-400">{phoneLabel}</span>
                  <span className="font-medium text-gray-900 dark:text-white" dir="ltr">{user.phone}</span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-gray-500 dark:text-gray-400">{emailLabel}</span>
                  <span className="font-medium text-gray-900 dark:text-white">{user.email}</span>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </>
  );
}
