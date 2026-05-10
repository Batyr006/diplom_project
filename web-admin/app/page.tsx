"use client";

import { FormEvent, useEffect, useState } from "react";
import { User, ChevronRight, LogOut } from "lucide-react";
import { useAuth, AuthUser } from "@/lib/auth-context";
import { useRouter } from "next/navigation";

const apiUrl = (
  process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/api/v1"
).replace(/\/$/, "");

export default function Home() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loginError, setLoginError] = useState("");
  const [isLoggingIn, setIsLoggingIn] = useState(false);
  const { login, token, user, isLoading } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (!isLoading && token && user) {
      router.push("/dashboard");
    }
  }, [token, user, isLoading, router]);

  async function handleLogin(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setIsLoggingIn(true);
    setLoginError("");
    try {
      const response = await fetch(`${apiUrl}/auth/login`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: email.trim(), password }),
      });
      
      const text = await response.text();
      const session = text ? JSON.parse(text) : null;
      
      if (!response.ok) {
        throw new Error((session && session.detail) ? session.detail : `HTTP ${response.status}`);
      }

      if (!session.access_token || !session.user) {
        throw new Error("Backend did not return an access token.");
      }
      if (!["admin", "superadmin"].includes(session.user.role || "")) {
        throw new Error("This account is not an admin.");
      }

      login(session.access_token, session.user);
    } catch (err) {
      setLoginError(err instanceof Error ? err.message : "Login failed");
      setIsLoggingIn(false);
    }
  }

  if (isLoading || (token && user)) {
    return (
      <div className="flex items-center justify-center min-h-screen bg-[#0a0a0b]">
        <div className="w-8 h-8 rounded-full border-2 border-indigo-500 border-t-transparent animate-spin" />
      </div>
    );
  }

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
          onSubmit={handleLogin}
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
