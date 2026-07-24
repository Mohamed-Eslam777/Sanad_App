"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import { AnimatedNumber } from "./animated-number";

interface StatCardProps {
  value: number;
  label: string;
  icon: React.ReactNode;
  accentColor: string;
  href?: string;
  locale: string;
  index: number;
}

export function StatCard({
  value,
  label,
  icon,
  accentColor,
  href,
  locale,
  index,
}: StatCardProps) {
  const card = (
    <motion.div
      initial={{ opacity: 0, y: 24 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.4, delay: index * 0.08, ease: "easeOut" }}
      whileHover={{ scale: 1.02 }}
      className="relative overflow-hidden rounded-[var(--radius-card)] border border-white/20 dark:border-white/10 bg-white/60 dark:bg-white/5 backdrop-blur-xl p-5 shadow-sm hover:shadow-md transition-shadow group"
    >
      {/* Accent glow */}
      <div
        className="absolute -top-8 -end-8 h-24 w-24 rounded-full opacity-15 blur-2xl group-hover:opacity-25 transition-opacity"
        style={{ backgroundColor: accentColor }}
      />

      <div className="flex items-start justify-between relative z-10">
        <div>
          <AnimatedNumber
            value={value}
            className="text-3xl font-bold text-gray-900 dark:text-white tabular-nums"
          />
          <p className="mt-1 text-sm font-medium text-gray-500 dark:text-gray-400">
            {label}
          </p>
        </div>
        <div
          className="flex h-10 w-10 items-center justify-center rounded-[var(--radius-control)] transition-colors"
          style={{ backgroundColor: `${accentColor}18`, color: accentColor }}
        >
          {icon}
        </div>
      </div>
    </motion.div>
  );

  if (href) {
    return (
      <Link href={`/${locale}${href}`} className="block">
        {card}
      </Link>
    );
  }

  return card;
}
