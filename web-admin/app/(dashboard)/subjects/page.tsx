"use client";

import { useEffect, useState, useMemo } from "react";
import { useAuth } from "@/lib/auth-context";
import { requestJson } from "@/lib/api";
import { AdminSubject } from "@/lib/dashboard-types";
import { BookOpen, Search } from "lucide-react";

export default function SubjectsPage() {
  const { token } = useAuth();
  const [subjects, setSubjects] = useState<AdminSubject[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [search, setSearch] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (token) {
      loadSubjects();
    }
  }, [token]);

  async function loadSubjects() {
    setIsLoading(true);
    setError("");
    try {
      // Backend should have /admin/subjects endpoint
      const response = await requestJson<{ subjects: AdminSubject[] }>("/admin/subjects", {}, token);
      setSubjects(response.subjects || []);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load subjects");
    } finally {
      setIsLoading(false);
    }
  }

  const filteredSubjects = useMemo(() => {
    const query = search.trim().toLowerCase();
    if (!query) return subjects;
    return subjects.filter((item) => {
      const label = `${item.title || ""} ${item.user_email || ""}`.toLowerCase();
      return label.includes(query);
    });
  }, [search, subjects]);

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
            Subjects
          </h1>
          <p className="text-slate-400 mt-1">View all user-created subjects across the platform.</p>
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
              placeholder="Search by title or user email..."
              value={search}
              onChange={(event) => setSearch(event.target.value)}
            />
          </div>
        </div>
        
        <div className="overflow-x-auto custom-scrollbar">
          <table className="w-full border-collapse text-left text-sm">
            <thead className="bg-[#121214] text-xs uppercase tracking-wider text-slate-500">
              <tr>
                <th className="px-6 py-4 font-semibold">Subject Title</th>
                <th className="px-6 py-4 font-semibold">Owner Email</th>
                <th className="px-6 py-4 font-semibold">Created At</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-white/5">
              {isLoading ? (
                <tr>
                  <td colSpan={3} className="px-6 py-10 text-center text-slate-500">
                    <div className="flex items-center justify-center gap-2">
                      <div className="w-4 h-4 rounded-full border-2 border-indigo-500 border-t-transparent animate-spin" />
                      Loading subjects...
                    </div>
                  </td>
                </tr>
              ) : filteredSubjects.length > 0 ? (
                filteredSubjects.map((item) => (
                  <tr className="group transition-colors hover:bg-white/[0.02]" key={item.id}>
                    <td className="px-6 py-4">
                      <div className="font-medium text-slate-200">{item.title}</div>
                      <div className="text-slate-500 mt-1 line-clamp-1 max-w-xs">{item.description || "No description"}</div>
                    </td>
                    <td className="px-6 py-4">
                      <span className="text-indigo-400">{item.user_email || item.user_id}</span>
                    </td>
                    <td className="px-6 py-4 text-slate-400">
                      {formatDate(item.created_at)}
                    </td>
                  </tr>
                ))
              ) : (
                <tr>
                  <td colSpan={3} className="p-10 text-center text-slate-500">
                    <BookOpen className="w-10 h-10 mx-auto mb-3 opacity-20" />
                    <p>No subjects found.</p>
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