#!/usr/bin/env bash
# =============================================================
# OikusNexus — m11.sh  (Milestone 11)
# Guard app with:
#   - Real QR scanning (expo-camera)
#   - Walk-in form with camera photo + live approval status
#   - Offline queue drain with FAILURE TRACKING
#   - Online indicator via expo-network
#   - Alarm takeover screen
#   - Refresh-token handling
#   - FCM push registration
#
# Fixes round 6:
#   - sync.ts no longer silently drops rejected items; marks them
#     failed_reason and exposes them to the guard
#   - New FailedItemsScreen to view/retry/dismiss failed items
#   - HomeScreen shows a red banner when failed > 0
# =============================================================
set -euo pipefail

if [ ! -d "apps/admin" ]; then
  echo "m10 must be applied first." >&2
  exit 1
fi

echo "→ M11: guard app"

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
    "expo-notifications": "~0.28.0",
    "expo-device": "~6.0.1",
    "expo-constants": "~16.0.2",
    "expo-file-system": "~17.0.1",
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
      "infoPlist": {
        "NSCameraUsageDescription": "Guard scans guest passes.",
        "UIBackgroundModes": ["remote-notification"]
      }
    },
    "android": {
      "permissions": ["CAMERA", "NOTIFICATIONS"],
      "useNextNotificationsApi": true
    }
  }
}
EOF

cat > apps/mobile-guard/tsconfig.json <<'EOF'
{ "extends": "expo/tsconfig.base", "compilerOptions": { "strict": true } }
EOF

# ── api.ts ──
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
  } catch { return null; }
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

export const API_BASE = API;
EOF

# ── db.ts: adds failed_reason + failed queries ──
cat > apps/mobile-guard/src/db.ts <<'EOF'
import * as SQLite from "expo-sqlite/legacy";

const db = SQLite.openDatabase("guard.db");

export interface QueueRow {
  id: number;
  method: string;
  path: string;
  body: string | null;
  created_at: number;
  failed_reason: string | null;
  synced: number;
}

export function initDb() {
  db.transaction((tx: any) => {
    tx.executeSql(`CREATE TABLE IF NOT EXISTS queue (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      method TEXT NOT NULL,
      path TEXT NOT NULL,
      body TEXT,
      created_at INTEGER NOT NULL,
      synced INTEGER DEFAULT 0,
      failed_reason TEXT
    )`);
    tx.executeSql(
      "PRAGMA table_info(queue)",
      [],
      (_: any, { rows }: any) => {
        let hasFailed = false;
        for (let i = 0; i < rows.length; i++) {
          if (rows.item(i).name === "failed_reason") hasFailed = true;
        }
        if (!hasFailed) {
          tx.executeSql("ALTER TABLE queue ADD COLUMN failed_reason TEXT", []);
        }
      }
    );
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
        "SELECT COUNT(*) as c FROM queue WHERE synced = 0 AND failed_reason IS NULL",
        [],
        (_: any, { rows }: any) => resolve(rows.item(0).c as number)
      );
    });
  });
}

