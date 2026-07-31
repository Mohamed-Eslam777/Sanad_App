"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { approveVolunteerAction, rejectVolunteerAction } from "./actions";

interface VerificationActionsProps {
  locale: string;
  volunteerId: number;
  approveLabel: string;
  rejectLabel: string;
  confirmApproveTitle: string;
  confirmApproveBody: string;
  confirmLabel: string;
  cancelLabel: string;
  rejectReasonLabel: string;
  rejectReasonPlaceholder: string;
  confirmRejectLabel: string;
}

export function VerificationActions({
  locale,
  volunteerId,
  approveLabel,
  rejectLabel,
  confirmApproveTitle,
  confirmApproveBody,
  confirmLabel,
  cancelLabel,
  rejectReasonLabel,
  rejectReasonPlaceholder,
  confirmRejectLabel,
}: VerificationActionsProps) {
  const router = useRouter();
  const [mode, setMode] = useState<"approve" | "reject" | null>(null);
  const [reason, setReason] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const close = () => {
    if (isPending) return;
    setMode(null);
    setReason("");
    setError(null);
  };

  const handleApprove = () => {
    setError(null);
    startTransition(async () => {
      const result = await approveVolunteerAction(locale, volunteerId);
      if (result.ok) {
        setMode(null);
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  const handleReject = () => {
    setError(null);
    startTransition(async () => {
      const result = await rejectVolunteerAction(locale, volunteerId, reason);
      if (result.ok) {
        setMode(null);
        setReason("");
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  };

  return (
    <>
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => setMode("approve")}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] border border-[var(--color-primary)] text-[var(--color-primary)] hover:bg-[var(--color-primary)]/10 transition-colors"
        >
          {approveLabel}
        </button>
        <button
          type="button"
          onClick={() => setMode("reject")}
          className="text-xs font-medium px-3 py-1.5 rounded-[var(--radius-card)] border border-red-300 text-red-600 dark:border-red-800 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors"
        >
          {rejectLabel}
        </button>
      </div>

      {mode && (
        <div
          className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4"
          onClick={close}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-w-sm w-full"
            onClick={(e) => e.stopPropagation()}
          >
            {mode === "approve" ? (
              <>
                <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-2">
                  {confirmApproveTitle}
                </h2>
                <p className="text-sm text-gray-600 dark:text-gray-400 mb-5">
                  {confirmApproveBody}
                </p>
              </>
            ) : (
              <>
                <h2 className="text-base font-semibold text-gray-900 dark:text-white mb-3">
                  {rejectReasonLabel}
                </h2>
                <textarea
                  value={reason}
                  onChange={(e) => setReason(e.target.value)}
                  placeholder={rejectReasonPlaceholder}
                  maxLength={500}
                  rows={3}
                  className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-transparent p-2.5 text-sm text-gray-800 dark:text-gray-200 mb-4 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)]"
                />
              </>
            )}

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
                onClick={mode === "approve" ? handleApprove : handleReject}
                disabled={isPending || (mode === "reject" && reason.trim().length === 0)}
                className={
                  mode === "approve"
                    ? "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-[var(--color-primary)] text-white disabled:opacity-50"
                    : "text-sm px-4 py-2 rounded-[var(--radius-card)] bg-red-600 text-white disabled:opacity-50"
                }
              >
                {isPending ? "..." : mode === "approve" ? confirmLabel : confirmRejectLabel}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
