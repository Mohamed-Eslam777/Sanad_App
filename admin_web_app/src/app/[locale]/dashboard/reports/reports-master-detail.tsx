"use client";

import { useEffect, useRef, useState } from "react";
import { useTranslations } from "next-intl";
import type { ReportAdminView } from "@/lib/types";
import { ReportActionButtons } from "./report-action-buttons";
import { ReasonCell } from "./reason-cell";

// ── Types ──────────────────────────────────────────────────────────────────

interface ChatMessage {
  id: number;
  sender_id: number;
  sender_name: string;
  receiver_id: number;
  message: string;
  audio_url: string | null;
  timestamp: string;
  is_read: boolean;
}

export interface ReportsDict {
  empty: string;
  statusPending: string;
  statusResolved: string;
  statusDismissed: string;
  colReporter: string;
  colReported: string;
  colReason: string;
  colCreatedAt: string;
  resolveLabel: string;
  dismissLabel: string;
  confirmResolveTitle: string;
  confirmDismissTitle: string;
  notesPlaceholder: string;
  confirmLabel: string;
  cancelLabel: string;
  selectPlaceholder: string;
}

interface ReportsMasterDetailLayoutProps {
  locale: string;
  items: ReportAdminView[];
  paginationNode: React.ReactNode;
  t: ReportsDict;
}

// ── Helpers ────────────────────────────────────────────────────────────────

