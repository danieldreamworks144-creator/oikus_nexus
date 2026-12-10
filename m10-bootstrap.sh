#!/usr/bin/env bash
# =============================================================
# OikusNexus — m10-bootstrap.sh
# Next.js admin dashboard (working scaffold)
# Run from oikusnexus/ root.
# =============================================================
set -euo pipefail

[ -d "apps/api" ] || { echo "Run from oikusnexus/ root"; exit 1; }

echo "→ M10: Next.js admin dashboard scaffold"
mkdir -p apps/admin/{app/{login,overview,visitors,residents},lib,components}

cat > apps/admin/package.json <<'EOF'
{
  "name": "@oikusnexus/admin",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "next dev -p 3000",
    "build": "next build",
    "start": "next start -p 3000",
    "lint": "tsc --noEmit"
  },
  "dependencies": {
    "next": "^14.2.14",
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@types/node": "^20.16.10",
    "@types/react": "^18.3.11",
    "@types/react-dom": "^18.3.0",
    "autoprefixer": "^10.4.20",
    "postcss": "^8.4.47",
    "tailwindcss": "^3.4.13",
    "typescript": "^5.6.2"
  }
}
EOF

cat > apps/admin/next.config.js <<'EOF'
module.exports = { reactStrictMode: true };
EOF

cat > apps/admin/tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022", "lib": ["dom", "dom.iterable", "ES2022"],
    "module": "esnext", "moduleResolution": "bundler",
    "strict": true, "noEmit": true, "esModuleInterop": true,
    "jsx": "preserve", "incremental": true,
    "plugins": [{ "name": "next" }],
    "paths": { "@/*": ["./*"] }
  },
  "include": ["**/*.ts", "**/*.tsx"],
  "exclude": ["node_modules"]
}
EOF

cat > apps/admin/tailwind.config.js <<'EOF'
module.exports = {
  content: ["./app/**/*.{ts,tsx}", "./components/**/*.{ts,tsx}"],
  theme: { extend: { colors: { navy: "#0F2A44", amber: "#F5A623" } } },
  plugins: []
};
EOF

cat > apps/admin/postcss.config.js <<'EOF'
module.exports = { plugins: { tailwindcss: {}, autoprefixer: {} } };
EOF

cat > apps/admin/.env.example <<'EOF'
NEXT_PUBLIC_API_URL=http://localhost:4000/api/v1
EOF

cat > apps/admin/app/globals.css <<'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;
body { font-family: system-ui, -apple-system, sans-serif; }
EOF

cat > apps/admin/lib/api.ts <<'EOF'
const API = process.env.NEXT_PUBLIC_API_URL || "http://localhost:4000/api/v1";

function getToken(): string | null {
  if (typeof window === "undefined") return null;
  return localStorage.getItem("token");
}
export function setToken(t: string | null) {
  if (typeof window === "undefined") return;
  if (t) localStorage.setItem("token", t);
  else localStorage.removeItem("token");
}
export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const token = getToken();
  const res = await fetch(`${API}${path}`, {
    ...init,
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(init.headers ?? {})
    }
  });
  if (!res.ok) {
    const text = await res.text().catch(() => "");
    throw new Error(`${res.status}: ${text || res.statusText}`);
  }
  return res.json() as Promise<T>;
}
EOF

cat > apps/admin/lib/auth.ts <<'EOF'
export function isLoggedIn() {
  if (typeof window === "undefined") return false;
  return !!localStorage.getItem("token");
}
export function logout() {
  localStorage.removeItem("token");
  window.location.href = "/login";
}
EOF

cat > apps/admin/components/Sidebar.tsx <<'EOF'
"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { logout } from "@/lib/auth";

const NAV = [
  { href: "/overview", label: "Overview" },
  { href: "/visitors", label: "Visitors" },
  { href: "/residents", label: "Residents" }
];

export default function Sidebar() {
  const path = usePathname();
  return (
    <aside className="w-56 bg-navy text-white min-h-screen p-4 flex flex-col">
      <h1 className="text-xl font-bold mb-6">OikusNexus</h1>
      <nav className="flex-1 space-y-1">
        {NAV.map((n) => (
          <Link key={n.href} href={n.href}
            className={`block px-3 py-2 rounded ${path === n.href ? "bg-amber text-navy font-semibold" : "hover:bg-white/10"}`}>
            {n.label}
          </Link>
        ))}
      </nav>
      <button onClick={logout} className="text-left px-3 py-2 text-white/70 hover:text-white">
        Sign out
      </button>
    </aside>
  );
}
EOF

