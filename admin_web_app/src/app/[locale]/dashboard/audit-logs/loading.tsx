// Server Component — no "use client", no data fetching

export default function AuditLogsLoading() {
  return (
    <>
      <div className="h-9 w-72 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10 animate-pulse mb-2" />

      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6 animate-pulse">
        <div className="grid grid-cols-4 gap-4 pb-3 mb-3 border-b border-[var(--color-border-light)] dark:border-white/10">
          {Array.from({ length: 4 }).map((_, i) => (
            <div key={i} className="h-4 rounded bg-gray-200 dark:bg-white/10" />
          ))}
        </div>

        {Array.from({ length: 8 }).map((_, i) => (
          <div
            key={i}
            className="grid grid-cols-4 gap-4 py-4 border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 items-center"
          >
            {/* Date */}
            <div className="h-4 w-28 rounded bg-gray-200 dark:bg-white/10" />
            {/* Admin */}
            <div className="h-4 w-12 rounded bg-gray-200 dark:bg-white/10" />
            {/* Action badge */}
            <div className="h-6 w-24 rounded-full bg-gray-200 dark:bg-white/10" />
            {/* Details */}
            <div className="h-4 w-full rounded bg-gray-200 dark:bg-white/10" />
          </div>
        ))}

        <div className="flex justify-center gap-2 mt-4">
          <div className="h-8 w-20 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-8 rounded bg-gray-200 dark:bg-white/10" />
          <div className="h-8 w-20 rounded bg-gray-200 dark:bg-white/10" />
        </div>
      </div>
    </>
  );
}
