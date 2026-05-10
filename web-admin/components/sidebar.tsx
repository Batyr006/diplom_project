"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useAuth } from "@/lib/auth-context";
import {
  LayoutDashboard,
  Users,
  BarChart3,
  Settings,
  LogOut,
  Shield,
  BookOpen,
  Bell,
  Activity,
} from "lucide-react";

export default function Sidebar() {
  const pathname = usePathname();
  const { user, logout } = useAuth();

  const navItems = [
    { name: "Overview", href: "/dashboard", icon: LayoutDashboard },
    { name: "Analytics", href: "/analytics", icon: BarChart3 },
  ];

  const adminItems = [
    { name: "Users", href: "/users", icon: Users },
    { name: "Subjects", href: "/subjects", icon: BookOpen },
    { name: "Notifications", href: "/notifications", icon: Bell },
  ];

  const sysItems = [
    { name: "Settings", href: "/settings", icon: Settings },
  ];

  return (
    <aside className="w-64 border-r border-white/10 bg-[#0a0a0b]/50 backdrop-blur-xl flex flex-col h-screen sticky top-0">
      <div className="h-16 flex items-center px-6 border-b border-white/10 gap-3">
        <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-gradient-to-br from-indigo-500 to-purple-600 shadow-lg">
          <Activity className="h-4 w-4 text-white" />
        </div>
        <span className="font-bold text-lg text-white tracking-tight">Nexus Portal</span>
      </div>

      <div className="flex-1 overflow-y-auto py-6 px-4 custom-scrollbar flex flex-col gap-6">
        <div>
          <p className="px-3 text-xs font-semibold uppercase tracking-wider text-slate-500 mb-2">Main</p>
          <nav className="flex flex-col gap-1">
            {navItems.map((item) => (
              <Link
                key={item.name}
                href={item.href}
                className={`flex items-center gap-3 px-3 py-2 rounded-xl text-sm font-medium transition-all ${
                  pathname === item.href
                    ? "bg-indigo-500/10 text-indigo-400"
                    : "text-slate-400 hover:text-white hover:bg-white/5"
                }`}
              >
                <item.icon className={`w-5 h-5 ${pathname === item.href ? "text-indigo-400" : "text-slate-500"}`} />
                {item.name}
              </Link>
            ))}
          </nav>
        </div>

        <div>
          <p className="px-3 text-xs font-semibold uppercase tracking-wider text-slate-500 mb-2">Management</p>
          <nav className="flex flex-col gap-1">
            {adminItems.map((item) => (
              <Link
                key={item.name}
                href={item.href}
                className={`flex items-center gap-3 px-3 py-2 rounded-xl text-sm font-medium transition-all ${
                  pathname === item.href
                    ? "bg-indigo-500/10 text-indigo-400"
                    : "text-slate-400 hover:text-white hover:bg-white/5"
                }`}
              >
                <item.icon className={`w-5 h-5 ${pathname === item.href ? "text-indigo-400" : "text-slate-500"}`} />
                {item.name}
              </Link>
            ))}
          </nav>
        </div>

        <div>
          <p className="px-3 text-xs font-semibold uppercase tracking-wider text-slate-500 mb-2">System</p>
          <nav className="flex flex-col gap-1">
            {sysItems.map((item) => (
              <Link
                key={item.name}
                href={item.href}
                className={`flex items-center gap-3 px-3 py-2 rounded-xl text-sm font-medium transition-all ${
                  pathname === item.href
                    ? "bg-indigo-500/10 text-indigo-400"
                    : "text-slate-400 hover:text-white hover:bg-white/5"
                }`}
              >
                <item.icon className={`w-5 h-5 ${pathname === item.href ? "text-indigo-400" : "text-slate-500"}`} />
                {item.name}
              </Link>
            ))}
          </nav>
        </div>
      </div>

      <div className="p-4 border-t border-white/10 bg-black/20">
        <div className="flex items-center gap-3 px-3 py-2 mb-2 rounded-xl bg-white/5 border border-white/10">
          <div className="flex-1 min-w-0">
            <p className="text-sm font-medium text-white truncate">{user?.full_name || "Admin"}</p>
            <p className="text-xs text-slate-400 truncate">{user?.email}</p>
          </div>
          <Shield className="w-4 h-4 text-indigo-400 shrink-0" />
        </div>
        <button
          onClick={logout}
          className="w-full flex items-center justify-center gap-2 px-3 py-2 text-sm font-medium text-red-400 hover:text-red-300 hover:bg-red-500/10 rounded-xl transition-colors"
        >
          <LogOut className="w-4 h-4" />
          Sign Out
        </button>
      </div>
    </aside>
  );
}