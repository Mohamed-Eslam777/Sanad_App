// Server Component — no "use client", no data fetching

export default function ReportsLoading() {
  return (
    <>
      {/* Page title skeleton */}
      <div className="h-9 w-48 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10 animate-pulse mb-2" />

      {/* ── Filter bar skeleton ── */}
      <div className="flex flex-wrap items-end gap-4 mt-4 mb-2 animate-pulse">
        <div className="flex flex-col gap-1">
          <div className="h-3 w-14 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-10 w-36 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10" />
        </div>
        <div className="h-10 w-24 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10" />
      </div>

      {/* ── Master-Detail split layout skeleton ── */}
      <div className="flex gap-4 mt-2 animate-pulse" style={{ minHeight: "480px" }}>
        {/* LEFT — list panel (~5 report rows) */}
        <div className="w-1/3 flex-shrink-0 rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-4 flex flex-col gap-3">
          {/* List header */}
          <div className="h-4 w-24 rounded bg-gray-200 dark:bg-white/10 mb-1" />

          {/* 5 report list rows */}
          {Array.from({ length: 5 }).map((_, i) => (
            <div
              key={i}
              className="rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 p-3 flex flex-col gap-2"
            >
              {/* Reporter + date row */}
              <div className="flex items-center justify-between">
                <div className="h-3.5 w-24 rounded bg-gray-200 dark:bg-white/10" />
                <div className="h-3 w-16 rounded bg-gray-200 dark:bg-white/10" />
              </div>
              {/* Reported user row */}
              <div className="h-3 w-32 rounded bg-gray-200 dark:bg-white/10" />
              {/* Status badge */}
              <div className="h-5 w-20 rounded-full bg-gray-200 dark:bg-white/10" />
            </div>
          ))}

          {/* Pagination placeholder */}
          <div className="flex justify-center gap-2 mt-auto pt-3 border-t border-[var(--color-border-light)] dark:border-white/10">
            <div className="h-7 w-16 rounded bg-gray-200 dark:bg-white/10" />
            <div className="h-7 w-7 rounded bg-gray-200 dark:bg-white/10" />
            <div className="h-7 w-7 rounded bg-gray-200 dark:bg-white/10" />
            <div className="h-7 w-16 rounded bg-gray-200 dark:bg-white/10" />
          </div>
        </div>

        {/* RIGHT — detail panel ("select a report" empty state shape) */}
        <div className="flex-1 rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 flex flex-col items-center justify-center gap-4">
          {/* Empty-state icon circle */}
          <div className="h-16 w-16 rounded-full bg-gray-200 dark:bg-white/10" />
          {/* Primary text line */}
          <div className="h-4 w-56 rounded bg-gray-200 dark:bg-white/10" />
          {/* Secondary text line */}
          <div className="h-3 w-40 rounded bg-gray-200 dark:bg-white/10" />
        </div>
      </div>
    </>
  );
}
