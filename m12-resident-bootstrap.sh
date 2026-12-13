#!/usr/bin/env bash
# =============================================================
# OikusNexus — m12.sh  (Milestone 12, polished)
# Resident app with:
#   - Create guest pass + share
#   - Approve walk-in (photo + one-tap)
#   - Panic with LIVE status timeline
#   - Notices
#   - Refresh-token handling
#   - FCM push registration on login
#
# Prereq: m11.sh applied
# Run from oikusnexus/ root:  chmod +x m12.sh && ./m12.sh
# =============================================================
set -euo pipefail

if [ ! -d "apps/mobile-guard" ]; then
  echo "m11 must be applied first." >&2
  exit 1
fi

echo "→ M12: resident app (polished)"

rm -rf apps/mobile-resident
mkdir -p apps/mobile-resident/src/{screens,lib}

cat > apps/mobile-resident/package.json <<'EOF'
{
  "name": "@oikusnexus/mobile-resident",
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
    "expo-secure-store": "~13.0.2",
    "expo-notifications": "~0.28.0",
    "expo-device": "~6.0.1",
    "expo-constants": "~16.0.2",
    "expo-linking": "~6.3.1",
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

cat > apps/mobile-resident/app.json <<'EOF'
{
  "expo": {
    "name": "OikusNexus",
    "slug": "oikusnexus-resident",
    "version": "0.1.0",
    "orientation": "portrait",
    "splash": { "backgroundColor": "#0F2A44" },
    "ios": {
      "infoPlist": { "UIBackgroundModes": ["remote-notification"] }
    },
    "android": {
      "permissions": ["NOTIFICATIONS"],
      "useNextNotificationsApi": true
    }
  }
}
EOF

cat > apps/mobile-resident/tsconfig.json <<'EOF'
{ "extends": "expo/tsconfig.base", "compilerOptions": { "strict": true } }
EOF

cat > apps/mobile-resident/src/api.ts <<'EOF'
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

# ── websocket.ts with alarm events ──
cat > apps/mobile-resident/src/lib/websocket.ts <<'EOF'
import { io, type Socket } from "socket.io-client";
import { getToken, API_BASE } from "../api";

let socket: Socket | null = null;

export interface VisitPendingEvent {
  visitId: string;
  unitId: string;
  visitorName: string;
  photoUrl?: string | null;
  purpose?: string | null;
  approvalStatus: string;
  checkInAt: string;
}

export interface AlarmStatusEvent {
  alarmId: string;
  status: string;
  eventType: "ACKNOWLEDGED" | "ON_THE_WAY" | "ARRIVED" | "RESOLVED";
  actorId: string | null;
  actorName?: string | null;
  note?: string | null;
  createdAt: string;
}

export async function connectSocket(handlers: {
  onVisitPending: (v: VisitPendingEvent) => void;
  onAlarmUpdate: (a: AlarmStatusEvent) => void;
}): Promise<Socket | null> {
  const token = await getToken();
  if (!token) return null;
  const baseUrl = API_BASE.replace(/\/api\/v1$/, "");
  socket = io(baseUrl, {
    auth: { token },
    transports: ["websocket"],
    reconnection: true,
    reconnectionAttempts: Infinity
  });
  socket.on("visit:pending", handlers.onVisitPending);
  socket.on("alarm:acknowledged", handlers.onAlarmUpdate);
  socket.on("alarm:on_the_way", handlers.onAlarmUpdate);
  socket.on("alarm:arrived", handlers.onAlarmUpdate);
  socket.on("alarm:resolved", handlers.onAlarmUpdate);
  return socket;
}

export async function subscribeAlarmEvents(handlers: { onAlarmUpdate: (a: AlarmStatusEvent) => void }): Promise<Socket | null> {
  const token = await getToken();
  if (!token) return null;
  const baseUrl = API_BASE.replace(/\/api\/v1$/, "");
  const sock = io(baseUrl, {
    auth: { token },
    transports: ["websocket"],
    reconnection: true,
    reconnectionAttempts: Infinity
  });
  sock.on("alarm:acknowledged", handlers.onAlarmUpdate);
  sock.on("alarm:on_the_way", handlers.onAlarmUpdate);
  sock.on("alarm:arrived", handlers.onAlarmUpdate);
  sock.on("alarm:resolved", handlers.onAlarmUpdate);
  return sock;
}

export function disconnectSocket() {
  if (socket) { socket.disconnect(); socket = null; }
}
EOF

cat > apps/mobile-resident/src/lib/notifications.ts <<'EOF'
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

cat > apps/mobile-resident/src/screens/LoginScreen.tsx <<'EOF'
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
      <Text style={s.t}>OikusNexus</Text>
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
  t: { color: "#F5A623", fontSize: 32, fontWeight: "800", marginBottom: 32 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 16, fontSize: 18, borderRadius: 8, marginBottom: 16 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12, alignItems: "center" },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" }
});
EOF

