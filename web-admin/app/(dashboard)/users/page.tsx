"use client";

import { useEffect, useState, useMemo } from "react";
import { useAuth } from "@/lib/auth-context";
import { requestJson } from "@/lib/api";
import { AdminUser } from "@/lib/dashboard-types";
import { Users, Search, User as UserIcon } from "lucide-react";
import Link from "next/link";

export default function UsersPage() {
  const { token } = useAuth();
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [search, setSearch] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (token) {
      loadUsers();
    }
  }, [token]);

  async function loadUsers() {
    setIsLoading(true);
    setError("");
    try {
      const response = await requestJson<{ users: AdminUser[] }>("/admin/users?per_page=100", {}, token);
      setUsers(response.users || []);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load users");
    } finally {
      setIsLoading(false);
    }
  }

  const filteredUsers = useMemo(() => {
    const query = search.trim().toLowerCase();
    if (!query) return users;
    return users.filter((item) => {
      const label = `${item.email || ""} ${item.full_name || ""} ${item.role || ""}`.toLowerCase();
      return label.includes(query);
    });
  }, [search, users]);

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
            Users
          </h1>
          <p className="text-slate-400 mt-1">Manage platform users and access controls.</p>
        </div>
      </div>

      {error && (
        <div className="mb-6 rounded-xl border border-red-500/20 bg-red-500/10 px-5 py-4 text-sm text-red-400">
          {error}
        </div>
      )}

      <div className="rounded-2xl border border-white/10 bg-white/5 flex flex-col backdrop-blur-xl overflow-hidden">
        <div className="flex flex-col gap-4 border-b border-white/10 p-6 md:flex-row md:items-center md:justify-between bg-black/20">
          <div className="relative w-full md:w-96">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-500" />
            <input
              className="h-10 w-full rounded-xl border border-white/10 bg-black/40 pl-10 pr-4 text-sm text-white outline-none focus:border-indigo-500 focus:ring-1 focus:ring-indigo-500 placeholder:text-slate-500"
              placeholder="Search by email, name, or role..."
              value={search}
              onChange={(event) => setSearch(event.target.value)}
            />
          </div>
        </div>
        
        <div className="overflow-x-auto custom-scrollbar">
          <table className="w-full border-collapse text-left text-sm">
            <thead className="bg-[#121214] text-xs uppercase tracking-wider text-slate-500">
              <tr>
                <th className="px-6 py-4 font-semibold">User Details</th>
                <th className="px-6 py-4 font-semibold">Role</th>
                <th className="px-6 py-4 font-semibold">Last Active</th>
                <th className="px-6 py-4 font-semibold text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-white/5">
              {isLoading ? (
                <tr>
                  <td colSpan={4} className="px-6 py-10 text-center text-slate-500">
                    <div className="flex items-center justify-center gap-2">
                      <div className="w-4 h-4 rounded-full border-2 border-indigo-500 border-t-transparent animate-spin" />
                      Loading users...
                    </div>
                  </td>
                </tr>
              ) : filteredUsers.length > 0 ? (
                filteredUsers.map((item) => (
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
                      <Link
                        href={`/notifications?user=${item.id}`}
                        className="inline-flex h-8 items-center rounded-lg border border-white/10 bg-black/30 px-3 text-xs font-medium text-slate-300 transition-colors hover:bg-indigo-500 hover:text-white hover:border-indigo-500"
                      >
                        Target Push
                      </Link>
                    </td>
                  </tr>
                ))
              ) : (
                <tr>
                  <td colSpan={4} className="p-10 text-center text-slate-500">
                    <UserIcon className="w-10 h-10 mx-auto mb-3 opacity-20" />
                    <p>No users found matching your search.</p>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
