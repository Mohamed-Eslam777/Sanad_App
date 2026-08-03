"use client";

import { useRouter, usePathname } from "next/navigation";

export function ClearFiltersLink({ label }: { label: string }) {
  const router = useRouter();
  const pathname = usePathname();

  return (
    <button
      type="button"
      onClick={() => router.push(pathname)}
      className="self-end rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-4 py-2 text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors"
    >
      {label}
    </button>
  );
}