export function failedCount(): Promise<number> {
  return new Promise((resolve) => {
    db.transaction((tx: any) => {
      tx.executeSql(
        "SELECT COUNT(*) as c FROM queue WHERE failed_reason IS NOT NULL",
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
        "SELECT id, method, path, body, created_at, failed_reason, synced FROM queue WHERE synced = 0 AND failed_reason IS NULL ORDER BY id ASC LIMIT 50",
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

export function failedRows(): Promise<QueueRow[]> {
  return new Promise((resolve) => {
    db.transaction((tx: any) => {
      tx.executeSql(
        "SELECT id, method, path, body, created_at, failed_reason, synced FROM queue WHERE failed_reason IS NOT NULL ORDER BY id DESC LIMIT 100",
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
    tx.executeSql("UPDATE queue SET synced = 1, failed_reason = NULL WHERE id = ?", [id]);
  });
}

export function markFailed(id: number, reason: string) {
  db.transaction((tx: any) => {
    tx.executeSql("UPDATE queue SET failed_reason = ? WHERE id = ?", [reason, id]);
  });
}

export function clearFailed(id: number) {
  db.transaction((tx: any) => {
    tx.executeSql("DELETE FROM queue WHERE id = ?", [id]);
  });
}
EOF

# ── sync.ts: real failure tracking ──
cat > apps/mobile-guard/src/lib/sync.ts <<'EOF'
import * as Network from "expo-network";
import { api } from "../api";
import { pendingRows, markSynced, markFailed, pendingCount, failedCount } from "../db";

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
        await api(row.path, { method: row.method, body: row.body ?? undefined });
        markSynced(row.id);
        synced++;
      } catch (e) {
        const msg = (e as Error).message;
        if (msg.startsWith("400") || msg.startsWith("404") || msg.startsWith("409")) {
          // Server rejected it — record the reason and stop retrying
          markFailed(row.id, explain(msg, row));
          failed++;
        }
        // 5xx / NETWORK → leave in queue, retry next drain
      }
    }
  } finally {
    draining = false;
  }
  return { synced, failed };
}

function explain(msg: string, row: { path: string }): string {
  if (msg.startsWith("409:")) return "Server says this was already recorded.";
  if (msg.startsWith("404:")) return "Unit or visitor no longer exists.";
  if (msg.startsWith("400:")) {
    if (row.path.includes("/walkin")) return "Unit ID or visitor rejected — check the unit.";
    return "Server rejected this action.";
  }
  return "Rejected by server.";
}

export function useSyncStatus(onUpdate: (pending: number, failed: number, online: boolean) => void) {
  const tick = async () => {
    await drainQueue();
    const pending = await pendingCount();
    const failed = await failedCount();
    const online = await isOnline();
    onUpdate(pending, failed, online);
  };
  const interval = setInterval(tick, 5000);
  tick();
  return () => clearInterval(interval);
}
EOF

# ── websocket.ts ──
cat > apps/mobile-guard/src/lib/websocket.ts <<'EOF'
import { io, type Socket } from "socket.io-client";
import { getToken, API_BASE } from "../api";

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

export interface VisitDecisionEvent {
  visitId: string;
  approvalStatus: "APPROVED" | "DENIED" | "NO_RESPONSE";
  respondedBy?: string;
}

export interface VisitTimeoutEvent {
  visitId: string;
  newStatus: "NO_RESPONSE" | "APPROVED" | "DENIED";
}

export async function connectSocket(handlers: {
  onAlarm: (a: AlarmEvent) => void;
  onVisitDecision?: (v: VisitDecisionEvent) => void;
  onVisitTimeout?: (v: VisitTimeoutEvent) => void;
  onConnect?: () => void;
  onDisconnect?: () => void;
}): Promise<Socket | null> {
  const token = await getToken();
  if (!token) return null;
  const baseUrl = API_BASE.replace(/\/api\/v1$/, "");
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
  socket.on("visit:approved", (payload: VisitDecisionEvent) => handlers.onVisitDecision?.(payload));
  socket.on("visit:denied", (payload: VisitDecisionEvent) => handlers.onVisitDecision?.(payload));
  socket.on("visit:timeout", (payload: VisitTimeoutEvent) => handlers.onVisitTimeout?.(payload));
  return socket;
}

export function disconnectSocket() {
  if (socket) { socket.disconnect(); socket = null; }
}
EOF

# ── notifications.ts ──
cat > apps/mobile-guard/src/lib/notifications.ts <<'EOF'
import * as Notifications from "expo-notifications";
import * as Device from "expo-device";
import Constants from "expo-constants";
import { Platform } from "react-native";
import { api } from "../api";

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowAlert: true,
    shouldPlaySound: true,
    shouldSetBadge: true
  })
});

export async function registerForPush(): Promise<string | null> {
  try {
    if (!Device.isDevice) return null;
    if (Platform.OS === "android") {
      await Notifications.setNotificationChannelAsync("alarms", {
        name: "Alarms",
        importance: Notifications.AndroidImportance.MAX,
        vibrationPattern: [0, 250, 250, 250],
        lightColor: "#DC2626",
        sound: "default"
      });
    }

    const { status: existing } = await Notifications.getPermissionsAsync();
    let final = existing;
    if (existing !== "granted") {
      const { status } = await Notifications.requestPermissionsAsync();
      final = status;
    }
    if (final !== "granted") return null;

    const projectId =
      Constants.expoConfig?.extra?.eas?.projectId ??
      Constants.easConfig?.projectId;
    if (!projectId) return null;

    const token = (await Notifications.getExpoPushTokenAsync({ projectId })).data;
    await api("/me/devices", {
      method: "POST",
      body: JSON.stringify({
        pushToken: token,
        platform: Platform.OS === "ios" ? "ios" : "android",
        appVersion: Constants.expoConfig?.version
      })
    }).catch(() => {});
    return token;
  } catch {
    return null;
  }
}
EOF

# ── upload.ts ──
cat > apps/mobile-guard/src/lib/upload.ts <<'EOF'
import * as FileSystem from "expo-file-system";
import { api } from "../api";

export async function uploadVisitPhoto(photoUri: string): Promise<string | null> {
  try {
    const info = await FileSystem.getInfoAsync(photoUri);
    if (!info.exists) return null;
    const size = info.size ?? 0;
    const presign = await api<{
      uploadUrl: string;
      publicUrl: string;
      method: "PUT";
      headers: Record<string, string>;
      mocked: boolean;
    }>("/uploads/presign", {
      method: "POST",
      body: JSON.stringify({
        purpose: "visitor_photo",
        contentType: "image/jpeg",
        sizeBytes: size || 500_000
      })
    });
    if (presign.mocked) return presign.publicUrl;

    const upload = await FileSystem.uploadAsync(presign.uploadUrl, photoUri, {
      httpMethod: "PUT",
      headers: presign.headers,
      uploadType: FileSystem.FileSystemUploadType.BINARY_CONTENT
    });
    if (upload.status < 200 || upload.status >= 300) return null;
    return presign.publicUrl;
  } catch {
    return null;
  }
}
EOF

# ── LoginScreen ──
cat > apps/mobile-guard/src/screens/LoginScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { api, setTokens } from "../api";
import { registerForPush } from "../lib/notifications";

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
      registerForPush().catch(() => {});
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

# ── HomeScreen with failed banner ──
cat > apps/mobile-guard/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet } from "react-native";
import { useSyncStatus } from "../lib/sync";
import { connectSocket, disconnectSocket, type AlarmEvent } from "../lib/websocket";
import ScanScreen from "./ScanScreen";
import WalkinScreen from "./WalkinScreen";
import AlarmScreen from "./AlarmScreen";
import VisitorListScreen from "./VisitorListScreen";
import FailedItemsScreen from "./FailedItemsScreen";

