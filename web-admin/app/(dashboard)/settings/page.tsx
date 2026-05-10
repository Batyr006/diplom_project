"use client";

import { useEffect, useState } from "react";
import { useAuth } from "@/lib/auth-context";
import { requestJson } from "@/lib/api";
import { Settings, Shield, Server, Bell, Mail } from "lucide-react";
import { PushStatus, DashboardStats } from "@/lib/dashboard-types";

export default function SettingsPage() {
  const { token } = useAuth();
  const [pushStatus, setPushStatus] = useState<PushStatus | null>(null);
  const [smtpStatus, setSmtpStatus] = useState(false);
  const [isLoading, setIsLoading] = useState(false);

  useEffect(() => {
    if (token) {
      loadStatus();
    }
  }, [token]);

  async function loadStatus() {
    setIsLoading(true);
    try {
      const [pushResponse, statsResponse] = await Promise.all([
        requestJson<PushStatus>("/admin/push/status", {}, token),
        requestJson<DashboardStats>("/admin/dashboard/stats?period=30d", {}, token),
      ]);
      setPushStatus(pushResponse);
      setSmtpStatus(statsResponse.smtp_enabled);
    } catch (err) {
      console.error(err);
    } finally {
      setIsLoading(false);
    }
  }

  return (
    <div className="p-8 max-w-[1400px] mx-auto">
      <div className="flex items-center justify-between mb-8">
        <div>
          <h1 className="text-3xl font-bold tracking-tight text-white flex items-center gap-3">
            Settings
          </h1>
          <p className="text-slate-400 mt-1">Platform configuration and service health.</p>
        </div>
      </div>

      <div className="grid gap-6 md:grid-cols-2 lg:grid-cols-3">
        {/* API Services */}
        <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl hover:bg-white/[0.02] transition-colors">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-bold text-white flex items-center gap-2">
              <Server className="w-5 h-5 text-indigo-400" /> Backend API
            </h2>
            <div className="h-2 w-2 rounded-full bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.5)] animate-pulse" />
          </div>
          <p className="text-sm text-slate-400 mb-4">Core backend services, database connections, and authentication are operational.</p>
          <div className="p-3 rounded-xl bg-black/20 border border-white/5 text-xs text-slate-500 font-mono">
            {process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/api/v1"}
          </div>
        </div>

        {/* Push Notifications */}
        <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl hover:bg-white/[0.02] transition-colors">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-bold text-white flex items-center gap-2">
              <Bell className="w-5 h-5 text-indigo-400" /> Push Service
            </h2>
            <div className={`h-2 w-2 rounded-full ${pushStatus?.push_enabled ? 'bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.5)]' : 'bg-amber-500'} animate-pulse`} />
          </div>
          <p className="text-sm text-slate-400 mb-4">Firebase Cloud Messaging integration for mobile push notifications.</p>
          <div className="space-y-2">
            <div className="flex justify-between items-center text-sm">
              <span className="text-slate-500">Service Status</span>
              <span className={pushStatus?.push_enabled ? "text-emerald-400" : "text-amber-400"}>
                {pushStatus?.push_enabled ? "Active" : "Disabled"}
              </span>
            </div>
            <div className="flex justify-between items-center text-sm">
              <span className="text-slate-500">Credentials File</span>
              <span className={pushStatus?.firebase_credentials_configured ? "text-emerald-400" : "text-amber-400"}>
                {pushStatus?.firebase_credentials_configured ? "Configured" : "Missing"}
              </span>
            </div>
          </div>
        </div>

        {/* SMTP Mailer */}
        <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl hover:bg-white/[0.02] transition-colors">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-bold text-white flex items-center gap-2">
              <Mail className="w-5 h-5 text-indigo-400" /> SMTP Mailer
            </h2>
            <div className={`h-2 w-2 rounded-full ${smtpStatus ? 'bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.5)]' : 'bg-red-500'}`} />
          </div>
          <p className="text-sm text-slate-400 mb-4">Email delivery service for password resets and confirmations.</p>
          <div className="space-y-2">
            <div className="flex justify-between items-center text-sm">
              <span className="text-slate-500">Service Status</span>
              <span className={smtpStatus ? "text-emerald-400" : "text-red-400"}>
                {smtpStatus ? "Active" : "Disabled"}
              </span>
            </div>
            {!smtpStatus && (
              <p className="text-xs text-red-400 mt-2">
                Configure SMTP_* variables in backend/.env to enable email services.
              </p>
            )}
          </div>
        </div>

        {/* Access Control */}
        <div className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl hover:bg-white/[0.02] transition-colors">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-bold text-white flex items-center gap-2">
              <Shield className="w-5 h-5 text-indigo-400" /> Access Control
            </h2>
            <div className="h-2 w-2 rounded-full bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.5)]" />
          </div>
          <p className="text-sm text-slate-400 mb-4">Role-based access is active. Only users with the 'admin' or 'superadmin' roles can access this portal.</p>
        </div>
      </div>
    </div>
  );
}