cat > apps/admin/components/StatCard.tsx <<'EOF'
export default function StatCard({ label, value }: { label: string; value: string | number }) {
  return (
    <div className="bg-white border border-gray-200 rounded-lg p-5">
      <div className="text-sm text-gray-500">{label}</div>
      <div className="text-3xl font-bold text-navy mt-1">{value}</div>
    </div>
  );
}
EOF

cat > apps/admin/app/layout.tsx <<'EOF'
import "./globals.css";
export const metadata = { title: "OikusNexus Admin" };
export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en"><body className="bg-gray-50 min-h-screen">{children}</body></html>
  );
}
EOF

cat > apps/admin/app/page.tsx <<'EOF'
"use client";
import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { isLoggedIn } from "@/lib/auth";
export default function Home() {
  const router = useRouter();
  useEffect(() => { router.replace(isLoggedIn() ? "/overview" : "/login"); }, [router]);
  return <div className="p-10">Loading…</div>;
}
EOF

cat > apps/admin/app/login/page.tsx <<'EOF'
"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";
import { api, setToken } from "@/lib/api";

export default function LoginPage() {
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [stage, setStage] = useState<"phone" | "code">("phone");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const router = useRouter();

  async function requestOtp(e: React.FormEvent) {
    e.preventDefault();
    setError(null); setLoading(true);
    try {
      await api("/auth/otp/request", { method: "POST", body: JSON.stringify({ phone }) });
      setStage("code");
    } catch (err) { setError((err as Error).message); }
    finally { setLoading(false); }
  }

  async function verify(e: React.FormEvent) {
    e.preventDefault();
    setError(null); setLoading(true);
    try {
      const res = await api<{ accessToken: string }>("/auth/otp/verify", {
        method: "POST", body: JSON.stringify({ phone, code })
      });
      setToken(res.accessToken);
      router.push("/overview");
    } catch (err) { setError((err as Error).message); }
    finally { setLoading(false); }
  }

  return (
    <div className="min-h-screen flex items-center justify-center">
      <form onSubmit={stage === "phone" ? requestOtp : verify}
            className="bg-white p-8 rounded-lg shadow w-full max-w-sm space-y-4">
        <h1 className="text-2xl font-bold text-navy">OikusNexus Admin</h1>
        {stage === "phone" ? (
          <>
            <p className="text-sm text-gray-600">Enter your phone number</p>
            <input value={phone} onChange={(e) => setPhone(e.target.value)}
              placeholder="+234..." className="w-full border rounded px-3 py-2" />
            <button disabled={loading}
              className="w-full bg-amber text-navy font-semibold rounded py-2 disabled:opacity-50">
              {loading ? "…" : "Send code"}
            </button>
          </>
        ) : (
          <>
            <p className="text-sm text-gray-600">Enter the 6-digit code</p>
            <input value={code} onChange={(e) => setCode(e.target.value)} maxLength={6}
              className="w-full border rounded px-3 py-2" />
            <button disabled={loading}
              className="w-full bg-amber text-navy font-semibold rounded py-2 disabled:opacity-50">
              {loading ? "…" : "Sign in"}
            </button>
          </>
        )}
        {error && <p className="text-sm text-red-600">{error}</p>}
      </form>
    </div>
  );
}
EOF

cat > apps/admin/app/overview/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import StatCard from "@/components/StatCard";
import { api } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

