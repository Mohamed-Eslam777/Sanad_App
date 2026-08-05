"use client";

import { useState, useEffect } from "react";
import { Code2, X } from "lucide-react";

interface AuditLogDetailCellProps {
  formattedText: string;
  rawDetails: Record<string, unknown> | null;
  viewLabel: string;
  modalTitle: string;
  closeLabel: string;
}

export function AuditLogDetailCell({
  formattedText,
  rawDetails,
  viewLabel,
  modalTitle,
  closeLabel,
}: AuditLogDetailCellProps) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!open) return;
    function handleKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") setOpen(false);
    }
    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, [open]);

  return (
    <div className="flex items-center gap-2 min-w-0">
      <span
        className="truncate"
        title={formattedText !== "-" ? formattedText : undefined}
      >
        {formattedText}
      </span>

      {rawDetails && (
        <button
          type="button"
          onClick={() => setOpen(true)}
          title={viewLabel}
          className="shrink-0 text-gray-400 hover:text-[var(--color-primary)] transition-colors"
        >
          <Code2 className="h-3.5 w-3.5" />
        </button>
      )}

      {open && rawDetails && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
          onClick={(e) => {
            if (e.target === e.currentTarget) setOpen(false);
          }}
        >
          <div className="w-full max-w-lg rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow-lg p-4 max-h-[80vh] overflow-y-auto">
            <div className="flex items-center justify-between mb-3">
              <h3 className="text-sm font-semibold text-gray-800 dark:text-gray-200">
                {modalTitle}
              </h3>
              <button
                type="button"
                onClick={() => setOpen(false)}
                className="text-gray-400 hover:text-gray-600 dark:hover:text-gray-200 transition-colors"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <pre
              dir="ltr"
              className="text-xs text-start bg-gray-50 dark:bg-white/5 rounded-[var(--radius-card)] p-3 overflow-x-auto text-gray-700 dark:text-gray-300"
            >
              {JSON.stringify(rawDetails, null, 2)}
            </pre>
            <button
              type="button"
              onClick={() => setOpen(false)}
              className="mt-3 w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-sm px-4 py-2 text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors"
            >
              {closeLabel}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
