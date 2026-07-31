import { getTranslations } from "next-intl/server";
import { LoginForm } from "./login-form";
import { ThemeToggle } from "@/components/theme-toggle";
import { LottieLogo } from "./lottie-logo";

export default async function LoginPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  const t = await getTranslations("LoginPage");

  return (
    <main className="min-h-screen flex bg-gray-50 dark:bg-[#121212]">
      {/* ── Visual / Branding Panel (Hidden on Mobile) ── */}
      <div className="hidden lg:flex lg:w-1/2 relative bg-[var(--color-primary)] overflow-hidden">
        {/* Background Image */}
        <div
          className="absolute inset-0 bg-cover bg-center"
          style={{
            backgroundImage:
              "url('/images/login-bg.jpg')",
          }}
        />
        {/* Dark overlay & Gradient */}
        <div className="absolute inset-0 bg-gradient-to-t from-teal-950/90 via-slate-900/80 to-black/90" />

        {/* Text Content */}
        <div className="relative z-10 flex flex-col justify-end p-16 text-white h-full w-full">
          <h2 className="text-4xl font-bold mb-4">سند - Sanad</h2>
          <p className="text-lg text-gray-200 max-w-lg leading-relaxed">
            {locale === "ar"
              ? "نربط المتطوعين بمن يحتاجون المساعدة لبناء مجتمع متعاون ومترابط، حيث يجد كل فرد الدعم الذي يستحقه."
              : "Connecting volunteers with those in need to build a collaborative and strong community, where everyone finds the support they deserve."}
          </p>
        </div>
      </div>

      {/* ── Form Panel ── */}
      <div className="flex-1 flex flex-col justify-center px-4 sm:px-12 lg:px-24 relative">
        <div className="absolute top-6 end-6">
          <ThemeToggle />
        </div>

        <div className="w-full max-w-md mx-auto">
          <LottieLogo />
          <h1 className="text-2xl font-bold text-center mb-8 text-[var(--color-primary)] dark:text-white">
            {t("title")}
          </h1>

          <LoginForm 
            locale={locale} 
            emailLabel={t("emailLabel")} 
            passwordLabel={t("passwordLabel")} 
            submitLabel={t("submit")} 
          />
        </div>
      </div>
    </main>
  );
}
