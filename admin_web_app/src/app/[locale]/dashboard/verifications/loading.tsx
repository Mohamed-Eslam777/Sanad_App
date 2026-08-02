// Server Component — no "use client", no data fetching

export default function VerificationsLoading() {
  return (
    <>
      {/* Page title skeleton */}
      <div className="h-9 w-72 rounded-[var(--radius-card)] bg-gray-200 dark:bg-white/10 animate-pulse mb-2" />

      {/* ── Table card skeleton ── */}
      <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6 animate-pulse">
        {/* Table header: Volunteer | Phone | Details | Volunteer ID | Identity | Actions */}
        <div className="grid grid-cols-6 gap-4 pb-3 mb-3 border-b border-[var(--color-border-light)] dark:border-white/10">
          {Array.from({ length: 6 }).map((_, i) => (
            <div key={i} className="h-4 rounded bg-gray-200 dark:bg-white/10" />
          ))}
        </div>

        {/* Table rows */}
        {Array.from({ length: 6 }).map((_, i) => (
          <div
            key={i}
            className="grid grid-cols-6 gap-4 py-3 border-b border-[var(--color-border-light)] dark:border-white/10 last:border-0 items-center"
          >
            {/* Volunteer cell: circular selfie thumbnail + name/email lines */}
            <div className="flex items-center gap-3">
              {/* Circular selfie placeholder — matches actual h-10 w-10 rounded-full img */}
              <div className="h-10 w-10 rounded-full bg-gray-200 dark:bg-white/10 flex-shrink-0" />
              <div className="flex flex-col gap-1.5 flex-1 min-w-0">
                <div className="h-3.5 w-full rounded bg-gray-200 dark:bg-white/10" />
                <div className="h-3 w-2/3 rounded bg-gray-200 dark:bg-white/10" />
              </div>
            </div>

            {/* Phone */}
            <div className="h-4 w-24 rounded bg-gray-200 dark:bg-white/10" />

            {/* Details (gender · age) */}
            <div className="h-4 w-20 rounded bg-gray-200 dark:bg-white/10" />

            {/* Volunteer ID (#xxx) */}
            <div className="h-4 w-10 rounded bg-gray-200 dark:bg-white/10" />

            {/* Identity / ID card thumbnail */}
            <div className="h-9 w-28 rounded bg-gray-200 dark:bg-white/10" />

            {/* Actions (approve / reject buttons) */}
            <div className="flex gap-2">
              <div className="h-8 w-16 rounded bg-gray-200 dark:bg-white/10" />
              <div className="h-8 w-14 rounded bg-gray-200 dark:bg-white/10" />
            </div>
          </div>
        ))}

        {/* Pagination placeholder */}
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