function formatTimestamp(iso: string, locale: string): string {
  try {
    return new Date(iso).toLocaleString(locale === "ar" ? "ar-EG" : "en-US", {
      year: "numeric",
      month: "short",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  } catch {
    return iso;
  }
}

function formatDateOnly(iso: string, locale: string): string {
  try {
    return new Date(iso).toLocaleDateString(locale === "ar" ? "ar-EG" : "en-US", {
      year: "numeric",
      month: "short",
      day: "numeric",
    });
  } catch {
    return iso;
  }
}

function statusBadge(s: string, t: ReportsDict) {
  switch (s) {
    case "pending":
      return (
        <span className="text-[10px] font-semibold px-2 py-0.5 rounded bg-orange-100 text-orange-600 dark:bg-orange-500/10 dark:text-orange-400">
          {t.statusPending}
        </span>
      );
    case "resolved":
      return (
        <span className="text-[10px] font-semibold px-2 py-0.5 rounded bg-green-100 text-green-700 dark:bg-green-500/10 dark:text-green-400">
          {t.statusResolved}
        </span>
      );
    case "dismissed":
      return (
        <span className="text-[10px] font-semibold px-2 py-0.5 rounded bg-gray-100 text-gray-600 dark:bg-white/10 dark:text-gray-400">
          {t.statusDismissed}
        </span>
      );
    default:
      return (
        <span className="text-[10px] font-semibold px-2 py-0.5 rounded bg-gray-100 text-gray-600 dark:bg-white/10 dark:text-gray-400">
          {s}
        </span>
      );
  }
}

// ── Component ──────────────────────────────────────────────────────────────

function CopyButton({ text, copyTitle }: { text: string; copyTitle: string }) {
  const [copied, setCopied] = useState(false);

  const handleCopy = (e: React.MouseEvent) => {
    e.stopPropagation();
    if (navigator?.clipboard?.writeText) {
      navigator.clipboard.writeText(text).then(() => {
        setCopied(true);
        setTimeout(() => setCopied(false), 2000);
      });
    }
  };

  return (
    <button
      type="button"
      onClick={handleCopy}
      className="ms-2 text-gray-400 hover:text-gray-600 dark:hover:text-gray-300 transition-colors inline-flex items-center justify-center p-1 rounded hover:bg-gray-200 dark:hover:bg-white/10"
      title={copyTitle}
    >
      {copied ? (
        <span className="text-[12px] text-green-600 leading-none font-bold">✓</span>
      ) : (
        <svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><rect width="14" height="14" x="8" y="8" rx="2" ry="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>
      )}
    </button>
  );
}

export function ReportsMasterDetailLayout({
  locale,
  items,
  paginationNode,
  t,
}: ReportsMasterDetailLayoutProps) {
  const tc = useTranslations("ReportsPage");
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const selectedReport = items.find((r) => r.id === selectedId);

  // Chat Fetching State
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [status, setStatus] = useState<"idle" | "loading" | "success" | "error">("idle");
  const [errorMsg, setErrorMsg] = useState<string>("");
  const bottomRef = useRef<HTMLDivElement>(null);

  // Handle case where selected report is missing after a refresh/filter change
  useEffect(() => {
    if (selectedId && !items.find((r) => r.id === selectedId)) {
      setSelectedId(null);
    }
  }, [items, selectedId]);

  // Fetch Chat History
  useEffect(() => {
    if (!selectedReport?.help_request_id) {
      setStatus("idle");
      setMessages([]);
      setErrorMsg("");
      return;
    }

    let cancelled = false;
    setStatus("loading");
    setMessages([]);
    setErrorMsg("");

    fetch(`/api/admin/chat/${selectedReport.help_request_id}`)
      .then(async (res) => {
        if (!res.ok) {
          const err = await res.json().catch(() => ({}));
          throw new Error(
            (err as { detail?: string }).detail ?? `HTTP ${res.status}`
          );
        }
        return res.json() as Promise<ChatMessage[]>;
      })
      .then((data) => {
        if (!cancelled) {
          setMessages(data);
          setStatus("success");
        }
      })
      .catch((err: unknown) => {
        if (!cancelled) {
          setErrorMsg(
            err instanceof Error ? err.message : tc("chatFailedToLoadFallback")
          );
          setStatus("error");
        }
      });

    return () => {
      cancelled = true;
    };
  }, [selectedReport?.help_request_id]);

  // Scroll to bottom after messages load
  useEffect(() => {
    if (status === "success") {
      bottomRef.current?.scrollIntoView({ behavior: "smooth" });
    }
  }, [status, messages]);

  return (
    <div className="flex flex-col lg:flex-row gap-6 h-[calc(100vh-220px)] min-h-[500px] mt-4">
      {/* ── Master List (1/3 Width) ── */}
      <div className="w-full lg:w-1/3 flex flex-col bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 shadow overflow-hidden">
        <div className="flex-1 overflow-y-auto p-4 space-y-3">
          {items.length === 0 ? (
            <p className="text-gray-500 text-sm text-center py-8">{t.empty}</p>
          ) : (
            items.map((report) => (
              <button
                key={report.id}
                onClick={() => setSelectedId(report.id)}
                className={`w-full text-start p-4 rounded-xl border transition-all ${
                  selectedId === report.id
                    ? "border-[var(--color-primary)] bg-[var(--color-primary)]/5 dark:bg-[var(--color-primary)]/10 ring-1 ring-[var(--color-primary)]"
                    : "border-[var(--color-border-light)] dark:border-white/10 hover:bg-gray-50 dark:hover:bg-white/[0.02]"
                }`}
              >
                <div className="flex items-start justify-between gap-2 mb-2">
                  <div className="min-w-0">
                    <h3 className="font-semibold text-gray-900 dark:text-white truncate">
                      {report.reporter_name}
                    </h3>
                    <p className="truncate text-xs text-gray-500 dark:text-gray-400 mt-0.5 max-w-[200px]" title={report.reason}>
                      {report.reason}
                    </p>
                  </div>
                  {statusBadge(report.status, t)}
                </div>
                <div className="flex items-center justify-between mt-2 text-xs text-gray-500 dark:text-gray-400">
                  <span className="truncate">
                    {t.colReported}: <span className="font-medium text-gray-700 dark:text-gray-300">{report.reported_user_name}</span>
                  </span>
                  <span className="whitespace-nowrap shrink-0 ml-2">
                    {formatDateOnly(report.created_at, locale)}
                  </span>
                </div>
              </button>
            ))
          )}
        </div>
        {/* Pagination node sits at the bottom of the master list */}
        {paginationNode && (
          <div className="p-4 border-t border-[var(--color-border-light)] dark:border-white/10 shrink-0 bg-gray-50 dark:bg-white/[0.02]">
            {paginationNode}
          </div>
        )}
      </div>

      {/* ── Detail View (2/3 Width) ── */}
      <div className="w-full lg:w-2/3 flex flex-col bg-white dark:bg-[var(--color-surface-dark)] rounded-[var(--radius-card)] border border-[var(--color-border-light)] dark:border-white/10 shadow overflow-hidden">
        {!selectedReport ? (
          <div className="flex-1 flex flex-col items-center justify-center text-gray-500 gap-3 bg-gray-50 dark:bg-white/[0.01]">
            <span className="text-4xl opacity-50">📄</span>
            <p className="text-sm font-medium">{t.selectPlaceholder}</p>
          </div>
        ) : (
          <>
            {/* ── Detail Header ── */}
            <div className="sticky top-0 z-10 p-6 border-b border-[var(--color-border-light)] dark:border-white/10 shrink-0 bg-gray-50 dark:bg-[var(--color-surface-dark)]">
              <div className="flex flex-col md:flex-row gap-6">
                <div className="flex-1 min-w-0">
                  <h4 className="text-xs font-semibold text-gray-500 dark:text-gray-400 uppercase tracking-wider mb-1">
                    {t.colReporter}
                  </h4>
                  <p className="font-semibold text-gray-900 dark:text-white flex items-center truncate">
                    <span className="truncate">{selectedReport.reporter_name}</span>
                    {selectedReport.reporter_report_count > 1 && (
                      <span className="text-xs text-red-600 bg-red-100 px-1.5 py-0.5 rounded-full ms-2 font-bold shrink-0">
                        {selectedReport.reporter_report_count}
                      </span>
                    )}
                  </p>
                  <p className="text-sm text-gray-600 dark:text-gray-400 flex items-center mt-0.5">
                    <span className="truncate">{selectedReport.reporter_email}</span>
                    <CopyButton text={selectedReport.reporter_email} copyTitle={tc("chatCopyToClipboard")} />
                  </p>
                </div>
                <div className="hidden md:block w-px bg-[var(--color-border-light)] dark:bg-white/10 shrink-0" />
                <div className="flex-1 min-w-0">
                  <h4 className="text-xs font-semibold text-gray-500 dark:text-gray-400 uppercase tracking-wider mb-1">
                    {t.colReported}
                  </h4>
                  <p className="font-semibold text-gray-900 dark:text-white flex items-center truncate">
                    <span className="truncate">{selectedReport.reported_user_name}</span>
                    {selectedReport.reported_user_report_count > 1 && (
                      <span className="text-xs text-red-600 bg-red-100 px-1.5 py-0.5 rounded-full ms-2 font-bold shrink-0">
                        {selectedReport.reported_user_report_count}
                      </span>
                    )}
                  </p>
                  <p className="text-sm text-gray-600 dark:text-gray-400 flex items-center mt-0.5">
                    <span className="truncate">{selectedReport.reported_user_email}</span>
                    <CopyButton text={selectedReport.reported_user_email} copyTitle={tc("chatCopyToClipboard")} />
                  </p>
                </div>
              </div>
              <div className="mt-4 pt-4 border-t border-[var(--color-border-light)] dark:border-white/10">
                <h4 className="text-xs font-semibold text-gray-500 dark:text-gray-400 uppercase tracking-wider mb-2">
                  {t.colReason}
                </h4>
                <div className="text-sm text-gray-800 dark:text-gray-200 bg-white dark:bg-white/5 p-3 rounded-lg border border-[var(--color-border-light)] dark:border-white/10">
                  <ReasonCell reason={selectedReport.reason} />
                </div>
              </div>
            </div>

            {/* ── Chat Investigation Body ── */}
            <div className="flex-1 overflow-y-auto p-6 space-y-4">
              {!selectedReport.help_request_id ? (
                <div className="h-full flex flex-col items-center justify-center py-12 gap-2 text-gray-400">
                  <span className="text-2xl">💬</span>
                  <p className="text-sm">{tc("chatNoAssociation")}</p>
                </div>
              ) : (
                <>
                  {/* Loading state */}
                  {status === "loading" && (
                    <div className="h-full flex flex-col items-center justify-center py-12 gap-3">
                      <div className="w-8 h-8 border-2 border-[var(--color-primary)] border-t-transparent rounded-full animate-spin" />
                    </div>
                  )}

                  {/* Error state */}
                  {status === "error" && (
                    <div className="flex flex-col items-center justify-center py-12 gap-2">
                      <div className="w-10 h-10 rounded-full bg-red-100 dark:bg-red-500/10 flex items-center justify-center text-red-500 text-xl">
                        ✕
                      </div>
                      <p className="text-sm font-medium text-red-600 dark:text-red-400">
                        {tc("chatFailedToLoad")}
                      </p>
                      <p className="text-xs text-gray-500 dark:text-gray-400 text-center max-w-xs">
                        {errorMsg}
                      </p>
                    </div>
                  )}

                  {/* Empty state */}
                  {status === "success" && messages.length === 0 && (
                    <div className="h-full flex flex-col items-center justify-center py-12 gap-2">
                      <div className="text-3xl opacity-50">💬</div>
                      <p className="text-sm text-gray-500 dark:text-gray-400">
                        {tc("chatNoMessages")}
                      </p>
                    </div>
                  )}

                  {/* Message list */}
                  {status === "success" &&
                    messages.map((msg) => {
                      const firstSenderId = messages[0]?.sender_id;
                      const isFirst = msg.sender_id === firstSenderId;

                      return (
                        <div
                          key={msg.id}
                          className={`flex flex-col gap-1 p-3 rounded-[var(--radius-card)] border max-w-[85%] ${
                            isFirst
                              ? "self-start bg-gray-50 dark:bg-white/[0.04] border-[var(--color-border-light)] dark:border-white/10 rounded-tl-none"
                              : "self-end bg-[var(--color-primary)]/10 dark:bg-blue-900/20 border-transparent rounded-tr-none"
                          }`}
                        >
                          {/* Sender row */}
                          <div className={`flex items-center justify-between gap-3 ${!isFirst ? "flex-row-reverse" : ""}`}>
                            <span className={`text-xs font-semibold truncate ${
                              !isFirst ? "text-[var(--color-primary)] dark:text-blue-400" : "text-gray-700 dark:text-gray-300"
                            }`}>
                              {msg.sender_name}
                              <span className="text-gray-400 dark:text-gray-500 font-normal ml-1">
                                (ID: {msg.sender_id})
                              </span>
                            </span>
                            <span className="text-[11px] text-gray-400 dark:text-gray-500 whitespace-nowrap flex-shrink-0">
                              {formatTimestamp(msg.timestamp, locale)}
                            </span>
                          </div>

                          {/* Message content */}
                          {msg.message && (
                            <p className={`text-sm break-words leading-relaxed ${
                              !isFirst ? "text-gray-800 dark:text-gray-100 text-right" : "text-gray-800 dark:text-gray-200 text-left"
                            }`}
                               dir="auto"
                            >
                              {msg.message}
                            </p>
                          )}

                          {/* Audio message */}
                          {msg.audio_url && (
                            <div className={`flex items-center gap-2 mt-1 ${!isFirst ? "flex-row-reverse" : ""}`}>
                              <span className="text-base">🔊</span>
                              <a
                                href={msg.audio_url}
                                target="_blank"
                                rel="noopener noreferrer"
                                className={`text-xs underline underline-offset-2 hover:no-underline ${
                                  !isFirst ? "text-[var(--color-primary)] dark:text-blue-400" : "text-blue-600 dark:text-blue-400"
                                }`}
                              >
                                {tc("chatVoiceMessage")}
                              </a>
                            </div>
                          )}

                          {/* Read indicator */}
                          {!isFirst && (
                            <div className="flex justify-end mt-1">
                              <span
                                className={`text-[10px] ${
                                  msg.is_read
                                    ? "text-green-500 dark:text-green-400"
                                    : "text-gray-400 dark:text-gray-500"
                                }`}
                              >
                                {msg.is_read ? tc("chatRead") : tc("chatUnread")}
                              </span>
                            </div>
                          )}
                        </div>
                      );
                    })}
                  <div ref={bottomRef} />
                </>
              )}
            </div>

            {/* ── Action Footer ── */}
            {selectedReport.status === "pending" && (
              <div className="sticky bottom-0 z-10 p-4 border-t border-[var(--color-border-light)] dark:border-white/10 shrink-0 bg-gray-50 dark:bg-[var(--color-surface-dark)]">
                <ReportActionButtons
                  locale={locale}
                  reportId={selectedReport.id}
                  resolveLabel={t.resolveLabel}
                  dismissLabel={t.dismissLabel}
                  confirmResolveTitle={t.confirmResolveTitle}
                  confirmDismissTitle={t.confirmDismissTitle}
                  notesPlaceholder={t.notesPlaceholder}
                  confirmLabel={t.confirmLabel}
                  cancelLabel={t.cancelLabel}
                  // We no longer need chat labels here since we don't open the modal
                />
              </div>
            )}
          </>
        )}
      </div>
    </div>
  );
}
