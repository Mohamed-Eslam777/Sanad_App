"use client";

import { useRouter, useSearchParams, usePathname } from "next/navigation";
import { useCallback, useTransition } from "react";

interface UsersClientFiltersProps {
  searchLabel: string;
  searchPlaceholder: string;
  filterRoleLabel: string;
  filterAllLabel: string;
  roleIndividual: string;
  roleVolunteer: string;
  roleAdmin: string;
  tabAll: string;
  tabActive: string;
  tabInactive: string;
}

export function UsersClientFilters({
  searchLabel,
  searchPlaceholder,
  filterRoleLabel,
  filterAllLabel,
  roleIndividual,
  roleVolunteer,
  roleAdmin,
  tabAll,
  tabActive,
  tabInactive,
}: UsersClientFiltersProps) {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const [isPending, startTransition] = useTransition();

  const currentSearch = searchParams.get("search") ?? "";
  const currentRole = searchParams.get("role") ?? "";
  const currentStatus = searchParams.get("status") ?? "";

  const createQueryString = useCallback(
    (name: string, value: string) => {
      const params = new URLSearchParams(searchParams.toString());
      if (value) {
        params.set(name, value);
      } else {
        params.delete(name);
      }
      params.delete("skip"); // Reset pagination on filter change
      return params.toString();
    },
    [searchParams]
  );

  const handleFilterChange = (name: string, value: string) => {
    startTransition(() => {
      router.push(`${pathname}?${createQueryString(name, value)}`);
    });
  };

  // Debounce search input
  let searchTimeout: NodeJS.Timeout;
  const handleSearchChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const value = e.target.value;
    clearTimeout(searchTimeout);
    searchTimeout = setTimeout(() => {
      handleFilterChange("search", value);
    }, 400);
  };

  return (
    <div className="flex flex-col gap-4 mb-6">
      {/* ── Quick Status Tabs ── */}
      <div className="flex items-center gap-2 border-b border-[var(--color-border-light)] dark:border-white/10 pb-2">
        <button
          onClick={() => handleFilterChange("status", "")}
          className={`px-4 py-2 text-sm font-medium rounded-full transition-colors ${
            currentStatus === ""
              ? "bg-[var(--color-primary)] text-white"
              : "text-gray-600 hover:bg-gray-100 dark:text-gray-400 dark:hover:bg-white/5"
          }`}
        >
          {tabAll}
        </button>
        <button
          onClick={() => handleFilterChange("status", "active")}
          className={`px-4 py-2 text-sm font-medium rounded-full transition-colors ${
            currentStatus === "active"
              ? "bg-[var(--color-primary)] text-white"
              : "text-gray-600 hover:bg-gray-100 dark:text-gray-400 dark:hover:bg-white/5"
          }`}
        >
          {tabActive}
        </button>
        <button
          onClick={() => handleFilterChange("status", "inactive")}
          className={`px-4 py-2 text-sm font-medium rounded-full transition-colors ${
            currentStatus === "inactive"
              ? "bg-[var(--color-primary)] text-white"
              : "text-gray-600 hover:bg-gray-100 dark:text-gray-400 dark:hover:bg-white/5"
          }`}
        >
          {tabInactive}
        </button>
        {isPending && (
          <span className="ms-2 text-xs text-[var(--color-primary)] animate-pulse">
            ...
          </span>
        )}
      </div>

      {/* ── Search & Role Filters ── */}
      <div className="flex flex-wrap items-end gap-4">
        <div className="flex flex-col gap-1">
          <label
            htmlFor="filter-search"
            className="text-xs font-medium text-gray-600 dark:text-gray-400"
          >
            {searchLabel}
          </label>
          <input
            id="filter-search"
            type="text"
            defaultValue={currentSearch}
            onChange={handleSearchChange}
            placeholder={searchPlaceholder}
            maxLength={100}
            className="rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 placeholder:text-gray-400 dark:placeholder:text-gray-500 min-w-[220px] focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)]"
          />
        </div>

        <div className="flex flex-col gap-1">
          <label className="text-xs font-medium text-gray-600 dark:text-gray-400">
            {filterRoleLabel}
          </label>
          <select
            value={currentRole}
            onChange={(e) => handleFilterChange("role", e.target.value)}
            className="rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 focus:outline-none focus:ring-1 focus:ring-[var(--color-primary)] min-w-[160px]"
          >
            <option value="">{filterAllLabel}</option>
            <option value="individual">{roleIndividual}</option>
            <option value="volunteer">{roleVolunteer}</option>
            <option value="admin">{roleAdmin}</option>
          </select>
        </div>
      </div>
    </div>
  );
}
