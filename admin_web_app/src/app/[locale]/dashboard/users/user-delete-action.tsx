"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { deleteUserAction } from "./actions";

interface UserDeleteActionProps {
  locale: string;
  userId: number;
  userName: string;
  deleteLabel: string;
  modalTitle: string;
  warningText: string;
  confirmInputLabel: string;
  confirmLabel: string;
  cancelLabel: string;
}

export function UserDeleteAction({
  locale,
  userId,
  userName,
  deleteLabel,
  modalTitle,
  warningText,
  confirmInputLabel,
  confirmLabel,
  cancelLabel,
}: UserDeleteActionProps) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [typed, setTyped] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const close = () => {
    if (isPending) return;
    setOpen(false);
    setError(null);
    setTyped("");
  };

  const handleConfirm = () => {
    setError(null);
    startTransition(async () => {
      const result = await deleteUserAction(locale, userId);
      if (result.ok) {
        setOpen(false);
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  const canConfirm = typed === userName && !isPending;

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] bg-red-600 text-white hover:bg-red-700 transition-colors"
      >
        {deleteLabel}
      </button>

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
              {modalTitle}
            </h2>
            <p className="text-sm text-red-600 dark:text-red-400 mb-4">
              {warningText}
            </p>

            <label className="block text-sm text-gray-700 dark:text-gray-300 mb-1">
              {confirmInputLabel}
            </label>
            <p className="text-sm font-medium text-gray-900 dark:text-white mb-2 select-all">
              {userName}
            </p>
            <input
              type="text"
              value={typed}
              onChange={(e) => setTyped(e.target.value)}
              className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 mb-4 focus:outline-none focus:ring-1 focus:ring-red-500"
            />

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
                disabled={!canConfirm}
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
