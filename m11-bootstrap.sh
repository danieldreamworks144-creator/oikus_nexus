#!/usr/bin/env bash
# =============================================================
# OikusNexus — m11.sh  (Milestone 11, full guard app)
# Replaces the m11-bootstrap.sh scaffold with a working app.
#
# Fixes:
#   - Real QR scanning (expo-camera + expo-barcode-scanner)
#   - Log visitor screen (was dead button)
#   - Alarm screen wired to WebSocket (was hardcoded)
#   - Offline queue drains on reconnect (was enqueue-only)
#   - Online indicator via expo-network (was queue-count)
#   - Refresh-token handling (login survives >15 min)
#   - expo-sqlite/legacy import (SDK 51 correct path)
#
# Prereq: m10.sh applied
# Run from oikusnexus/ root:  chmod +x m11.sh && ./m11.sh
# =============================================================
set -euo pipefail

if [ ! -d "apps/admin" ]; then
  echo "m10 must be applied first." >&2
  exit 1
fi

echo "→ M11: guard app (full)"

rm -rf apps/mobile-guard
mkdir -p apps/mobile-guard/src/{screens,lib}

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
    "expo-barcode-scanner": "~13.0.7",
    "expo-secure-store": "~13.0.2",
    "expo-sqlite": "~14.0.6",
    "expo-network": "~6.0.1",
    "expo-av": "~14.0.7",
    "react": "18.2.0",
    "react-native": "0.74.5",
    "socket.io-client": "^4.7.5"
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
      "infoPlist": { "NSCameraUsageDescription": "Guard scans guest passes." }
    },
    "android": { "permissions": ["CAMERA"] }
  }
}
EOF

cat > apps/mobile-guard/tsconfig.json <<'EOF'
{ "extends": "expo/tsconfig.base", "compilerOptions": { "strict": true } }
EOF

# ── api.ts: adds refresh-token handling ──
cat > apps/mobile-guard/src/api.ts <<'EOF'
import * as SecureStore from "expo-secure-store";
const API = process.env.EXPO_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";

export async function getToken(): Promise<string | null> {
  return SecureStore.getItemAsync("accessToken");
}
export async function getRefreshToken(): Promise<string | null> {
  return SecureStore.getItemAsync("refreshToken");
}
export async function setTokens(access: string | null, refresh: string | null) {
  if (access) await SecureStore.setItemAsync("accessToken", access);
  else await SecureStore.deleteItemAsync("accessToken");
  if (refresh) await SecureStore.setItemAsync("refreshToken", refresh);
  else await SecureStore.deleteItemAsync("refreshToken");
}