type Screen =
  | { kind: "home" }
  | { kind: "scan" }
  | { kind: "walkin" }
  | { kind: "visitors" }
  | { kind: "failed" }
  | { kind: "alarm"; alarm: AlarmEvent };

export default function HomeScreen({ onLogout }: { onLogout: () => void }) {
  const [screen, setScreen] = useState<Screen>({ kind: "home" });
  const [pending, setPending] = useState(0);
  const [failed, setFailed] = useState(0);
  const [online, setOnline] = useState(true);

  useEffect(() => {
    const cleanup = useSyncStatus((p, f, o) => { setPending(p); setFailed(f); setOnline(o); });
    return cleanup;
  }, []);

  useEffect(() => {
    let mounted = true;
    let cleanup: (() => void) | undefined;
    connectSocket({
      onAlarm: (alarm) => { if (mounted) setScreen({ kind: "alarm", alarm }); }
    }).then(() => { cleanup = () => disconnectSocket(); });
    return () => { mounted = false; cleanup?.(); };
  }, []);

  if (screen.kind === "scan") return <ScanScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "walkin") return <WalkinScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "visitors") return <VisitorListScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "failed") return <FailedItemsScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "alarm") return <AlarmScreen alarm={screen.alarm} onDone={() => setScreen({ kind: "home" })} />;

  return (
    <View style={s.c}>
      <View style={s.top}>
        <Text style={s.status}>
          {online ? (pending === 0 ? "🟢 Online" : `🟡 ${pending} pending`) : `🔴 Offline · ${pending} pending`}
        </Text>
        <TouchableOpacity onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>
      </View>

      {failed > 0 && (
        <TouchableOpacity style={s.failed} onPress={() => setScreen({ kind: "failed" })}>
          <Text style={s.failedT}>
            ⚠️ {failed} action{failed === 1 ? "" : "s"} failed to sync — tap to review
          </Text>
        </TouchableOpacity>
      )}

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
  top: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginBottom: 16 },
  status: { color: "#F5A623", fontSize: 16, fontWeight: "600" },
  lo: { color: "#fff", fontSize: 14 },
  failed: { backgroundColor: "#7F1D1D", padding: 14, borderRadius: 10, marginBottom: 16 },
  failedT: { color: "#fff", fontSize: 14, fontWeight: "600" },
  actions: { flex: 1, justifyContent: "center", gap: 16 },
  big: { paddingVertical: 32, borderRadius: 16, alignItems: "center" },
  primary: { backgroundColor: "#F5A623" },
  secondary: { backgroundColor: "#16A34A" },
  tertiary: { backgroundColor: "#334155" },
  bigT: { fontSize: 24, fontWeight: "800", color: "#fff" }
});
EOF

