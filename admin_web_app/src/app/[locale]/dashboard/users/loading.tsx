// Server Component — no "use client", no data fetching

export default function UsersLoading() {
  return (
    <>
      {/* Page title skeleton */}
      <div className="h-9 w-52 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10 animate-pulse mb-6" />

      {/* ── Filter bar skeleton ── */}
      <div className="flex flex-wrap items-end gap-3 mb-4 animate-pulse">
        {/* Search input placeholder */}
        <div className="flex flex-col gap-1">
          <div className="h-3 w-16 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-10 w-64 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10" />
        </div>
        {/* Role filter placeholder */}
        <div className="flex flex-col gap-1">
          <div className="h-3 w-12 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-10 w-36 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10" />
        </div>
        {/* Status tabs placeholder */}
        <div className="flex gap-2 ms-auto">
          {Array.from({ length: 3 }).map((_, i) => (
            <div key={i} className="h-9 w-20 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10" />
          ))}
        </div>
      </div>

      {/* ── Table skeleton ── */}
      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 animate-pulse">
        {/* Table header row */}
        <div className="grid grid-cols-5 gap-4 pb-3 mb-3 border-b border-[var(--color-border-light)] dark:border-white/10">
          {["colUser", "colRole", "colPhone", "colStatus", "colActions"].map((col) => (
            <div key={col} className="h-4 rounded bg-gray-200 dark:bg-white/10" />
          ))}
        </div>

        {/* Table rows */}
        {Array.from({ length: 6 }).map((_, i) => (
          <div
            key={i}
            className="grid grid-cols-5 gap-4 py-3 border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 items-center"
          >
            {/* User cell: avatar + two lines */}
            <div className="flex items-center gap-3">
              <div className="h-9 w-9 rounded-full bg-gray-200 dark:bg-white/10 flex-shrink-0" />
              <div className="flex flex-col gap-1.5 flex-1">
                <div className="h-3.5 w-full rounded bg-gray-200 dark:bg-white/10" />
                <div className="h-3 w-2/3 rounded bg-gray-200 dark:bg-white/10" />
              </div>
            </div>
            {/* Role badge */}
            <div className="h-6 w-20 rounded-full bg-gray-200 dark:bg-white/10" />
            {/* Phone */}
            <div className="h-4 w-28 rounded bg-gray-200 dark:bg-white/10" />
            {/* Status badge */}
            <div className="h-6 w-16 rounded-full bg-gray-200 dark:bg-white/10" />
            {/* Actions */}
            <div className="flex gap-2">
              <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
              <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
              <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
            </div>
          </div>
        ))}

        {/* Pagination placeholder */}
        <div className="flex justify-center gap-2 mt-4 pt-4 border-t border-[var(--color-border-light)] dark:border-white/10">
          <div className="h-8 w-20 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-20 rounded bg-gray-200 dark:bg-white/10" />
        </div>
      </div>
    </>
  );
}
