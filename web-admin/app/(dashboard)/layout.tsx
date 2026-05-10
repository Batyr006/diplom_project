"use client";

import { useAuth } from "@/lib/auth-context";
import { useRouter } from "next/navigation";
import { useEffect } from "react";
import Sidebar from "@/components/sidebar";

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const { token, user, isLoading } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (!isLoading && (!token || !user)) {
      router.push("/");
    }
  }, [token, user, isLoading, router]);

  if (isLoading || !token || !user) {
    return (
      <div className="flex items-center justify-center min-h-screen bg-[#0a0a0b]">
        <div className="w-8 h-8 rounded-full border-2 border-indigo-500 border-t-transparent animate-spin" />
      </div>
    );
  }

  return (
    <div className="flex min-h-screen bg-[#0a0a0b] text-slate-300 selection:bg-indigo-500/30">
      <Sidebar />
      <div className="flex-1 flex flex-col min-h-screen overflow-x-hidden relative">
        <main className="flex-1">{children}</main>
      </div>
    </div>
  );
}
