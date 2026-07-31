"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { resolveReportAction, dismissReportAction } from "./actions";

interface ReportActionButtonsProps {
  locale: string;
  reportId: number;
  resolveLabel: string;
  dismissLabel: string;
  confirmResolveTitle: string;
  confirmDismissTitle: string;
  notesPlaceholder: string;
  confirmLabel: string;
  cancelLabel: string;
}

export function ReportActionButtons({
  locale,
  reportId,
  resolveLabel,
  dismissLabel,
  confirmResolveTitle,
  confirmDismissTitle,
  notesPlaceholder,
  confirmLabel,
  cancelLabel,
}: ReportActionButtonsProps) {
  const router = useRouter();
  const [mode, setMode] = useState<"resolve" | "dismiss" | null>(null);
  const [notes, setNotes] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const close = () => {
    if (isPending) return;
    setMode(null);
    setNotes("");
    setError(null);
  };

  const handleConfirm = () => {
    setError(null);
    startTransition(async () => {
      const action =
        mode === "resolve" ? resolveReportAction : dismissReportAction;
      const result = await action(locale, reportId, notes);
      if (result.ok) {
        setMode(null);
        setNotes("");
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  return (
    <>
      {/* ── Action buttons row ── */}
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => setMode("resolve")}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white hover:opacity-90 transition-opacity"
        >
          {resolveLabel}
        </button>

        <button
          type="button"
          onClick={() => setMode("dismiss")}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] border border-red-300 text-red-600 dark:border-red-800 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors"
        >
          {dismissLabel}
        </button>
      </div>

      {/* ── Resolve / Dismiss Confirmation Modal ── */}
      {mode && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={close}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-w-sm w-full"
            onClick={(e) => e.stopPropagation()}
          >
            <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-3">
              {mode === "resolve" ? confirmResolveTitle : confirmDismissTitle}
            </h2>

            <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">
              {notesPlaceholder} <span className="text-gray-400 font-normal">(اختياري)</span>
            </label>
            <textarea
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder={notesPlaceholder}
              maxLength={500}
              rows={3}
              className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-transparent p-2.5 text-sm text-gray-800 dark:text-gray-200 mb-4 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)]"
            />

            {error && (
              <p className="text-sm text-red-600 dark:text-red-400 mb-3">
                {error}
              </p>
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
                  mode === "resolve"
                    ? "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white disabled:opacity-50"
                    : "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-red-600 text-white disabled:opacity-50"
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
