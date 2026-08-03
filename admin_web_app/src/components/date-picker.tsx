"use client";

import { useState, useRef, useEffect } from "react";
import { Calendar, ChevronLeft, ChevronRight } from "lucide-react";

interface DatePickerProps {
  name: string;
  defaultValue: string; // "YYYY-MM-DD" or ""
  placeholder: string;
  clearLabel: string;
  locale: string; // "ar" | "en"
}

function toISODate(y: number, m: number, d: number): string {
  return `${y}-${String(m + 1).padStart(2, "0")}-${String(d).padStart(2, "0")}`;
}

function parseISODate(iso: string): Date | null {
  if (!iso) return null;
  const parts = iso.split("-").map(Number);
  if (parts.length !== 3 || parts.some((n) => Number.isNaN(n))) return null;
  const [y, m, d] = parts;
  return new Date(y, m - 1, d);
}

export function DatePicker({
  name,
  defaultValue,
  placeholder,
  clearLabel,
  locale,
}: DatePickerProps) {
  const initial = parseISODate(defaultValue);
  const [selected, setSelected] = useState<string>(defaultValue);
  const [open, setOpen] = useState(false);
  const [viewYear, setViewYear] = useState(
    initial ? initial.getFullYear() : new Date().getFullYear()
  );
  const [viewMonth, setViewMonth] = useState(
    initial ? initial.getMonth() : new Date().getMonth()
  );
  const containerRef = useRef<HTMLDivElement>(null);
  const intlLocale = locale === "ar" ? "ar-EG" : "en-US";

  // Close on outside click
  useEffect(() => {
    if (!open) return;
    function handleMouseDown(e: MouseEvent) {
      if (
        containerRef.current &&
        !containerRef.current.contains(e.target as Node)
      )
        setOpen(false);
    }
    document.addEventListener("mousedown", handleMouseDown);
    return () => document.removeEventListener("mousedown", handleMouseDown);
  }, [open]);

  // Close on Escape
  useEffect(() => {
    if (!open) return;
    function handleKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") setOpen(false);
    }
    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, [open]);

  const monthLabel = new Intl.DateTimeFormat(intlLocale, {
    month: "long",
    year: "numeric",
  }).format(new Date(viewYear, viewMonth, 1));

  const weekdayLabels = Array.from({ length: 7 }, (_, i) =>
    new Intl.DateTimeFormat(intlLocale, { weekday: "narrow" }).format(
      new Date(2024, 0, i + 7)
    )
  );

  const firstOfMonth = new Date(viewYear, viewMonth, 1);
  const startWeekday = firstOfMonth.getDay();
  const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
  const cells: (number | null)[] = [
    ...Array(startWeekday).fill(null),
    ...Array.from({ length: daysInMonth }, (_, i) => i + 1),
  ];

  const goPrevMonth = () => {
    if (viewMonth === 0) {
      setViewMonth(11);
      setViewYear((y) => y - 1);
    } else setViewMonth((m) => m - 1);
  };
  const goNextMonth = () => {
    if (viewMonth === 11) {
      setViewMonth(0);
      setViewYear((y) => y + 1);
    } else setViewMonth((m) => m + 1);
  };

  const parsedSelected = selected ? parseISODate(selected) : null;
  const displayLabel = parsedSelected
    ? new Intl.DateTimeFormat(intlLocale, {
        year: "numeric",
        month: "long",
        day: "numeric",
      }).format(parsedSelected)
    : placeholder;

  const PrevIcon = locale === "ar" ? ChevronRight : ChevronLeft;
  const NextIcon = locale === "ar" ? ChevronLeft : ChevronRight;

  return (
    <div ref={containerRef} className="relative">
      <input type="hidden" name={name} value={selected} />

      <button
        type="button"
        onClick={() => setOpen((p) => !p)}
        className="flex items-center justify-between gap-2 w-full rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-3 py-2 text-gray-800 dark:text-gray-200 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors min-w-[150px]"
      >
        <span className="truncate">{displayLabel}</span>
        <Calendar className="h-4 w-4 shrink-0 text-gray-400" />
      </button>

      {open && (
        <div className="absolute z-50 mt-1 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] shadow-lg p-3 w-64">
          {/* Month navigation */}
          <div className="flex items-center justify-between mb-2">
            <button
              type="button"
              onClick={goPrevMonth}
              className="p-1 rounded hover:bg-gray-100 dark:hover:bg-white/10 text-gray-500 dark:text-gray-400"
            >
              <PrevIcon className="h-4 w-4" />
            </button>
            <span className="text-sm font-medium text-gray-800 dark:text-gray-200">
              {monthLabel}
            </span>
            <button
              type="button"
              onClick={goNextMonth}
              className="p-1 rounded hover:bg-gray-100 dark:hover:bg-white/10 text-gray-500 dark:text-gray-400"
            >
              <NextIcon className="h-4 w-4" />
            </button>
          </div>

          {/* Weekday headers */}
          <div className="grid grid-cols-7 gap-1 mb-1">
            {weekdayLabels.map((w, i) => (
              <div
                key={i}
                className="text-center text-[10px] font-medium text-gray-400"
              >
                {w}
              </div>
            ))}
          </div>

          {/* Day grid */}
          <div className="grid grid-cols-7 gap-1">
            {cells.map((day, idx) => {
              if (day === null) return <div key={idx} />;
              const iso = toISODate(viewYear, viewMonth, day);
              const isSelected = iso === selected;
              return (
                <button
                  key={idx}
                  type="button"
                  onClick={() => {
                    setSelected(iso);
                    setOpen(false);
                  }}
                  className={`h-7 w-7 text-xs rounded-full flex items-center justify-center transition-colors ${
                    isSelected
                      ? "bg-[var(--color-primary)] text-white font-medium"
                      : "text-gray-700 dark:text-gray-300 hover:bg-gray-100 dark:hover:bg-white/10"
                  }`}
                >
                  {day}
                </button>
              );
            })}
          </div>

          {/* Clear link */}
          {selected && (
            <button
              type="button"
              onClick={() => {
                setSelected("");
                setOpen(false);
              }}
              className="mt-2 w-full text-xs text-center text-gray-500 dark:text-gray-400 hover:text-[var(--color-primary)] transition-colors"
            >
              {clearLabel}
            </button>
          )}
        </div>
      )}
    </div>
  );
}