# ── HomeScreen ──
cat > apps/mobile-resident/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, ScrollView } from "react-native";
import { api } from "../api";
import { connectSocket, disconnectSocket, type VisitPendingEvent } from "../lib/websocket";
import CreatePassScreen from "./CreatePassScreen";
import ApproveWalkinScreen from "./ApproveWalkinScreen";
import PanicScreen from "./PanicScreen";

type Screen =
  | { kind: "home" }
  | { kind: "create-pass" }
  | { kind: "approve"; visit: VisitPendingEvent }
  | { kind: "panic" };

export default function HomeScreen({ onLogout }: { onLogout: () => void }) {
  const [screen, setScreen] = useState<Screen>({ kind: "home" });
  const [me, setMe] = useState<any>(null);
  const [notices, setNotices] = useState<any[]>([]);
  const [pendingVisit, setPendingVisit] = useState<VisitPendingEvent | null>(null);

  useEffect(() => {
    api("/me").then(setMe).catch(() => {});
    api<any[]>("/notices").then(setNotices).catch(() => {});
  }, []);

  useEffect(() => {
    let cleanup: (() => void) | undefined;
    connectSocket({
      onVisitPending: (v) => {
        setPendingVisit(v);
        setScreen({ kind: "approve", visit: v });
      },
      onAlarmUpdate: () => {}
    }).then(() => { cleanup = () => disconnectSocket(); });
    return () => cleanup?.();
  }, []);

  if (screen.kind === "create-pass") return <CreatePassScreen onBack={() => setScreen({ kind: "home" })} />;
  if (screen.kind === "approve") return (
    <ApproveWalkinScreen
      visit={screen.visit}
      onBack={() => { setPendingVisit(null); setScreen({ kind: "home" }); }} />
  );
  if (screen.kind === "panic") return (
    <PanicScreen
      unitId={me?.household?.[0]?.unit?.id}
      onBack={() => setScreen({ kind: "home" })} />
  );

  return (
    <View style={s.c}>
      <View style={s.h}>
        <Text style={s.hello}>Hi {me?.name ?? "…"}</Text>
        <TouchableOpacity onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>
      </View>
      <ScrollView style={{ flex: 1 }}>
        {pendingVisit && (
          <TouchableOpacity style={s.alert} onPress={() => setScreen({ kind: "approve", visit: pendingVisit })}>
            <Text style={s.alertT}>Visitor at gate: {pendingVisit.visitorName}</Text>
          </TouchableOpacity>
        )}
        <View style={s.actions}>
          <TouchableOpacity style={s.actionBtn} onPress={() => setScreen({ kind: "create-pass" })}>
            <Text style={s.actionT}>+ New guest pass</Text>
          </TouchableOpacity>
        </View>
        <Text style={s.sec}>Latest notices</Text>
        {notices.slice(0, 5).map((n) => (
          <View key={n.id} style={s.notice}>
            <Text style={s.nt}>{n.title}</Text>
            <Text style={s.nb} numberOfLines={3}>{n.body}</Text>
          </View>
        ))}
        {notices.length === 0 && <Text style={s.muted}>No notices yet.</Text>}
      </ScrollView>
      <View style={s.panicWrap}>
        <TouchableOpacity style={s.panic} onPress={() => setScreen({ kind: "panic" })}>
          <Text style={s.panicT}>PANIC</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", paddingTop: 60, paddingHorizontal: 16 },
  h: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginBottom: 16 },
  hello: { color: "#F5A623", fontSize: 22, fontWeight: "700" },
  lo: { color: "#fff", fontSize: 14 },
  alert: { backgroundColor: "#F5A623", padding: 16, borderRadius: 12, marginBottom: 16 },
  alertT: { color: "#0F2A44", fontWeight: "700", fontSize: 16 },
  actions: { marginBottom: 24 },
  actionBtn: { backgroundColor: "rgba(255,255,255,0.1)", paddingVertical: 16, borderRadius: 12, alignItems: "center" },
  actionT: { color: "#fff", fontSize: 16, fontWeight: "600" },
  sec: { color: "#fff", fontSize: 16, fontWeight: "600", marginBottom: 12 },
  notice: { backgroundColor: "rgba(255,255,255,0.1)", padding: 12, borderRadius: 8, marginBottom: 8 },
  nt: { color: "#F5A623", fontSize: 14, fontWeight: "600" },
  nb: { color: "#fff", fontSize: 13, marginTop: 4 },
  muted: { color: "#94a3b8", textAlign: "center", marginTop: 20 },
  panicWrap: { paddingVertical: 24 },
  panic: { backgroundColor: "#DC2626", paddingVertical: 28, borderRadius: 100, alignItems: "center" },
  panicT: { color: "#fff", fontSize: 26, fontWeight: "900", letterSpacing: 2 }
});
EOF

