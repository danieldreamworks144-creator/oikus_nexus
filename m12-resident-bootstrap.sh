#!/usr/bin/env bash
# =============================================================
# OikusNexus — m12-resident-bootstrap.sh
# Expo resident app (working scaffold)
# Run from oikusnexus/ root.
# =============================================================
set -euo pipefail

[ -d "apps/api" ] || { echo "Run from oikusnexus/ root"; exit 1; }

echo "→ M12: resident mobile scaffold"
mkdir -p apps/mobile-resident/src/screens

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
    "react": "18.2.0",
    "react-native": "0.74.5"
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
    "splash": { "backgroundColor": "#0F2A44" }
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

cat > apps/mobile-resident/src/screens/LoginScreen.tsx <<'EOF'
import { useState } from "react";
import { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from "react-native";
import { api, setToken } from "../api";

export default function LoginScreen({ onLoggedIn }: { onLoggedIn: () => void }) {
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [stage, setStage] = useState<"phone" | "code">("phone");

  async function requestOtp() {
    try {
      await api("/auth/otp/request", { method: "POST", body: JSON.stringify({ phone }) });
      setStage("code");
    } catch (e) { Alert.alert("Error", (e as Error).message); }
  }
  async function verify() {
    try {
      const res = await api<{ accessToken: string }>("/auth/otp/verify", {
        method: "POST", body: JSON.stringify({ phone, code })
      });
      await setToken(res.accessToken);
      onLoggedIn();
    } catch (e) { Alert.alert("Error", (e as Error).message); }
  }

  return (
    <View style={s.c}>
      <Text style={s.t}>OikusNexus</Text>
      {stage === "phone" ? (
        <>
          <TextInput placeholder="+234..." value={phone} onChangeText={setPhone}
                     keyboardType="phone-pad" style={s.i} placeholderTextColor="#999" />
          <TouchableOpacity style={s.b} onPress={requestOtp}><Text style={s.bt}>Send code</Text></TouchableOpacity>
        </>
      ) : (
        <>
          <TextInput placeholder="6-digit code" value={code} onChangeText={setCode}
                     keyboardType="number-pad" maxLength={6} style={s.i} placeholderTextColor="#999" />
          <TouchableOpacity style={s.b} onPress={verify}><Text style={s.bt}>Sign in</Text></TouchableOpacity>
        </>
      )}
    </View>
  );
}
const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", padding: 24, justifyContent: "center" },
  t: { color: "#F5A623", fontSize: 32, fontWeight: "800", marginBottom: 32 },
  i: { backgroundColor: "#fff", color: "#0F2A44", padding: 16, fontSize: 18, borderRadius: 8, marginBottom: 16 },
  b: { backgroundColor: "#F5A623", padding: 18, borderRadius: 12 },
  bt: { color: "#0F2A44", fontSize: 18, fontWeight: "700", textAlign: "center" }
});
EOF

cat > apps/mobile-resident/src/screens/HomeScreen.tsx <<'EOF'
import { useState, useEffect } from "react";
import { View, Text, TouchableOpacity, StyleSheet, ScrollView } from "react-native";
import { api } from "../api";

export default function HomeScreen({ onLogout }: { onLogout: () => void }) {
  const [me, setMe] = useState<any>(null);
  const [notices, setNotices] = useState<any[]>([]);
  const [panicArmed, setPanicArmed] = useState(false);

  useEffect(() => {
    api("/me").then(setMe).catch(() => {});
    api<any[]>("/notices").then(setNotices).catch(() => {});
  }, []);

  async function triggerPanic() {
    if (!me || !me.household?.[0]) return;
    try {
      await api("/alarms", {
        method: "POST",
        body: JSON.stringify({ unitId: me.household[0].unit.id, type: "SECURITY" })
      });
      setPanicArmed(false);
    } catch (e) { alert((e as Error).message); }
  }

  return (
    <View style={s.c}>
      <View style={s.h}>
        <Text style={s.hello}>Hi {me?.name ?? "…"}</Text>
        <TouchableOpacity onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>
      </View>
      <ScrollView style={{ flex: 1 }}>
        <Text style={s.sec}>Latest notices</Text>
        {notices.slice(0, 3).map((n) => (
          <View key={n.id} style={s.notice}>
            <Text style={s.nt}>{n.title}</Text>
            <Text style={s.nb}>{n.body}</Text>
          </View>
        ))}
      </ScrollView>
      <View style={s.panicWrap}>
        {panicArmed ? (
          <TouchableOpacity style={s.panicConfirm} onPress={triggerPanic}>
            <Text style={s.panicT}>TAP AGAIN TO SEND</Text>
          </TouchableOpacity>
        ) : (
          <TouchableOpacity style={s.panic} onPress={() => setPanicArmed(true)}>
            <Text style={s.panicT}>PANIC</Text>
          </TouchableOpacity>
        )}
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  c: { flex: 1, backgroundColor: "#0F2A44", paddingTop: 60, paddingHorizontal: 16 },
  h: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginBottom: 24 },
  hello: { color: "#F5A623", fontSize: 22, fontWeight: "700" },
  lo: { color: "#fff", fontSize: 14 },
  sec: { color: "#fff", fontSize: 16, fontWeight: "600", marginBottom: 12 },
  notice: { backgroundColor: "rgba(255,255,255,0.1)", padding: 12, borderRadius: 8, marginBottom: 8 },
  nt: { color: "#F5A623", fontSize: 14, fontWeight: "600" },
  nb: { color: "#fff", fontSize: 13, marginTop: 4 },
  panicWrap: { paddingBottom: 40, paddingTop: 16 },
  panic: { backgroundColor: "#DC2626", paddingVertical: 32, borderRadius: 100, alignItems: "center" },
  panicConfirm: { backgroundColor: "#991B1B", paddingVertical: 32, borderRadius: 100, alignItems: "center" },
  panicT: { color: "#fff", fontSize: 28, fontWeight: "900", letterSpacing: 2 }
});
EOF

cat > apps/mobile-resident/App.tsx <<'EOF'
import { useState, useEffect } from "react";
import { StatusBar } from "expo-status-bar";
import { getToken, setToken } from "./src/api";
import LoginScreen from "./src/screens/LoginScreen";
import HomeScreen from "./src/screens/HomeScreen";

export default function App() {
  const [authed, setAuthed] = useState<boolean | null>(null);
  useEffect(() => { getToken().then((t) => setAuthed(!!t)); }, []);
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
echo "✅ Resident app scaffold written."
echo ""
echo "Next:"
echo "  pnpm install"
echo "  cd apps/mobile-resident"
echo "  EXPO_PUBLIC_API_URL=http://YOUR_LAN_IP:4000/api/v1 npx expo start"
