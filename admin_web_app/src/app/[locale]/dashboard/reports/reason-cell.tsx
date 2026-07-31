"use client";

import { useState } from "react";

export function ReasonCell({ reason }: { reason: string }) {
  const [isOpen, setIsOpen] = useState(false);

  return (
    <>
      <div className="flex items-center gap-2">
        <span
          dir="auto"
          className="max-w-[150px] sm:max-w-xs truncate inline-block text-gray-800 dark:text-gray-200"
          title={reason}
        >
          {reason}
        </span>
        {reason.length > 20 && (
          <button
            onClick={() => setIsOpen(true)}
            className="text-xs text-blue-600 dark:text-blue-400 hover:underline flex-shrink-0"
          >
            التفاصيل
          </button>
        )}
      </div>

      {isOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50"
          onClick={() => setIsOpen(false)}
        >
          <div
            className="bg-white dark:bg-[var(--color-surface-dark)] p-6 rounded-[var(--radius-card)] max-w-lg w-full shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex justify-between items-center mb-4">
              <h3 className="font-semibold text-gray-900 dark:text-white">
                تفاصيل البلاغ
              </h3>
              <button
                onClick={() => setIsOpen(false)}
                className="text-gray-500 hover:text-gray-700 dark:text-gray-400 dark:hover:text-gray-200 text-xl leading-none"
              >
                &times;
              </button>
            </div>
            <p
              dir="auto"
              className="whitespace-pre-wrap text-sm leading-relaxed text-gray-700 dark:text-gray-300"
            >
              {reason}
            </p>
          </div>
        </div>
      )}
    </>
  );
}
