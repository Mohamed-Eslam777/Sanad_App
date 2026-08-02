"use client";

import { useState, useTransition, useRef, useEffect } from "react";
import { useRouter } from "next/navigation";
import { useTranslations } from "next-intl";
import {
  deleteUserAction,
  toggleUserStatusAction,
  sendUserMessageAction,
} from "./actions";

interface UserActionsDropdownProps {
  locale: string;
  userId: number;
  userName: string;
  isActive: boolean;
  isAdmin: boolean;
  
  // Translations
  messageLabel: string;
  messageModalTitle: string;
  messagePlaceholder: string;
  sendLabel: string;
  
  banLabel: string;
  unbanLabel: string;
  confirmBanTitle: string;
  confirmUnbanTitle: string;
  confirmBanBody: string;
  confirmUnbanBody: string;
  
  deleteLabel: string;
  deleteModalTitle: string;
  deleteWarningText: string;
  deleteConfirmInputLabel: string;
  
  confirmLabel: string;
  cancelLabel: string;
}

export function UserActionsDropdown({
  locale,
  userId,
  userName,
  isActive,
  isAdmin,
  messageLabel,
  messageModalTitle,
  messagePlaceholder,
  sendLabel,
  banLabel,
  unbanLabel,
  confirmBanTitle,
  confirmUnbanTitle,
  confirmBanBody,
  confirmUnbanBody,
  deleteLabel,
  deleteModalTitle,
  deleteWarningText,
  deleteConfirmInputLabel,
  confirmLabel,
  cancelLabel,
}: UserActionsDropdownProps) {
  const t = useTranslations("UsersPage");
  const router = useRouter();
  const [menuOpen, setMenuOpen] = useState(false);
  const [modalMode, setModalMode] = useState<"message" | "status" | "delete" | null>(null);
  
  // Shared state for modals
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();
  
  // Mode-specific state
  const [messageText, setMessageText] = useState("");
  const [deleteTyped, setDeleteTyped] = useState("");

  const menuRef = useRef<HTMLDivElement>(null);

  // Close dropdown on click outside
  useEffect(() => {
    function handleClickOutside(e: MouseEvent) {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        setMenuOpen(false);
      }
    }
    if (menuOpen) document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, [menuOpen]);

  const closeDropdown = () => setMenuOpen(false);

  const closeModal = () => {
    if (isPending) return;
    setModalMode(null);
    setError(null);
    setMessageText("");
    setDeleteTyped("");
  };

  const handleAction = (mode: "message" | "status" | "delete") => {
    closeDropdown();
    if (isAdmin) return;
    setModalMode(mode);
  };

  // --- Handlers ---
  const handleMessage = () => {
    if (!messageText.trim()) return;
    setError(null);
    startTransition(async () => {
      const result = await sendUserMessageAction(locale, userId, messageText);
      if (result.ok) {
        closeModal();
      } else {
        setError(result.error);
      }
    });
  };

  const handleStatusToggle = () => {
    setError(null);
    startTransition(async () => {
      const result = await toggleUserStatusAction(locale, userId, !isActive);
      if (result.ok) {
        closeModal();
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  const handleDelete = () => {
    setError(null);
    startTransition(async () => {
      const result = await deleteUserAction(locale, userId);
      if (result.ok) {
        closeModal();
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  const isDeleteButtonDisabled = deleteTyped !== userName || isPending;

  return (
    <>
      <div className="relative inline-block text-left" ref={menuRef}>
        <button
          type="button"
          onClick={() => setMenuOpen(!menuOpen)}
          disabled={isAdmin}
          className="p-1.5 rounded-full text-gray-500 hover:text-gray-700 hover:bg-gray-100 dark:text-gray-400 dark:hover:text-gray-200 dark:hover:bg-white/10 transition-colors disabled:opacity-30 disabled:cursor-not-allowed"
          title={t("moreActionsLabel")}
        >
          <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="12" cy="12" r="1"/><circle cx="12" cy="5" r="1"/><circle cx="12" cy="19" r="1"/></svg>
        </button>

        {menuOpen && !isAdmin && (
          <div className="absolute right-0 rtl:right-auto rtl:left-0 z-20 mt-1 w-40 origin-top-right rounded-md bg-white dark:bg-[var(--color-surface-dark)] shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none border border-[var(--color-border-light)] dark:border-white/10">
            <div className="py-1">
              <button
                onClick={() => handleAction("message")}
                className="block w-full px-4 py-2 text-sm text-start text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/5 transition-colors"
              >
                {messageLabel}
              </button>
              <button
                onClick={() => handleAction("status")}
                className="block w-full px-4 py-2 text-sm text-start text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/5 transition-colors"
              >
                {isActive ? banLabel : unbanLabel}
              </button>
              <button
                onClick={() => handleAction("delete")}
                className="block w-full px-4 py-2 text-sm text-start text-red-600 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-900/20 transition-colors"
              >
                {deleteLabel}
              </button>
            </div>
          </div>
        )}
      </div>

      {/* ── Message Modal ── */}
      {modalMode === "message" && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={closeModal}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-w-sm w-full"
            onClick={(e) => e.stopPropagation()}
          >
            <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-4">
              {messageModalTitle}
            </h2>
            <textarea
              value={messageText}
              onChange={(e) => setMessageText(e.target.value)}
              placeholder={messagePlaceholder}
              rows={4}
              className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 mb-4 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)] resize-none"
            />
            {error && <p className="text-sm text-red-600 dark:text-red-400 mb-3">{error}</p>}
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={closeModal}
                disabled={isPending}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 disabled:opacity-50"
              >
                {cancelLabel}
              </button>
              <button
                type="button"
                onClick={handleMessage}
                disabled={!messageText.trim() || isPending}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white disabled:opacity-50"
              >
                {isPending ? "..." : sendLabel}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* ── Status (Ban/Unban) Modal ── */}
      {modalMode === "status" && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={closeModal}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-w-sm w-full"
            onClick={(e) => e.stopPropagation()}
          >
            <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-2">
              {isActive ? confirmBanTitle : confirmUnbanTitle}
            </h2>
            <p className="text-sm text-gray-600 dark:text-gray-400 mb-5">
              {isActive ? confirmBanBody : confirmUnbanBody}
            </p>
            {error && <p className="text-sm text-red-600 dark:text-red-400 mb-3">{error}</p>}
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={closeModal}
                disabled={isPending}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 disabled:opacity-50"
              >
                {cancelLabel}
              </button>
              <button
                type="button"
                onClick={handleStatusToggle}
                disabled={isPending}
                className={
                  isActive
                    ? "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-red-600 text-white disabled:opacity-50"
                    : "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white disabled:opacity-50"
                }
              >
                {isPending ? "..." : confirmLabel}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* ── Delete Modal ── */}
      {modalMode === "delete" && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={closeModal}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-w-sm w-full"
            onClick={(e) => e.stopPropagation()}
          >
            <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-2">
              {deleteModalTitle}
            </h2>
            <p className="text-sm text-red-600 dark:text-red-400 mb-4">
              {deleteWarningText}
            </p>

            <label className="block text-sm text-gray-700 dark:text-gray-300 mb-1">
              {deleteConfirmInputLabel}
            </label>
            <p className="text-sm font-medium text-gray-900 dark:text-white mb-2 select-all bg-gray-100 dark:bg-white/10 p-2 rounded">
              {userName}
            </p>
            <input
              type="text"
              value={deleteTyped}
              onChange={(e) => setDeleteTyped(e.target.value)}
              className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 mb-4 focus:outline-none focus:ring-1 focus:ring-red-500"
            />

            {error && <p className="text-sm text-red-600 dark:text-red-400 mb-3">{error}</p>}

            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={closeModal}
                disabled={isPending}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 disabled:opacity-50"
              >
                {cancelLabel}
              </button>
              <button
                type="button"
                onClick={handleDelete}
                disabled={isDeleteButtonDisabled}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] bg-red-600 text-white disabled:opacity-50"
              >
                {isPending ? "..." : confirmLabel}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