async function tryRefresh(): Promise<string | null> {
  const refresh = await getRefreshToken();
  if (!refresh) return null;
  try {
    const res = await fetch(`${API}/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refreshToken: refresh })
    });
    if (!res.ok) return null;
    const data = await res.json() as { accessToken: string; refreshToken: string };
    await setTokens(data.accessToken, data.refreshToken);
    return data.accessToken;
  } catch {
    return null;
  }
}

export async function api<T>(path: string, init: RequestInit = {}, retried = false): Promise<T> {
  const token = await getToken();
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
    throw new Error("NETWORK: " + (e as Error).message);
  }
  if (res.status === 401 && !retried) {
    const fresh = await tryRefresh();
    if (fresh) return api<T>(path, init, true);
  }
  const text = await res.text();
  if (!res.ok) throw new Error(`${res.status}: ${text}`);
  return JSON.parse(text) as T;
}
EOF

# ── db.ts: expo-sqlite/legacy + drain support ──
cat > apps/mobile-guard/src/db.ts <<'EOF'
import * as SQLite from "expo-sqlite/legacy";

const db = SQLite.openDatabase("guard.db");

export interface QueueRow {
  id: number;
  method: string;
  path: string;
  body: string | null;
  created_at: number;
}

export function initDb() {
  db.transaction((tx: any) => {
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
  db.transaction((tx: any) => {
    tx.executeSql(
      "INSERT INTO queue (method, path, body, created_at) VALUES (?, ?, ?, ?)",
      [method, path, JSON.stringify(body), Date.now()]
    );
  });
}

export function pendingCount(): Promise<number> {
  return new Promise((resolve) => {
    db.transaction((tx: any) => {
      tx.executeSql(
        "SELECT COUNT(*) as c FROM queue WHERE synced = 0",
        [],
        (_: any, { rows }: any) => resolve(rows.item(0).c as number)
      );
    });
  });
}

export function pendingRows(): Promise<QueueRow[]> {
  return new Promise((resolve) => {
    db.transaction((tx: any) => {
      tx.executeSql(
        "SELECT id, method, path, body, created_at FROM queue WHERE synced = 0 ORDER BY id ASC LIMIT 50",
        [],
        (_: any, { rows }: any) => {
          const out: QueueRow[] = [];
          for (let i = 0; i < rows.length; i++) out.push(rows.item(i));
          resolve(out);
        }
      );
    });
  });
}

export function markSynced(id: number) {
  db.transaction((tx: any) => {
    tx.executeSql("UPDATE queue SET synced = 1 WHERE id = ?", [id]);
  });
}

export function deleteRow(id: number) {
  db.transaction((tx: any) => {
    tx.executeSql("DELETE FROM queue WHERE id = ?", [id]);
  });
}
EOF

# ── sync.ts: drains queue on reconnect ──
cat > apps/mobile-guard/src/lib/sync.ts <<'EOF'
import * as Network from "expo-network";
import { api } from "../api";
import { pendingRows, markSynced, pendingCount } from "../db";

let draining = false;

export async function isOnline(): Promise<boolean> {
  try {
    const state = await Network.getNetworkStateAsync();
    return !!state.isConnected && state.isInternetReachable !== false;
  } catch {
    return true;
  }
}

export async function drainQueue(): Promise<{ synced: number; failed: number }> {
  if (draining) return { synced: 0, failed: 0 };
  const online = await isOnline();
  if (!online) return { synced: 0, failed: 0 };
  draining = true;
  let synced = 0, failed = 0;
  try {
    const rows = await pendingRows();
    for (const row of rows) {
      try {
        await api(row.path, {
          method: row.method,
          body: row.body ?? undefined
        });
        markSynced(row.id);
        synced++;
      } catch (e) {
        const msg = (e as Error).message;
        if (msg.startsWith("400") || msg.startsWith("409") || msg.startsWith("404")) {
          // Terminal — server rejected, drop it
          markSynced(row.id);
          failed++;
        }
        // else: keep for next retry
      }
    }
  } finally {
    draining = false;
  }
  return { synced, failed };
}

export function useSyncStatus(onUpdate: (pending: number, online: boolean) => void) {
  const tick = async () => {
    await drainQueue();
    const pending = await pendingCount();
    const online = await isOnline();
    onUpdate(pending, online);
  };
  const interval = setInterval(tick, 5000);
  tick();
  return () => clearInterval(interval);
}
EOF

# ── websocket.ts: alarm + visit subscription ──
cat > apps/mobile-guard/src/lib/websocket.ts <<'EOF'
import { io, type Socket } from "socket.io-client";
import { getToken } from "../api";

let socket: Socket | null = null;

export interface AlarmEvent {
  alarmId: string;
  type: "SECURITY" | "FIRE" | "MEDICAL" | "OTHER";
  unitId: string;
  triggeredBy: string;
  triggeredByName?: string;
  silent: boolean;
  status: "OPEN" | "ACKNOWLEDGED" | "ON_THE_WAY" | "ARRIVED" | "RESOLVED";
  createdAt: string;
}

export async function connectSocket(handlers: {
  onAlarm: (a: AlarmEvent) => void;
  onDisconnect?: () => void;
  onConnect?: () => void;
}): Promise<Socket | null> {
  const token = await getToken();
  if (!token) return null;
  const apiUrl = process.env.EXPO_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";
  const baseUrl = apiUrl.replace(/\/api\/v1$/, "");
  socket = io(baseUrl, {
    auth: { token },
    transports: ["websocket"],
    reconnection: true,
    reconnectionAttempts: Infinity,
    reconnectionDelay: 2000
  });
  socket.on("connect", () => handlers.onConnect?.());
  socket.on("disconnect", () => handlers.onDisconnect?.());
  socket.on("alarm:new", (payload: AlarmEvent) => handlers.onAlarm(payload));
  return socket;
}

export function disconnectSocket() {
  if (socket) { socket.disconnect(); socket = null; }
}
EOF

# ── LoginScreen ──
cat > apps/mobile-guard/src/screens/LoginScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { api, setTokens } from "../api";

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
      const res = await api<{ accessToken: string; refreshToken: string }>("/auth/otp/verify", {
        method: "POST", body: JSON.stringify({ phone, code })
      });
      await setTokens(res.accessToken, res.refreshToken);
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

# ── HomeScreen: real status + real alarm banner ──
cat > apps/mobile-guard/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { useSyncStatus } from "../lib/sync";
import { connectSocket, disconnectSocket, type AlarmEvent } from "../lib/websocket";
import { api } from "../api";
import ScanScreen from "./ScanScreen";
import WalkinScreen from "./WalkinScreen";
import AlarmScreen from "./AlarmScreen";
import VisitorListScreen from "./VisitorListScreen";

type Screen =
  | { kind: "home" }
  | { kind: "scan" }
  | { kind: "walkin" }
  | { kind: "visitors" }
  | { kind: "alarm"; alarm: AlarmEvent };

export default function HomeScreen({ onLogout }: { onLogout: () => void }) {
  const [screen, setScreen] = useState<Screen>({ kind: "home" });
  const [pending, setPending] = useState(0);
  const [online, setOnline] = useState(true);

  useEffect(() => {
    const cleanup = useSyncStatus((p, o) => { setPending(p); setOnline(o); });
    return cleanup;
  }, []);

  useEffect(() => {
    let mounted = true;
    let cleanupSocket: (() => void) | undefined;
    connectSocket({
      onAlarm: (alarm) => {
        if (mounted) setScreen({ kind: "alarm", alarm });
      }
    }).then(() => {
      cleanupSocket = () => disconnectSocket();
    });
    return () => { mounted = false; cleanupSocket?.(); };
  }, []);

  if (screen.kind === "scan") return <ScanScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "walkin") return <WalkinScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "visitors") return <VisitorListScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "alarm") return <AlarmScreen alarm={screen.alarm} onDone={() => setScreen({ kind: "home" })} />;

  return (
    <View style={s.c}>
      <View style={s.top}>
        <Text style={s.status}>
          {online ? (pending === 0 ? "🟢 Online" : `🟡 ${pending} pending`) : `🔴 Offline · ${pending} pending`}
        </Text>
        <TouchableOpacity onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>
      </View>
      <View style={s.actions}>
        <TouchableOpacity style={[s.big, s.primary]} onPress={() => setScreen({ kind: "scan" })}>
          <Text style={s.bigT}>Scan pass</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.big, s.secondary]} onPress={() => setScreen({ kind: "walkin" })}>
          <Text style={s.bigT}>Log visitor</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.big, s.tertiary]} onPress={() => setScreen({ kind: "visitors" })}>
          <Text style={s.bigT}>Inside now</Text>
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
  actions: { flex: 1, justifyContent: "center", gap: 16 },
  big: { paddingVertical: 32, borderRadius: 16, alignItems: "center" },
  primary: { backgroundColor: "#F5A623" },
  secondary: { backgroundColor: "#16A34A" },
  tertiary: { backgroundColor: "#334155" },
  bigT: { fontSize: 24, fontWeight: "800", color: "#fff" }
});
EOF

# ── ScanScreen: real QR scan via expo-camera ──
cat > apps/mobile-guard/src/screens/ScanScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert, ActivityIndicator } from "react-native";
import { CameraView, useCameraPermissions } from "expo-camera";
import { api } from "../api";

export default function ScanScreen({ onBack }: { onBack: () => void }) {
  const [permission, requestPermission] = useCameraPermissions();
  const [manual, setManual] = useState(false);
  const [code, setCode] = useState("");
  const [result, setResult] = useState<any>(null);
  const [busy, setBusy] = useState(false);
  const [scanned, setScanned] = useState(false);

  async function submit(payload: { qrPayload?: string; code?: string }) {
    setBusy(true);
    try {
      const res = await api<any>("/passes/verify", {
        method: "POST",
        body: JSON.stringify(payload)
      });
      setResult(res);
    } catch (e) { Alert.alert("Error", (e as Error).message); }
    setBusy(false);
  }

  function onQrScanned(data: string) {
    if (scanned) return;
    setScanned(true);
    // QR payload is the signed blob from the server, base64(JSON).{...}
    submit({ qrPayload: data });
  }

  if (permission && !permission.granted && !manual) {
    return (
      <View style={s.c}>
        <Text style={s.t}>Camera permission needed</Text>
        <TouchableOpacity style={s.b} onPress={requestPermission}>
          <Text style={s.bt}>Allow camera</Text>
        </TouchableOpacity>
        <TouchableOpacity style={s.secondary} onPress={() => setManual(true)}>
          <Text style={s.bt}>Type code instead</Text>
        </TouchableOpacity>
      </View>
    );
  }

  if (manual || result) {
    return (
      <View style={s.c}>
        <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
        {result ? (
          <>
            <View style={[s.res, { backgroundColor: result.valid ? "#16A34A" : "#DC2626" }]}>
              <Text style={s.resT}>{result.valid ? "VALID" : (result.reason ?? "INVALID").toUpperCase()}</Text>
              {result.valid && (
                <>
                  <Text style={s.resSub}>{result.pass.guestName}</Text>
                  <Text style={s.resSub}>→ {result.unit?.displayName}</Text>
                </>
              )}
            </View>
            <TouchableOpacity style={s.b} onPress={() => { setResult(null); setScanned(false); }}>
              <Text style={s.bt}>Scan again</Text>
            </TouchableOpacity>
          </>
        ) : (
          <>
            <Text style={s.t}>Enter code</Text>
            <TextInput placeholder="6-digit code" value={code} onChangeText={setCode}
                       keyboardType="number-pad" maxLength={6} style={s.i} placeholderTextColor="#999" />
            <TouchableOpacity style={s.b} onPress={() => submit({ code })} disabled={busy}>
              <Text style={s.bt}>{busy ? "…" : "Verify"}</Text>
            </TouchableOpacity>
          </>
        )}
      </View>
    );
  }

  return (
    <View style={{ flex: 1, backgroundColor: "#000" }}>
      <CameraView
        style={{ flex: 1 }}
        facing="back"
        barcodeScannerSettings={{ barcodeTypes: ["qr"] }}
        onBarcodeScanned={scanned ? undefined : (r) => onQrScanned(r.data)}
      />
      <View style={s.overlay}>
        <TouchableOpacity onPress={onBack} style={s.overlayBack}>
          <Text style={s.overlayBackT}>← Back</Text>
        </TouchableOpacity>
        <Text style={s.overlayHint}>Point at the guest's QR code</Text>
        <TouchableOpacity onPress={() => setManual(true)} style={s.overlayManual}>
          <Text style={s.overlayManualT}>Type code instead</Text>
        </TouchableOpacity>
        {busy && <ActivityIndicator color="#F5A623" style={{ marginTop: 20 }} />}
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 24 },
  backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 24 },
  i: { backgroundColor: "#fff", padding: 18, fontSize: 22, borderRadius: 8, marginBottom: 16, textAlign: "center" },
  b: { backgroundColor: "#F5A623", padding: 20, borderRadius: 12, alignItems: "center" },
  secondary: { backgroundColor: "#334155", padding: 20, borderRadius: 12, alignItems: "center", marginTop: 12 },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" },
  res: { padding: 32, borderRadius: 12, marginBottom: 16 },
  resT: { color: "#fff", fontSize: 28, fontWeight: "800", textAlign: "center" },
  resSub: { color: "#fff", fontSize: 18, textAlign: "center", marginTop: 8 },
  overlay: { position: "absolute", top: 0, left: 0, right: 0, bottom: 0, padding: 16, paddingTop: 60 },
  overlayBack: { paddingVertical: 8 },
  overlayBackT: { color: "#fff", fontSize: 16 },
  overlayHint: { color: "#fff", textAlign: "center", marginTop: 40, fontSize: 16, backgroundColor: "rgba(0,0,0,0.6)", padding: 12, borderRadius: 8, alignSelf: "center" },
  overlayManual: { position: "absolute", bottom: 40, left: 24, right: 24, backgroundColor: "rgba(255,255,255,0.15)", padding: 16, borderRadius: 8 },
  overlayManualT: { color: "#fff", textAlign: "center", fontSize: 16, fontWeight: "600" }
});
EOF

# ── WalkinScreen: real form + offline queue fallback ──
cat > apps/mobile-guard/src/screens/WalkinScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert, ScrollView } from "react-native";
import { api } from "../api";
import { enqueue } from "../db";
import { isOnline } from "../lib/sync";

export default function WalkinScreen({ onBack }: { onBack: () => void }) {
  const [unitId, setUnitId] = useState("");
  const [visitorName, setVisitorName] = useState("");
  const [phone, setPhone] = useState("");
  const [purpose, setPurpose] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit() {
    if (!unitId || !visitorName) {
      Alert.alert("Missing", "Unit and visitor name are required.");
      return;
    }
    setBusy(true);
    const body = { unitId, visitorName, phone, purpose };
    const online = await isOnline();
    if (!online) {
      enqueue("POST", "/visits/walkin", body);
      Alert.alert("Saved offline", "Will sync when network returns.");
      setBusy(false);
      onBack();
      return;
    }
    try {
      await api("/visits/walkin", { method: "POST", body: JSON.stringify(body) });
      Alert.alert("Sent", "Resident has been asked to approve.");
      onBack();
    } catch (e) {
      const msg = (e as Error).message;
      if (msg.startsWith("NETWORK:")) {
        enqueue("POST", "/visits/walkin", body);
        Alert.alert("Saved offline", "Will sync when network returns.");
        onBack();
      } else {
        Alert.alert("Error", msg);
      }
    }
    setBusy(false);
  }

  return (
    <ScrollView style={s.c} contentContainerStyle={{ paddingBottom: 40 }}>
      <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
      <Text style={s.t}>Log walk-in visitor</Text>

      <Text style={s.label}>Unit ID</Text>
      <TextInput value={unitId} onChangeText={setUnitId} placeholder="paste unit id" style={s.i} placeholderTextColor="#999" />

      <Text style={s.label}>Visitor name</Text>
      <TextInput value={visitorName} onChangeText={setVisitorName} style={s.i} placeholderTextColor="#999" />

      <Text style={s.label}>Phone (optional)</Text>
      <TextInput value={phone} onChangeText={setPhone} keyboardType="phone-pad" style={s.i} placeholderTextColor="#999" />

      <Text style={s.label}>Purpose (optional)</Text>
      <TextInput value={purpose} onChangeText={setPurpose} style={s.i} placeholderTextColor="#999" />

      <TouchableOpacity style={s.b} onPress={submit} disabled={busy}>
        <Text style={s.bt}>{busy ? "…" : "Request approval"}</Text>
      </TouchableOpacity>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 16 },
  backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 24 },
  label: { color: "#cbd5e1", fontSize: 14, marginTop: 12, marginBottom: 4 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 14, fontSize: 16, borderRadius: 8 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12, alignItems: "center", marginTop: 24 },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" }
});
EOF

# ── VisitorListScreen: inside-now ──
cat > apps/mobile-guard/src/screens/VisitorListScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, FlatList, Alert } from "react-native";
import { api } from "../api";

export default function VisitorListScreen({ onBack }: { onBack: () => void }) {
  const [visitors, setVisitors] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [err, setErr] = useState<string | null>(null);

  async function load() {
    setLoading(true); setErr(null);
    try {
      const rows = await api<any[]>("/visits/inside-now");
      setVisitors(rows);
    } catch (e) { setErr((e as Error).message); }
    setLoading(false);
  }

  useEffect(() => { load(); }, []);

  async function checkout(id: string) {
    try {
      await api(`/visits/${id}/checkout`, { method: "POST", body: "{}" });
      load();
    } catch (e) { Alert.alert("Error", (e as Error).message); }
  }

  return (
    <View style={s.c}>
      <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
      <Text style={s.t}>Inside now ({visitors.length})</Text>
      {loading && <Text style={s.muted}>Loading…</Text>}
      {err && <Text style={s.err}>{err}</Text>}
      {!loading && visitors.length === 0 && !err && <Text style={s.muted}>No visitors inside.</Text>}
      <FlatList
        data={visitors}
        keyExtractor={(v) => v.id}
        renderItem={({ item }) => (
          <View style={s.row}>
            <View style={{ flex: 1 }}>
              <Text style={s.name}>{item.visitorName}</Text>
              <Text style={s.meta}>
                Entered {new Date(item.enteredAt).toLocaleTimeString()}
              </Text>
            </View>
            <TouchableOpacity style={s.checkoutBtn} onPress={() => checkout(item.id)}>
              <Text style={s.checkoutTxt}>Check out</Text>
            </TouchableOpacity>
          </View>
        )}
      />
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 16 },
  backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 16 },
  muted: { color: "#94a3b8", textAlign: "center", marginTop: 20 },
  err: { color: "#f87171", textAlign: "center", marginTop: 20 },
  row: { flexDirection: "row", alignItems: "center", paddingVertical: 12, borderBottomWidth: 1, borderBottomColor: "rgba(255,255,255,0.1)" },
  name: { color: "#fff", fontSize: 16, fontWeight: "600" },
  meta: { color: "#94a3b8", fontSize: 13, marginTop: 2 },
  checkoutBtn: { backgroundColor: "#16A34A", paddingHorizontal: 12, paddingVertical: 8, borderRadius: 6 },
  checkoutTxt: { color: "#fff", fontSize: 13, fontWeight: "600" }
});
EOF

# ── AlarmScreen: takeover + ack buttons ──
cat > apps/mobile-guard/src/screens/AlarmScreen.tsx <<'EOF'
import { useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, Vibration } from "react-native";
import { Audio } from "expo-av";
import { api } from "../api";
import type { AlarmEvent } from "../lib/websocket";

export default function AlarmScreen({ alarm, onDone }: { alarm: AlarmEvent; onDone: () => void }) {
  useEffect(() => {
    if (!alarm.silent) {
      Vibration.vibrate([500, 500, 500, 500, 500], true);
    }
    return () => Vibration.cancel();
  }, [alarm.silent]);

  async function transition(action: "ack" | "on-way" | "arrived" | "resolve") {
    try {
      await api(`/alarms/${alarm.alarmId}/${action}`, { method: "POST", body: "{}" });
      if (action === "resolve") onDone();
    } catch (e) {
      alert((e as Error).message);
    }
  }

  return (
    <View style={s.c}>
      <View style={s.banner}>
        <Text style={s.bannerT}>🚨 {alarm.type}</Text>
        <Text style={s.bannerSub}>{alarm.triggeredByName ?? "Resident"}</Text>
      </View>

      <View style={s.actions}>
        <TouchableOpacity style={[s.btn, s.ack]} onPress={() => transition("ack")}>
          <Text style={s.btnT}>Acknowledge</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.onway]} onPress={() => transition("on-way")}>
          <Text style={s.btnT}>On my way</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.arrived]} onPress={() => transition("arrived")}>
          <Text style={s.btnT}>Arrived</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.resolve]} onPress={() => transition("resolve")}>
          <Text style={s.btnT}>Resolve</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#DC2626" },
  banner: { paddingTop: 100, paddingHorizontal: 24, alignItems: "center" },
  bannerT: { color: "#fff", fontSize: 42, fontWeight: "900", letterSpacing: 2 },
  bannerSub: { color: "#fff", fontSize: 20, marginTop: 12 },
  actions: { flex: 1, justifyContent: "flex-end", padding: 24, paddingBottom: 60, gap: 12 },
  btn: { paddingVertical: 24, borderRadius: 16, alignItems: "center" },
  ack: { backgroundColor: "#7F1D1D" },
  onway: { backgroundColor: "#991B1B" },
  arrived: { backgroundColor: "#B91C1C" },
  resolve: { backgroundColor: "#16A34A" },
  btnT: { color: "#fff", fontSize: 22, fontWeight: "800" }
});
EOF

# ── App.tsx ──
cat > apps/mobile-guard/App.tsx <<'EOF'
import { useState, useEffect } from "react";
import { StatusBar } from "expo-status-bar";
import { getToken, setTokens } from "./src/api";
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
      {authed
        ? <HomeScreen onLogout={async () => { await setTokens(null, null); setAuthed(false); }} />
        : <LoginScreen onLoggedIn={() => setAuthed(true)} />}
    </>
  );
}
EOF

echo ""
echo "✅ m11.sh applied. Guard app has:"
echo "   - Real QR scanning (expo-camera)"
echo "   - Log visitor form"
echo "   - Offline queue drain on reconnect"
echo "   - Real Online/Offline indicator (expo-network)"
echo "   - Alarm takeover screen wired to WebSocket"
echo "   - Refresh-token handling"
