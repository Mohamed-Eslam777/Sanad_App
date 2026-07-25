"use client";

import { motion } from "framer-motion";
import {
  BarChart,
  Bar,
  XAxis,
  YAxis,
  ResponsiveContainer,
  Cell,
  LabelList,
} from "recharts";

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
          <ResponsiveContainer width="100%" height="100%">
            <BarChart
              data={data}
              layout="vertical"
              margin={{ top: 0, right: 40, bottom: 0, left: 0 }}
              barCategoryGap="28%"
            >
              <XAxis type="number" hide />
              <YAxis
                type="category"
                dataKey="name"
                axisLine={false}
                tickLine={false}
                width={90}
                tick={{
                  fontSize: 13,
                  fill: "#6b7280",
                }}
              />
              <Bar
                dataKey="value"
                radius={[0, 6, 6, 0]}
                animationBegin={500}
                animationDuration={800}
              >
                {data.map((entry, i) => (
                  <Cell key={i} fill={entry.color} />
                ))}
                <LabelList
                  dataKey="value"
                  position="right"
                  style={{
                    fontSize: "13px",
                    fontWeight: 600,
                    fill: "#374151",
                  }}
                  formatter={((v: unknown) => Number(v ?? 0).toLocaleString()) as never}
                />
              </Bar>
            </BarChart>
          </ResponsiveContainer>
        )}
      </div>
    </motion.div>
  );
}
