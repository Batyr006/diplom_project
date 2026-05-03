"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { LineChart, Line, XAxis, YAxis, Tooltip, ResponsiveContainer, CartesianGrid, AreaChart, Area } from "recharts";
import { Users, BookOpen, Layers, CheckSquare, Activity, Bell, Send, User, ChevronRight, RefreshCw, LogOut } from "lucide-react";

type AuthUser = {
  id: string;
  email?: string | null;
  full_name?: string | null;
  role?: string;
};

type ChartData = { date: string; count: number };

type DashboardStats = {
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

type PushStatus = {
  push_enabled: boolean;
  firebase_credentials_configured: boolean;
  total_devices: number;
  active_devices: number;
};

type AdminUser = {
  id: string;
  email?: string | null;
  full_name?: string | null;
  role?: string | null;
  updated_at?: string | null;
  created_at?: string | null;
};

type PushLog = {
  id?: string;
  sender_id?: string;
  target_user_id?: string;
  title?: string;
  body?: string;
  sent_count?: number;
  created_at?: string;
};

const apiUrl = (
  process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/api/v1"
).replace(/\/$/, "");

const savedTokenKey = "my_app_admin_access_token";
const savedUserKey = "my_app_admin_user";

function readSavedToken() {
  if (typeof window === "undefined") return "";
  return window.localStorage.getItem(savedTokenKey) || "";
}

function readSavedUser() {
  if (typeof window === "undefined") return null;
  const savedUser = window.localStorage.getItem(savedUserKey);
  if (!savedUser) return null;
  try {
    return JSON.parse(savedUser) as AuthUser;
  } catch {
    window.localStorage.removeItem(savedUserKey);
    return null;
  }
}

export default function Home() {
  const [token, setToken] = useState(readSavedToken);
  const [user, setUser] = useState<AuthUser | null>(readSavedUser);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loginError, setLoginError] = useState("");
  const [isLoggingIn, setIsLoggingIn] = useState(false);

  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [pushStatus, setPushStatus] = useState<PushStatus | null>(null);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [history, setHistory] = useState<PushLog[]>([]);
  const [search, setSearch] = useState("");
  const [selectedUserId, setSelectedUserId] = useState("");
  const [pushTitle, setPushTitle] = useState("");
  const [pushBody, setPushBody] = useState("");
  const [broadcast, setBroadcast] = useState(false);
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [isLoading, setIsLoading] = useState(false);
  const [isSending, setIsSending] = useState(false);

  useEffect(() => {
    if (token) {
      void loadDashboard(token);
    }
  }, [token]);

  const filteredUsers = useMemo(() => {
    const query = search.trim().toLowerCase();
    if (!query) return users;
    return users.filter((item) => {
      const label = `${item.email || ""} ${item.full_name || ""} ${item.role || ""}`.toLowerCase();
      return label.includes(query);
    });
  }, [search, users]);

  async function requestJson<T>(
    path: string,
    options: RequestInit = {},
    accessToken = token,
  ): Promise<T> {
    const response = await fetch(`${apiUrl}${path}`, {
      ...options,
      headers: {
        "Content-Type": "application/json",
        ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
        ...(options.headers || {}),
      },
    });

    const text = await response.text();
    const payload = text ? JSON.parse(text) : null;
    if (!response.ok) {
      const detail =
        payload && typeof payload.detail === "string"
          ? payload.detail
          : `HTTP ${response.status}`;
      throw new Error(detail);
    }
    return payload as T;
  }

  async function login(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setIsLoggingIn(true);
    setLoginError("");
    try {
      const session = await requestJson<{
        access_token?: string | null;
        user?: AuthUser | null;
      }>(
        "/auth/login",
        {
          method: "POST",
          body: JSON.stringify({ email: email.trim(), password }),
        },
        "",
      );

      if (!session.access_token || !session.user) {
        throw new Error("Backend did not return an access token.");
      }
      if (!["admin", "superadmin"].includes(session.user.role || "")) {
        throw new Error("This account is not an admin.");
      }

      window.localStorage.setItem(savedTokenKey, session.access_token);
      window.localStorage.setItem(savedUserKey, JSON.stringify(session.user));
      setToken(session.access_token);
      setUser(session.user);
      setPassword("");
    } catch (err) {
      setLoginError(err instanceof Error ? err.message : "Login failed");
    } finally {
      setIsLoggingIn(false);
    }
  }

  async function loadDashboard(accessToken = token) {
    setIsLoading(true);
    setError("");
    setNotice("");
    try {
      const [nextStats, nextPushStatus, usersResponse, historyResponse] =
        await Promise.all([
          requestJson<DashboardStats>("/admin/dashboard/stats?period=30d", {}, accessToken),
          requestJson<PushStatus>("/admin/push/status", {}, accessToken),
          requestJson<{ users: AdminUser[] }>("/admin/users?per_page=100", {}, accessToken),
          requestJson<{ notifications: PushLog[] }>("/admin/push/history?per_page=20", {}, accessToken),
        ]);
      setStats(nextStats);
      setPushStatus(nextPushStatus);
      setUsers(usersResponse.users || []);
      setHistory(historyResponse.notifications || []);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not load dashboard");
    } finally {
      setIsLoading(false);
    }
  }

  async function sendPush(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setIsSending(true);
    setError("");
    setNotice("");
    try {
      if (!pushTitle.trim() || !pushBody.trim()) {
        throw new Error("Fill title and message.");
      }
      if (!broadcast && !selectedUserId) {
        throw new Error("Select a user or enable broadcast.");
      }

      const path = broadcast ? "/admin/push/broadcast" : "/admin/push/send";
      const body = broadcast
        ? { title: pushTitle.trim(), body: pushBody.trim() }
        : {
            user_id: selectedUserId,
            title: pushTitle.trim(),
            body: pushBody.trim(),
          };
      const result = await requestJson<{ sent: number; total_devices?: number }>(path, {
        method: "POST",
        body: JSON.stringify(body),
      });

      setNotice(
        broadcast
          ? `Push sent to ${result.sent} devices.`
          : `Push sent to ${result.sent} devices for selected user.`,
      );
      setPushTitle("");
      setPushBody("");
      await loadDashboard();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Push failed");
    } finally {
      setIsSending(false);
    }
  }

  function logout() {
    window.localStorage.removeItem(savedTokenKey);
    window.localStorage.removeItem(savedUserKey);
    setToken("");
    setUser(null);
    setStats(null);
    setPushStatus(null);
    setUsers([]);
    setHistory([]);
  }

  if (!token || !user) {
    return (
      <main className="min-h-screen bg-[#0a0a0b] px-6 py-10 text-white flex items-center justify-center relative overflow-hidden">
        {/* Background glow */}
        <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[600px] bg-indigo-600/20 rounded-full blur-[120px] pointer-events-none" />
        
        <section className="relative z-10 mx-auto grid w-full max-w-5xl items-center gap-16 lg:grid-cols-2">
          <div>
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white/5 border border-white/10 mb-6 backdrop-blur-md">
              <span className="w-2 h-2 rounded-full bg-indigo-500 animate-pulse" />
              <p className="text-xs font-semibold uppercase tracking-widest text-indigo-200">
                Nexus Portal
              </p>
            </div>
            <h1 className="text-5xl font-bold leading-tight tracking-tight text-white md:text-6xl mb-6">
              Welcome to <br/><span className="text-transparent bg-clip-text bg-gradient-to-r from-indigo-400 to-cyan-400">Command Center</span>
            </h1>
            <p className="text-lg leading-relaxed text-slate-400">
              Access real-time analytics, manage your user base, and broadcast critical updates across your application infrastructure.
            </p>
          </div>

          <form
            onSubmit={login}
            className="rounded-2xl border border-white/10 bg-white/5 p-8 shadow-2xl backdrop-blur-xl relative"
          >
            <div className="absolute inset-0 bg-gradient-to-b from-white/5 to-transparent rounded-2xl pointer-events-none" />
            
            <div className="relative z-10 space-y-5">
              <div>
                <label className="text-sm font-medium text-slate-300">Email Address</label>
                <div className="mt-2 relative">
                  <User className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-500" />
                  <input
                    className="h-12 w-full rounded-xl border border-white/10 bg-black/40 pl-10 pr-4 text-white outline-none transition-all focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500"
                    type="email"
                    value={email}
                    onChange={(event) => setEmail(event.target.value)}
                    placeholder="admin@example.com"
                    required
                  />
                </div>
              </div>
              
              <div>
                <label className="text-sm font-medium text-slate-300">Password</label>
                <div className="mt-2 relative">
                  <LogOut className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-500 rotate-180" />
                  <input
                    className="h-12 w-full rounded-xl border border-white/10 bg-black/40 pl-10 pr-4 text-white outline-none transition-all focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500"
                    type="password"
                    value={password}
                    onChange={(event) => setPassword(event.target.value)}
                    placeholder="••••••••"
                    required
                  />
                </div>
              </div>
              
              {loginError && (
                <div className="rounded-xl bg-red-500/10 border border-red-500/20 px-4 py-3 text-sm text-red-400">
                  {loginError}
                </div>
              )}
              
              <button
                className="mt-6 h-12 w-full rounded-xl bg-indigo-600 px-4 font-semibold text-white shadow-[0_0_20px_rgba(79,70,229,0.3)] transition-all hover:bg-indigo-500 disabled:opacity-60 disabled:hover:bg-indigo-600 flex items-center justify-center gap-2"
                disabled={isLoggingIn}
                type="submit"
              >
                {isLoggingIn ? "Authenticating..." : "Sign In"}
                {!isLoggingIn && <ChevronRight className="w-4 h-4" />}
              </button>
            </div>
          </form>
        </section>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-[#0a0a0b] text-slate-300 selection:bg-indigo-500/30">
      <header className="sticky top-0 z-50 border-b border-white/10 bg-[#0a0a0b]/80 backdrop-blur-lg">
        <div className="mx-auto flex max-w-[1400px] items-center justify-between px-6 py-4">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-indigo-500 to-purple-600 shadow-lg">
              <Activity className="h-5 w-5 text-white" />
            </div>
            <div>
              <h1 className="text-xl font-bold tracking-tight text-white">Nexus Admin</h1>
              <p className="text-xs text-slate-500">
                {user.email} <span className="mx-1">•</span> <span className="uppercase text-indigo-400">{user.role}</span>
              </p>
            </div>
          </div>
          <div className="flex gap-3">
            <button
              className="group flex h-10 items-center justify-center gap-2 rounded-xl border border-white/10 bg-white/5 px-4 text-sm font-medium transition-colors hover:bg-white/10 hover:text-white"
              onClick={() => void loadDashboard()}
              disabled={isLoading}
              type="button"
            >
              <RefreshCw className={`h-4 w-4 ${isLoading ? "animate-spin text-indigo-400" : "text-slate-400 group-hover:text-white"}`} />
              <span className="hidden sm:inline">{isLoading ? "Syncing..." : "Refresh"}</span>
            </button>
            <button
              className="flex h-10 items-center justify-center gap-2 rounded-xl bg-red-500/10 px-4 text-sm font-medium text-red-400 transition-colors hover:bg-red-500/20"
              onClick={logout}
              type="button"
            >
              <LogOut className="h-4 w-4" />
              <span className="hidden sm:inline">Logout</span>
            </button>
          </div>
        </div>
      </header>

      <div className="mx-auto max-w-[1400px] px-6 py-8">
        {error && (
          <div className="mb-6 rounded-xl border border-red-500/20 bg-red-500/10 px-5 py-4 text-sm text-red-400 backdrop-blur-sm">
            {error}
          </div>
        )}
        {notice && (
          <div className="mb-6 rounded-xl border border-emerald-500/20 bg-emerald-500/10 px-5 py-4 text-sm text-emerald-400 backdrop-blur-sm">
            {notice}
          </div>
        )}

        {/* METRICS ROW */}
        <section className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 mb-8">
          <MetricCard icon={<Users />} label="Total Users" value={stats?.total_users ?? 0} color="from-blue-500 to-cyan-400" />
          <MetricCard icon={<Activity />} label="Active (7d)" value={stats?.active_users_week ?? 0} color="from-emerald-500 to-teal-400" />
          <MetricCard icon={<BookOpen />} label="Subjects" value={stats?.total_subjects ?? 0} color="from-purple-500 to-indigo-400" />
          <MetricCard icon={<Layers />} label="Topics" value={stats?.total_topics ?? 0} color="from-pink-500 to-rose-400" />
          <MetricCard icon={<CheckSquare />} label="Quizzes Taken" value={stats?.total_quizzes ?? 0} color="from-amber-500 to-orange-400" />
          <MetricCard icon={<Activity />} label="Avg Score" value={`${stats?.avg_score ?? 0}%`} color="from-indigo-500 to-blue-400" />
        </section>

        {/* CHARTS ROW */}
        <section className="grid gap-6 lg:grid-cols-2 mb-8">
          {/* Registrations Chart */}
          <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl relative overflow-hidden group">
            <div className="absolute top-0 right-0 p-32 bg-indigo-500/5 blur-[100px] rounded-full group-hover:bg-indigo-500/10 transition-colors" />
            <div className="flex items-center justify-between mb-6 relative z-10">
              <div>
                <h2 className="text-lg font-bold text-white">User Growth</h2>
                <p className="text-sm text-slate-400">New registrations over time</p>
              </div>
            </div>
            <div className="h-[280px] w-full relative z-10">
              {stats?.registrations_chart && stats.registrations_chart.length > 0 ? (
                <ResponsiveContainer width="100%" height="100%">
                  <AreaChart data={stats.registrations_chart}>
                    <defs>
                      <linearGradient id="colorReg" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="#6366f1" stopOpacity={0.3}/>
                        <stop offset="95%" stopColor="#6366f1" stopOpacity={0}/>
                      </linearGradient>
                    </defs>
                    <CartesianGrid strokeDasharray="3 3" stroke="#ffffff10" vertical={false} />
                    <XAxis dataKey="date" stroke="#ffffff40" fontSize={12} tickLine={false} axisLine={false} tickFormatter={(val) => val.split("-").slice(1).join("/")} />
                    <YAxis stroke="#ffffff40" fontSize={12} tickLine={false} axisLine={false} />
                    <Tooltip 
                      contentStyle={{ backgroundColor: '#1e1e24', borderColor: '#ffffff20', borderRadius: '12px', color: '#fff' }} 
                      itemStyle={{ color: '#818cf8' }} 
                    />
                    <Area type="monotone" dataKey="count" stroke="#6366f1" strokeWidth={3} fillOpacity={1} fill="url(#colorReg)" />
                  </AreaChart>
                </ResponsiveContainer>
              ) : (
                <div className="flex h-full items-center justify-center text-slate-500 text-sm">No data available</div>
              )}
            </div>
          </div>

          {/* Activity Chart */}
          <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl relative overflow-hidden group">
            <div className="absolute top-0 right-0 p-32 bg-emerald-500/5 blur-[100px] rounded-full group-hover:bg-emerald-500/10 transition-colors" />
            <div className="flex items-center justify-between mb-6 relative z-10">
              <div>
                <h2 className="text-lg font-bold text-white">Quiz Activity</h2>
                <p className="text-sm text-slate-400">Quizzes taken over time</p>
              </div>
            </div>
            <div className="h-[280px] w-full relative z-10">
              {stats?.activity_chart && stats.activity_chart.length > 0 ? (
                <ResponsiveContainer width="100%" height="100%">
                  <AreaChart data={stats.activity_chart}>
                    <defs>
                      <linearGradient id="colorAct" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="#10b981" stopOpacity={0.3}/>
                        <stop offset="95%" stopColor="#10b981" stopOpacity={0}/>
                      </linearGradient>
                    </defs>
                    <CartesianGrid strokeDasharray="3 3" stroke="#ffffff10" vertical={false} />
                    <XAxis dataKey="date" stroke="#ffffff40" fontSize={12} tickLine={false} axisLine={false} tickFormatter={(val) => val.split("-").slice(1).join("/")} />
                    <YAxis stroke="#ffffff40" fontSize={12} tickLine={false} axisLine={false} />
                    <Tooltip 
                      contentStyle={{ backgroundColor: '#1e1e24', borderColor: '#ffffff20', borderRadius: '12px', color: '#fff' }} 
                      itemStyle={{ color: '#34d399' }} 
                    />
                    <Area type="monotone" dataKey="count" stroke="#10b981" strokeWidth={3} fillOpacity={1} fill="url(#colorAct)" />
                  </AreaChart>
                </ResponsiveContainer>
              ) : (
                <div className="flex h-full items-center justify-center text-slate-500 text-sm">No data available</div>
              )}
            </div>
          </div>
        </section>

        {/* BOTTOM ROW */}
        <section className="grid gap-6 lg:grid-cols-[1.5fr_1fr]">
          
          {/* Users Table */}
          <div className="rounded-2xl border border-white/10 bg-white/5 flex flex-col backdrop-blur-xl overflow-hidden">
            <div className="flex flex-col gap-4 border-b border-white/10 p-6 md:flex-row md:items-center md:justify-between bg-black/20">
              <div>
                <h2 className="text-lg font-bold text-white">User Base</h2>
                <p className="text-sm text-slate-400">Manage and target specific users.</p>
              </div>
              <div className="relative">
                <input
                  className="h-10 w-full sm:w-64 rounded-xl border border-white/10 bg-black/40 px-4 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 placeholder:text-slate-500"
                  placeholder="Search by email or name..."
                  value={search}
                  onChange={(event) => setSearch(event.target.value)}
                />
              </div>
            </div>
            
            <div className="max-h-[500px] overflow-auto custom-scrollbar">
              <table className="w-full border-collapse text-left text-sm">
                <thead className="sticky top-0 z-20 bg-[#121214] text-xs uppercase tracking-wider text-slate-500 shadow-sm">
                  <tr>
                    <th className="px-6 py-4 font-semibold">User Details</th>
                    <th className="px-6 py-4 font-semibold">Role</th>
                    <th className="px-6 py-4 font-semibold">Last Active</th>
                    <th className="px-6 py-4 font-semibold text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-white/5">
                  {filteredUsers.map((item) => (
                    <tr className="group transition-colors hover:bg-white/[0.02]" key={item.id}>
                      <td className="px-6 py-4">
                        <div className="font-medium text-slate-200">{item.full_name || "Unknown User"}</div>
                        <div className="text-slate-500 mt-1">{item.email || item.id}</div>
                      </td>
                      <td className="px-6 py-4">
                        <span className={`inline-flex items-center px-2 py-1 rounded-md text-xs font-medium ${
                          item.role === 'admin' || item.role === 'superadmin' ? 'bg-indigo-500/10 text-indigo-400 border border-indigo-500/20' : 'bg-slate-500/10 text-slate-400 border border-slate-500/20'
                        }`}>
                          {item.role || "user"}
                        </span>
                      </td>
                      <td className="px-6 py-4 text-slate-400">
                        {formatDate(item.updated_at)}
                      </td>
                      <td className="px-6 py-4 text-right">
                        <button
                          className="inline-flex h-8 items-center rounded-lg border border-white/10 bg-black/30 px-3 text-xs font-medium text-slate-300 transition-colors hover:bg-indigo-500 hover:text-white hover:border-indigo-500"
                          onClick={() => {
                            setSelectedUserId(item.id);
                            setBroadcast(false);
                            // Scroll to target
                            window.scrollTo({ top: document.body.scrollHeight, behavior: 'smooth' });
                          }}
                          type="button"
                        >
                          Target User
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
              {filteredUsers.length === 0 && (
                <div className="p-10 text-center text-slate-500">
                  <User className="w-10 h-10 mx-auto mb-3 opacity-20" />
                  <p>No users found matching your search.</p>
                </div>
              )}
            </div>
          </div>

          <div className="flex flex-col gap-6">
            
            {/* System Status */}
            <section className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl">
              <div className="flex items-center gap-3 mb-5">
                <Bell className="w-5 h-5 text-indigo-400" />
                <h2 className="text-lg font-bold text-white">Push Services Status</h2>
              </div>
              <div className="grid grid-cols-2 gap-4">
                <StatusItem label="FCM Service" active={Boolean(pushStatus?.push_enabled)} />
                <StatusItem label="Credentials" active={Boolean(pushStatus?.firebase_credentials_configured)} />
                <div className="col-span-2 mt-2 pt-4 border-t border-white/5 flex justify-between items-center">
                  <span className="text-sm text-slate-400">Total Registered Devices</span>
                  <span className="text-xl font-mono text-white">{pushStatus?.total_devices ?? 0}</span>
                </div>
                <div className="col-span-2 flex justify-between items-center">
                  <span className="text-sm text-slate-400">Active Devices</span>
                  <span className="text-xl font-mono text-emerald-400">{pushStatus?.active_devices ?? 0}</span>
                </div>
              </div>
            </section>

            {/* Push Sender */}
            <form
              className="rounded-2xl border border-white/10 bg-gradient-to-br from-indigo-500/10 to-transparent p-6 backdrop-blur-xl relative overflow-hidden"
              onSubmit={sendPush}
            >
              <div className="absolute top-0 right-0 w-32 h-32 bg-indigo-500/20 blur-[50px] rounded-full pointer-events-none" />
              
              <div className="flex items-center justify-between mb-5 relative z-10">
                <h2 className="text-lg font-bold text-white flex items-center gap-2">
                  <Send className="w-5 h-5 text-indigo-400" /> Dispatch Notification
                </h2>
              </div>
              
              <div className="relative z-10 space-y-4">
                <label className="flex items-center gap-3 p-3 rounded-xl border border-white/5 bg-black/20 cursor-pointer hover:bg-black/30 transition-colors">
                  <div className="relative flex items-center">
                    <input
                      checked={broadcast}
                      onChange={(event) => setBroadcast(event.target.checked)}
                      type="checkbox"
                      className="w-5 h-5 rounded border-white/20 bg-black/50 text-indigo-500 focus:ring-indigo-500 focus:ring-offset-0"
                    />
                  </div>
                  <div>
                    <span className="text-sm font-medium text-white block">Broadcast Mode</span>
                    <span className="text-xs text-slate-400">Send to all active devices immediately</span>
                  </div>
                </label>

                {!broadcast && (
                  <div>
                    <label className="block text-xs font-medium text-slate-400 uppercase tracking-wider mb-2">Target User ID</label>
                    <select
                      className="h-11 w-full rounded-xl border border-white/10 bg-black/40 px-3 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 appearance-none"
                      value={selectedUserId}
                      onChange={(event) => setSelectedUserId(event.target.value)}
                    >
                      <option value="" disabled>Select a user from the list...</option>
                      {users.map((item) => (
                        <option key={item.id} value={item.id}>
                          {item.email || item.full_name || item.id}
                        </option>
                      ))}
                    </select>
                  </div>
                )}

                <div>
                  <label className="block text-xs font-medium text-slate-400 uppercase tracking-wider mb-2">Title</label>
                  <input
                    className="h-11 w-full rounded-xl border border-white/10 bg-black/40 px-4 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500"
                    value={pushTitle}
                    onChange={(event) => setPushTitle(event.target.value)}
                    placeholder="E.g. New Feature Available!"
                    maxLength={80}
                  />
                </div>

                <div>
                  <label className="block text-xs font-medium text-slate-400 uppercase tracking-wider mb-2">Message</label>
                  <textarea
                    className="min-h-[100px] w-full rounded-xl border border-white/10 bg-black/40 px-4 py-3 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 resize-none"
                    value={pushBody}
                    onChange={(event) => setPushBody(event.target.value)}
                    placeholder="Type your push notification message here..."
                    maxLength={240}
                  />
                </div>

                <button
                  className="h-12 w-full rounded-xl bg-indigo-600 px-4 font-bold text-white shadow-lg transition-all hover:bg-indigo-500 hover:shadow-indigo-500/25 flex items-center justify-center gap-2 disabled:opacity-50 disabled:hover:bg-indigo-600"
                  disabled={isSending || (!pushTitle || !pushBody || (!broadcast && !selectedUserId))}
                  type="submit"
                >
                  {isSending ? (
                    <RefreshCw className="w-5 h-5 animate-spin" />
                  ) : (
                    <Send className="w-5 h-5" />
                  )}
                  {isSending ? "Dispatching..." : broadcast ? "Broadcast to All" : "Send to User"}
                </button>
              </div>
            </form>

            {/* History */}
            <section className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl">
              <h2 className="text-lg font-bold text-white mb-4">Dispatch History</h2>
              <div className="space-y-4 max-h-[300px] overflow-auto custom-scrollbar pr-2">
                {history.map((item, index) => (
                  <div className="p-3 rounded-xl bg-black/20 border border-white/5" key={item.id || index}>
                    <div className="flex items-start justify-between gap-3 mb-1">
                      <p className="font-semibold text-sm text-slate-200 truncate">{item.title || "Untitled"}</p>
                      <span className="shrink-0 inline-flex items-center px-2 py-0.5 rounded text-[10px] font-medium bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
                        {item.sent_count ?? 0} sent
                      </span>
                    </div>
                    <p className="text-xs text-slate-400 line-clamp-2 mb-2 leading-relaxed">{item.body}</p>
                    <p className="text-[10px] text-slate-500 font-mono">
                      {item.target_user_id === 'broadcast' ? 'BROADCAST' : (item.target_user_id || "unknown")} • {formatDate(item.created_at)}
                    </p>
                  </div>
                ))}
                {history.length === 0 && (
                  <p className="text-sm text-slate-500 text-center py-6">No notifications sent yet.</p>
                )}
              </div>
            </section>
            
          </div>
        </section>
      </div>
    </main>
  );
}

function MetricCard({ label, value, icon, color }: { label: string; value: string | number; icon: React.ReactNode; color: string }) {
  return (
    <div className="group rounded-2xl border border-white/10 bg-white/5 p-5 backdrop-blur-xl relative overflow-hidden transition-colors hover:bg-white/10">
      <div className={`absolute -right-4 -top-4 w-24 h-24 bg-gradient-to-br ${color} opacity-10 blur-2xl group-hover:opacity-20 transition-opacity`} />
      <div className="flex items-start justify-between">
        <div>
          <p className="text-sm font-medium text-slate-400">{label}</p>
          <p className="mt-2 text-3xl font-bold tracking-tight text-white">{value}</p>
        </div>
        <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-white/5 border border-white/10 text-slate-300">
          {icon}
        </div>
      </div>
    </div>
  );
}

function StatusItem({ label, active }: { label: string; active: boolean }) {
  return (
    <div className="flex flex-col gap-1 p-3 rounded-xl bg-black/20 border border-white/5">
      <span className="text-xs text-slate-400">{label}</span>
      <div className="flex items-center gap-2">
        <span className={`w-2 h-2 rounded-full ${active ? 'bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.5)]' : 'bg-red-500'}`} />
        <span className={`text-sm font-semibold ${active ? 'text-emerald-400' : 'text-red-400'}`}>
          {active ? 'Operational' : 'Disabled'}
        </span>
      </div>
    </div>
  );
}

function formatDate(raw?: string | null) {
  if (!raw) return "-";
  const date = new Date(raw);
  if (Number.isNaN(date.getTime())) return raw;
  return date.toLocaleString();
}
