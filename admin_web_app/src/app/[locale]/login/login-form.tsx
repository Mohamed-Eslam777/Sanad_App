"use client";

import { useState } from "react";
import { Eye, EyeOff } from "lucide-react";
import { loginAction } from "./actions";

interface LoginFormProps {
  locale: string;
  emailLabel: string;
  passwordLabel: string;
  submitLabel: string;
}

export function LoginForm({
  locale,
  emailLabel,
  passwordLabel,
  submitLabel,
}: LoginFormProps) {
  const [showPassword, setShowPassword] = useState(false);

  return (
    <form action={loginAction} className="space-y-5">
      <input type="hidden" name="locale" value={locale} />

      <div>
        <label
          htmlFor="email"
          className="block text-sm font-medium mb-1.5 text-gray-700 dark:text-gray-300"
        >
          {emailLabel}
        </label>
        <input
          id="email"
          name="email"
          type="email"
          required
          autoComplete="email"
          className="w-full rounded-[var(--radius-control)] border border-[var(--color-border-light)] dark:border-white/10 bg-[var(--color-input-light)] dark:bg-[#2a2a2a] px-4 py-3 text-gray-900 dark:text-gray-100 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-[var(--color-primary)] focus:border-[var(--color-primary)] transition"
        />
      </div>

      <div>
        <label
          htmlFor="password"
          className="block text-sm font-medium mb-1.5 text-gray-700 dark:text-gray-300"
        >
          {passwordLabel}
        </label>
        <div className="relative">
          <input
            id="password"
            name="password"
            type={showPassword ? "text" : "password"}
            required
            autoComplete="current-password"
            className="w-full rounded-[var(--radius-control)] border border-[var(--color-border-light)] dark:border-white/10 bg-[var(--color-input-light)] dark:bg-[#2a2a2a] px-4 py-3 pe-10 text-gray-900 dark:text-gray-100 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-[var(--color-primary)] focus:border-[var(--color-primary)] transition"
          />
          <button
            type="button"
            onClick={() => setShowPassword((prev) => !prev)}
            className="absolute inset-y-0 end-0 flex items-center pe-3 text-gray-400 hover:text-gray-600 dark:text-gray-500 dark:hover:text-gray-300 transition-colors"
          >
            {showPassword ? (
              <EyeOff className="w-5 h-5" />
            ) : (
              <Eye className="w-5 h-5" />
            )}
          </button>
        </div>
      </div>

      <button
        type="submit"
        className="w-full mt-4 rounded-[var(--radius-control)] bg-[var(--color-primary)] hover:bg-[var(--color-primary-dark)] text-white font-semibold py-3 transition-colors cursor-pointer"
      >
        {submitLabel}
      </button>
    </form>
  );
}
