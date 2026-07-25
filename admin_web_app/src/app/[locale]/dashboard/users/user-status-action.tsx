"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { toggleUserStatusAction } from "./actions";

interface UserStatusActionProps {
  locale: string;
  userId: number;
  isActive: boolean;
  banLabel: string;
  unbanLabel: string;
  confirmBanTitle: string;
  confirmUnbanTitle: string;
  confirmBanBody: string;
  confirmUnbanBody: string;
  confirmLabel: string;
  cancelLabel: string;
}

export function UserStatusAction({
  locale,
  userId,
  isActive,
  banLabel,
  unbanLabel,
  confirmBanTitle,
  confirmUnbanTitle,
  confirmBanBody,
  confirmUnbanBody,
  confirmLabel,
  cancelLabel,
}: UserStatusActionProps) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const close = () => {
    if (isPending) return;
    setOpen(false);
    setError(null);
  };

  const handleConfirm = () => {
    setError(null);
    startTransition(async () => {
      const result = await toggleUserStatusAction(locale, userId, !isActive);
      if (result.ok) {
        setOpen(false);
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  return (
    <>
      {isActive ? (
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] border border-red-300 text-red-600 dark:border-red-800 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors"
        >
          {banLabel}
        </button>
      ) : (
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white hover:opacity-90 transition-opacity"
        >
          {unbanLabel}
        </button>
      )}

      {open && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={close}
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

            {error && (
              <p className="text-sm text-red-600 dark:text-red-400 mb-3">{error}</p>
            )}

            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={close}
                disabled={isPending}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 disabled:opacity-50"
              >
                {cancelLabel}
              </button>
              <button
                type="button"
                onClick={handleConfirm}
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
    </>
  );
}