# ── FailedItemsScreen ──
cat > apps/mobile-guard/src/screens/FailedItemsScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, FlatList } from "react-native";
import { failedRows, clearFailed, type QueueRow } from "../db";
import { drainQueue } from "../lib/sync";

export default function FailedItemsScreen({ onBack }: { onBack: () => void }) {
  const [rows, setRows] = useState<QueueRow[]>([]);

  async function load() { setRows(await failedRows()); }
  useEffect(() => { load(); }, []);

  async function retry() {
    for (const r of rows) clearFailed(r.id);
    await drainQueue();
    load();
  }

  function label(row: QueueRow): string {
    try {
      const body = JSON.parse(row.body ?? "{}");
      if (body.visitorName) return `Walk-in: ${body.visitorName}`;
      return row.path;
    } catch { return row.path; }
  }

  return (
    <View style={s.c}>
      <TouchableOpacity onPress={onBack} style={s.back}>
        <Text style={s.backT}>← Back</Text>
      </TouchableOpacity>
      <Text style={s.t}>Failed actions</Text>
      <Text style={s.sub}>The server rejected these. Review, then retry or dismiss.</Text>
      {rows.length === 0 ? (
        <Text style={s.muted}>Nothing failed.</Text>
      ) : (
        <>
          <FlatList
            data={rows}
            keyExtractor={(r) => String(r.id)}
            renderItem={({ item }) => (
              <View style={s.row}>
                <Text style={s.name}>{label(item)}</Text>
                <Text style={s.reason}>{item.failed_reason}</Text>
                <Text style={s.time}>{new Date(item.created_at).toLocaleString()}</Text>
                <TouchableOpacity style={s.dismiss} onPress={() => { clearFailed(item.id); load(); }}>
                  <Text style={s.dismissT}>Dismiss</Text>
                </TouchableOpacity>
              </View>
            )}
          />
          <TouchableOpacity style={s.retry} onPress={retry}>
            <Text style={s.retryT}>Retry all</Text>
          </TouchableOpacity>
        </>
      )}
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 16 }, backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 4 },
  sub: { color: "#94a3b8", fontSize: 14, marginBottom: 16 },
  muted: { color: "#94a3b8", textAlign: "center", marginTop: 40 },
  row: { backgroundColor: "rgba(255,255,255,0.06)", padding: 12, borderRadius: 8, marginBottom: 8 },
  name: { color: "#fff", fontSize: 15, fontWeight: "600" },
  reason: { color: "#f87171", fontSize: 13, marginTop: 4 },
  time: { color: "#64748b", fontSize: 12, marginTop: 4 },
  dismiss: { alignSelf: "flex-start", marginTop: 8, paddingVertical: 4, paddingHorizontal: 10, borderRadius: 6, backgroundColor: "#334155" },
  dismissT: { color: "#fff", fontSize: 12, fontWeight: "600" },
  retry: { backgroundColor: "#F5A623", padding: 16, borderRadius: 12, alignItems: "center", marginTop: 16 },
  retryT: { color: "#0F2A44", fontSize: 16, fontWeight: "700" }
});
EOF

