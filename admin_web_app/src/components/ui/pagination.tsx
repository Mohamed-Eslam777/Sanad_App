"use client";

import { useRouter, usePathname, useSearchParams } from "next/navigation";

interface PaginationProps {
  total: number;
  skip: number;
  limit: number;
  prevLabel?: string;
  nextLabel?: string;
}

export function Pagination({
  total,
  skip,
  limit,
  prevLabel = "السابق / Previous",
  nextLabel = "التالي / Next",
}: PaginationProps) {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();

  const showPrev = skip > 0;
  const showNext = skip + limit < total;
  const rangeStart = total === 0 ? 0 : skip + 1;
  const rangeEnd = Math.min(skip + limit, total);

  const createPaginationUrl = (newSkip: number) => {
    const params = new URLSearchParams(searchParams.toString());
    if (newSkip > 0) {
      params.set("skip", String(newSkip));
    } else {
      params.delete("skip");
    }
    return `${pathname}?${params.toString()}`;
  };

  if (total === 0) return null;

  return (
    <div className="flex flex-wrap items-center justify-between gap-4 mt-4 pt-4 border-t border-[var(--color-border-light)] dark:border-white/10">
      <p className="text-sm text-gray-500 dark:text-gray-400">
        {rangeStart}–{rangeEnd} / {total}
      </p>

      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => {
            if (showPrev) router.push(createPaginationUrl(Math.max(0, skip - limit)));
          }}
          disabled={!showPrev}
          className="text-sm font-medium px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {prevLabel}
        </button>

        <button
          type="button"
          onClick={() => {
            if (showNext) router.push(createPaginationUrl(skip + limit));
          }}
          disabled={!showNext}
          className="text-sm font-medium px-4 py-2 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {nextLabel}
        </button>
      </div>
    </div>
  );
}
