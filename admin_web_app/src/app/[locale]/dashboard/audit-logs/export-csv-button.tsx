"use client";

import { useState, useRef, useEffect } from "react";
import { useTranslations } from "next-intl";
import { Download, ChevronDown, FileText, FileSpreadsheet } from "lucide-react";

export function ExportButton() {
  const t = useTranslations("AuditLogsPage");
  const [open, setOpen] = useState(false);
  const [csvExporting, setCsvExporting] = useState(false);
  const [pdfExporting, setPdfExporting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const containerRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    function handleClickOutside(e: MouseEvent) {
      if (containerRef.current && !containerRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    }
    if (open) document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, [open]);

  function buildQs() {
    const params = new URLSearchParams(window.location.search);
    for (const [key, value] of [...params.entries()]) {
      if (value === "") params.delete(key);
    }
    return params.toString();
  }

  async function handleCsvExport() {
    setOpen(false);
    setCsvExporting(true);
    setErrorMsg(null);
    try {
      const qs = buildQs();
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
          // no-op
        }
        setErrorMsg(detail ?? t("exportErrorGeneric"));
      }
    } catch {
      setErrorMsg(t("exportErrorGeneric"));
    } finally {
      setCsvExporting(false);
    }
  }

  async function handlePdfExport() {
    setOpen(false);
    setPdfExporting(true);
    setErrorMsg(null);
    try {
      const qs = buildQs();
      const response = await fetch(
        `/api/admin/audit-logs/export/pdf${qs ? `?${qs}` : ""}`
      );
      if (response.ok) {
        const blob = await response.blob();
        const url = URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = url;
        a.download = "audit_logs.pdf";
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
      } else {
        setErrorMsg(t("exportPdfError"));
      }
    } catch {
      setErrorMsg(t("exportPdfError"));
    } finally {
      setPdfExporting(false);
    }
  }

  const isExporting = csvExporting || pdfExporting;

  return (
    <div className="flex flex-col gap-1 self-end" ref={containerRef}>
      <div className="relative inline-flex">
        <button
          type="button"
          disabled={isExporting}
          onClick={() => setOpen((v) => !v)}
          className={`inline-flex items-center gap-1.5 rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] text-sm px-4 py-2 text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors${
            isExporting ? " opacity-50 cursor-not-allowed" : ""
          }`}
        >
          <Download className="h-3.5 w-3.5" />
          {isExporting ? t("exporting") : t("export")}
          <ChevronDown
            className={`h-3.5 w-3.5 transition-transform duration-150${open ? " rotate-180" : ""}`}
          />
        </button>

        {open && (
          <div className="absolute top-full end-0 mt-1 z-50 min-w-[9rem] rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 bg-white dark:bg-[var(--color-surface-dark)] shadow-lg overflow-hidden">
            <button
              type="button"
              onClick={handleCsvExport}
              className="flex w-full items-center gap-2 px-4 py-2.5 text-sm text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors"
            >
              <FileSpreadsheet className="h-3.5 w-3.5 text-green-600 dark:text-green-400 flex-shrink-0" />
              {t("exportCsv")}
            </button>
            <button
              type="button"
              onClick={handlePdfExport}
              className="flex w-full items-center gap-2 px-4 py-2.5 text-sm text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-white/5 transition-colors"
            >
              <FileText className="h-3.5 w-3.5 text-red-500 dark:text-red-400 flex-shrink-0" />
              {t("exportPdf")}
            </button>
          </div>
        )}
      </div>

      {errorMsg && (
        <p className="text-xs text-red-600 dark:text-red-400 max-w-xs">
          {errorMsg}
        </p>
      )}
    </div>
  );
}