# ── ScanScreen (from previous polish) ──
cat > apps/mobile-guard/src/screens/ScanScreen.tsx <<'EOF'
import { useRef, useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, ActivityIndicator } from "react-native";
import { CameraView, useCameraPermissions } from "expo-camera";
import { api } from "../api";

export default function ScanScreen({ onBack }: { onBack: () => void }) {
  const [permission, requestPermission] = useCameraPermissions();
  const [manual, setManual] = useState(false);
  const [code, setCode] = useState("");
  const [result, setResult] = useState<any>(null);
  const [busy, setBusy] = useState(false);
  const [scanPaused, setScanPaused] = useState(false);
  const [error, setError] = useState("");
  const [checkIn, setCheckIn] = useState<"saved" | "inside" | "left" | null>(null);
  const activeRequest = useRef(false);
  const scanLocked = useRef(false);

  async function submit(payload: { qrPayload?: string; code?: string }) {
    if (activeRequest.current) return;
    activeRequest.current = true;
    setError("");
    setBusy(true);
    try {
      const res = await api<any>("/passes/verify", {
        method: "POST", body: JSON.stringify(payload)
      });
      setResult(res);
    } catch (e) {
      setError(`Could not verify pass: ${(e as Error).message}`);
    } finally {
      activeRequest.current = false;
      setBusy(false);
    }
  }

  async function confirmCheckIn() {
    if (!result?.valid || !result.pass?.id || checkIn || activeRequest.current) return;
    activeRequest.current = true;
    setError("");
    setBusy(true);
    try {
      const res = await api<{ alreadyCheckedIn?: boolean; visit?: { checkOutAt?: string } }>("/visits/checkin", {
        method: "POST", body: JSON.stringify({ passId: result.pass.id })
      });
      setCheckIn(!res.alreadyCheckedIn ? "saved" : res.visit?.checkOutAt ? "left" : "inside");
    } catch (e) {
      setError(`Check-in not confirmed: ${(e as Error).message}`);
    } finally {
      activeRequest.current = false;
      setBusy(false);
    }
  }

  function reset() {
    setResult(null);
    setCheckIn(null);
    setCode("");
    setError("");
    scanLocked.current = false;
    setScanPaused(false);
  }

  function onQrScanned(data: string) {
    if (scanLocked.current || activeRequest.current) return;
    scanLocked.current = true;
    setScanPaused(true);
    void submit({ qrPayload: data });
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

  if (manual || result || (scanPaused && error)) {
    return (
      <View style={s.c}>
        <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
        {!!error && <Text accessibilityRole="alert" style={s.resSub}>{error}</Text>}
        {result ? (
          <>
            <View style={[s.res, { backgroundColor: result.valid && checkIn !== "left" ? "#16A34A" : "#DC2626" }]}>
              <Text style={s.resT}>{checkIn === "left" ? "VISITOR ALREADY LEFT" :
                checkIn === "inside" ? "ALREADY CHECKED IN" :
                checkIn === "saved" ? "CHECK-IN SAVED" :
                result.valid ? "PASS VERIFIED" : (result.reason ?? "INVALID").toUpperCase()}</Text>
              {result.valid && (
                <>
                  <Text style={s.resSub}>{result.pass.guestName}</Text>
                  <Text style={s.resSub}>→ {result.unit?.displayName}</Text>
                </>
              )}
            </View>
            {result.valid && !checkIn && (
              <TouchableOpacity style={s.b} disabled={busy} onPress={confirmCheckIn}>
                <Text style={s.bt}>{busy ? "Checking in…" : "Check in visitor"}</Text>
              </TouchableOpacity>
            )}
            <TouchableOpacity style={s.secondary} disabled={busy} onPress={reset}>
              <Text style={s.bt}>{manual ? "Enter another code" : "Scan again"}</Text>
            </TouchableOpacity>
          </>
        ) : !manual ? (
          <TouchableOpacity style={s.b} onPress={reset}>
            <Text style={s.bt}>Scan again</Text>
          </TouchableOpacity>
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
        onBarcodeScanned={scanPaused ? undefined : (r) => onQrScanned(r.data)}
      />
      <View style={s.overlay}>
        <TouchableOpacity onPress={onBack} style={s.overlayBack}>
          <Text style={s.overlayBackT}>← Back</Text>
        </TouchableOpacity>
        <Text style={s.overlayHint}>Point at the guest's QR code</Text>
        <TouchableOpacity onPress={() => setManual(true)} disabled={busy} style={s.overlayManual}>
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

# ── WalkinScreen ──
cat > apps/mobile-guard/src/screens/WalkinScreen.tsx <<'EOF'
import { useState, useEffect, useRef } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert, ScrollView, Image, ActivityIndicator } from "react-native";
import { CameraView, useCameraPermissions } from "expo-camera";
import { api } from "../api";
import { enqueue } from "../db";
import { isOnline } from "../lib/sync";
import { uploadVisitPhoto } from "../lib/upload";
import { connectSocket, disconnectSocket, type VisitDecisionEvent, type VisitTimeoutEvent } from "../lib/websocket";

type Phase =
  | { kind: "form" }
  | { kind: "camera" }
  | { kind: "sending" }
  | { kind: "waiting"; visitId: string }
  | { kind: "done"; status: "APPROVED" | "DENIED" | "NO_RESPONSE" };

export default function WalkinScreen({ onBack }: { onBack: () => void }) {
  const [phase, setPhase] = useState<Phase>({ kind: "form" });
  const [unitId, setUnitId] = useState("");
  const [visitorName, setVisitorName] = useState("");
  const [phone, setPhone] = useState("");
  const [purpose, setPurpose] = useState("");
  const [photoUri, setPhotoUri] = useState<string | null>(null);
  const [permission, requestPermission] = useCameraPermissions();
  const camRef = useRef<CameraView | null>(null);
  const socketRef = useRef<(() => void) | null>(null);

  useEffect(() => {
    if (phase.kind !== "waiting") return;
    let mounted = true;
    (async () => {
      const sock = await connectSocket({
        onAlarm: () => {},
        onVisitDecision: (v: VisitDecisionEvent) => {
          if (!mounted || v.visitId !== phase.visitId) return;
          setPhase({ kind: "done", status: v.approvalStatus as any });
        },
        onVisitTimeout: (v: VisitTimeoutEvent) => {
          if (!mounted || v.visitId !== phase.visitId) return;
          setPhase({ kind: "done", status: v.newStatus as any });
        }
      });
      if (sock) socketRef.current = () => disconnectSocket();
    })();
    return () => { mounted = false; socketRef.current?.(); };
  }, [phase]);

  async function takePicture() {
    if (!permission?.granted) { await requestPermission(); return; }
    try {
      const photo = await camRef.current?.takePictureAsync({ quality: 0.6, exif: false });
      if (photo?.uri) {
        setPhotoUri(photo.uri);
        setPhase({ kind: "form" });
      }
    } catch (e) {
      Alert.alert("Camera error", (e as Error).message);
    }
  }

  async function submit() {
    if (!unitId || !visitorName) {
      Alert.alert("Missing", "Unit and visitor name are required.");
      return;
    }
    setPhase({ kind: "sending" });
    let photoUrl: string | undefined;
    if (photoUri) {
      const uploaded = await uploadVisitPhoto(photoUri);
      if (uploaded) photoUrl = uploaded;
    }
    const body = { unitId, visitorName, phone: phone || undefined, purpose: purpose || undefined, photoUrl };
    const online = await isOnline();
    if (!online) {
      enqueue("POST", "/visits/walkin", body);
      Alert.alert("Saved offline", "Will sync when network returns.");
      setPhase({ kind: "form" });
      onBack();
      return;
    }
    try {
      const visit = await api<{ id: string }>("/visits/walkin", {
        method: "POST", body: JSON.stringify(body)
      });
      setPhase({ kind: "waiting", visitId: visit.id });
    } catch (e) {
      const msg = (e as Error).message;
      if (msg.startsWith("NETWORK:")) {
        enqueue("POST", "/visits/walkin", body);
        Alert.alert("Saved offline", "Will sync when network returns.");
        setPhase({ kind: "form" });
        onBack();
      } else {
        Alert.alert("Error", msg);
        setPhase({ kind: "form" });
      }
    }
  }

  if (phase.kind === "camera") {
    return (
      <View style={{ flex: 1, backgroundColor: "#000" }}>
        <CameraView ref={camRef} style={{ flex: 1 }} facing="back" />
        <View style={s.camOverlay}>
          <TouchableOpacity onPress={() => setPhase({ kind: "form" })} style={s.camBack}>
            <Text style={s.camBackT}>← Cancel</Text>
          </TouchableOpacity>
          <TouchableOpacity onPress={takePicture} style={s.shutter}>
            <View style={s.shutterInner} />
          </TouchableOpacity>
        </View>
      </View>
    );
  }

  if (phase.kind === "waiting") {
    return (
      <View style={s.center}>
        <ActivityIndicator size="large" color="#F5A623" />
        <Text style={s.t}>Waiting for approval…</Text>
        <Text style={s.muted}>The resident has been notified.</Text>
      </View>
    );
  }

  if (phase.kind === "done") {
    const tone = phase.status === "APPROVED" ? "#16A34A" : phase.status === "DENIED" ? "#DC2626" : "#334155";
    const label = phase.status === "APPROVED" ? "APPROVED" : phase.status === "DENIED" ? "DENIED" : "NO RESPONSE";
    return (
      <View style={[s.center, { backgroundColor: tone }]}>
        <Text style={s.doneLabel}>{label}</Text>
        <TouchableOpacity style={s.b} onPress={onBack}><Text style={s.bt}>Done</Text></TouchableOpacity>
      </View>
    );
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
      <Text style={s.label}>Photo</Text>
      {photoUri ? (
        <View style={{ flexDirection: "row", alignItems: "center", gap: 12 }}>
          <Image source={{ uri: photoUri }} style={{ width: 64, height: 64, borderRadius: 8 }} />
          <TouchableOpacity onPress={() => setPhotoUri(null)}><Text style={{ color: "#f87171" }}>Remove</Text></TouchableOpacity>
        </View>
      ) : (
        <TouchableOpacity style={s.secondary} onPress={() => setPhase({ kind: "camera" })}>
          <Text style={s.bt}>Take photo</Text>
        </TouchableOpacity>
      )}
      <TouchableOpacity style={s.b} onPress={submit} disabled={phase.kind === "sending"}>
        <Text style={s.bt}>{phase.kind === "sending" ? "Sending…" : "Request approval"}</Text>
      </TouchableOpacity>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  center: { flex: 1, backgroundColor: "#0F2A44", alignItems: "center", justifyContent: "center", padding: 24 },
  back: { marginBottom: 16 }, backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 8, textAlign: "center" },
  muted: { color: "#94a3b8", marginTop: 8, textAlign: "center" },
  label: { color: "#cbd5e1", fontSize: 14, marginTop: 12, marginBottom: 4 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 14, fontSize: 16, borderRadius: 8 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12, alignItems: "center", marginTop: 24 },
  secondary: { backgroundColor: "#334155", padding: 14, borderRadius: 8, alignItems: "center", marginTop: 4 },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" },
  doneLabel: { color: "#fff", fontSize: 40, fontWeight: "900", letterSpacing: 4 },
  camOverlay: { position: "absolute", top: 0, left: 0, right: 0, bottom: 0, justifyContent: "space-between", padding: 24, paddingTop: 60 },
  camBack: { paddingVertical: 8 }, camBackT: { color: "#fff", fontSize: 16 },
  shutter: { alignSelf: "center", width: 80, height: 80, borderRadius: 40, borderWidth: 4, borderColor: "#fff", alignItems: "center", justifyContent: "center", marginBottom: 40 },
  shutterInner: { width: 60, height: 60, borderRadius: 30, backgroundColor: "#fff" }
});
EOF

# ── VisitorListScreen ──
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
    try { setVisitors(await api<any[]>("/visits/inside-now")); }
    catch (e) { setErr((e as Error).message); }
    setLoading(false);
  }
  useEffect(() => { load(); }, []);

  async function checkout(id: string) {
    try { await api(`/visits/${id}/checkout`, { method: "POST", body: "{}" }); load(); }
    catch (e) { Alert.alert("Error", (e as Error).message); }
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
              <Text style={s.meta}>Entered {new Date(item.enteredAt).toLocaleTimeString()}</Text>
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
  back: { marginBottom: 16 }, backT: { color: "#F5A623", fontSize: 16 },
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

# ── AlarmScreen ──
cat > apps/mobile-guard/src/screens/AlarmScreen.tsx <<'EOF'
import { useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, Vibration } from "react-native";
import { api } from "../api";
import type { AlarmEvent } from "../lib/websocket";

export default function AlarmScreen({ alarm, onDone }: { alarm: AlarmEvent; onDone: () => void }) {
  useEffect(() => {
    if (!alarm.silent) Vibration.vibrate([500, 500, 500, 500, 500], true);
    return () => Vibration.cancel();
  }, [alarm.silent]);

  async function transition(action: "ack" | "on-way" | "arrived" | "resolve") {
    try {
      await api(`/alarms/${alarm.alarmId}/${action}`, { method: "POST", body: "{}" });
      if (action === "resolve") onDone();
    } catch (e) { alert((e as Error).message); }
  }

  return (
    <View style={s.c}>
      <View style={s.banner}>
        <Text style={s.bannerT}>🚨 {alarm.type}</Text>
        <Text style={s.bannerSub}>{alarm.triggeredByName ?? "Resident"}</Text>
      </View>
      <View style={s.actions}>
        <TouchableOpacity style={[s.btn, s.ack]} onPress={() => transition("ack")}><Text style={s.btnT}>Acknowledge</Text></TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.onway]} onPress={() => transition("on-way")}><Text style={s.btnT}>On my way</Text></TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.arrived]} onPress={() => transition("arrived")}><Text style={s.btnT}>Arrived</Text></TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.resolve]} onPress={() => transition("resolve")}><Text style={s.btnT}>Resolve</Text></TouchableOpacity>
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
  useEffect(() => { initDb(); getToken().then((t) => setAuthed(!!t)); }, []);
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
echo "✅ m11.sh applied."
echo "   Failed queue items are surfaced and can be reviewed/retried/dismissed."