# ── CreatePassScreen (unchanged) ──
cat > apps/mobile-resident/src/screens/CreatePassScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert, ScrollView, Linking } from "react-native";
import { api } from "../api";

export default function CreatePassScreen({ onBack }: { onBack: () => void }) {
  const [me, setMe] = useState<any>(null);
  const [guestName, setGuestName] = useState("");
  const [guestPhone, setGuestPhone] = useState("");
  const [purpose, setPurpose] = useState("");
  const [hoursValid, setHoursValid] = useState("4");
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState<any>(null);

  useEffect(() => { api("/me").then(setMe).catch(() => {}); }, []);

  async function submit() {
    const unitId = me?.household?.[0]?.unit?.id;
    if (!unitId) { Alert.alert("No unit", "Your account has no unit."); return; }
    if (!guestName) { Alert.alert("Missing", "Guest name required."); return; }
    const hours = parseInt(hoursValid || "4", 10);
    const now = Date.now();
    setBusy(true);
    try {
      const res = await api<any>("/passes", {
        method: "POST",
        body: JSON.stringify({
          unitId, guestName,
          guestPhone: guestPhone || undefined,
          purpose: purpose || undefined,
          validFrom: new Date(now).toISOString(),
          validTo: new Date(now + hours * 3600_000).toISOString()
        })
      });
      setResult(res);
    } catch (e) { Alert.alert("Error", (e as Error).message); }
    setBusy(false);
  }

  if (result) {
    return (
      <ScrollView style={s.c}>
        <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
        <Text style={s.t}>Pass created</Text>
        <View style={s.card}>
          <Text style={s.cardLbl}>Guest</Text>
          <Text style={s.cardVal}>{result.guestName}</Text>
          <Text style={s.cardLbl}>Code</Text>
          <Text style={[s.cardVal, { fontSize: 32, letterSpacing: 6, fontWeight: "800" }]}>{result.code}</Text>
          <Text style={s.cardLbl}>Valid until</Text>
          <Text style={s.cardVal}>{new Date(result.validTo).toLocaleString()}</Text>
        </View>
        <TouchableOpacity style={s.b} onPress={() => Linking.openURL(result.whatsappUrl)}>
          <Text style={s.bt}>Share via WhatsApp</Text>
        </TouchableOpacity>
      </ScrollView>
    );
  }

  return (
    <ScrollView style={s.c}>
      <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Back</Text></TouchableOpacity>
      <Text style={s.t}>New guest pass</Text>
      <Text style={s.label}>Guest name</Text>
      <TextInput value={guestName} onChangeText={setGuestName} style={s.i} />
      <Text style={s.label}>Phone (optional)</Text>
      <TextInput value={guestPhone} onChangeText={setGuestPhone} keyboardType="phone-pad" style={s.i} />
      <Text style={s.label}>Purpose (optional)</Text>
      <TextInput value={purpose} onChangeText={setPurpose} style={s.i} />
      <Text style={s.label}>Valid for (hours)</Text>
      <TextInput value={hoursValid} onChangeText={setHoursValid} keyboardType="number-pad" style={s.i} />
      <TouchableOpacity style={s.b} onPress={submit} disabled={busy}>
        <Text style={s.bt}>{busy ? "…" : "Create pass"}</Text>
      </TouchableOpacity>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 16, paddingTop: 60 },
  back: { marginBottom: 16 }, backT: { color: "#F5A623", fontSize: 16 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", marginBottom: 24 },
  label: { color: "#cbd5e1", fontSize: 14, marginTop: 12, marginBottom: 4 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 14, fontSize: 16, borderRadius: 8 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12, alignItems: "center", marginTop: 24 },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700" },
  card: { backgroundColor: "#fff", borderRadius: 12, padding: 24, marginBottom: 16 },
  cardLbl: { color: "#64748b", fontSize: 12, marginTop: 8 },
  cardVal: { color: "#0F2A44", fontSize: 18, fontWeight: "600" }
});
EOF

