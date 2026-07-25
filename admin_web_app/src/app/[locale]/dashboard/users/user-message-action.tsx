"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { sendUserMessageAction } from "./actions";

interface UserMessageActionProps {
  locale: string;
  userId: number;
  messageLabel: string;
  modalTitle: string;
  placeholderLabel: string;
  sendLabel: string;
  cancelLabel: string;
}

export function UserMessageAction({
  locale,
  userId,
  messageLabel,
  modalTitle,
  placeholderLabel,
  sendLabel,
  cancelLabel,
}: UserMessageActionProps) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const close = () => {
    if (isPending) return;
    setOpen(false);
    setError(null);
    setMessage("");
  };

  const handleSend = () => {
    setError(null);
    startTransition(async () => {
      const result = await sendUserMessageAction(locale, userId, message);
      if (result.ok) {
        setOpen(false);
        setMessage("");
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  const canSend = message.trim().length > 0 && !isPending;

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] border border-gray-300 text-gray-600 dark:border-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors"
      >
        {messageLabel}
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

            <textarea
              value={message}
              onChange={(e) => setMessage(e.target.value)}
              placeholder={placeholderLabel}
              maxLength={1000}
              required
              rows={4}
              className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 placeholder:text-gray-400 dark:placeholder:text-gray-500 resize-none mb-4 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)]"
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
                onClick={handleSend}
                disabled={!canSend}
                className="text-sm px-4 py-2 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white disabled:opacity-50"
              >
                {isPending ? "..." : sendLabel}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
