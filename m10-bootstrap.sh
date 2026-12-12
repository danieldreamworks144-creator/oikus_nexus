#!/usr/bin/env bash
# =============================================================
# OikusNexus — m10.sh  (Milestone 10, corrected)
# Admin dashboard: Next.js 14 with onboarding + CSV upload
#
# FIXES FROM PREVIOUS:
#   - Overview counts all unresolved alarms via ?status=active
#     (reviewer finding #8 — previously only counted OPEN)
#   - Every table distinguishes "empty" vs "failed to load"
#     (reviewer finding #14)
#   - New /onboarding page: estate details, bulk CSV residents
#     (reviewer finding #5)
#
# Prereq: m09.sh applied
# Run from oikusnexus/ root:  chmod +x m10.sh && ./m10.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/super/super.controller.ts" ]; then
  echo "m09 must be applied first (super-admin module)." >&2
  exit 1
fi

echo "→ M10: admin dashboard"

# Wipe any prior admin scaffold
rm -rf apps/admin
mkdir -p apps/admin/{app/{login,overview,visitors,residents,onboarding},lib,components}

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

# ── lib/api.ts — distinguishes network vs HTTP error vs empty ──
cat > apps/admin/lib/api.ts <<'EOF'
const API = process.env.NEXT_PUBLIC_API_URL || "http://localhost:4000/api/v1";