# ── ApproveWalkinScreen (unchanged) ──
cat > apps/mobile-resident/src/screens/ApproveWalkinScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TouchableOpacity, StyleSheet, Image, Alert } from "react-native";
import { api } from "../api";
import type { VisitPendingEvent } from "../lib/websocket";

export default function ApproveWalkinScreen({ visit, onBack }: { visit: VisitPendingEvent; onBack: () => void }) {
  const [busy, setBusy] = useState(false);
  async function decide(action: "approve" | "deny") {
    setBusy(true);
    try {
      await api(`/visits/${visit.visitId}/${action}`, { method: "POST", body: "{}" });
      onBack();
    } catch (e) { Alert.alert("Error", (e as Error).message); }
    setBusy(false);
  }
  return (
    <View style={s.c}>
      <Text style={s.t}>Visitor at gate</Text>
      {visit.photoUrl && <Image source={{ uri: visit.photoUrl }} style={s.photo} />}
      <Text style={s.name}>{visit.visitorName}</Text>
      {visit.purpose && <Text style={s.meta}>{visit.purpose}</Text>}
      <View style={s.actions}>
        <TouchableOpacity style={[s.btn, s.approve]} onPress={() => decide("approve")} disabled={busy}>
          <Text style={s.btnT}>Approve</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.btn, s.deny]} onPress={() => decide("deny")} disabled={busy}>
          <Text style={s.btnT}>Deny</Text>
        </TouchableOpacity>
      </View>
      <TouchableOpacity onPress={onBack} style={s.cancel}><Text style={s.cancelT}>Later</Text></TouchableOpacity>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 24, paddingTop: 80 },
  t: { color: "#fff", fontSize: 24, fontWeight: "700", textAlign: "center", marginBottom: 32 },
  photo: { width: 160, height: 160, borderRadius: 80, alignSelf: "center", marginBottom: 16 },
  name: { color: "#F5A623", fontSize: 22, fontWeight: "700", textAlign: "center" },
  meta: { color: "#cbd5e1", fontSize: 16, textAlign: "center", marginTop: 8 },
  actions: { flex: 1, justifyContent: "center", gap: 16 },
  btn: { paddingVertical: 28, borderRadius: 16, alignItems: "center" },
  approve: { backgroundColor: "#16A34A" },
  deny: { backgroundColor: "#DC2626" },
  btnT: { color: "#fff", fontSize: 24, fontWeight: "800" },
  cancel: { paddingVertical: 16, alignItems: "center" },
  cancelT: { color: "#94a3b8", fontSize: 16 }
});
EOF

