"use client";

import { motion } from "framer-motion";
import { useTranslations } from "next-intl";
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip } from "recharts";

interface UserCompositionChartProps {
  volunteers: number;
  individuals: number;
  admins: number;
  totalUsers: number;
  volunteersLabel: string;
  individualsLabel: string;
  adminsLabel: string;
  title: string;
}

const COLORS = ["#008080", "#20b2aa", "#6b7280"];

export function UserCompositionChart({
  volunteers,
  individuals,
  admins,
  totalUsers,
  volunteersLabel,
  individualsLabel,
  adminsLabel,
  title,
}: UserCompositionChartProps) {
  const tc = useTranslations("DashboardPage");
  const data = [
    { name: volunteersLabel, value: volunteers },
    { name: individualsLabel, value: individuals },
    { name: adminsLabel, value: admins },
  ];

  return (
    <motion.div
      initial={{ opacity: 0, y: 24 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.5, delay: 0.35 }}
      className="rounded-[var(--radius-card)] border border-white/20 dark:border-white/10 bg-white/60 dark:bg-white/5 backdrop-blur-xl p-6 shadow-sm"
    >
      <h2 className="text-sm font-semibold text-gray-700 dark:text-gray-300 mb-4">
        {title}
      </h2>
      <div className="flex items-center gap-6">
        <div className="w-44 h-44 flex-shrink-0">
          <ResponsiveContainer width="100%" height="100%">
            <PieChart>
              <Pie
                data={data}
                cx="50%"
                cy="50%"
                innerRadius={48}
                outerRadius={72}
                paddingAngle={3}
                dataKey="value"
                strokeWidth={0}
                animationBegin={400}
                animationDuration={800}
              >
                {data.map((_, i) => (
                  <Cell key={i} fill={COLORS[i]} />
                ))}
              </Pie>
              <Tooltip
                contentStyle={{
                  borderRadius: "0.75rem",
                  border: "none",
                  boxShadow: "0 4px 12px rgba(0,0,0,0.1)",
                  fontSize: "0.75rem",
                }}
              />
              {/* Center label */}
              <text
                x="50%"
                y="46%"
                textAnchor="middle"
                dominantBaseline="central"
                className="fill-gray-900 dark:fill-white text-xl font-bold"
              >
                {totalUsers.toLocaleString()}
              </text>
              <text
                x="50%"
                y="60%"
                textAnchor="middle"
                dominantBaseline="central"
                className="fill-gray-400 text-[10px]"
              >
                {tc("chartUsersLabel")}
              </text>
            </PieChart>
          </ResponsiveContainer>
        </div>

        {/* Legend */}
        <div className="flex flex-col gap-3">
          {data.map((entry, i) => (
            <div key={entry.name} className="flex items-center gap-2.5">
              <span
                className="h-2.5 w-2.5 rounded-full flex-shrink-0"
                style={{ backgroundColor: COLORS[i] }}
              />
              <span className="text-sm text-gray-600 dark:text-gray-400">
                {entry.name}
              </span>
              <span className="text-sm font-semibold text-gray-800 dark:text-gray-200 ms-auto tabular-nums">
                {entry.value.toLocaleString()}
              </span>
            </div>
          ))}
        </div>
      </div>
    </motion.div>
  );
}
