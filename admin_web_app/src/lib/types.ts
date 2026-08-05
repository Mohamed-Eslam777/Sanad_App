export interface UserAdminView {
  id: number;
  name: string;
  email: string;
  phone: string;
  role: string;
  age: number;
  gender: string;
  disability_type?: string | null;
  selfie_path?: string | null;
  id_card_path?: string | null;
  is_active: boolean;
  is_verified: boolean;
  admin_role_name?: string | null;
}

export interface VolunteerAdminView extends UserAdminView {
  average_rating: number;
  total_ratings: number;
  total_accepted: number;
  completed_requests: number;
}

export interface AuditLogView {
  id: string;
  admin_id: number;
  admin_name?: string | null;
  action_type: string;
  target_user_id?: number | null;
  details?: Record<string, unknown> | null;
  created_at?: string | null;
}

export interface PaginatedResponse<T> {
  items: T[];
  total: number;
  skip: number;
  limit: number;
}

export interface DashboardStats {
  // Live operational metrics
  active_requests: number;
  pending_verifications: number;
  open_reports: number;
  stale_requests: number;

  // Cumulative totals
  total_users: number;
  total_volunteers: number;
  total_individuals: number;
  completed_requests: number;
  banned_users: number;
}

export interface ReportAdminView {
  id: number;
  reporter_id: number;
  reporter_name: string;
  reporter_email: string;
  reported_user_id: number;
  reported_user_name: string;
  reported_user_email: string;
  reported_user_report_count: number;
  reporter_report_count: number;
  reason: string;
  created_at: string;
  status: string;
  resolved_at?: string | null;
  admin_notes?: string | null;
  help_request_id?: number | null;
}

export interface AuditLogActionTypeCount {
  action_type: string;
  count: number;
}

export interface AuditLogAdminActivity {
  admin_id: number;
  admin_name?: string | null;
  count: number;
}

export interface AuditLogStats {
  most_frequent_action?: AuditLogActionTypeCount | null;
  most_active_admin?: AuditLogAdminActivity | null;
  critical_actions_count: number;
}

export interface AuditLogsListResponse extends PaginatedResponse<AuditLogView> {
  stats: AuditLogStats;
}
