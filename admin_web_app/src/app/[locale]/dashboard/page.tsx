import { getTranslations } from "next-intl/server";
import { Activity, UserCheck, Flag, Clock, Users, Heart, ShieldBan } from "lucide-react";
import { fetchWithPermission } from "@/lib/dal";
import type { DashboardStats } from "@/lib/types";
import { StatCard } from "@/components/dashboard/stat-card";
import { UserCompositionChart } from "@/components/dashboard/user-composition-chart";
import { RequestPipelineChart } from "@/components/dashboard/request-pipeline-chart";

export default async function DashboardPage({
  params,
}: {
  params: Promise<{ locale: string }>;
}) {
  const { locale } = await params;
  const t = await getTranslations("DashboardPage");

  const result = await fetchWithPermission<DashboardStats>(
    locale,
    "/admin/dashboard"
  );

  if (!result.ok) {
    return (
      <>
        <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-2">
          {t("title")}
        </h1>
        <div className="rounded-[var(--radius-card)] bg-white dark:bg-[var(--color-surface-dark)] border border-[var(--color-border-light)] dark:border-white/10 shadow p-6 mt-6">
          <p className="text-gray-600 dark:text-gray-400">{t("accessDenied")}</p>
        </div>
      </>
    );
  }

  const stats = result.data;

  const heroCards = [
    {
      value: stats.active_requests,
      labelKey: "activeRequests" as const,
      icon: <Activity className="h-5 w-5" />,
      color: "#008080",
      href: "/dashboard",
    },
    {
      value: stats.pending_verifications,
      labelKey: "pendingVerifications" as const,
      icon: <UserCheck className="h-5 w-5" />,
      color: "#F59E0B",
      href: "/dashboard/verifications",
    },
    {
      value: stats.open_reports,
      labelKey: "openReports" as const,
      icon: <Flag className="h-5 w-5" />,
      color: "#EF4444",
      href: "/dashboard/reports",
    },
    {
      value: stats.stale_requests,
      labelKey: "staleRequests" as const,
      icon: <Clock className="h-5 w-5" />,
      color: "#F97316",
    },
  ];

  const summaryCards = [
    {
      value: stats.total_users,
      labelKey: "totalUsers" as const,
      icon: <Users className="h-5 w-5" />,
      color: "#6b7280",
    },
    {
      value: stats.total_volunteers,
      labelKey: "totalVolunteers" as const,
      icon: <UserCheck className="h-5 w-5" />,
      color: "#008080",
    },
    {
      value: stats.total_individuals,
      labelKey: "totalIndividuals" as const,
      icon: <Heart className="h-5 w-5" />,
      color: "#20b2aa",
    },
    {
      value: stats.completed_requests,
      labelKey: "completedRequests" as const,
      icon: <Activity className="h-5 w-5" />,
      color: "#10B981",
    },
    {
      value: stats.banned_users,
      labelKey: "bannedUsers" as const,
      icon: <ShieldBan className="h-5 w-5" />,
      color: "#9ca3af",
    },
  ];

  return (
    <>
      <h1 className="text-3xl font-bold text-[var(--color-primary)] dark:text-white mb-6">
        {t("title")}
      </h1>

      {/* ── Zone 1: Hero KPI Cards ── */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
        {heroCards.map((card, i) => (
          <StatCard
            key={card.labelKey}
            value={card.value}
            label={t(card.labelKey)}
            icon={card.icon}
            accentColor={card.color}
            href={card.href}
            locale={locale}
            index={i}
          />
        ))}
      </div>

      {/* ── Zone 2: Charts ── */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-8">
        <UserCompositionChart
          volunteers={stats.total_volunteers}
          individuals={stats.total_individuals}
          admins={Math.max(0, stats.total_users - stats.total_volunteers - stats.total_individuals)}
          totalUsers={stats.total_users}
          volunteersLabel={t("totalVolunteers")}
          individualsLabel={t("totalIndividuals")}
          adminsLabel={t("admins")}
          title={t("chartUserComposition")}
        />
        <RequestPipelineChart
          completed={stats.completed_requests}
          active={stats.active_requests}
          stale={stats.stale_requests}
          completedLabel={t("completedRequests")}
          activeLabel={t("activeRequests")}
          staleLabel={t("staleRequests")}
          title={t("chartRequestPipeline")}
          emptyLabel={t("chartNoRequests")}
        />
      </div>

      {/* ── Zone 3: Cumulative Stats Strip ── */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
        {summaryCards.map((card, i) => (
          <StatCard
            key={card.labelKey}
            value={card.value}
            label={t(card.labelKey)}
            icon={card.icon}
            accentColor={card.color}
            locale={locale}
            index={i + 5}
          />
        ))}
      </div>
    </>
  );
}