export default function OverviewPage() {
  const router = useRouter();
  const [stats, setStats] = useState({ inside: 0, incidents: 0, alarms: 0 });
  const [recent, setRecent] = useState<any[]>([]);
  const [err, setErr] = useState<string | null>(null);

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    (async () => {
      try {
        const [inside, incidents, alarms, visits] = await Promise.all([
          api<any[]>("/visits/inside-now"),
          api<{ total: number }>("/incidents?status=NEW"),
          api<any[]>("/alarms?status=OPEN"),
          api<{ data: any[] }>("/visits?pageSize=5")
        ]);
        setStats({ inside: inside.length, incidents: incidents.total, alarms: alarms.length });
        setRecent(visits.data);
      } catch (e) { setErr((e as Error).message); }
    })();
  }, [router]);

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8">
        <h1 className="text-3xl font-bold text-navy mb-6">Overview</h1>
        {err && <p className="text-red-600 mb-4">{err}</p>}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8">
          <StatCard label="Guests inside now" value={stats.inside} />
          <StatCard label="Open incidents" value={stats.incidents} />
          <StatCard label="Active alarms" value={stats.alarms} />
        </div>
        <h2 className="text-xl font-semibold text-navy mb-3">Recent gate activity</h2>
        <div className="bg-white border border-gray-200 rounded-lg overflow-hidden">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-left">
              <tr><th className="px-4 py-2">Visitor</th><th className="px-4 py-2">Status</th><th className="px-4 py-2">In</th></tr>
            </thead>
            <tbody>
              {recent.map((r) => (
                <tr key={r.id} className="border-t border-gray-100">
                  <td className="px-4 py-2">{r.visitorName}</td>
                  <td className="px-4 py-2">{r.approvalStatus}</td>
                  <td className="px-4 py-2">{new Date(r.checkInAt).toLocaleString()}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </main>
    </div>
  );
}
EOF

cat > apps/admin/app/visitors/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import { api } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

export default function VisitorsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<any[]>([]);
  const [status, setStatus] = useState("");
  const [page, setPage] = useState(1);

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    const params = new URLSearchParams({ page: String(page), pageSize: "20" });
    if (status) params.set("status", status);
    api<{ data: any[] }>(`/visits?${params}`).then((r) => setRows(r.data)).catch(() => setRows([]));
  }, [router, status, page]);

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8">
        <h1 className="text-3xl font-bold text-navy mb-6">Visitor Log</h1>
        <div className="flex gap-2 mb-4">
          <select value={status} onChange={(e) => { setStatus(e.target.value); setPage(1); }}
                  className="border rounded px-3 py-2">
            <option value="">All statuses</option>
            <option>PENDING</option><option>APPROVED</option>
            <option>DENIED</option><option>NO_RESPONSE</option>
          </select>
        </div>
        <div className="bg-white border rounded-lg overflow-hidden">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-left">
              <tr><th className="px-4 py-2">Visitor</th><th className="px-4 py-2">Guard</th>
                  <th className="px-4 py-2">Status</th><th className="px-4 py-2">In</th>
                  <th className="px-4 py-2">Out</th></tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id} className="border-t border-gray-100">
                  <td className="px-4 py-2">{r.visitorName}</td>
                  <td className="px-4 py-2">{r.guardName ?? "—"}</td>
                  <td className="px-4 py-2">{r.approvalStatus}</td>
                  <td className="px-4 py-2">{new Date(r.checkInAt).toLocaleString()}</td>
                  <td className="px-4 py-2">{r.checkOutAt ? new Date(r.checkOutAt).toLocaleString() : "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <div className="flex gap-2 mt-4">
          <button onClick={() => setPage((p) => Math.max(1, p - 1))} className="px-3 py-1 border rounded">Prev</button>
          <span className="px-3 py-1">Page {page}</span>
          <button onClick={() => setPage((p) => p + 1)} className="px-3 py-1 border rounded">Next</button>
        </div>
      </main>
    </div>
  );
}
EOF

cat > apps/admin/app/residents/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import { api } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

export default function ResidentsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<any[]>([]);
  const [q, setQ] = useState("");

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    const params = new URLSearchParams();
    if (q) params.set("q", q);
    api<any[]>(`/users?${params}`).then(setRows).catch(() => setRows([]));
  }, [router, q]);

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8">
        <h1 className="text-3xl font-bold text-navy mb-6">Residents & Units</h1>
        <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search name / phone"
               className="border rounded px-3 py-2 mb-4 w-64" />
        <div className="bg-white border rounded-lg overflow-hidden">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-left">
              <tr><th className="px-4 py-2">Name</th><th className="px-4 py-2">Phone</th>
                  <th className="px-4 py-2">Role</th><th className="px-4 py-2">Status</th></tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id} className="border-t border-gray-100">
                  <td className="px-4 py-2">{r.name}</td>
                  <td className="px-4 py-2">{r.phoneE164}</td>
                  <td className="px-4 py-2">{r.role}</td>
                  <td className="px-4 py-2">{r.status}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </main>
    </div>
  );
}
EOF

echo ""
echo "✅ Admin dashboard scaffold written."
echo ""
echo "Next:"
echo "  pnpm install"
echo "  cp apps/admin/.env.example apps/admin/.env.local"
echo "  pnpm --filter @oikusnexus/admin dev"
echo "  open http://localhost:3000"
