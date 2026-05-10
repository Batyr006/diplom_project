export type AuthUser = {
  id: string;
  email?: string | null;
  full_name?: string | null;
  role?: string;
};

export type ChartData = { date: string; count: number };

export type DashboardStats = {
  total_users: number;
  active_users_week: number;
  total_subjects: number;
  total_topics: number;
  total_quizzes: number;
  avg_score: number;
  registrations_chart: ChartData[];
  activity_chart: ChartData[];
  push_enabled: boolean;
  smtp_enabled: boolean;
};

export type PushStatus = {
  push_enabled: boolean;
  firebase_credentials_configured: boolean;
  total_devices: number;
  active_devices: number;
};

export type AdminUser = {
  id: string;
  email?: string | null;
  full_name?: string | null;
  role?: string | null;
  updated_at?: string | null;
  created_at?: string | null;
};

export type PushLog = {
  id?: string;
  sender_id?: string;
  target_user_id?: string;
  title?: string;
  body?: string;
  sent_count?: number;
  created_at?: string;
};

export type AdminSubject = {
  id: string;
  user_id: string;
  title: string;
  description?: string;
  icon_name?: string;
  created_at: string;
  user_email?: string;
};