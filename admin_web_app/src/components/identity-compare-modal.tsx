"use client";

import { useEffect, useState, useTransition } from "react";
import { ZoomIn, X, Loader2 } from "lucide-react";

interface IdentityCompareModalProps {
  idCardSrc: string;
  idCardAlt: string;
  idCardLabel: string;
  selfieSrc: string | null;
  selfieAlt: string;
  selfieLabel: string;
  noImageLabel: string;
  viewDocumentsLabel?: string;
  approveLabel?: string;
  rejectLabel?: string;
  cancelLabel?: string;
  rejectReasonPlaceholder?: string;
  onApprove?: () => Promise<{ ok: boolean; error?: string } | void>;
  onReject?: (reason: string) => Promise<{ ok: boolean; error?: string } | void>;
}

export function IdentityCompareModal({
  idCardSrc,
  idCardAlt,
  idCardLabel,
  selfieSrc,
  selfieAlt,
  selfieLabel,
  noImageLabel,
  viewDocumentsLabel = "عرض الوثائق",
  approveLabel = "قبول",
  rejectLabel = "رفض",
  cancelLabel = "إلغاء",
  rejectReasonPlaceholder = "سبب الرفض...",
  onApprove,
  onReject,
}: IdentityCompareModalProps) {
  const [open, setOpen] = useState(false);
  const [mode, setMode] = useState<"view" | "reject">("view");
  const [reason, setReason] = useState("");
  const [isPending, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) {
      setMode("view");
      setReason("");
      setError(null);
      return;
    }

    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape" && !isPending) {
        setOpen(false);
      }
    };

    window.addEventListener("keydown", handleKeyDown);
    return () => {
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [open, isPending]);

  const handleApprove = () => {
    if (!onApprove) return;
    setError(null);
    startTransition(async () => {
      const res = await onApprove();
      if (res && res.ok === false) {
        setError(res.error || "حدث خطأ");
      } else {
        setOpen(false);
      }
    });
  };

  const handleReject = () => {
    if (mode === "view") {
      setMode("reject");
      return;
    }
    
    if (!onReject) return;
    setError(null);
    startTransition(async () => {
      const res = await onReject(reason);
      if (res && res.ok === false) {
        setError(res.error || "حدث خطأ");
      } else {
        setOpen(false);
      }
    });
  };

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="flex items-center gap-1.5 px-3 py-1.5 rounded-[var(--radius-card)] border border-gray-300 dark:border-white/10 text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors text-xs font-medium"
      >
        <ZoomIn className="h-3.5 w-3.5" />
        <span>{viewDocumentsLabel}</span>
      </button>

      {open && (
        <div
          className="fixed inset-0 bg-black/80 z-50 flex items-center justify-center p-4"
          onClick={() => { if (!isPending) setOpen(false); }}
        >
          <div
            className="flex flex-col bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] max-h-[90vh] max-w-[90vw] overflow-hidden"
            onClick={(e) => e.stopPropagation()}
          >
            {/* Header with Close */}
            <div className="flex items-center justify-end p-3 border-b border-[var(--color-border-light)] dark:border-white/10">
              <button
                type="button"
                onClick={() => setOpen(false)}
                disabled={isPending}
                className="p-1 rounded-full hover:bg-gray-100 dark:hover:bg-white/10 text-gray-500 transition-colors disabled:opacity-50"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            {/* Content (Images) */}
            <div className="flex items-stretch gap-0 p-6 overflow-auto">
              <div className="flex flex-col items-center gap-3 px-4">
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                  {selfieLabel}
                </span>
                {selfieSrc ? (
                  <img
                    src={selfieSrc}
                    alt={selfieAlt}
                    className="max-h-[50vh] max-w-[35vw] rounded-[var(--radius-card)] object-contain"
                  />
                ) : (
                  <p className="text-sm text-gray-500 dark:text-gray-400 self-center">{noImageLabel}</p>
                )}
              </div>
              <div className="w-px bg-[var(--color-border-light)] dark:bg-white/10 mx-2" />
              <div className="flex flex-col items-center gap-3 px-4">
                <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                  {idCardLabel}
                </span>
                <img
                  src={idCardSrc}
                  alt={idCardAlt}
                  className="max-h-[50vh] max-w-[35vw] rounded-[var(--radius-card)] object-contain"
                />
              </div>
            </div>

            {/* Footer with Actions */}
            <div className="p-4 border-t border-[var(--color-border-light)] dark:border-white/10 bg-gray-50 dark:bg-white/[0.02]">
              {mode === "reject" ? (
                <div className="flex flex-col gap-3">
                  <textarea
                    value={reason}
                    onChange={(e) => setReason(e.target.value)}
                    placeholder={rejectReasonPlaceholder}
                    maxLength={500}
                    rows={2}
                    className="w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-black/20 p-2.5 text-sm text-gray-800 dark:text-gray-200 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)]"
                  />
                  {error && <p className="text-sm text-red-600 dark:text-red-400">{error}</p>}
                  <div className="flex items-center justify-end gap-2">
                    <button
                      type="button"
                      onClick={() => setMode("view")}
                      disabled={isPending}
                      className="text-sm font-medium px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 disabled:opacity-50"
                    >
                      {cancelLabel}
                    </button>
                    <button
                      type="button"
                      onClick={handleReject}
                      disabled={isPending || reason.trim().length === 0}
                      className="flex items-center gap-2 text-sm font-medium px-4 py-2 rounded-[var(--radius-card)] bg-red-600 text-white hover:opacity-90 transition-opacity disabled:opacity-50"
                    >
                      {isPending && <Loader2 className="h-4 w-4 animate-spin" />}
                      {rejectLabel}
                    </button>
                  </div>
                </div>
              ) : (
                <div className="flex items-center justify-between">
                  {error ? (
                    <p className="text-sm text-red-600 dark:text-red-400">{error}</p>
                  ) : (
                    <div />
                  )}
                  
                  {onApprove && onReject && (
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={handleReject}
                        disabled={isPending}
                        className="text-sm font-medium px-6 py-2 rounded-[var(--radius-card)] border border-red-300 text-red-600 dark:border-red-800 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors disabled:opacity-50"
                      >
                        {rejectLabel}
                      </button>
                      <button
                        type="button"
                        onClick={handleApprove}
                        disabled={isPending}
                        className="flex items-center gap-2 text-sm font-medium px-6 py-2 rounded-[var(--radius-card)] bg-teal-600 text-white hover:bg-teal-700 transition-colors disabled:opacity-50"
                      >
                        {isPending && <Loader2 className="h-4 w-4 animate-spin" />}
                        {approveLabel}
                      </button>
                    </div>
                  )}
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </>
  );
}