# ── PanicScreen: LIVE status timeline ──
cat > apps/mobile-resident/src/screens/PanicScreen.tsx <<'EOF'
import { useState, useEffect, useRef } from "react";
import { View, Text, TouchableOpacity, StyleSheet, Alert, ScrollView } from "react-native";
import { api } from "../api";
import { subscribeAlarmEvents, type AlarmStatusEvent } from "../lib/websocket";

type Stage = "choose" | "sending" | "waiting";

interface TimelineEntry {
  eventType: string;
  actorName: string | null;
  createdAt: string;
}

export default function PanicScreen({ unitId, onBack }: { unitId?: string; onBack: () => void }) {
  const [stage, setStage] = useState<Stage>("choose");
  const [alarm, setAlarm] = useState<any>(null);
  const [timeline, setTimeline] = useState<TimelineEntry[]>([]);
  const [socket, setSocket] = useState<any>(null);

  useEffect(() => {
    if (stage !== "waiting" || !alarm) return;
    let mounted = true;
    subscribeAlarmEvents({
      onAlarmUpdate: (ev: AlarmStatusEvent) => {
        if (!mounted || ev.alarmId !== alarm.id) return;
        setTimeline((t) => [...t, { eventType: ev.eventType, actorName: ev.actorName ?? null, createdAt: ev.createdAt }]);
      }
    }).then((s) => { if (mounted && s) setSocket(s); });
    return () => { mounted = false; socket?.disconnect(); };
  }, [stage, alarm]);

  async function trigger(type: "SECURITY" | "FIRE" | "MEDICAL" | "OTHER") {
    if (!unitId) { Alert.alert("No unit", "Cannot raise alarm — no unit found."); return; }
    setStage("sending");
    try {
      const res = await api<any>("/alarms", {
        method: "POST", body: JSON.stringify({ unitId, type })
      });
      setAlarm(res);
      setStage("waiting");
    } catch (e) {
      Alert.alert("Error", (e as Error).message);
      setStage("choose");
    }
  }

  if (stage === "waiting" && alarm) {
    return (
      <ScrollView style={s.waiting}>
        <Text style={s.waitingT}>Alarm sent</Text>
        <Text style={s.waitingSub}>{alarm.type}</Text>
        <View style={s.timeline}>
          <TimelineRow type="Triggered" at={alarm.createdAt} done />
          {timeline.map((t, i) => (
            <TimelineRow key={i} type={prettyEvent(t.eventType)} actor={t.actorName} at={t.createdAt} done />
          ))}
          {timeline[timeline.length - 1]?.eventType !== "RESOLVED" && (
            <TimelineRow type="Waiting for guard" pending />
          )}
        </View>
        <TouchableOpacity style={s.cancel} onPress={onBack}>
          <Text style={s.cancelT}>Close</Text>
        </TouchableOpacity>
      </ScrollView>
    );
  }

  return (
    <View style={s.c}>
      <TouchableOpacity onPress={onBack} style={s.back}><Text style={s.backT}>← Cancel</Text></TouchableOpacity>
      <Text style={s.t}>Raise alarm</Text>
      <Text style={s.sub}>Choose type — guards will be alerted immediately.</Text>
      <View style={s.actions}>
        <TouchableOpacity style={[s.type, { backgroundColor: "#7F1D1D" }]} onPress={() => trigger("SECURITY")}>
          <Text style={s.typeT}>Security</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.type, { backgroundColor: "#B91C1C" }]} onPress={() => trigger("FIRE")}>
          <Text style={s.typeT}>Fire</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.type, { backgroundColor: "#991B1B" }]} onPress={() => trigger("MEDICAL")}>
          <Text style={s.typeT}>Medical</Text>
        </TouchableOpacity>
        <TouchableOpacity style={[s.type, { backgroundColor: "#7F1D1D" }]} onPress={() => trigger("OTHER")}>
          <Text style={s.typeT}>Other</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

