"use client";

import { Activity } from "lucide-react";

export default function AnalyticsPage() {
  return (
    <div className="p-8 max-w-[1400px] mx-auto flex flex-col items-center justify-center min-h-[60vh]">
      <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-indigo-500/10 border border-indigo-500/20 mb-6">
        <Activity className="h-8 w-8 text-indigo-400" />
      </div>
      <h1 className="text-3xl font-bold tracking-tight text-white mb-2">
        Advanced Analytics
      </h1>
      <p className="text-slate-400 text-center max-w-md">
        This module is currently being upgraded. Check back soon for detailed insights and comprehensive data exports.
      </p>
    </div>
  );
}