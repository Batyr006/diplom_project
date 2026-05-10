"use client";

import { useEffect, useState, FormEvent } from "react";
import { useAuth } from "@/lib/auth-context";
import { requestJson } from "@/lib/api";
import { AdminUser, PushLog } from "@/lib/dashboard-types";
import { Send, RefreshCw, Bell } from "lucide-react";
import { useSearchParams } from "next/navigation";

export default function NotificationsPage() {
  const { token } = useAuth();
  const searchParams = useSearchParams();
  const initialUserId = searchParams.get("user") || "";

  const [users, setUsers] = useState<AdminUser[]>([]);
  const [history, setHistory] = useState<PushLog[]>([]);
  
  const [selectedUserId, setSelectedUserId] = useState(initialUserId);
  const [pushTitle, setPushTitle] = useState("");
  const [pushBody, setPushBody] = useState("");
  const [broadcast, setBroadcast] = useState(initialUserId ? false : true);
  
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [isSending, setIsSending] = useState(false);

  useEffect(() => {
    if (token) {
      loadData();
    }
  }, [token]);

  async function loadData() {
    try {
      const [usersResponse, historyResponse] = await Promise.all([
        requestJson<{ users: AdminUser[] }>("/admin/users?per_page=100", {}, token),
        requestJson<{ notifications: PushLog[] }>("/admin/push/history?per_page=20", {}, token),
      ]);
      setUsers(usersResponse.users || []);
      setHistory(historyResponse.notifications || []);
    } catch (err) {
      console.error(err);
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
      }, token);

      setNotice(
        broadcast
          ? `Push sent to ${result.sent} devices.`
          : `Push sent to ${result.sent} devices for selected user.`
      );
      setPushTitle("");
      setPushBody("");
      await loadData();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Push failed");
    } finally {
      setIsSending(false);
    }
  }

  function formatDate(raw?: string | null) {
    if (!raw) return "-";
    const date = new Date(raw);
    if (Number.isNaN(date.getTime())) return raw;
    return date.toLocaleString();
  }

  return (
    <div className="p-8 max-w-[1400px] mx-auto">
      <div className="flex items-center justify-between mb-8">
        <div>
          <h1 className="text-3xl font-bold tracking-tight text-white flex items-center gap-3">
            Notifications
          </h1>
          <p className="text-slate-400 mt-1">Broadcast messages or target specific users.</p>
        </div>
      </div>

      {error && (
        <div className="mb-6 rounded-xl border border-red-500/20 bg-red-500/10 px-5 py-4 text-sm text-red-400">
          {error}
        </div>
      )}
      {notice && (
        <div className="mb-6 rounded-xl border border-emerald-500/20 bg-emerald-500/10 px-5 py-4 text-sm text-emerald-400">
          {notice}
        </div>
      )}

      <div className="grid gap-8 lg:grid-cols-2">
        {/* Push Sender */}
        <form
          className="rounded-2xl border border-white/10 bg-gradient-to-br from-indigo-500/10 to-transparent p-6 backdrop-blur-xl relative overflow-hidden h-fit"
          onSubmit={sendPush}
        >
          <div className="absolute top-0 right-0 w-32 h-32 bg-indigo-500/20 blur-[50px] rounded-full pointer-events-none" />
          
          <div className="flex items-center justify-between mb-6 relative z-10">
            <h2 className="text-xl font-bold text-white flex items-center gap-2">
              <Send className="w-6 h-6 text-indigo-400" /> Dispatch Notification
            </h2>
          </div>
          
          <div className="relative z-10 space-y-5">
            <label className="flex items-center gap-3 p-4 rounded-xl border border-white/5 bg-black/20 cursor-pointer hover:bg-black/30 transition-colors">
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
                <label className="block text-xs font-medium text-slate-400 uppercase tracking-wider mb-2">Target User</label>
                <select
                  className="h-12 w-full rounded-xl border border-white/10 bg-black/40 px-4 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 appearance-none"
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
                className="h-12 w-full rounded-xl border border-white/10 bg-black/40 px-4 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500"
                value={pushTitle}
                onChange={(event) => setPushTitle(event.target.value)}
                placeholder="E.g. New Feature Available!"
                maxLength={80}
              />
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-400 uppercase tracking-wider mb-2">Message</label>
              <textarea
                className="min-h-[120px] w-full rounded-xl border border-white/10 bg-black/40 px-4 py-3 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 resize-none"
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
            <span className="inline-flex w-5 items-center justify-center shrink-0">
              {isSending ? (
                <RefreshCw className="w-5 h-5 animate-spin" />
              ) : (
                <Send className="w-5 h-5" />
              )}
            </span>
            <span>{isSending ? "Dispatching..." : broadcast ? "Broadcast to All" : "Send to User"}</span>
          </button>
        </div>
      </form>

        {/* History */}
        <section className="rounded-2xl border border-white/10 bg-white/5 p-6 backdrop-blur-xl h-fit">
          <h2 className="text-xl font-bold text-white mb-6 flex items-center gap-2">
            <Bell className="w-6 h-6 text-indigo-400" /> Dispatch History
          </h2>
          <div className="space-y-4 max-h-[600px] overflow-auto custom-scrollbar pr-2">
            {history.map((item, index) => (
              <div className="p-4 rounded-xl bg-black/20 border border-white/5 hover:bg-white/[0.02] transition-colors" key={item.id || index}>
                <div className="flex items-start justify-between gap-3 mb-2">
                  <p className="font-semibold text-sm text-slate-200">{item.title || "Untitled"}</p>
                  <span className="shrink-0 inline-flex items-center px-2 py-0.5 rounded text-[10px] font-medium bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
                    {item.sent_count ?? 0} sent
                  </span>
                </div>
                <p className="text-sm text-slate-400 mb-3 leading-relaxed">{item.body}</p>
                <p className="text-xs text-slate-500 font-mono flex items-center justify-between">
                  <span>Target: {item.target_user_id === 'broadcast' ? 'BROADCAST' : (item.target_user_id?.substring(0, 8) + '...' || "unknown")}</span>
                  <span>{formatDate(item.created_at)}</span>
                </p>
              </div>
            ))}
            {history.length === 0 && (
              <div className="p-10 text-center text-slate-500">
                <Bell className="w-10 h-10 mx-auto mb-3 opacity-20" />
                <p>No notifications sent yet.</p>
              </div>
            )}
          </div>
        </section>
      </div>
    </div>
  );
}