function prettyEvent(t: string): string {
  switch (t) {
    case "ACKNOWLEDGED": return "Guard acknowledged";
    case "ON_THE_WAY": return "Guard on the way";
    case "ARRIVED": return "Guard arrived";
    case "RESOLVED": return "Resolved";
    default: return t;
  }
}

function TimelineRow({ type, at, actor, done, pending }: { type: string; at?: string; actor?: string | null; done?: boolean; pending?: boolean }) {
  return (
    <View style={s.row}>
      <View style={[s.dot, done && s.dotDone, pending && s.dotPending]} />
      <View style={{ flex: 1 }}>
        <Text style={[s.rowT, pending && { color: "#94a3b8" }]}>{type}</Text>
        {actor && <Text style={s.rowActor}>{actor}</Text>}
        {at && <Text style={s.rowAt}>{new Date(at).toLocaleTimeString()}</Text>}
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#DC2626", padding: 24, paddingTop: 80 },
  waiting: { flex: 1, backgroundColor: "#0F2A44", padding: 24, paddingTop: 80 },
  waitingT: { color: "#fff", fontSize: 32, fontWeight: "900", marginBottom: 4 },
  waitingSub: { color: "#F5A623", fontSize: 18, marginBottom: 32 },
  timeline: { flex: 1, gap: 16 },
  row: { flexDirection: "row", alignItems: "flex-start", gap: 12 },
  dot: { width: 16, height: 16, borderRadius: 8, marginTop: 4, backgroundColor: "#1e293b" },
  dotDone: { backgroundColor: "#16A34A" },
  dotPending: { backgroundColor: "#F5A623" },
  rowT: { color: "#fff", fontSize: 16, fontWeight: "600" },
  rowActor: { color: "#cbd5e1", fontSize: 14, marginTop: 2 },
  rowAt: { color: "#64748b", fontSize: 12, marginTop: 2 },
  back: { paddingVertical: 12 }, backT: { color: "#fff", fontSize: 16 },
  t: { color: "#fff", fontSize: 32, fontWeight: "900", marginBottom: 8 },
  sub: { color: "#fee2e2", fontSize: 16, marginBottom: 32 },
  actions: { flex: 1, justifyContent: "center", gap: 12 },
  type: { paddingVertical: 28, borderRadius: 16, alignItems: "center" },
  typeT: { color: "#fff", fontSize: 22, fontWeight: "800" },
  cancel: { paddingVertical: 16, alignItems: "center" },
  cancelT: { color: "#94a3b8", fontSize: 16 }
});
EOF

cat > apps/mobile-resident/App.tsx <<'EOF'
import { useState, useEffect } from "react";
import { StatusBar } from "expo-status-bar";
import { getToken, setTokens } from "./src/api";
import LoginScreen from "./src/screens/LoginScreen";
import HomeScreen from "./src/screens/HomeScreen";

export default function App() {
  const [authed, setAuthed] = useState<boolean | null>(null);
  useEffect(() => { getToken().then((t) => setAuthed(!!t)); }, []);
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
echo "✅ m12.sh (polished) applied."
echo "   Adds: panic live status timeline, Expo push registration."
