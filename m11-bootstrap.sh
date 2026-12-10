#!/usr/bin/env bash
# =============================================================
# OikusNexus — m11-bootstrap.sh
# Expo guard app (working scaffold)
# Run from oikusnexus/ root.
# =============================================================
set -euo pipefail

[ -d "apps/api" ] || { echo "Run from oikusnexus/ root"; exit 1; }

echo "→ M11: guard mobile scaffold"
mkdir -p apps/mobile-guard/src/screens

cat > apps/mobile-guard/package.json <<'EOF'
{
  "name": "@oikusnexus/mobile-guard",
  "version": "0.1.0",
  "private": true,
  "main": "node_modules/expo/AppEntry.js",
  "scripts": {
    "start": "expo start",
    "android": "expo start --android",
    "ios": "expo start --ios"
  },
  "dependencies": {
    "expo": "~51.0.0",
    "expo-status-bar": "~1.12.1",
    "expo-camera": "~15.0.16",
    "expo-secure-store": "~13.0.2",
    "expo-sqlite": "~14.0.6",
    "react": "18.2.0",
    "react-native": "0.74.5"
  },
  "devDependencies": {
    "@types/react": "~18.2.79",
    "typescript": "~5.3.3"
  }
}
EOF

cat > apps/mobile-guard/app.json <<'EOF'
{
  "expo": {
    "name": "OikusNexus Guard",
    "slug": "oikusnexus-guard",
    "version": "0.1.0",
    "orientation": "portrait",
    "userInterfaceStyle": "dark",
    "splash": { "backgroundColor": "#0F2A44" },
    "ios": {
      "supportsTablet": false,
      "infoPlist": { "NSCameraUsageDescription": "Guard scans guest passes with the camera." }
    },
    "android": { "permissions": ["CAMERA"] }
  }
}
EOF

cat > apps/mobile-guard/tsconfig.json <<'EOF'
{ "extends": "expo/tsconfig.base", "compilerOptions": { "strict": true } }
EOF

cat > apps/mobile-guard/src/api.ts <<'EOF'
import * as SecureStore from "expo-secure-store";
const API = process.env.EXPO_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";

export async function getToken(): Promise<string | null> {
  return SecureStore.getItemAsync("token");
}
export async function setToken(t: string | null) {
  if (t) await SecureStore.setItemAsync("token", t);
  else await SecureStore.deleteItemAsync("token");
}
export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const token = await getToken();
  const res = await fetch(`${API}${path}`, {
    ...init,
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(init.headers ?? {})
    }
  });
  const text = await res.text();
  if (!res.ok) throw new Error(`${res.status}: ${text}`);
  return JSON.parse(text) as T;
}
EOF

cat > apps/mobile-guard/src/db.ts <<'EOF'
import * as SQLite from "expo-sqlite";

const db = SQLite.openDatabase("guard.db");

export function initDb() {
  db.transaction((tx) => {
    tx.executeSql(`CREATE TABLE IF NOT EXISTS queue (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      method TEXT NOT NULL,
      path TEXT NOT NULL,
      body TEXT,
      created_at INTEGER NOT NULL,
      synced INTEGER DEFAULT 0
    )`);
  });
}

export function enqueue(method: string, path: string, body: unknown) {
  db.transaction((tx) => {
    tx.executeSql(
      "INSERT INTO queue (method, path, body, created_at) VALUES (?, ?, ?, ?)",
      [method, path, JSON.stringify(body), Date.now()]
    );
  });
}

export function pendingCount(): Promise<number> {
  return new Promise((resolve) => {
    db.transaction((tx) => {
      tx.executeSql(
        "SELECT COUNT(*) as c FROM queue WHERE synced = 0",
        [],
        (_, { rows }) => resolve(rows.item(0).c as number)
      );
    });
  });
}
EOF

cat > apps/mobile-guard/src/screens/LoginScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { api, setToken } from "../api";

export default function LoginScreen({ onLoggedIn }: { onLoggedIn: () => void }) {
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [stage, setStage] = useState<"phone" | "code">("phone");
  const [loading, setLoading] = useState(false);

  async function requestOtp() {
    setLoading(true);
    try {
      await api("/auth/otp/request", { method: "POST", body: JSON.stringify({ phone }) });
      setStage("code");
    } catch (e) { Alert.alert("Error", (e as Error).message); }
    setLoading(false);
  }
  async function verify() {
    setLoading(true);
    try {
      const res = await api<{ accessToken: string }>("/auth/otp/verify", {
        method: "POST", body: JSON.stringify({ phone, code })
      });
      await setToken(res.accessToken);
      onLoggedIn();
    } catch (e) { Alert.alert("Error", (e as Error).message); }
    setLoading(false);
  }

  return (
    <View style={s.c}>
      <Text style={s.t}>OikusNexus Guard</Text>
      {stage === "phone" ? (
        <>
          <TextInput placeholder="+234..." value={phone} onChangeText={setPhone}
                     keyboardType="phone-pad" style={s.i} placeholderTextColor="#999" />
          <TouchableOpacity style={s.b} onPress={requestOtp} disabled={loading}>
            <Text style={s.bt}>{loading ? "…" : "Send code"}</Text>
          </TouchableOpacity>
        </>
      ) : (
        <>
          <TextInput placeholder="6-digit code" value={code} onChangeText={setCode}
                     keyboardType="number-pad" maxLength={6} style={s.i} placeholderTextColor="#999" />
          <TouchableOpacity style={s.b} onPress={verify} disabled={loading}>
            <Text style={s.bt}>{loading ? "…" : "Sign in"}</Text>
          </TouchableOpacity>
        </>
      )}
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 24, justifyContent: "center" },
  t: { color: "#F5A623", fontSize: 28, fontWeight: "700", marginBottom: 32 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 16, fontSize: 18, borderRadius: 8, marginBottom: 16 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12, alignItems: "center" },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" }
});
EOF

