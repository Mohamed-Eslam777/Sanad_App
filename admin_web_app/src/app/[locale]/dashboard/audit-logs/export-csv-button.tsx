"use client";

import { useState } from "react";
import { useTranslations } from "next-intl";
import { Download } from "lucide-react";

export function ExportCsvButton() {
  const t = useTranslations("AuditLogsPage");
  const [isExporting, setIsExporting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  async function handleExport() {
    setIsExporting(true);
    setErrorMsg(null);

    try {
      const params = new URLSearchParams(window.location.search);
      for (const [key, value] of [...params.entries()]) {
        if (value === "") params.delete(key);
      }
      const qs = params.toString();
      const response = await fetch(
        `/api/admin/audit-logs/export${qs ? `?${qs}` : ""}`
      );

      if (response.ok) {
        const blob = await response.blob();
        const url = URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = url;
        a.download = "audit_logs_export.csv";
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
      } else {
        let detail: string | undefined;
        try {
          const body = await response.json();
          detail = (body as { detail?: string }).detail;
        } catch {
          // response body was empty or not JSON
        }
        setErrorMsg(detail ?? t("exportErrorGeneric"));
      }
    } catch {
      setErrorMsg(t("exportErrorGeneric"));
    } finally {
      setIsExporting(false);
    }
  }

  return (
    <div className="flex flex-col gap-1 self-end">
      <button
        type="button"
        disabled={isExporting}
        onClick={handleExport}
        className={`inline-flex items-center gap-1.5 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-4 py-2 text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors ${
          isExporting ? "opacity-50 cursor-not-allowed" : ""
        }`}
      >
        <Download className="h-3.5 w-3.5" />
        {isExporting ? t("exporting") : t("exportCsv")}
      </button>
      {errorMsg && (
        <p className="text-xs text-red-600 dark:text-red-400 max-w-xs">
          {errorMsg}
        </p>
      )}
    </div>
  );
}
