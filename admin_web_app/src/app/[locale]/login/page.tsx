import { getTranslations } from "next-intl/server";
import { loginAction } from "./actions";
import { ThemeToggle } from "@/components/theme-toggle";

export default async function LoginPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  const t = await getTranslations("LoginPage");

  return (
    <main className="relative min-h-screen flex items-center justify-center p-4 bg-gray-50 dark:bg-[#121212]">
      <div className="absolute top-4 end-4">
        <ThemeToggle />
      </div>

      <div className="w-full max-w-md rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow-lg p-8">
        <h1 className="text-2xl font-bold text-center mb-6 text-[var(--color-primary)] dark:text-white">
          {t("title")}
        </h1>

        <form action={loginAction} className="space-y-4">
          <input type="hidden" name="locale" value={locale} />

          <div>
            <label
              htmlFor="email"
              className="block text-sm font-medium mb-1.5 text-gray-700 dark:text-gray-300"
            >
              {t("emailLabel")}
            </label>
            <input
              id="email"
              name="email"
              type="email"
              required
              autoComplete="email"
              className="w-full rounded-[var(--radius-control)] border border-[var(--color-border-light)] dark:border-white/10 bg-[var(--color-input-light)] dark:bg-[#2a2a2a] px-4 py-2.5 text-gray-900 dark:text-gray-100 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-[var(--color-primary)] focus:border-[var(--color-primary)] transition"
            />
          </div>

          <div>
            <label
              htmlFor="password"
              className="block text-sm font-medium mb-1.5 text-gray-700 dark:text-gray-300"
            >
              {t("passwordLabel")}
            </label>
            <input
              id="password"
              name="password"
              type="password"
              required
              autoComplete="current-password"
              className="w-full rounded-[var(--radius-control)] border border-[var(--color-border-light)] dark:border-white/10 bg-[var(--color-input-light)] dark:bg-[#2a2a2a] px-4 py-2.5 text-gray-900 dark:text-gray-100 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-[var(--color-primary)] focus:border-[var(--color-primary)] transition"
            />
          </div>

          <button
            type="submit"
            className="w-full mt-2 rounded-[var(--radius-control)] bg-[var(--color-primary)] hover:bg-[var(--color-primary-dark)] text-white font-semibold py-2.5 transition-colors cursor-pointer"
          >
            {t("submit")}
          </button>
        </form>
      </div>
    </main>
  );
}
