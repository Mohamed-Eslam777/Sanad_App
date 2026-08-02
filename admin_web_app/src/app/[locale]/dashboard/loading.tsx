// Server Component — no "use client", no data fetching

export default function DashboardLoading() {
  return (
    <>
      {/* Page title skeleton */}
      <div className="h-9 w-48 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10 animate-pulse mb-6" />

      {/* ── Zone 1: Hero KPI Cards (4 cards) ── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
        {Array.from({ length: 4 }).map((_, i) => (
          <div
            key={i}
            className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-5 animate-pulse"
          >
            {/* Icon + value row */}
            <div className="flex items-start justify-between mb-3">
              <div className="h-9 w-9 rounded-full bg-gray-200 dark:bg-white/10" />
              <div className="h-8 w-14 rounded bg-gray-200 dark:bg-white/10" />
            </div>
            {/* Label */}
            <div className="h-4 w-3/4 rounded bg-gray-200 dark:bg-white/10" />
          </div>
        ))}
      </div>

      {/* ── Zone 2: Charts (pie circle + bar rectangle) ── */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-8">
        {/* Pie chart placeholder */}
        <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-5 animate-pulse">
          <div className="h-5 w-40 rounded bg-gray-200 dark:bg-white/10 mb-4" />
          <div className="flex justify-center items-center py-4">
            <div className="h-36 w-36 rounded-full bg-gray-200 dark:bg-white/10" />
          </div>
          {/* Legend rows */}
          <div className="flex flex-col gap-2 mt-3">
            {Array.from({ length: 3 }).map((_, i) => (
              <div key={i} className="flex items-center gap-2">
                <div className="h-3 w-3 rounded-full bg-gray-200 dark:bg-white/10 flex-shrink-0" />
                <div className="h-3 flex-1 rounded bg-gray-200 dark:bg-white/10" />
              </div>
            ))}
          </div>
        </div>

        {/* Bar chart placeholder */}
        <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-5 animate-pulse">
          <div className="h-5 w-40 rounded bg-gray-200 dark:bg-white/10 mb-4" />
          <div className="flex items-end gap-3 h-36 px-2">
            {Array.from({ length: 3 }).map((_, i) => (
              <div
                key={i}
                className="flex-1 rounded-t bg-gray-200 dark:bg-white/10"
                style={{ height: `${55 + i * 20}%` }}
              />
            ))}
          </div>
          {/* X-axis labels */}
          <div className="flex gap-3 mt-2 px-2">
            {Array.from({ length: 3 }).map((_, i) => (
              <div key={i} className="flex-1 h-3 rounded bg-gray-200 dark:bg-white/10" />
            ))}
          </div>
        </div>
      </div>

      {/* ── Zone 3: Summary stat cards (5 cards) ── */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
        {Array.from({ length: 5 }).map((_, i) => (
          <div
            key={i}
            className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-5 animate-pulse"
          >
            <div className="flex items-start justify-between mb-3">
              <div className="h-8 w-8 rounded-full bg-gray-200 dark:bg-white/10" />
              <div className="h-7 w-10 rounded bg-gray-200 dark:bg-white/10" />
            </div>
            <div className="h-3 w-2/3 rounded bg-gray-200 dark:bg-white/10" />
          </div>
        ))}
      </div>
    </>
  );
}
