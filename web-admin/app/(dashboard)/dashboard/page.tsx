"use client";

import { useEffect, useState } from "react";
import { useAuth } from "@/lib/auth-context";
import { requestJson } from "@/lib/api";
import { DashboardStats } from "@/lib/dashboard-types";
import { Users, Activity, BookOpen, Layers, CheckSquare, RefreshCw } from "lucide-react";
import { AreaChart, Area, XAxis, YAxis, Tooltip, CartesianGrid, ResponsiveContainer } from "recharts";

export default function DashboardPage() {
  const { token } = useAuth();
  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState("");

  async function loadDashboard() {
    setIsLoading(true);
    setError("");
    try {
      const nextStats = await requestJson<DashboardStats>("/admin/dashboard/stats?period=30d", {}, token);
      setStats(nextStats);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not load dashboard stats");
    } finally {
      setIsLoading(false);
    }
  }

  useEffect(() => {
    if (token) void loadDashboard();
  }, [token]);

  return (
    <div className="p-8 max-w-[1400px] mx-auto">
      <div className="flex items-center justify-between mb-8">
        <div>
          <h1 className="text-3xl font-bold tracking-tight text-white flex items-center gap-3">
            Dashboard
          </h1>
          <p className="text-slate-400 mt-1">Platform metrics and system health overview.</p>
        </div>
        <button
          onClick={loadDashboard}
          disabled={isLoading}
          className="flex h-10 items-center justify-center gap-2 rounded-xl border border-white/10 bg-white/5 px-4 text-sm font-medium transition-colors hover:bg-white/10 hover:text-white"
        >
          <RefreshCw className={`h-4 w-4 ${isLoading ? "animate-spin text-indigo-400" : "text-slate-400"}`} />
          Refresh
        </button>
      </div>

      {error && (
        <div className="mb-6 rounded-xl border border-red-500/20 bg-red-500/10 px-5 py-4 text-sm text-red-400 backdrop-blur-sm">
          {error}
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
    </div>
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