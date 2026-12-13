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
mkdir -p apps/mobile-guard/src/{screens,lib} apps/mobile-guard/assets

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

# ── Guard home artwork (bundled for offline display) ──
base64 -d > apps/mobile-guard/assets/gate-brick.jpg <<'GUARD_BRICK'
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
MwVJEdTc8X/F8W1pFpQ/bSfIbt7v9dPWLUj/2Q==
GUARD_BRICK

# ── HomeScreen with gate actions and sync status ──
cat > apps/mobile-guard/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, ScrollView, Image } from "react-native";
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

const brick = require("../../assets/gate-brick.jpg");
const actions = [
  { kind: "scan", title: "Scan pass", detail: "Scan a QR code or enter a guest code", marker: "01" },
  { kind: "walkin", title: "Log visitor", detail: "Register a guest without a pass", marker: "02" },
  { kind: "visitors", title: "Inside now", detail: "View guests and record departures", marker: "03" }
] as const;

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
    <ScrollView style={s.scroller} contentContainerStyle={s.c}>
      <View style={s.top}>
        <View style={s.brand}>
          <View style={s.brandMark} accessibilityElementsHidden importantForAccessibility="no-hide-descendants"><Text style={s.brandLetter}>O</Text></View>
          <Text style={s.brandName}>Oikus Nexus</Text>
        </View>
        <TouchableOpacity accessibilityRole="button" onPress={onLogout} style={s.logout}><Text style={s.logoutT}>Sign out</Text></TouchableOpacity>
      </View>

      <View style={s.hero}>
        <Image source={brick} resizeMode="cover" style={s.heroPhoto} accessible={false} accessibilityIgnoresInvertColors />
        <View style={s.heroShade} pointerEvents="none" />
        <View style={s.heroCopy}>
          <Text style={s.kicker}>GUARD WORKSPACE</Text>
          <Text accessibilityRole="header" style={s.title}>Gate desk</Text>
          <Text style={s.subtitle}>Manage guest access at the gate.</Text>
          <View style={[s.pill, !online && s.pillOffline, online && pending > 0 && s.pillPending]}>
            <View style={[s.dot, !online && s.dotOffline, online && pending > 0 && s.dotPending]} />
            <Text accessibilityLiveRegion="polite" style={s.pillT}>
              {online ? (pending === 0 ? "Online" : `Online · ${pending} pending`) : `Offline · ${pending} pending`}
            </Text>
          </View>
        </View>
      </View>

      {failed > 0 && (
        <TouchableOpacity accessibilityRole="button" style={s.failed} onPress={() => setScreen({ kind: "failed" })}>
          <Text style={s.failedT}>
            {failed} action{failed === 1 ? "" : "s"} failed to sync. Tap to review.
          </Text>
        </TouchableOpacity>
      )}

      <Text accessibilityRole="header" style={s.section}>Gate actions</Text>
      <View style={s.actions}>
        {actions.map((action, index) => (
          <TouchableOpacity
            key={action.kind}
            accessibilityRole="button"
            accessibilityLabel={action.title}
            accessibilityHint={action.detail}
            style={[s.card, index === 0 && s.primary]}
            onPress={() => setScreen({ kind: action.kind })}
          >
            <View style={[s.marker, index === 0 && s.markerPrimary]}><Text style={s.markerT}>{action.marker}</Text></View>
            <View style={s.cardCopy}>
              <Text style={s.cardTitle}>{action.title}</Text>
              <Text style={s.cardDetail}>{action.detail}</Text>
            </View>
            <Text accessible={false} style={s.arrow}>›</Text>
          </TouchableOpacity>
        ))}
      </View>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  scroller: { flex: 1, backgroundColor: "#FFFFFF" },
  c: { padding: 17, paddingTop: 52, paddingBottom: 32 },
  top: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginBottom: 16 },
  brand: { flexDirection: "row", alignItems: "center", gap: 9, flexShrink: 1 },
  brandMark: { width: 34, height: 34, borderRadius: 9, backgroundColor: "#F3C27C", alignItems: "center", justifyContent: "center" },
  brandLetter: { color: "#2B1A11", fontSize: 20, fontWeight: "900" },
  brandName: { color: "#231C19", fontSize: 18, fontWeight: "800" },
  logout: { minHeight: 48, justifyContent: "center", paddingHorizontal: 8 },
  logoutT: { color: "#54443B", fontSize: 14, fontWeight: "600" },
  hero: { overflow: "hidden", borderRadius: 18, backgroundColor: "#422A27", borderWidth: 1, borderColor: "#696063" },
  heroPhoto: { ...StyleSheet.absoluteFillObject, width: "100%", height: "100%" },
  heroShade: { ...StyleSheet.absoluteFillObject, backgroundColor: "rgba(36, 21, 17, 0.72)" },
  heroCopy: { padding: 20, paddingVertical: 23 },
  kicker: { fontSize: 11, fontWeight: "800", letterSpacing: 2, color: "#FFE0B2", marginBottom: 6 },
  title: { fontSize: 39, lineHeight: 44, fontWeight: "900", letterSpacing: -1.5, color: "#fff" },
  subtitle: { color: "#F6EDE8", fontSize: 15, marginTop: 6 },
  pill: { alignSelf: "flex-start", flexDirection: "row", alignItems: "center", gap: 7, backgroundColor: "#143A2C", borderColor: "#477F64", borderWidth: 1, borderRadius: 100, paddingVertical: 5, paddingHorizontal: 9, marginTop: 16 },
  pillOffline: { backgroundColor: "#541C24", borderColor: "#A9616C" },
  pillPending: { backgroundColor: "#50391B", borderColor: "#A88345" },
  dot: { width: 8, height: 8, borderRadius: 4, backgroundColor: "#8FE2B1" },
  dotOffline: { backgroundColor: "#FFAAB5" },
  dotPending: { backgroundColor: "#F8D19C" },
  pillT: { color: "#fff", fontSize: 12, fontWeight: "700" },
  failed: { backgroundColor: "#771F29", padding: 14, borderRadius: 10, marginTop: 14, minHeight: 48 },
  failedT: { color: "#fff", fontSize: 15, fontWeight: "700" },
  section: { color: "#231C19", fontWeight: "800", fontSize: 20, marginTop: 20, marginBottom: 10 },
  actions: { gap: 10 },
  card: { flexDirection: "row", gap: 11, alignItems: "center", padding: 12, minHeight: 82, borderRadius: 15, backgroundColor: "#4D2A1D", borderWidth: 1, borderColor: "#3F2117" },
  primary: { backgroundColor: "#361A12", borderColor: "#361A12" },
  marker: { width: 38, height: 38, borderRadius: 9, backgroundColor: "#643A28", alignItems: "center", justifyContent: "center" },
  markerPrimary: { backgroundColor: "#542D20" },
  markerT: { color: "#FFF0E2", fontWeight: "800", fontSize: 13 },
  cardCopy: { flex: 1 },
  cardTitle: { fontSize: 21, fontWeight: "800", color: "#FFFFFF" },
  cardDetail: { fontSize: 13, marginTop: 3, color: "#FFF0E2" },
  arrow: { fontSize: 28, color: "#FFF0E2", paddingHorizontal: 3 }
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
