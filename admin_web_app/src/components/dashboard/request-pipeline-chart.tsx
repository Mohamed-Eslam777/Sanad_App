"use client";

import { motion } from "framer-motion";


interface RequestPipelineChartProps {
  completed: number;
  active: number;
  stale: number;
  completedLabel: string;
  activeLabel: string;
  staleLabel: string;
  title: string;
  emptyLabel: string;
}

const COLORS = ["#008080", "#F59E0B", "#EF4444"];

export function RequestPipelineChart({
  completed,
  active,
  stale,
  completedLabel,
  activeLabel,
  staleLabel,
  title,
  emptyLabel,
}: RequestPipelineChartProps) {
  const isEmpty = completed === 0 && active === 0 && stale === 0;

  const data = [
    { name: completedLabel, value: completed, color: COLORS[0] },
    { name: activeLabel, value: active, color: COLORS[1] },
    { name: staleLabel, value: stale, color: COLORS[2] },
  ];

  return (
    <motion.div
      initial={{ opacity: 0, y: 24 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.5, delay: 0.45 }}
      className="rounded-[var(--radius-card)] border border-white/20 dark:border-white/10 bg-white/60 dark:bg-white/5 backdrop-blur-xl p-6 shadow-sm"
    >
      <h2 className="text-sm font-semibold text-gray-700 dark:text-gray-300 mb-4">
        {title}
      </h2>
      <div className="h-44">
        {isEmpty ? (
          <div className="h-full flex items-center justify-center">
            <p className="text-sm text-gray-400 dark:text-gray-500">
              {emptyLabel}
            </p>
          </div>
        ) : (
          <div className="w-full h-full flex flex-col justify-center">
            {data.map((entry, i) => {
              const maxVal = Math.max(...data.map((d) => d.value));
              const percent = maxVal > 0 ? (entry.value / maxVal) * 100 : 0;
              return (
                <div key={i} className="flex items-center gap-4 mb-4 last:mb-0">
                  <span className="w-28 text-sm font-medium text-gray-700 dark:text-gray-300 truncate">
                    {entry.name}
                  </span>
                  <div className="flex-1 h-4 bg-gray-100 dark:bg-white/10 rounded-full overflow-hidden flex items-center">
                    <div
                      className="h-full rounded-full transition-all duration-1000 ease-out"
                      style={{
                        width: `${percent}%`,
                        backgroundColor: entry.color,
                      }}
                    />
                  </div>
                  <span className="w-12 text-sm font-semibold text-gray-700 dark:text-gray-300 text-end">
                    {entry.value.toLocaleString()}
                  </span>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </motion.div>
  );
}
