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