function getToken(): string | null {
  if (typeof window === "undefined") return null;
  return localStorage.getItem("token");
}
export function setToken(t: string | null) {
  if (typeof window === "undefined") return;
  if (t) localStorage.setItem("token", t); else localStorage.removeItem("token");
}
export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const token = getToken();
  let res: Response;
  try {
    res = await fetch(`${API}${path}`, {
      ...init,
      headers: {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
        ...(init.headers ?? {})
      }
    });
  } catch (e) {
    // Network error — server unreachable, offline, or CORS
    throw new Error("NETWORK: " + (e as Error).message);
  }
  if (!res.ok) {
    const text = await res.text().catch(() => "");
    throw new Error(`${res.status}: ${text || res.statusText}`);
  }
  return res.json() as Promise<T>;
}
export function errorMessage(e: unknown): string {
  const msg = (e as Error)?.message ?? String(e);
  if (msg.startsWith("NETWORK:")) return "Cannot reach the server. Check your connection and try again.";
  if (msg.startsWith("401:")) return "Your session expired. Please sign in again.";
  if (msg.startsWith("403:")) return "You do not have permission to view this.";
  if (msg.startsWith("404:")) return "Not found.";
  return "Something went wrong: " + msg;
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

# ── Reusable components ──
cat > apps/admin/components/Sidebar.tsx <<'EOF'
"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { logout } from "@/lib/auth";

const NAV = [
  { href: "/overview",   label: "Overview" },
  { href: "/visitors",   label: "Visitors" },
  { href: "/residents",  label: "Residents" },
  { href: "/onboarding", label: "Onboard estate" }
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
export default function StatCard({ label, value, tone }: { label: string; value: string | number; tone?: "default" | "danger" }) {
  return (
    <div className="bg-white border border-gray-200 rounded-lg p-5">
      <div className="text-sm text-gray-500">{label}</div>
      <div className={`text-3xl font-bold mt-1 ${tone === "danger" ? "text-red-600" : "text-navy"}`}>{value}</div>
    </div>
  );
}
EOF

cat > apps/admin/components/StateMessage.tsx <<'EOF'
export default function StateMessage({ kind, message }: { kind: "empty" | "error" | "loading"; message?: string }) {
  const label = kind === "loading" ? "Loading…" : message ?? (kind === "empty" ? "No records yet." : "Something went wrong.");
  const color = kind === "error" ? "text-red-600" : "text-gray-500";
  return <div className={`p-6 text-center text-sm ${color}`}>{label}</div>;
}
EOF

# ── Layout + entry ──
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
  return <div className="p-10 text-gray-500">Loading…</div>;
}
EOF

cat > apps/admin/app/login/page.tsx <<'EOF'
"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";
import { api, setToken, errorMessage } from "@/lib/api";

export default function LoginPage() {
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [stage, setStage] = useState<"phone" | "code">("phone");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const router = useRouter();

  async function requestOtp(e: React.FormEvent) {
    e.preventDefault(); setError(null); setLoading(true);
    try {
      await api("/auth/otp/request", { method: "POST", body: JSON.stringify({ phone }) });
      setStage("code");
    } catch (err) { setError(errorMessage(err)); }
    finally { setLoading(false); }
  }
  async function verify(e: React.FormEvent) {
    e.preventDefault(); setError(null); setLoading(true);
    try {
      const res = await api<{ accessToken: string }>("/auth/otp/verify", {
        method: "POST", body: JSON.stringify({ phone, code })
      });
      setToken(res.accessToken);
      router.push("/overview");
    } catch (err) { setError(errorMessage(err)); }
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

# ── Overview — FIX #8: all unresolved alarms, not just OPEN ──
cat > apps/admin/app/overview/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import StatCard from "@/components/StatCard";
import StateMessage from "@/components/StateMessage";
import { api, errorMessage } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

interface Overview {
  inside: number;
  openIncidents: number;
  unresolvedAlarms: number;
  recent: any[];
}

export default function OverviewPage() {
  const router = useRouter();
  const [data, setData] = useState<Overview | null>(null);
  const [err, setErr] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    (async () => {
      try {
        const [inside, incidents, alarms, visits] = await Promise.all([
          api<any[]>("/visits/inside-now"),
          api<{ total: number }>("/incidents?status=NEW"),
          // FIX #8: ?status=active returns every unresolved alarm
          // (OPEN, ACKNOWLEDGED, ON_THE_WAY, ARRIVED) — not just OPEN.
          api<any[]>("/alarms?status=active"),
          api<{ data: any[] }>("/visits?pageSize=5")
        ]);
        setData({
          inside: inside.length,
          openIncidents: incidents.total,
          unresolvedAlarms: alarms.length,
          recent: visits.data
        });
      } catch (e) { setErr(errorMessage(e)); }
      finally { setLoading(false); }
    })();
  }, [router]);

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8">
        <h1 className="text-3xl font-bold text-navy mb-6">Overview</h1>
        {loading && <StateMessage kind="loading" />}
        {err && <StateMessage kind="error" message={err} />}
        {data && (
          <>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8">
              <StatCard label="Guests inside now" value={data.inside} />
              <StatCard label="Open incidents" value={data.openIncidents} />
              <StatCard label="Unresolved alarms"
                        value={data.unresolvedAlarms}
                        tone={data.unresolvedAlarms > 0 ? "danger" : "default"} />
            </div>
            <h2 className="text-xl font-semibold text-navy mb-3">Recent gate activity</h2>
            <div className="bg-white border border-gray-200 rounded-lg overflow-hidden">
              {data.recent.length === 0 ? (
                <StateMessage kind="empty" message="No visitors logged today." />
              ) : (
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 text-left">
                    <tr><th className="px-4 py-2">Visitor</th><th className="px-4 py-2">Status</th><th className="px-4 py-2">In</th></tr>
                  </thead>
                  <tbody>
                    {data.recent.map((r) => (
                      <tr key={r.id} className="border-t border-gray-100">
                        <td className="px-4 py-2">{r.visitorName}</td>
                        <td className="px-4 py-2">{r.approvalStatus}</td>
                        <td className="px-4 py-2">{new Date(r.checkInAt).toLocaleString()}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </div>
          </>
        )}
      </main>
    </div>
  );
}
EOF

# ── Visitors — FIX #14: distinguish empty vs failed ──
cat > apps/admin/app/visitors/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import StateMessage from "@/components/StateMessage";
import { api, errorMessage } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

export default function VisitorsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<any[] | null>(null);
  const [status, setStatus] = useState("");
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [err, setErr] = useState<string | null>(null);

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    setLoading(true); setErr(null); setRows(null);
    const params = new URLSearchParams({ page: String(page), pageSize: "20" });
    if (status) params.set("status", status);
    api<{ data: any[] }>(`/visits?${params}`)
      .then((r) => setRows(r.data))
      .catch((e) => setErr(errorMessage(e)))
      .finally(() => setLoading(false));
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
          {loading && <StateMessage kind="loading" />}
          {err && <StateMessage kind="error" message={err} />}
          {rows && rows.length === 0 && <StateMessage kind="empty" message="No visitors match these filters." />}
          {rows && rows.length > 0 && (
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
          )}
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

# ── Residents — FIX #14 ──
cat > apps/admin/app/residents/page.tsx <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import StateMessage from "@/components/StateMessage";
import { api, errorMessage } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

export default function ResidentsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<any[] | null>(null);
  const [q, setQ] = useState("");
  const [loading, setLoading] = useState(true);
  const [err, setErr] = useState<string | null>(null);

  useEffect(() => {
    if (!isLoggedIn()) { router.push("/login"); return; }
    setLoading(true); setErr(null); setRows(null);
    const params = new URLSearchParams();
    if (q) params.set("q", q);
    api<any[]>(`/users?${params}`)
      .then(setRows)
      .catch((e) => setErr(errorMessage(e)))
      .finally(() => setLoading(false));
  }, [router, q]);

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8">
        <h1 className="text-3xl font-bold text-navy mb-6">Residents & Units</h1>
        <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search name / phone"
               className="border rounded px-3 py-2 mb-4 w-64" />
        <div className="bg-white border rounded-lg overflow-hidden">
          {loading && <StateMessage kind="loading" />}
          {err && <StateMessage kind="error" message={err} />}
          {rows && rows.length === 0 && <StateMessage kind="empty" message="No residents added yet." />}
          {rows && rows.length > 0 && (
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
          )}
        </div>
      </main>
    </div>
  );
}
EOF

# ── Onboarding wizard — FIX #5: CSV upload + guard invites ──
cat > apps/admin/app/onboarding/page.tsx <<'EOF'
"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import { api, errorMessage } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";
import { useEffect } from "react";

interface ImportResult {
  usersCreated: number;
  householdsCreated: number;
  unitsCreated: number;
  skipped: number;
  errors: Array<{ row: number; reason: string }>;
}

const SAMPLE_CSV = `phone,name,role,block,label,displayName,relationship
+2348010000001,Ada Okafor,RESIDENT,A,1,"Block A, Flat 1",owner
+2348010000002,Chike Obi,RESIDENT,A,2,"Block A, Flat 2",owner
+2348010000003,Fatima Bello,RESIDENT,B,1,"Block B, Flat 1",owner`;

export default function OnboardingPage() {
  const router = useRouter();
  const [csv, setCsv] = useState(SAMPLE_CSV);
  const [importing, setImporting] = useState(false);
  const [result, setResult] = useState<ImportResult | null>(null);
  const [err, setErr] = useState<string | null>(null);

  // Guard emails — simple one-by-one form
  const [guardPhone, setGuardPhone] = useState("");
  const [guardName, setGuardName] = useState("");
  const [guardsAdded, setGuardsAdded] = useState<Array<{ phone: string; name: string }>>([]);
  const [guardErr, setGuardErr] = useState<string | null>(null);

  useEffect(() => {
    if (!isLoggedIn()) router.push("/login");
  }, [router]);

  async function importCsv() {
    setImporting(true); setErr(null); setResult(null);
    try {
      const token = localStorage.getItem("token");
      const res = await fetch(`${process.env.NEXT_PUBLIC_API_URL || "http://localhost:4000/api/v1"}/users/import`, {
        method: "POST",
        headers: {
          "Content-Type": "text/csv",
          ...(token ? { Authorization: `Bearer ${token}` } : {})
        },
        body: csv
      });
      if (!res.ok) throw new Error(`${res.status}: ${await res.text()}`);
      setResult(await res.json());
    } catch (e) { setErr(errorMessage(e)); }
    finally { setImporting(false); }
  }

  async function addGuard(e: React.FormEvent) {
    e.preventDefault(); setGuardErr(null);
    try {
      await api("/users/invite", {
        method: "POST",
        body: JSON.stringify({ phoneE164: guardPhone, name: guardName, role: "GUARD" })
      });
      setGuardsAdded((g) => [...g, { phone: guardPhone, name: guardName }]);
      setGuardPhone(""); setGuardName("");
    } catch (e) { setGuardErr(errorMessage(e)); }
  }

  function downloadSample() {
    const blob = new Blob([SAMPLE_CSV], { type: "text/csv" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url; a.download = "oikusnexus-sample-residents.csv"; a.click();
    URL.revokeObjectURL(url);
  }

  return (
    <div className="flex">
      <Sidebar />
      <main className="flex-1 p-8 max-w-4xl">
        <h1 className="text-3xl font-bold text-navy mb-2">Onboard estate</h1>
        <p className="text-sm text-gray-600 mb-8">
          Add residents in bulk with CSV, then invite guards.
        </p>

        <section className="bg-white border border-gray-200 rounded-lg p-6 mb-6">
          <h2 className="text-xl font-semibold text-navy mb-3">1. Import residents from CSV</h2>
          <p className="text-sm text-gray-600 mb-3">
            Required columns: <code className="bg-gray-100 px-1 rounded">phone, name, role, block, label</code>.
            Optional: <code className="bg-gray-100 px-1 rounded">displayName, relationship</code>.
            The importer creates missing units automatically.
          </p>
          <button onClick={downloadSample}
                  className="text-amber font-semibold underline text-sm mb-3">
            Download sample CSV
          </button>
          <textarea
            value={csv}
            onChange={(e) => setCsv(e.target.value)}
            rows={10}
            className="w-full border rounded px-3 py-2 font-mono text-xs mb-3" />
          <button onClick={importCsv} disabled={importing}
                  className="bg-amber text-navy font-semibold rounded px-4 py-2 disabled:opacity-50">
            {importing ? "Importing…" : "Import CSV"}
          </button>
          {err && <p className="text-red-600 text-sm mt-3">{err}</p>}
          {result && (
            <div className="mt-4 p-4 bg-green-50 border border-green-200 rounded">
              <p className="text-sm text-green-800 font-semibold mb-1">
                Imported {result.usersCreated} residents, {result.unitsCreated} units created.
              </p>
              {result.skipped > 0 && (
                <p className="text-sm text-gray-600">
                  {result.skipped} rows skipped (already existed).
                </p>
              )}
              {result.errors.length > 0 && (
                <details className="mt-2">
                  <summary className="text-sm cursor-pointer text-red-700">
                    {result.errors.length} errors
                  </summary>
                  <ul className="mt-2 text-xs text-red-700 space-y-1">
                    {result.errors.map((e, i) => (
                      <li key={i}>Row {e.row}: {e.reason}</li>
                    ))}
                  </ul>
                </details>
              )}
            </div>
          )}
        </section>

        <section className="bg-white border border-gray-200 rounded-lg p-6">
          <h2 className="text-xl font-semibold text-navy mb-3">2. Invite guards</h2>
          <form onSubmit={addGuard} className="flex gap-2 mb-4">
            <input value={guardName} onChange={(e) => setGuardName(e.target.value)}
                   placeholder="Name" className="border rounded px-3 py-2 flex-1" />
            <input value={guardPhone} onChange={(e) => setGuardPhone(e.target.value)}
                   placeholder="+234..." className="border rounded px-3 py-2 flex-1" />
            <button className="bg-amber text-navy font-semibold rounded px-4 py-2">Invite</button>
          </form>
          {guardErr && <p className="text-red-600 text-sm mb-3">{guardErr}</p>}
          {guardsAdded.length > 0 && (
            <ul className="text-sm text-gray-700 space-y-1">
              {guardsAdded.map((g, i) => (
                <li key={i} className="flex justify-between border-b border-gray-100 py-1">
                  <span>{g.name}</span><span className="text-gray-500">{g.phone}</span>
                </li>
              ))}
            </ul>
          )}
        </section>
      </main>
    </div>
  );
}
EOF

echo ""
echo "✅ m10.sh applied. Admin dashboard rebuilt."
echo ""
echo "Full reset from clean:"
echo "  rm -rf oikusnexus"
echo "  ./oikusnexus-bootstrap.sh"
echo "  cd oikusnexus && cp ../m03.sh ../m04.sh ../m05.sh ../m06.sh ../m07.sh ../m08.sh ../m09.sh ../m10.sh ."
echo "  chmod +x m*.sh"
echo "  ./m03.sh && ./m04.sh && ./m05.sh && ./m06.sh && ./m07.sh && ./m08.sh && ./m09.sh && ./m10.sh"
echo "  pnpm install && pnpm infra:up && pnpm db:migrate && pnpm db:sql && pnpm db:seed"
echo "  pnpm --filter @oikusnexus/api keys:gen && pnpm --filter @oikusnexus/api test"
