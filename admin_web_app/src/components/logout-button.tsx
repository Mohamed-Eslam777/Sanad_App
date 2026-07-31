"use client";

import { useTransition } from "react";
import { LogOut } from "lucide-react";
import { logoutAction } from "@/app/[locale]/dashboard/logout-action";

interface LogoutButtonProps {
  locale: string;
  label: string;
}

export function LogoutButton({ locale, label }: LogoutButtonProps) {
  const [isPending, startTransition] = useTransition();

  const handleLogout = () => {
    startTransition(async () => {
      await logoutAction(locale);
    });
  };

  return (
    <button
      type="button"
      onClick={handleLogout}
      disabled={isPending}
      className="flex w-full items-center gap-3 rounded-[var(--radius-card)] px-3 py-2 text-sm font-medium text-gray-700 dark:text-gray-300 hover:bg-red-50 hover:text-red-600 dark:hover:bg-red-950/30 dark:hover:text-red-400 transition-colors disabled:opacity-50"
    >
      <LogOut className="h-5 w-5" />
      {isPending ? "..." : label}
    </button>
  );
}
