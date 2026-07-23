"use client";

import { useEffect, useState } from "react";
import { ZoomIn } from "lucide-react";

interface IdentityCompareModalProps {
  idCardSrc: string;
  idCardAlt: string;
  idCardLabel: string;
  selfieSrc: string | null;
  selfieAlt: string;
  selfieLabel: string;
  noImageLabel: string;
}

export function IdentityCompareModal({
  idCardSrc,
  idCardAlt,
  idCardLabel,
  selfieSrc,
  selfieAlt,
  selfieLabel,
  noImageLabel,
}: IdentityCompareModalProps) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!open) return;

    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        setOpen(false);
      }
    };

    window.addEventListener("keydown", handleKeyDown);
    return () => {
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [open]);

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="relative h-12 w-12 rounded-[var(--radius-card)] overflow-hidden border border-[var(--color-border-light)] dark:border-white/10 cursor-pointer group"
      >
        <img src={idCardSrc} alt={idCardAlt} className="h-full w-full object-cover" />
        <span className="absolute inset-0 bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center">
          <ZoomIn className="h-4 w-4 text-white" />
        </span>
      </button>

      {open && (
        <div
          className="fixed inset-0 bg-black/80 z-50 flex items-center justify-center p-4"
          onClick={() => setOpen(false)}
        >
          <div
            className="flex items-stretch gap-0 bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] p-6 max-h-[90vh] max-w-[90vw] overflow-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex flex-col items-center gap-3 px-4">
              <span className="text-xs font-medium px-2.5 py-1 rounded-full bg-[var(--color-primary)]/10 text-[var(--color-primary)]">
                {selfieLabel}
              </span>
              {selfieSrc ? (
                <img
                  src={selfieSrc}
                  alt={selfieAlt}
                  className="max-h-[60vh] max-w-[35vw] rounded-[var(--radius-card)] object-contain"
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
                className="max-h-[60vh] max-w-[35vw] rounded-[var(--radius-card)] object-contain"
              />
            </div>
          </div>
        </div>
      )}
    </>
  );
}