cat > apps/mobile-guard/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet } from "react-native";
import { pendingCount } from "../db";
import ScanScreen from "./ScanScreen";

export default function HomeScreen({ onLogout }: { onLogout: () => void }) {
  const [screen, setScreen] = useState<"home" | "scan">("home");
  const [pending, setPending] = useState(0);

  useEffect(() => {
    const t = setInterval(async () => setPending(await pendingCount()), 2000);
    return () => clearInterval(t);
  }, []);

  if (screen === "scan") return <ScanScreen onBack={() => setScreen("home")} />;

  return (
    <View style={s.c}>
      <View style={s.top}>
        <Text style={s.status}>{pending === 0 ? "🟢 Online" : `🟡 Offline · ${pending} pending`}</Text>
        <TouchableOpacity onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>
      </View>
      <View style={s.alarm}><Text style={s.alarmT}>No active alarms</Text></View>
      <View style={s.actions}>
        <TouchableOpacity style={[s.big, s.primary]} onPress={() => setScreen("scan")}>
          <Text style={s.bigT}>Scan pass</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.big, s.secondary]}>
          <Text style={s.bigT}>Log visitor</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  top: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginBottom: 24 },
  status: { color: "#F5A623", fontSize: 16, fontWeight: "600" },
  lo: { color: "#fff", fontSize: 14 },
  alarm: { backgroundColor: "#DC2626", padding: 12, borderRadius: 8, marginBottom: 24 },
  alarmT: { color: "#fff", textAlign: "center", fontWeight: "600" },
  actions: { flex: 1, justifyContent: "center", gap: 20 },
  big: { paddingVertical: 40, borderRadius: 16, alignItems: "center" },
  primary: { backgroundColor: "#F5A623" },
  secondary: { backgroundColor: "#16A34A" },
  bigT: { fontSize: 28, fontWeight: "800", color: "#0F2A44" }
});
EOF

cat > apps/mobile-guard/src/screens/ScanScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { api } from "../api";

export default function ScanScreen({ onBack }: { onBack: () => void }) {
  const [code, setCode] = useState("");
  const [result, setResult] = useState<any>(null);

  async function verify() {
    try {
      const res = await api<any>("/passes/verify", {
        method: "POST", body: JSON.stringify({ code })
      });
      setResult(res);
    } catch (e) { Alert.alert("Error", (e as Error).message); }
  }

  return (
    <View style={s.c}>
      <TouchableOpacity onPress={onBack} style={s.back}>
        <Text style={s.backT}>← Back</Text>
      </TouchableOpacity>
      <Text style={s.t}>Verify pass</Text>
      <TextInput placeholder="6-digit code" value={code} onChangeText={setCode}
                 keyboardType="number-pad" maxLength={6} style={s.i} placeholderTextColor="#999" />
      <TouchableOpacity style={s.b} onPress={verify}>
        <Text style={s.bt}>Verify</Text>
      </TouchableOpacity>
      {result && (
        <View style={[s.res, { backgroundColor: result.valid ? "#16A34A" : "#DC2626" }]}>
          <Text style={s.resT}>{result.valid ? "VALID" : (result.reason ?? "").toUpperCase()}</Text>
          {result.valid && (
            <Text style={s.resSub}>{result.pass.guestName} → {result.unit?.displayName}</Text>
          )}
        </View>
      )}
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 24 },
  backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 24 },
  i: { backgroundColor: "#fff", padding: 18, fontSize: 22, borderRadius: 8, marginBottom: 16, textAlign: "center" },
  b: { backgroundColor: "#F5A623", padding: 20, borderRadius: 12 },
  bt: { color: "#0F2A44", fontSize: 20, fontWeight: "700", textAlign: "center" },
  res: { marginTop: 24, padding: 24, borderRadius: 12 },
  resT: { color: "#fff", fontSize: 28, fontWeight: "800", textAlign: "center" },
  resSub: { color: "#fff", fontSize: 16, textAlign: "center", marginTop: 8 }
});
EOF

cat > apps/mobile-guard/App.tsx <<'EOF'
import { useState, useEffect } from "react";
import { StatusBar } from "expo-status-bar";
import { getToken, setToken } from "./src/api";
import { initDb } from "./src/db";
import LoginScreen from "./src/screens/LoginScreen";
import HomeScreen from "./src/screens/HomeScreen";

export default function App() {
  const [authed, setAuthed] = useState<boolean | null>(null);
  useEffect(() => {
    initDb();
    getToken().then((t) => setAuthed(!!t));
  }, []);

  if (authed === null) return null;
  return (
    <>
      <StatusBar style="light" />
      {authed ? (
        <HomeScreen onLogout={async () => { await setToken(null); setAuthed(false); }} />
      ) : (
        <LoginScreen onLoggedIn={() => setAuthed(true)} />
      )}
    </>
  );
}
EOF

echo ""
echo "✅ Guard app scaffold written."
echo ""
echo "Next:"
echo "  pnpm install"
echo "  cd apps/mobile-guard"
echo "  EXPO_PUBLIC_API_URL=http://YOUR_LAN_IP:4000/api/v1 npx expo start"
