#!/usr/bin/env bash
# Nexus Command estate viewer. Apply after other enabled overlays.
set -euo pipefail
target=${1:-.}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
base64 --decode <<'NEXUS_ESTATE_3D_ARCHIVE' | tar -xzf - -C "$scratch"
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
NEXUS_ESTATE_3D_ARCHIVE
bash "$scratch/apply.sh" "$target"
mkdir -p "$target/docs/estate-3d"
cp -R "$scratch/README.md" "$target/docs/estate-3d/"
printf '%s\n' 'Estate 3D applied. See docs/estate-3d/README.md for staging.'

# M23: incident refresh and event replay
replay=$(mktemp -d)
base64 --decode <<'REPLAY' | tar -xz -C "$replay"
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
REPLAY
node "$replay/apply.cjs" "$target"
rm -rf -- "$replay"

# M24: guard response
response=$(mktemp -d)
base64 --decode <<'RESPONSE' | tar -xz -C "$response"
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
RESPONSE
node "$response/apply.cjs" "$target"
rm -rf -- "$response"

# M25: daily brief
brief=$(mktemp -d)
base64 --decode <<'BRIEF' | tar -xz -C "$brief"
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
BRIEF
node "$brief/apply.cjs" "$target"
rm -rf -- "$brief"

# M26: queue
queue=$(mktemp -d)
base64 --decode <<'QUEUE' | tar -xz -C "$queue"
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
QUEUE
node "$queue/apply.cjs" "$target"
rm -rf -- "$queue"

# M27: threads
threads=$(mktemp -d)
base64 --decode <<'THREADS' | tar -xz -C "$threads"
H4sIAAAAAAAAA+1Y4W7jNhLe33kKRgfEEiLLTnaze4gt54q0Be5uuw027f3ZLlpaomw2MqmSlBND
EXBP01fo/3uUe5KbISVZdrLtn9sDDvBgsUtTJGc4883Mx6VFkW+i5Gf94vPJGOT1q1fw78XZ+Oys
96+V8zcXb16cXbw8g/k3L89fvhifvRq/Pn9Bxp/Rpk5Kbagi5EUiU/YwpAsmzLPr/uj7/6kkUmhD
Mh0r9kvJFfMHmR4EYcpVXCiZMK0jqhbrD+cfTwcjWhR6RNMVFzgcJXK1KgU3m9EgzHjOYth1OijA
R5HRD4PJUc4M0XGmI8Vo+jWsuN2IxMel4aA02Z8HweQoK0ViuBREl3OfhvOg4pl/rCMukrxMmfZp
EJilkvfkK6Wk8gfXrVaCmsiK6xU1yfKSDE5pMNExaitymjA4zQ/i2Tyoj/aOHPBVIZUh3y3RMJIp
uRoEQXVkbWg/3vKUzakahM+sJl40cj+9yQ9ibwNcyh1EiPPuBzAIFtyAuYPwp272l5KpTagZVcny
Y1xqdmuoYb7nBeGHggvB0lCKfHNjh70FGc01QyXNQWuu+Ry8X0ht9FWUUkMj8LFhyi/imX/sznp8
PD4uIjf+wgQnJx+KiJZmKVUk6IqFRTSX6eZj9LPkwveIF0RGvpX3TF1Tzfxg6zxrdmQUX/l7a4Ke
Ub07/9RziJOqb+qKFr6PEwGJZ8S3HnIy1cxBI8mp1u/AythTshQpS8lcqpQpUgxfkvlieL/khhFd
QNSHm+G5NzsinUy5KEpDzKaA7c7bHqGK02FO5yyPvVs7R6xNBLSZJdcWW15f8f0wK/O81duaUYAy
YtG2lDl86E7rDiHzDbEOJkYWPCFSkT8ZuvDImuYliyvrzhr0Xi+pWMAEi2fOSh/SCHKPmcguDerR
zrWs9bOd2yVLltzN5QMYjiOWxpUL+N75W1htdTQ7UAtx3zqP5JvpyGnr6a8a2J2cTAtwR47OBXiW
2pth0F2McVSTf/3WrY5yJhZmWRObs1wsnJLpqJjV3eHTURP4rb52/9U+XJ6CqwexDu7kinjfC/hl
1Xnkkng37Y/6B9HfOB3NS2NA9yAk//Uz96abisIxTng0h0CNZraAQNG8VwDq3aqp4VN9BN8SWWy6
Tz/+CIUXMQYl2h1p629oy3FvAjY/qf/bz5+vx/xB/794/eZJ/z8fvzn0//+FeNBWoMxxuJY3OWo6
WdX2mhAGX2UZZCOO3rOsbtofgCbpb6AFDxn252+AMdikd+v+Msr5HMgCh7VYowhWhLjCwn9Z8fRS
Qx8Riwm2nnbsmtJlhYBu5upJAgoNZl078+HjZEn1N1Kxy7mE6kNFPTliD9aalGW0zIHVtNTCgdwH
hXVPa40dv+lWsmAiNHKxyNmTTgvdGIwOF7L35Qxm10xpOD1ULFNM91v4GDO464MabIE2b7YLpuiF
RwH9ZObj33BYqmhmQpZys08F5qXehPd050NHARol1vVhRnm+v1tIiKKmm935bqdmIgVXxC66++cW
1Cxjr8fzbLEeeadMYDp8//6vQMYKKQA8Pk+DU2+E1IszDdEmHXR8ZGEVlnKkYejpQDFTKoFsgSBH
zPmaxUaVbOL0JrFg9+QL6LXmWgoD3SUHMmPZBVhsnM8meN3mMoQAxKxXZz4afepdYcxi79SGrtJ8
IWh+mURuECYU2t2lJ+RQG4CQVwOTWTLhr8FQMBLtCVDROqgD24OiBPuVz3rfrfo+5n0WwHJrjbsf
sRe3l7OOnSQRxTv5AWCV1IgrswythS2W0Dsf8QyqobJvEYxx8oPWiU3UoqRUCnwP1M7CpyFl8NOB
ru/mvS3O24gqH0c9ZwJWOqcatbEqCcWV6GPr3bBaMcjR9NK7+fb2Oy+02fu322/fRS6xeLbxKzvZ
N6tunUMQ5Vtd7wEywOXLec71EliHkUCeGGHIJlhE3gESGlSBAQUwI0KNWyFSIjM7NK6LwZFNMvoi
nonTM6ewboIXVO6W17LMUwKZgTDPuFo57bAKXB2R9+4IMmcZYANjqTboOgK43w83Hp9xgFS+qfZd
7GJufezyClbDnwYb05Sv+/zSEcshJJ0BTttS2ZeWyk4dfXCsFYocRe4ZVwiWmqRcU2BG8BsrRd0/
M4PkGWq24nMgp8SwBzMUdL0hyF1VzgUwXOCFcPO7uLJYdRWwSdLJNtVaULQoqeuZ1X7lXecSG4gU
iGDrQO/S+wffBs2rO/YDN7G7gDLuXb67LpJ5nUPghxfjHsl2biAVVrNnCKedrzsSWdkw9dZRKB8G
ltn53romT05Ojrsds7eSYhRb8//9z1+3693y5t3imGwcx2O7753sYNp/Q0Sf2I00VsUz64g7tokr
ZdlfHxDtswbfOI0rvNkUUkyKxQzW915vcKdm3pJtrJ5fYqlXUdc43VstAVfc2iSFhAT/9PXByrvh
PcBQE6vYBaVQbHivaOGhSkxq67/pCAyfOfzvBzPL2QNZUDQbh81um/ktkHcx+/hoi3Ucn9W7eFxI
m8fDs6Ce3Si25rLUrZf7qMKnIiRF+/BA/gEOwZnf1XrcRqRhEs9rP0Xt7yB3PqH52cN3IvmpdNur
VfWsrTzPKXIetyMoSys46bacr7ixD7qKRRCnNVSdLx33gWa5ljxt+gak61HvzXhjq53VsnHlFsDq
6q17cE2xVFDAw+/dap7L5I40z+Inz/Lz7oFrewA++B7euoypLsbjvQep7QifeO7uvD13IWsrml4B
NF2jaR6XI1CAefB3xgpSKL6GiwEpNFC8IDnhtQxdo+M0rbNton4iog1QHh8b3Oy0tWf/d2LhCq01
sM3ic7Iy+H8T1pVX3q1rF1BgoGLeuPbnYrJbMsEBGHDbBywGIOkaMNRP33MHOchBDnKQgxzkIAc5
yEEOcpCDHOQgBzlIX/4DJBxLLwAoAAA=
THREADS
node "$threads/apply.cjs" "$target"
rm -rf -- "$threads"

# M28: contacts
contacts=$(mktemp -d)
base64 --decode <<'CONTACTS' | tar -xz -C "$contacts"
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
gVgAKAAA
CONTACTS
node "$contacts/apply.cjs" "$target"
rm -rf -- "$contacts"

# M29: actions
actions=$(mktemp -d)
base64 --decode <<'ACTIONS' | tar -xz -C "$actions"
H4sIAAAAAAAAA+1W627bNhTO7zwFwx+xhMh23KbJYFvKhjTDMmxp4TQdhrQoaJGKucqkRlJ2DEfA
nmavsP97lD3JDnXzZck6DGuLAfpgwKJ4dO7nI0mSxItO+JPe+Xg4BBwfHcH/s95hr7f2n6N39OzJ
Tu/Z0x68PwHswJvD4+MddPgRfaqRakMUQjuhpOyuTW6ZMA/KfWj/f4pQCm1QpH3Ffk65Yk4r0i3X
o1z5iZIh07pD1O3s5snbg1aXJInuEjrlwj52uQg5hXy0pyTptryIx8yHDw9aCaSpY/Rda7AbM4O0
H+mOYoR+DRJXCxE6VtRrpSb6ouUOdnnk7OkOaItTyrTT4tNEKoMuSvVfhYaDlyhSctpy3eUueuSD
MykMCU0leX+/ITSst9+zhf+X7SVlhvAY7e+jYQBmzETJOTpXSiqndS3YXcJCwyiqgkY2SOs9hGej
S2ISskdc8f4uJIQ73a33ePBGPBzTytCmv976unjqcOr7vmZx4XcZ10rBVj481Bpuu2c3lrW2DIHG
9SVMjkl1/apYZihMlQIl/pLZ5J2mgrKIC0b75cZpLalYpJie+EvH9QPNzIjNuAbLzswPZgc9N+sG
bwRaw3YNIfvQWnPFDdvsLQ1b2S7shTJZ1Fvv3kF7CjJl0Mtbsebt6uXd+9AOqPvck/px8ECw/7mN
D/D/05Ojky3+Pz48Pmn4/1MAp5qhMOYQFgYmLkhnCS9HLPLg7wpGlWUlUQGHh+tiJOHV1pfdmI/h
VOCwbRYJQy+VTIAbOO1ro7i4HRRDX60qLqjWJRX0LRPMJLDLYBco11oB9iBpDGdUKvIe3SZRB2x4
hXKv1OqV2rJ+7oU9Mopz7mac6oU3J9y89avgnIjEmrneTU5XXgRUtraJsetpJij46BdZKeUHlc6E
mImP68NQd/EBE7ZbrkcXZxIyJeCtw6n9Ag6ukjR9H4/Or1589/r8OXYVM6kSaJggJeEMxYUMDkZM
y3gG5P37b2jEptI+5uk2E4ZkwgSKuTYd9KNMUUgEEDKPY2DVGWfzXMbwKYuBe9GYxXLeGXaToPBi
r8zU/X35sAdHRW4VjsUbfHn+A/bw9eXz89G70fnrC1i+XZ2VhaDr7iJUeT5OjYHShDHR+hII1seW
9pW1jZEUZzEP3/vLqiwQWP6AjEThhIXvc2djyDfks9A+7BYqgzrPcAQbf5U96+Lppov9VUrhK6KB
8lddkybU1tP2AsrrUBS1UyciL39ZikEplNtcL9X+/t6cCwq5BKcirqYO/p4o6z/Xq6uBKut2ii4M
mtuaxIzM2GbZEBHUVk1IA+WBb+wOox3srjux5aZvVMoGtoEd++TmMkYt8qjKRI1ZJBXziZVCMJHD
x4YwCxy8eYl7rHW9ZUigUH0sZFsb0I6zwrRNUmEPbgTQQ5ze35frwlTdV+7STpaDX9lMwSXEjnY4
IeIWQkZVPxSf2jgMF6mNG7uDIhvZWoQakkn/WYB2Or3llJmJpH388qtXZ99gbyzpov/t1YvLTiHH
o4WzLL+0Jc/ctfByY6voimUdnBXfuCvia1G2BqO41FL2vVMss5CYcFKm40ymMUW2B8qv8iYpErPK
y8acFLarXEHxIQJEbgkXkK08TXDdInG8WG43T85cRfcUJAbS8KuGmPLZ+gSPpYIRBkqyo0xR0n6K
dAJXx/ai/QQHYKe84A2DmrhIzJTBQbGRWbr5t8ywxQLDbtAHi5U2yjUZx9ADS0vo2YbXt21BZgtk
oDDt+QRuhqsI7tpHKLHerwxX503ND1mQ6zzFZzbhNrWFK3/88ivuV3ywQTunGI4KZUreBRbKGaHi
AJzVQdjaQKrWnM2d1FMcXOfWdV7fmkZgUmDWFh2UzwyVsG8bBYJPbAchgm5ToiiSCiXpGDgFXgmU
1yCn+l007EJNA7gJf+5rRoMGDRo0aNCgQYMGDRo0aNCgQYMGDRo0aNDgE+JPMkvSsgAoAAA=
ACTIONS
node "$actions/apply.cjs" "$target"
rm -rf -- "$actions"

# M30: alerts
alerts=$(mktemp -d)
base64 --decode <<'ALERTS' | tar -xz -C "$alerts"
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
jna0ox3taEc7+snRPwFR0CQ/ACgAAA==
ALERTS
node "$alerts/apply.cjs" "$target"
rm -rf -- "$alerts"

# M31: sponsors
sponsors=$(mktemp -d)
base64 --decode <<'SPONSORS' | tar -xz -C "$sponsors"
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
SPONSORS
node "$sponsors/apply.cjs" "$target"
rm -rf -- "$sponsors"

# M91 Estate command centre, includes M90
cat > "$target/apps/admin/app/overview/page.tsx" <<'ADMIN91'
"use client";
import { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import Sidebar from "@/components/Sidebar";
import { api, errorMessage } from "@/lib/api";
import { isLoggedIn } from "@/lib/auth";

type IconName = "users" | "shield" | "bell" | "door" | "leaf" | "arrow" | "refresh" | "chevron";
const icons: Record<IconName, string> = {
  users: "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m20 0v-2a4 4 0 0 0-3-3.87M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0zm3-4a4 4 0 0 1 0 8",
  shield: "M12 22S4 18 4 11V5l8-3 8 3v6c0 7-8 11-8 11zm-3-11 2 2 4-4",
  bell: "M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9m-8 12a2 2 0 0 0 4 0",
  door: "M3 21h18M6 21V5a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v16m-4-9h.01",
  leaf: "M20 4c-9 0-14 4-14 9a5 5 0 0 0 5 5c5 0 9-5 9-14zM4 20l8-8",
  arrow: "M4 12h15m-6-6 6 6-6 6",
  refresh: "M20 11a8 8 0 1 0-2 6m2-12v6h-6",
  chevron: "m9 5 7 7-7 7"
};
function Icon({ name }: { name: IconName }) {
  return <svg aria-hidden="true" viewBox="0 0 24 24" width="21" height="21" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round"><path d={icons[name]} /></svg>;
}

interface GateVisit {
  id: string;
  visitorName: string;
  approvalStatus: "PENDING" | "APPROVED" | "DENIED" | "NO_RESPONSE";
  checkInAt: string;
  enteredAt?: string | null;
  checkOutAt?: string | null;
}
type Alarm90={id:string;type:string;status:string;createdAt:string;escalatedAt?:string};
interface Overview {
  inside: number;
  openIncidents: number;
  unresolvedAlarms: number;
  recent: GateVisit[];
}

function visitStatus(r: GateVisit) {
  if (r.checkOutAt) return { label: "Checked out", tone: "quiet" };
  if (r.enteredAt) return { label: "Inside", tone: "green" };
  const statuses = {
    APPROVED: { label: "Approved", tone: "green" },
    PENDING: { label: "Pending", tone: "amber" },
    DENIED: { label: "Denied", tone: "red" },
    NO_RESPONSE: { label: "No response", tone: "quiet" }
  };
  return statuses[r.approvalStatus] ?? { label: "Unknown", tone: "quiet" };
}

type Summary={paid:string;outstanding:string;units:number;linked:number;repairs:number};
type Coverage={available:number;busy:number;now:number};
function money(k:string){
 const v=k.padStart(3,"0");
 return "₦"+v.slice(0,-2).replace(/\B(?=(\d{3})+(?!\d))/g,",")+"."+v.slice(-2);
}

export default function OverviewPage() {
  const router = useRouter();
  const [data, setData] = useState<Overview | null>(null);
  const [err, setErr] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [request, setRequest] = useState(0);
  const [summary,S]=useState<Summary|null|undefined>();
  const [sync90,sync]=useState("");
  const [auto90,auto]=useState(true);
  const [alarms90,alarmsSet]=useState<Alarm90[]|null>();
  useEffect(()=>{
   if(!auto90)return;
   const refresh=()=>{if(!document.hidden)setRequest(n=>n+1)};
   const id=setInterval(refresh,30000);document.addEventListener("visibilitychange",refresh);
   return ()=>{clearInterval(id);document.removeEventListener("visibilitychange",refresh)}
  },[auto90]);
  const [coverage,C]=useState<Coverage|null|undefined>();
  useEffect(()=>{
    if(!isLoggedIn())return;
    const ac=new AbortController(),signal=ac.signal;
    const timeout=setTimeout(()=>{ac.abort();S(null);C(null)},20000);
    const settled=()=>{if(++done===2)clearTimeout(timeout)};let done=0;
    api<Summary>("/me/estate-summary",{signal}).then(x=>{if(!signal.aborted)S(x)}).catch(()=>{if(!signal.aborted)S(null)}).finally(settled);
    api<Coverage>("/guard-position/availability",{signal}).then(x=>{if(!signal.aborted)C(x)}).catch(()=>{if(!signal.aborted)C(null)}).finally(settled);
    return ()=>{clearTimeout(timeout);ac.abort()};
  },[request]);
  const fallback=summary===null?"Unavailable":"Loading…";

  useEffect(() => {
    if (!isLoggedIn()) { router.replace("/login"); return; }
    const controller = new AbortController();
    const options:RequestInit = { signal: controller.signal,cache:"no-store" };
    const timeout=setTimeout(()=>{controller.abort();setLoading(false);setErr("Refresh timed out. Showing the last snapshot.");alarmsSet(null)},20000);

    setLoading(true);
    (async () => {
      try {
        const [inside, incidents, alarms, visits] = await Promise.all([
          api<unknown[]>("/visits/inside-now", options),
          api<{ total: number }>("/incidents?status=NEW", options),
          api<Alarm90[]>("/alarms?status=active&limit=200", options).catch(()=>null),
          api<{ data: GateVisit[] }>("/visits?pageSize=5", options)
        ]);
        if (!controller.signal.aborted){sync(new Date().toLocaleTimeString("en-GB",{timeZone:"Africa/Lagos"}));alarmsSet(alarms);setErr(null);setData({ inside: inside.length, openIncidents: incidents.total, unresolvedAlarms: alarms?.length??0, recent: visits.data });}
      } catch (e) {
        if (!controller.signal.aborted){setErr(errorMessage(e));if(/^(401|403):/.test(String((e as Error).message))){setData(null);alarmsSet(null);router.replace("/login")}}
      } finally {clearTimeout(timeout);
        if (!controller.signal.aborted) setLoading(false);
      }
    })();
    return () => {clearTimeout(timeout);controller.abort()};
  }, [router, request]);


  const stats: { icon: IconName; label: string; value?: number; caption: string; tone: string }[] = [
    { icon: "users", label: "Guests inside", value: data?.inside, caption: "Currently on estate grounds", tone: "green" },
    { icon: "shield", label: "New incidents", value: data?.openIncidents, caption: "Awaiting initial review", tone: "amber" },
    { icon: "bell", label: "Active alarms", value: alarms90?.length, caption: alarms90===null?"Alarm feed unavailable":alarms90?.length===200?"Latest 200 only":"Awaiting resolution", tone: data?.unresolvedAlarms ? "red" : "green" }
  ];

  return (
    <div className="estate-shell">
      <Sidebar />
      <main className="estate-main">
        <header className="estate-header">
          <div><p className="estate-kicker">Management console</p><h1>Estate overview</h1></div>
          <div className="estate-utility">
            <span className="estate-data-status" role="status"><i data-tone={err ? "red" : loading ? "amber" : "green"} />
              {err ? (data ? "Last update failed" : "Data unavailable") : loading ? "Updating…" : "Data loaded"}
            </span>
            <button className="estate-button" type="button" disabled={loading} onClick={() => setRequest((n) => n + 1)}>
              <Icon name="refresh" /> Refresh
            </button>
          </div>
        </header>

        <section className="watch90">
         <div><p className="estate-kicker">Estate monitor</p><strong>{sync90?"Last update "+sync90+" WAT":"Waiting for data"}</strong><p>{auto90?"Checks every 30 seconds while visible":"Automatic updates paused"}</p></div>
         <button className="estate-button" onClick={()=>{if(!auto90)setRequest(n=>n+1);auto(!auto90)}}>{auto90?"Pause":"Resume"}</button>
         <Link href="/incident-map" className="go90">Open estate map →</Link>
        </section>
        {alarms90===null&&<p role="alert" className="estate-error">Alarm feed unavailable. Check again before relying on this view.</p>}
        {!!alarms90?.length&&<section className="alarm90" aria-live="polite"><h2>{err?"Last known alarms":"Active alarms"} · {alarms90.length}{alarms90.length===200?"+":""}</h2>
         {alarms90.map(a=><div key={a.id}><b>{a.type.replaceAll("_"," ")}</b> · {a.status.replaceAll("_"," ")} {a.escalatedAt?" · Escalated":""} · {new Date(a.createdAt).toLocaleString("en-GB",{timeZone:"Africa/Lagos"})} WAT</div>)}
         <Link href="/emergency-services">Emergency contacts →</Link></section>}
        <section className="estate-hero" aria-labelledby="estate-welcome">
          <svg className="estate-hero-photo" aria-hidden="true" viewBox="0 0 1000 320" preserveAspectRatio="xMaxYMid slice">
            <defs>
              <linearGradient id="sky"><stop stopColor="#452117"/><stop offset="1" stopColor="#c85f39"/></linearGradient>
              <pattern id="brick" width="44" height="20" patternUnits="userSpaceOnUse"><rect width="44" height="20" fill="#a34529"/><path stroke="#d58059" fill="none" d="M0 0H44M0 10H44M22 0V10M0 10V20"/></pattern>
              <pattern id="slats" width="11" height="12" patternUnits="userSpaceOnUse"><rect width="11" height="12" fill="#422119"/><rect width="3" height="12" fill="#83503b"/></pattern>
            </defs>
            <path fill="url(#sky)" d="M0 0H1000V320H0Z"/><circle cx="830" cy="97" r="68" fill="#ffdfad"/>
            <path fill="#803a28" d="M360 216L560 115L650 161L758 90L913 166L1000 94V320H360Z"/>
            {[460,665,870].map(x=><g key={x} transform={"translate("+x+" 0)"}>
              <path fill="#fff0df" d="M0 230V137L72 81L144 137V230Z"/><path d="M-8 139L72 76L152 139" fill="none" stroke="#44231b" strokeWidth="10"/>
              <path fill="#e6a17b" d="M144 137H200L131 81H72Z"/><rect x="144" y="137" width="56" height="93" fill="#c76a46"/>
              {[22,85].map(w=><g key={w}><rect x={w} y="144" width="38" height="50" fill="#4a291e"/><path stroke="#f9d7ab" d={"M"+(w+19)+" 144v50m-19 -25h38"}/></g>)}
            </g>)}
            <path fill="url(#brick)" d="M280 212H1000V296H280Z"/><path stroke="#ffe9ce" strokeWidth="7" d="M280 212H1000"/>
            <rect x="604" y="177" width="238" height="119" fill="url(#slats)"/>
            {[580,842].map(x=><g key={x}><rect x={x} y="158" width="28" height="138" fill="#fff1e2"/><rect x={x-5} y="151" width="38" height="9" fill="#492317"/><circle cx={x+14} cy="140" r="11" fill="#ffdfa3"/></g>)}
            <path fill="#401f17" d="M0 296H1000V320H0Z"/><path fill="#b36a47" d="M610 296H840L900 320H550Z"/>
          </svg>
          <div className="estate-hero-copy">
            <p className="estate-hero-tag"><Icon name="shield" /> Estate operations</p>
            <h2 id="estate-welcome">Your estate, in view.</h2>
            <p>Monitor visitors and emergency activity from one place.</p>
            <Link href="/visitors" className="estate-hero-action">Open visitor log <Icon name="arrow" /></Link>
          </div>
        </section>

        {err && <p className="estate-error" role="alert">{err}{data && " The dashboard is showing the last successful update."}</p>}
        <section className="estate-stats" aria-label="Estate activity summary" aria-busy={loading}>
          {stats.map((stat) => (
            <article className="estate-stat" key={stat.label}>
              <div className="estate-stat-heading"><span className="estate-icon" data-tone={stat.tone}><Icon name={stat.icon} /></span><h2>{stat.label}</h2></div>
              <strong className={stat.tone === "red" ? "estate-value-danger" : undefined}>{stat.value ?? "—"}</strong>
              <p>{stat.caption}</p>
            </article>
          ))}
        </section>

        <div className="estate-detail-grid">
          <section className="estate-panel estate-activity" aria-labelledby="gate-activity" aria-busy={loading}>
            <header className="estate-panel-header">
              <div><p className="estate-kicker"><Icon name="door" /> Access management</p><h2 id="gate-activity">Recent gate activity</h2></div>
              <Link href="/visitors" className="estate-link">View log <Icon name="arrow" /></Link>
            </header>
            {!data?.recent.length ? (
              <p className="estate-empty">{loading ? "Loading gate activity…" : err ? "Unable to load gate activity." : "No visitors have been logged yet."}</p>
            ) : (
              <div className="estate-table-scroll"><table className="estate-table">
                <thead><tr><th scope="col">Visitor</th><th scope="col">Status</th><th scope="col">Logged at</th></tr></thead>
                <tbody>{data.recent.map((r) => {
                  const status = visitStatus(r);
                  const loggedAt = r.checkInAt && new Date(r.checkInAt);
                  return <tr key={r.id}>
                    <td>{r.visitorName}</td>
                    <td><span className="estate-badge" data-tone={status.tone}>{status.label}</span></td>
                    <td>{loggedAt && Number.isFinite(loggedAt.getTime()) ? <time dateTime={r.checkInAt} title={loggedAt.toLocaleString()}>{loggedAt.toLocaleString(undefined, { month: "short", day: "numeric", hour: "numeric", minute: "2-digit" })}</time> : "—"}</td>
                  </tr>;
                })}</tbody>
              </table></div>
            )}
          </section>

          <section className="estate-panel nx-ops" aria-label="Estate operations">
            <h2>Estate operations</h2>
            <div><h3>Dues · all time</h3><strong>{summary?money(summary.paid):fallback}</strong>
            <p>{summary?"Paid · "+money(summary.outstanding)+" outstanding":"Recorded estate charges"}</p></div>
            <div><h3>Guard availability</h3><strong>{coverage?coverage.available+" available":coverage===null?"Unavailable":"Loading…"}</strong>
            <p>{coverage?coverage.busy+" busy · check-ins under 5 min old at "+new Date(coverage.now).toLocaleTimeString():"Recent check-ins only"}</p></div>
            <div><h3>Registered occupancy</h3><strong>{summary?summary.linked+" of "+summary.units+" units":fallback}</strong>
            <p>Units linked to active resident or household accounts</p></div>
            <div><h3>Maintenance</h3><strong>{summary?summary.repairs+" open":fallback}</strong><Link className="estate-link" href="/service-requests">Review requests <Icon name="arrow"/></Link></div>
          </section>
        </div>
        <footer className="estate-footer">Oikus Nexus <span>Estate management</span></footer>
      </main>
    </div>
  );
}
ADMIN91
cat > "$target/apps/admin/app/incident-map/page.tsx" <<'ADMIN91'
"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { usePositions, type Position } from "./usePositions";
import EstateAlert from "./EstateAlert";
import IncidentActions from "./IncidentActions";
import Contacts from "./Contacts";
import Response from "./Response";
import Replay from "./Replay";
import Gate91 from "./Gate91";
import World from "./World";
import Sidebar from "@/components/Sidebar";
import { api, errorMessage } from "@/lib/api";
import IncidentDigest from "./IncidentDigest";
import { isLoggedIn } from "@/lib/auth";

type Point = [number, number];
type Location = { lat?: number; lng?: number; accuracyM?: number; label?: string; source?: "device" | "manual" };
type Report = { id: string; category: string; status: string; location: Location | null; createdAt: string };
type Detail = Report & { description: string; timeline: { time: string; label: string }[]; timelineIncomplete: boolean };
type Feature = { id: string; kind: "building" | "road" | "gate" | "facility"; label: string; heightM?: number;
  geometry: { type: "Point"; coordinates: Point } | { type: "LineString"; coordinates: Point[] } | { type: "Polygon"; coordinates: [Point[]] } };
type Plan = { features: Feature[]; bounds: [number, number, number, number] };
type Data = { plan: { plan: Plan; updatedAt: string } | null; data: Report[]; hasMore: boolean };
type Marker = { point: Point; method: "coordinates" | "landmark" };

const category = (s: string) => s.toLowerCase().replace(/_/g, " ").replace(/^./, (ch) => ch.toUpperCase());
const label = (v: string) => v.trim().toLowerCase().replace(/\s+/g, " ");

function locate(row: Report, plan: Plan): Marker | null {
  const loc = row.location;
  if (!loc) return null;
  if (typeof loc.lat === "number" && typeof loc.lng === "number") {
    const [west, south, east, north] = plan.bounds;
    const padLat = Math.max((north - south) * 0.12, 0.0005);
    const padLng = Math.max((east - west) * 0.12, 0.0005);
    return loc.lng >= west - padLng && loc.lng <= east + padLng && loc.lat >= south - padLat && loc.lat <= north + padLat
      ? { point: [loc.lng, loc.lat], method: "coordinates" } : null;
  }
  if (loc.label) {
    const matches = plan.features.filter((f) => label(f.label) === label(loc.label!));
    if (matches.length === 1) {
      const geometry = matches[0].geometry;
      if (geometry.type === "Point") return { point: geometry.coordinates, method: "landmark" };
      if (geometry.type === "Polygon") {
        // Use the middle of an interior scanline rather than imply a GPS fix at a building.
        const ring = geometry.coordinates[0];
        const ys = ring.map((p) => p[1]);
        const y = (Math.min(...ys) + Math.max(...ys)) / 2;
        const crossings = ring.slice(1).flatMap((p, i) => {
          const q = ring[i];
          return (p[1] > y) !== (q[1] > y) ? [q[0] + (p[0] - q[0]) * (y - q[1]) / (p[1] - q[1])] : [];
        }).sort((a, b) => a - b);
        let best: [number, number] | undefined;
        for (let i = 0; i + 1 < crossings.length; i += 2) {
          const [lo, hi] = [crossings[i], crossings[i + 1]];
          if (hi > lo && (!best || hi - lo > best[1] - best[0])) best = [lo, hi];
        }
        if (best) return { point: [(best[0] + best[1]) / 2, y], method: "landmark" };
      }
    }
  }
  return null;
}

function MapView({ plan, rows, selected, onSelect, positions }: { positions: Position[]; plan: Plan; rows: Report[]; selected?: string; onSelect: (id: string) => void }) {
  const [zoom, setZoom] = useState(1);
  const [offset, setOffset] = useState<Point>([0, 0]);
  const [tilted, setTilted] = useState(false);
  const [rotation, setRotation] = useState(0);
  const drag = useRef<{ id: number; x: number; y: number }>();
  const [west, south, east, north] = plan.bounds;
  const [lng, lat] = [(east + west) / 2, (north + south) / 2];
  const factor = 111320 * Math.cos(lat * Math.PI / 180);
  const height = Math.max(0, ...plan.features.map((f) => f.heightM ?? 0));
  const widthM = Math.max(70, (east - west) * factor * 1.25);
  const depthM = Math.max(70, (north - south) * 111320 * 1.25);
  const maxGround = Math.hypot(widthM, depthM);
  const scale = tilted ? Math.min(750 / maxGround, 400 / (maxGround * 0.62 + height * 1.6))
    : Math.min(740 / widthM, 430 / depthM);
  const angle = (tilted ? rotation : 0) / 180 * Math.PI;
  const c = Math.cos(angle), s = Math.sin(angle);
  const ground = ([lo, la]: Point): Point => {
    const x = (lo - lng) * factor, y = (la - lat) * 111320;
    return [x * c - y * s, x * s + y * c];
  };
  const project = (point: Point, elevation = 0): Point => {
    const [x, y] = ground(point);
    return [420 + x * scale, 245 - (y * (tilted ? 0.62 : 1) + (tilted ? elevation * 0.78 : 0)) * scale];
  };
  const points = (path: Point[], elevation = 0) => path.map((p) => project(p, elevation).join(",")).join(" ");
  const featureDepth = (f: Feature) => {
    const g = f.geometry;
    return ground(g.type === "Point" ? g.coordinates : g.type === "LineString" ? g.coordinates[0] : g.coordinates[0][0])[1];
  };
  const markers = rows.flatMap((r) => { const mark = locate(r, plan); return mark ? [{ r, ...mark }] : []; });
  const move = (dx: number, dy: number) => setOffset(([x, y]) => [
    Math.max(-3360, Math.min(3360, x + dx)), Math.max(-1960, Math.min(1960, y + dy)),
  ]);
  const centerShift = [420 * (1 - zoom), 245 * (1 - zoom)];

  return (
    <div className="space-y-2">
      <div className="flex flex-wrap gap-2">
        <button className="border rounded px-3 py-1" aria-label="Zoom in" onClick={() => setZoom((v) => Math.min(6, v * 1.35))}>+</button>
        <button className="border rounded px-3 py-1" aria-label="Zoom out" onClick={() => setZoom((v) => Math.max(0.75, v / 1.35))}>−</button>
        <button className="border rounded px-3 py-1" onClick={() => { setZoom(1); setOffset([0, 0]); }}>Reset view</button>
        <button className="border rounded px-3 py-1" aria-pressed={tilted}
          onClick={() => { setTilted((v) => !v); setOffset([0, 0]); setZoom(1); }}>3D preview</button>
        {tilted && <button className="border rounded px-3 py-1" onClick={() => setRotation((v) => (v + 45) % 360)}>Rotate 45°</button>}
      </div>
      {tilted && <p className="text-sm">3D preview uses only supplied building heights. Incident pins show their ground locations.</p>}
      <svg aria-label="Estate plan. Drag to pan or use the arrow keys. Reports are also listed below." role="group"
        data-testid="estate-map" tabIndex={0} className="w-full border rounded bg-slate-50 touch-none select-none"
        viewBox="0 0 840 490"
        onKeyDown={(e) => {
          const delta = ({ ArrowLeft: [40, 0], ArrowRight: [-40, 0], ArrowUp: [0, 40], ArrowDown: [0, -40] } as Record<string, Point>)[e.key];
          if (delta) { e.preventDefault(); move(...delta); }
        }}
        onPointerDown={(e) => {
          if ((e.target as Element).closest("[data-marker]")) return;
          drag.current = { id: e.pointerId, x: e.clientX, y: e.clientY };
          e.currentTarget.setPointerCapture(e.pointerId);
        }}
        onPointerMove={(e) => {
          const prev = drag.current;
          if (!prev || prev.id !== e.pointerId) return;
          const ratio = 840 / Math.max(1, e.currentTarget.clientWidth);
          move((e.clientX - prev.x) * ratio, (e.clientY - prev.y) * ratio);
          drag.current = { id: e.pointerId, x: e.clientX, y: e.clientY };
        }}
        onPointerUp={() => { drag.current = undefined; }} onPointerCancel={() => { drag.current = undefined; }}>
        <g transform={`translate(${offset[0] + centerShift[0]} ${offset[1] + centerShift[1]}) scale(${zoom})`}>
          {[...plan.features].sort((a,b) => Number(b.kind === "road") - Number(a.kind === "road") ||
            (tilted ? featureDepth(b) - featureDepth(a) : 0)).map((feature) => {
            const g = feature.geometry;
            const title = <title>{feature.label} ({feature.kind})</title>;
            if (g.type === "LineString") return <polyline key={feature.id} points={points(g.coordinates)} stroke="#a0aec0" strokeWidth="5" strokeLinecap="round" strokeLinejoin="round" fill="none">{title}</polyline>;
            if (g.type === "Polygon") {
              const ring = g.coordinates[0];
              const h = tilted ? feature.heightM ?? 0 : 0;
              const [x, y] = project(ring[0], h);
              return <g key={feature.id}>
                {h > 0 && ring.slice(1).map((p, i) => ({
                  p, q: ring[i], i, depth: (ground(p)[1] + ground(ring[i])[1]) / 2,
                })).sort((a, b) => b.depth - a.depth).map(({p, q, i}) =>
                  <polygon key={i} points={[project(p), project(q), project(q, h), project(p, h)].map((item) => item.join(",")).join(" ")}
                    stroke="#64748b" fill={i % 2 === 0 ? "#9baec1" : "#b2c1cf"} />)}
                <polygon points={points(ring, h)} stroke={feature.kind === "building" ? "#64748b" : "#428467"}
                  fill={feature.kind === "building" ? "#d9e3ec" : "#d5eddd"}>{title}</polygon>
                <text x={x + 5} y={y - 5} fill="#334155" fontSize="11">{feature.label}</text>
              </g>;
            }
            const [x, y] = project(g.coordinates);
            return <g key={feature.id}>
              <circle cx={x} cy={y} r="5" fill={feature.kind === "gate" ? "#256b55" : "#516b84"}>{title}</circle>
              <text x={x + 8} y={y + 4} fill="#334155" fontSize="11">{feature.label}</text>
            </g>;
          })}
          {positions.map(p=>{
            if(p.lng<west||p.lng>east||p.lat<south||p.lat>north)return null;
            const [x,y]=project([p.lng,p.lat]);
            return <g key={p.id} pointerEvents="none">
              <rect x={x-6} y={y-6} width={12} height={12} fill={p.available?"#007969":"#64748b"} stroke="white" strokeWidth={2}/>
              <text x={x+9} y={y-8} fontSize="12" fill="#11364b">{p.name}</text>
            </g>;
          })}
          {markers.map(({ r, point, method }) => {
            const [x, y] = project(point);
            const accuracy = r.location?.accuracyM;
            return <g key={r.id} data-marker="true" role="button" tabIndex={0} aria-label={"Open " + category(r.category)}
              onClick={() => onSelect(r.id)} onKeyDown={(e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); onSelect(r.id); } }}
              className="cursor-pointer">
              {method === "coordinates" && typeof accuracy === "number" && accuracy > 0 &&
                <ellipse cx={x} cy={y} rx={accuracy * scale} ry={accuracy * scale * (tilted ? 0.62 : 1)}
                  pointerEvents="none" fill="#dc26261a" stroke="#b91c1c" strokeDasharray="4 4" />}
              <circle cx={x} cy={y} r={selected === r.id ? 9 : 6} fill={method === "landmark" ? "#985914" : "#b91c1c"} stroke="#fff" strokeWidth="2" />
              <title>{category(r.category)}{method === "landmark" ? " · Landmark match only" : ""}</title>
            </g>;
          })}
        </g>
        {!tilted && <text x="805" y="30" fill="#334155" fontWeight="bold">↑ N</text>}
      </svg>
    </div>
  );
}

export default function IncidentMapPage() {
  const [world,setWorld]=useState(false);
  const [reports90,reports]=useState(true),[guards90,guards]=useState(true);
  const router = useRouter();
  const {positions,status,clock}=usePositions();
  const [data, setData] = useState<Data | null>(null);
  const [selected, setSelected] = useState<string>();
  const [detail, setDetail] = useState<Detail>();
  const [detailError, setDetailError] = useState("");
  const [page, setPage] = useState(1);
  const [revision, setRevision] = useState(0);
  const [error, setError] = useState("");
  const [uploading, setUploading] = useState(false);
  const [note, setNote] = useState("");

  const [lastSync,setLastSync]=useState("");
  const [arrival,notify]=useState("");
  const [locked,lock]=useState(false);
  useEffect(()=>{
    if(!isLoggedIn()){router.push("/login");return}
    let active=true,running=false,previous:Data|undefined;
    let controller=new AbortController();
    setData(null);setLastSync("");notify("");setError("");
    async function load(){
      if(!active||running||document.hidden)return;
      running=true;controller=new AbortController();
      const timeout=setTimeout(()=>controller.abort(),15000);
      try{
        const value=await api<Data>("/incident-map?page="+page,{signal:controller.signal,cache:"no-store"});
        if(!active)return;
        if(previous){
          const ids=new Set(previous.data.map(r=>r.id));
          const added=value.data.filter(r=>!ids.has(r.id));
          if(added.length)notify(added.length+" newly listed on this page · "+category(added[0].category));
          if(previous.plan?.updatedAt===value.plan?.updatedAt)value.plan=previous.plan;
        }
        previous=value;setData(value);setLastSync(new Date().toLocaleTimeString());setError("");
      }catch(e){
        if(!active)return;
        if(/^(401|403):/.test((e as Error).message)){
          active=false;lock(true);setSelected(undefined);setDetail(undefined);setData(null);router.replace("/login");return;
        }
        setError("Incident refresh failed. "+(previous?"Showing the last successful snapshot. ":"")+errorMessage(e));
      }finally{clearTimeout(timeout);running=false}
    }
    void load();
    const timer=setInterval(load,30000);
    document.addEventListener("visibilitychange",load);
    return ()=>{active=false;controller.abort();clearInterval(timer);document.removeEventListener("visibilitychange",load)};
  },[page,revision,router]);
  useEffect(() => {
    let active = true;
    setDetail(undefined); setDetailError("");
    if (selected) api<Detail>("/incident-map/" + selected)
      .then((row) => { if (active) setDetail(row); }).catch((e) => { if (active) setDetailError(errorMessage(e)); });
    return () => { active = false; };
  }, [selected,revision]);

  async function importPlan(file?: File) {
    if (!file) return;
    setError(""); setNote("");
    if (file.size > 90000) { setError("Use a GeoJSON file under 90 KB."); return; }
    if (data?.plan && !window.confirm("Replace this estate’s current map plan?")) return;
    setUploading(true);
    try {
      const json = JSON.parse(await file.text());
      const saved = await api<{ featureCount: number }>("/incident-map/plan", { method: "PUT", body: JSON.stringify(json) });
      setNote("Saved " + saved.featureCount + " estate features.");
      setRevision((v) => v + 1);
    } catch (e) { setError(e instanceof SyntaxError ? "This file is not valid JSON." : errorMessage(e)); }
    finally { setUploading(false); }
  }

  if(locked)return <p>Sign in again to view this estate.</p>;
  const plan = data?.plan?.plan;
  const rows = data?.data ?? [];
  const current=rows.find(row=>row.id===selected);
  const loc=current?.location;
  const marker=current&&plan?locate(current,plan):null;
  const target:Point|undefined=typeof loc?.lng==="number"&&typeof loc.lat==="number"&&Math.abs(loc.lng)<=180&&Math.abs(loc.lat)<=90?[loc.lng,loc.lat]:marker?.point;
  const plotted = plan ? rows.filter((r) => locate(r, plan)).length : 0;
  return (
    <div className="flex">
      <Sidebar />
      <main className="map90 flex-1 min-w-0 p-6 space-y-4">
        <h1 className="text-3xl font-bold text-navy">Nexus Command Centre</h1>
        <div className="watch90"><div><b>{data?rows.length:"—"}</b><p>Reports on page</p></div><div><b>{data?plotted:"—"}</b><p>Located</p></div><div><b>{data?rows.length-plotted:"—"}</b><p>Unmapped</p></div><div><b>{status.startsWith("Last")?positions.filter(p=>p.available).length:"—"}</b><p>Available guards</p></div></div>
        <p className="text-sm">Incident list · checks every 30 seconds while visible · {lastSync?"Last updated "+lastSync:"Waiting for data"}</p>
        {arrival&&<div role="status" className="rounded bg-amber p-3">{arrival} <button className="underline" onClick={()=>notify("")}>Dismiss</button></div>}

        <p>Open incidents in your estate. Device estimates and landmark matches can be imprecise.</p>
        <div className="flex flex-wrap gap-3 items-center">
          <label className="border rounded px-3 py-2">
            Import verified GeoJSON plan
            <input type="file" accept=".geojson,.json,application/geo+json,application/json" disabled={uploading || !data} className="block"
              onChange={(e) => { void importPlan(e.target.files?.[0]); e.target.value = ""; }} />
          </label>
          <button className="border rounded px-3 py-2" disabled={uploading} onClick={() => setRevision((v) => v + 1)}>Refresh</button>
        </div>
        {error && <p role="alert">{error}</p>}
        {note && <p role="status">{note}</p>}
        {!data && !error && <p>Loading estate map…</p>}
        {data && !plan && <p className="border rounded p-4">Import your estate’s verified plan to plot reports. You can still review them below.</p>}
        <section className="border rounded p-4 space-y-2">
          <h2 className="font-bold">Guard check-ins ({positions.length})</h2>
          <p>{status}</p>
          {positions.map(p=><div key={p.id}>
            <strong>{p.name}</strong> · {p.available?"Available":"Busy"} · {Math.max(0,Math.floor((clock-p.capturedAt)/1000))}s ago · ±{Math.ceil(p.accuracy)} m
            {(!plan || p.lng<plan.bounds[0] || p.lng>plan.bounds[2] || p.lat<plan.bounds[1] || p.lat>plan.bounds[3]) && " · Not plotted"}
          </div>)}
        </section>
        {plan && <button className="bg-navy rounded px-4 py-2 text-white" onClick={()=>setWorld(v=>!v)}>{world?"Standard map":"Explore estate in 3D"}</button>}
        {plan&&<div className="layers90"><strong>Map layers</strong><label><input type="checkbox" checked={reports90} onChange={e=>reports(e.target.checked)}/> Reports</label><label><input type="checkbox" checked={guards90} onChange={e=>guards(e.target.checked)}/> Guard check-ins</label></div>}
        {plan && world && <World plan={plan} open={setSelected} pins={[
          ...(reports90?rows:[]).flatMap(r=>{const m=locate(r,plan);return m?[{point:m.point,incident:r.id,caption:category(r.category)+" · "+(m.method==="landmark"?"Landmark estimate":r.location?.accuracyM!=null?"±"+r.location.accuracyM+" m":"Accuracy unknown")}]:[]}),
          ...(guards90?positions:[]).filter(p=>p.lng>=plan.bounds[0]&&p.lng<=plan.bounds[2]&&p.lat>=plan.bounds[1]&&p.lat<=plan.bounds[3]).map(p=>({point:[p.lng,p.lat] as Point,caption:p.name+" · "+(p.available?"Available":"Busy")+" · ±"+Math.ceil(p.accuracy)+" m"}))
        ]}/>}
        {plan && !world && <MapView positions={guards90?positions:[]} key={data?.plan?.updatedAt} plan={plan} rows={reports90?rows:[]} selected={selected} onSelect={setSelected} />}
        <Gate91/>
        {selected && <section aria-label="Incident details" className="border rounded bg-white p-4 space-y-2">
          <button className="underline" onClick={() => setSelected(undefined)}>Close details</button>
          {detailError && <p role="alert">{detailError}</p>}
          {!detail && !detailError && <p>Loading report…</p>}
          {detail && detail.id===selected && <>
            <h2 className="font-bold">{category(detail.category)} · {category(detail.status)}</h2>
            <p className="whitespace-pre-wrap break-words">{detail.description}</p>
            <p>{detail.location?.label ?? "No landmark provided"}</p>
            <p>{detail.location?.source === "device" ? "Reporter shared a device location" : "Reported location"}
              {typeof detail.location?.lat === "number" ? ` · ${detail.location.lat.toFixed(6)}, ${detail.location.lng?.toFixed(6)}` : ""}
              {typeof detail.location?.accuracyM === "number" ? ` · Device estimate ±${detail.location.accuracyM.toFixed(0)} m` : " · Accuracy unavailable"}</p>
            <IncidentActions key={detail.id} id={detail.id} status={detail.status} current={error?undefined:current?.status} refresh={()=>setRevision(v=>v+1)}/>
            <EstateAlert key={detail.id} id={detail.id} status={detail.status} active={!error&&!detail.timelineIncomplete&&current?.status===detail.status} shared={detail.timeline.some(event=>event.label==="Shared as an estate alert")} refresh={()=>setRevision(v=>v+1)}/>
            <Contacts key={detail.id} />
            <Response point={target} positions={positions} now={clock} accuracy={loc?.accuracyM} landmark={marker?.method==="landmark"} stale={!current||!!error}/>
            <Replay key={detail.id} events={detail.timeline}/>
            {detail.timelineIncomplete && <p>Additional events exist beyond this preview.</p>}
          </>}
        </section>}
        <IncidentDigest />
        {data && <section className="space-y-2" aria-label="Open incident list">
          <h2 className="text-xl font-semibold">Open incidents</h2>
          <p>{rows.length} on this page · {plotted} on the map · {rows.length - plotted} not plotted</p>
          {rows.length === 0 && <p>No open incidents on this page.</p>}
          <ul className="divide-y bg-white border rounded">
            {rows.map((r) => {
              const pin = plan && locate(r, plan);
              const position = pin?.method === "landmark" ? "Landmark match" : pin ? "On map" : r.location?.lat !== undefined && plan ? "Outside map area" : "Not plotted";
              return <li key={r.id}><button className="w-full text-left px-3 py-2 hover:bg-slate-50" onClick={() => setSelected(r.id)}>
                <strong>{category(r.category)}</strong> · {category(r.status)} · {r.location?.label ?? position}
                {r.location?.label && " · " + position}
                <span className="block text-sm">{new Date(r.createdAt).toLocaleString()}</span>
              </button></li>;
            })}
          </ul>
          <div className="flex gap-4 items-center">
            <button disabled={page === 1} onClick={() => { setSelected(undefined); setPage((n) => n - 1); }}>Previous</button>
            <span>Page {page}</span>
            <button disabled={!data.hasMore} onClick={() => { setSelected(undefined); setPage((n) => n + 1); }}>Next</button>
          </div>
        </section>}
      </main>
    </div>
  );
}
ADMIN91
cat > "$target/apps/admin/app/incident-map/viewer.js" <<'ADMIN91'
import * as T from 'three';
import {OrbitControls} from 'three/examples/jsm/controls/OrbitControls.js';
export function mount(root,plan,onIncident){
 const [w,s,e,n]=plan.bounds, mid=(s+n)/2, mx=111320*Math.cos(mid*Math.PI/180);
 const point=([x,y])=>[(x-(w+e)/2)*mx,(mid-y)*111320];
 const size=Math.max(80,(e-w)*mx,(n-s)*111320);
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(46,1,.15,size*10);
 const renderer=new T.WebGLRenderer({antialias:true});
 renderer.setPixelRatio(Math.min(devicePixelRatio,1.6));
 root.innerHTML=`<div class="nxbar"><button data-op="home">Overview</button><button data-op="top">Aerial</button><button data-op="gate">Gate view</button><button data-op="night">Night mode</button><button data-op="fit">Expand</button><button data-op="turn">Rotate 45°</button><button data-op="walk">Street view</button><select aria-label="Find a building"><option value="">Find a building</option></select><button data-op="decor">Scenery off</button><select class="focus90" aria-label="Focus on report or guard"><option value="">Find a marker</option></select></div><div class="nxstage"><div class="nxhint"></div><div class="nxmove" hidden><button data-op="left">↶</button><button data-op="forward">Forward</button><button data-op="back">Back</button><button data-op="right">↷</button></div></div><div class="nxinfo" role="status"></div><div class="nxfoot">Illustrative façades, trees, lights and vehicles. Heights come from the plan. Red: reports · Blue: guard check-ins.</div>`;
 const $=q=>root.querySelector(q),stage=$('.nxstage'),info=$('.nxinfo'),sel=$('select'),canvas=renderer.domElement;
 stage.prepend(canvas);canvas.tabIndex=0;
 const orbit=new OrbitControls(camera,canvas);orbit.maxPolarAngle=1.53;orbit.minDistance=5;orbit.maxDistance=size*2.8;
 scene.background=new T.Color(0xcfe5ec);scene.fog=new T.Fog(0xcfe5ec,size*1.2,size*3);
 scene.add(new T.HemisphereLight(0xffffff,0xadbdba,1.9));
 const sun=new T.DirectionalLight(0xfff3d6,2.1);sun.position.set(-200,350,160);scene.add(sun);
 const decor=new T.Group(),pins=new T.Group();scene.add(decor,pins);decor.visible=false;
 const mat=color=>new T.MeshStandardMaterial({color,roughness:.86});
 const boxGeo=new T.BoxGeometry(), sphere=new T.IcosahedronGeometry(1,0);
 const materials=new Map();
 function mesh(geo,color,x,y,z,group=scene){
   if(!materials.has(color))materials.set(color,mat(color));
   const m=new T.Mesh(geo,materials.get(color));m.position.set(x,y,z);group.add(m);return m;
 }
 function box(x,y,z,a,b,c,color,group,angle=0){
   const m=mesh(boxGeo,color,x,y,z,group);m.scale.set(a,b,c);m.rotation.y=angle;return m;
 }
 box(0,-.45,0,size*5,.8,size*5,0xb2cba7);
 const gates=[];let gateIndex=0,night=false;
 const buildings=[],paths=[],targets=[],outlines=[];
 const outline=new T.LineBasicMaterial({color:0x546779});
 const homeCenter=new T.Vector3();
 let markers90=[];let selected=null,walking=false,yaw=0,down=null;
 const facade=document.createElement('canvas');facade.width=128;facade.height=128;
 const ctx=facade.getContext('2d');ctx.fillStyle='#eee4cf';ctx.fillRect(0,0,128,128);
 ctx.fillStyle='#c2bbaa';ctx.fillRect(0,114,128,14);ctx.fillStyle='#304f61';ctx.fillRect(22,22,84,70);
 ctx.fillStyle='#7092a1';ctx.fillRect(26,26,76,37);ctx.fillStyle='#e9e4d7';ctx.fillRect(62,22,4,70);
 const tex=new T.CanvasTexture(facade);tex.wrapS=tex.wrapT=T.RepeatWrapping;tex.repeat.set(.30,.31);tex.colorSpace=T.SRGBColorSpace;
 const wall=new T.MeshStandardMaterial({map:tex}),roof=mat(0xf8f5ec),highlight=mat(0xffa540);
 for(const f of plan.features){
   const g=f.geometry;
   if(g.type==='LineString'){
     const path=g.coordinates.map(point);
     for(let i=1;i<path.length;i++){
       const [x,z]=path[i-1],[u,v]=path[i],dx=u-x,dz=v-z,len=Math.hypot(dx,dz);
       if(len<.1)continue;
       const angle=-Math.atan2(dz,dx),a=(x+u)/2,b=(z+v)/2;
       paths.push({x:a,z:b,angle,len,label:f.label});
       box(a,.01,b,len+1,.1,7,0xd9d7ca,scene,angle);
       box(a,.09,b,len+1,.1,5.6,0x50545a,scene,angle);
       if(paths.length<180&&len>9)box(a,.156,b,len-3,.012,.095,0xffecbe,scene,angle);
       if(len>12&&paths.length<160){
         const px=a-dz/len*4.8,pz=b+dx/len*4.8;
         if(i%2){
           box(px,1.5,pz,.37,3,.37,0x795941,decor);
           mesh(sphere,paths.length%3?0x418465:0x689650,px,4,pz,decor).scale.set(2.3,3,2.3);
         }else{
           box(px,2.6,pz,.14,5.2,.14,0x344858,decor);
           box(px,5.25,pz,1,.25,.45,0xfff6ce,decor,angle);
         }
         if(paths.length%4===0){
           const ax=a+dz/len*1.45,az=b-dx/len*1.45;
           box(ax,.64,az,4,.95,1.7,paths.length%8?0xcc633d:0xf7f9fd,decor,angle);
           box(ax,1.29,az,2.35,.62,1.5,0x344556,decor,angle);
         }
       }
     }
   }else if(g.type==='Polygon'){
     const ps=g.coordinates[0].map(point);
     const shape=new T.Shape(ps.map(([x,z])=>new T.Vector2(x,-z)));
     const h=f.heightM||.25;
     const geo=new T.ExtrudeGeometry(shape,{depth:h,bevelEnabled:false});
     geo.rotateX(-Math.PI/2);geo.computeBoundingBox();
     const body=new T.Mesh(geo,[roof,wall]);scene.add(body);
     const edges=new T.LineSegments(new T.EdgesGeometry(geo,25),outline);scene.add(edges);outlines.push(edges);
     const center=geo.boundingBox.getCenter(new T.Vector3()),span=geo.boundingBox.getSize(new T.Vector3()).length();
     const item={body,center,span,f,h};buildings.push(item);if(f.kind==="gate")gates.push(item);targets.push(body);body.userData.item=item;
     sel.add(new Option(f.label,String(buildings.length-1)));
   }else{
     const [x,z]=point(g.coordinates);const body=box(x,1.6,z,3,3.2,3,0x116957);
     body.userData.item={body,center:body.position.clone(),span:15,f,h:3};targets.push(body);if(f.kind==="gate")gates.push(body.userData.item);
   }
 }
 let frame=0;
 function stop(){cancelAnimationFrame(frame);frame=0}
 function fly(to,focus,street=false){
  stop();
  const start=performance.now(),from=camera.position.clone(),initial=camera.quaternion.clone();
  const dest=camera.clone();dest.position.copy(to);dest.lookAt(focus);
  const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
  orbit.enabled=false;
  function step(now){
   const t=reduced?1:Math.min(1,Math.max(0,(now-start)/1050)),u=t*t*(3-2*t);
   camera.position.lerpVectors(from,to,u);camera.quaternion.slerpQuaternions(initial,dest.quaternion,u);
   if(t<1)frame=requestAnimationFrame(step);
   else{frame=0;orbit.target.copy(focus);orbit.enabled=!street;if(!street)orbit.update()}
   draw()
  }
  step(start)
 }
 function draw(){renderer.render(scene,camera)}
 function mode(walk){
   walking=walk;orbit.enabled=!walk;$('.nxmove').hidden=!walk;
   $('.nxhint').textContent=walk?'Drag to look · Arrow keys to move · Virtual walk, no route guidance':'Drag to orbit · Scroll to zoom · Right-drag to pan';
 }
 function look(){camera.lookAt(camera.position.x+Math.cos(yaw),camera.position.y+.08,camera.position.z+Math.sin(yaw));draw()}
 function clear(){if(selected&&Array.isArray(selected.body.material))selected.body.material=[roof,wall];selected=null;sel.value=''}
 function overview(){
   mode(false);clear();fly(new T.Vector3(size*.12,size*.66,size*.8),homeCenter);
   info.textContent=buildings.length+' mapped outlines · Select a building or a marker to inspect it.';draw();
 }
 function inspect(item){
   mode(false);clear();selected=item;
   if(Array.isArray(item.body.material)){item.body.material=[highlight,wall];sel.value=String(buildings.indexOf(item))}
   const r=Math.max(item.span,28);
   fly(item.center.clone().add(new T.Vector3(.48*r,.88*r,1.15*r)),item.center);
   info.textContent=item.f.label+' · '+item.f.kind+(item.f.heightM?' · '+item.h+' m':' · Height unavailable');draw();
 }
 function action(op){
   if(op==='fit'){const wide=root.classList.toggle('wide90');$('.nxbar [data-op=fit]').textContent=wide?'Collapse':'Expand';return}
   if(op==='gate'){if(!gates.length){info.textContent='No gate is marked on this plan.';return}return inspect(gates[gateIndex++%gates.length])}
   if(op==='night'){night=!night;scene.background.setHex(night?0x17283b:0xcfe5ec);scene.fog.color.copy(scene.background);sun.intensity=night ? .35 : 2.1;wall.emissive.setHex(night?0x392514:0);$('.nxbar [data-op=night]').textContent=night?'Day mode':'Night mode';return draw()}
   if(op==='top'){mode(false);clear();fly(new T.Vector3(0,size*Math.min(2.7,1.4/Math.min(1,camera.aspect)),size*.001),homeCenter);info.textContent="Overhead · North up";return draw()}
   if(op==='home')return overview();
   if(op==='decor'){decor.visible=!decor.visible;$('.nxbar [data-op=decor]').textContent='Scenery '+(decor.visible?'on':'off');return draw()}
   if(op==='walk'){
     if(!paths.length){info.textContent='No road is mapped here.';return}
     const target=selected?.center||orbit.target;
     const dist=p=>Math.hypot(p.x-target.x,p.z-target.z);
     const road=[...paths].sort((a,b)=>dist(a)-dist(b))[0];
     mode(true);yaw=-road.angle;fly(new T.Vector3(road.x,1.85,road.z),new T.Vector3(road.x+Math.cos(yaw),1.93,road.z+Math.sin(yaw)),true);
     info.textContent='Virtual street view · '+road.label;return;
   }
   if(frame)return;
   if(walking){
     if(op==='turn'||op==='left'||op==='right')yaw+=op==='left'?-.32:op==='turn'?Math.PI/4:.32;
     else if(op==='forward'||op==='back'){
       const step=op==='forward'?3:-3;
       camera.position.x+=step*Math.cos(yaw);camera.position.z+=step*Math.sin(yaw);
       camera.position.x=T.MathUtils.clamp(camera.position.x,-size,size);
       camera.position.z=T.MathUtils.clamp(camera.position.z,-size,size);
     }
     look();
   }else if(op==='turn'){
     fly(camera.position.clone().sub(orbit.target).applyAxisAngle(new T.Vector3(0,1,0),Math.PI/4).add(orbit.target),orbit.target.clone());
   }
 }
 const controls=new AbortController(),listen=(el,name,fn)=>el.addEventListener(name,fn,{signal:controls.signal});
 listen(document,'keydown',ev=>{if(ev.key==='Escape'&&root.classList.contains('wide90'))action('fit')});
 listen($('.focus90'),'change',ev=>{
  const m=markers90[Number(ev.target.value)-1];if(!m)return;
  const [x,z]=point(m.point);mode(false);clear();fly(new T.Vector3(x+12,60,z+34),new T.Vector3(x,2,z));info.textContent=m.caption;draw();
  if(m.incident){if(root.classList.contains('wide90'))action('fit');onIncident(m.incident)}
 });
 listen(root,'click',ev=>{if(ev.target.dataset.op)action(ev.target.dataset.op)});
 listen(sel,'change',()=>sel.value===''?overview():inspect(buildings[Number(sel.value)]));
 listen(canvas,'keydown',ev=>{const op={ArrowLeft:'left',ArrowRight:'right',ArrowUp:'forward',ArrowDown:'back'}[ev.key];if(op&&walking){ev.preventDefault();action(op)}});
 listen(canvas,'pointerdown',ev=>{down={x:ev.clientX,y:ev.clientY,last:ev.clientX};canvas.setPointerCapture(ev.pointerId)});
 listen(canvas,'pointermove',ev=>{if(walking&&down&&!frame){yaw+=(down.last-ev.clientX)*.008;down.last=ev.clientX;look()}});
 listen(canvas,'pointercancel',()=>down=null);
 listen(canvas,'pointerup',ev=>{
   const start=down;down=null;
   if(!start||Math.hypot(ev.clientX-start.x,ev.clientY-start.y)>5)return;
   const rect=canvas.getBoundingClientRect(),ray=new T.Raycaster();
   ray.setFromCamera(new T.Vector2((ev.clientX-rect.left)/rect.width*2-1,1-(ev.clientY-rect.top)/rect.height*2),camera);
   const hit=ray.intersectObjects(pins.children,false)[0]||ray.intersectObjects(targets,false)[0];
   if(!hit)return;
   const d=hit.object.userData;
   if(d.item)return inspect(d.item);
   info.textContent=d.caption;if(d.incident){if(root.classList.contains('wide90'))action('fit');onIncident(d.incident)}
 });
 orbit.addEventListener('change',draw);
 const resize=new ResizeObserver(()=>{const width=stage.clientWidth,height=stage.clientHeight;if(!width||!height)return;camera.aspect=width/height;camera.updateProjectionMatrix();renderer.setSize(width,height,false);draw()});
 resize.observe(stage);camera.position.set(0,size*1.45,size*.001);camera.lookAt(homeCenter);overview();
 function update(markers){
   if(pins.children.some(o=>!o.userData.incident&&o.userData.caption===info.textContent)&&!markers.some(m=>m.caption===info.textContent))info.textContent="Guard check-in changed or expired.";
   if(JSON.stringify(markers90)===JSON.stringify(markers))return;
   markers90=markers;
   const menu=$('.focus90');menu.replaceChildren(new Option('Find a marker',''));
   markers.forEach((m,i)=>menu.add(new Option((m.incident?'Report':'Guard')+' '+(i+1)+' · '+m.caption,String(i+1))));
   pins.clear();
   for(const m of markers){
     const [x,z]=point(m.point);
     const color=m.incident?0xd72c40:0x176ed3;
     const pin=mesh(sphere,color,x,6,z,pins);pin.scale.setScalar(3.6);
     pin.userData=m;
     pin.material.depthTest=false;pin.material.depthWrite=false;pin.renderOrder=10;
     const stem=box(x,3,z,.65,6,.65,color,pins);stem.userData=m;stem.renderOrder=9;
   }
   draw();
 }
 function dispose(){
   stop();resize.disconnect();controls.abort();orbit.dispose();
   scene.traverse(obj=>obj.geometry?.dispose());materials.forEach(m=>m.dispose());
   for(const m of [wall,roof,highlight,outline,tex,renderer])m.dispose();
   root.replaceChildren();
 }
 return {update,dispose};
}
ADMIN91
cat > "$target/apps/admin/app/incident-map/Gate91.tsx" <<'ADMIN91'
"use client";
import {useEffect,useState} from "react";
import {api} from "@/lib/api";
type Event91={at:number;direction:string;vehicle:boolean;unit:string};
type Visit91={enteredAt?:string;checkOutAt?:string;vehiclePlate?:string;unit?:{displayName?:string}};
const time91=(at:number)=>new Date(at).toLocaleString("en-GB",{timeZone:"Africa/Lagos"})+" WAT";
export default function Gate91(){
 const [rows,set]=useState<Event91[]>([]),[stamp,stampSet]=useState(0),[failed,fail]=useState(false);
 const [cars,filter]=useState(false),[replay,freeze]=useState<Event91[]|null>(null),[i,seek]=useState(0),[playing,play]=useState(false);
 useEffect(()=>{
  let active=true,busy=false,ac=new AbortController();
  async function load(){
   if(document.hidden||busy)return;
   busy=true;ac=new AbortController();const timeout=setTimeout(()=>ac.abort(),15000);
   try{
    const r=await api<{data:Visit91[]}>("/visits?page=1&pageSize=100",{signal:ac.signal,cache:"no-store"});
    if(!active)return;
    const events:Event91[]=[];
    for(const visit of r.data)for(const [direction,date] of [["Entry",visit.enteredAt],["Exit",visit.checkOutAt]] as const){
     if(date&&Number.isFinite(Date.parse(date)))events.push({direction,at:Date.parse(date),vehicle:!!visit.vehiclePlate?.trim(),unit:visit.unit?.displayName||"Unit not listed"});
    }
    set(events.sort((a,b)=>a.at-b.at));stampSet(Date.now());fail(false);
   }catch{if(active){fail(true);set([]);freeze(null);play(false)}}
   finally{busy=false;clearTimeout(timeout)}
  }
  void load();const timer=setInterval(load,30000);document.addEventListener("visibilitychange",load);
  return ()=>{active=false;ac.abort();clearInterval(timer);document.removeEventListener("visibilitychange",load)}
 },[]);
 useEffect(()=>{
  if(!playing||!replay)return;
  if(i>=replay.length-1){play(false);return}
  const t=setTimeout(()=>seek(n=>n+1),2200);return ()=>clearTimeout(t)
 },[playing,i,replay]);
 const feed=rows.filter(r=>!cars||r.vehicle),shown=replay??feed,at=replay?i:shown.length-1,e=shown[at];
 function jump(n:number){play(false);if(!replay)freeze(feed);seek(n)}
 return <section className="gate91" aria-label="Gate activity">
 <header><div><small>{replay?"RECORDED PLAYBACK":"GATE ACTIVITY"}</small><h2>{cars?"Visits with a plate":"Entry and exit log"}</h2></div>
 <label><input type="checkbox" checked={cars} onChange={ev=>{filter(ev.target.checked);freeze(null);play(false)}}/> Plate recorded</label></header>
 <p>{failed?"Gate log unavailable.":!stamp?"Checking gate log…":"From the latest 100 visits · "+(replay?"Frozen for playback":"Checked "+time91(stamp))}</p>
 {e?<><div className="event91"><strong>{e.direction} · {e.unit}</strong><span>{e.vehicle?"Plate recorded":"No plate recorded"} · {time91(e.at)}</span></div>
 <input type="range" aria-label="Recorded gate event" min="0" max={shown.length-1} value={at} onChange={ev=>jump(Number(ev.target.value))}/>
 <footer><button disabled={!at} onClick={()=>jump(at-1)}>Previous</button>
 <button disabled={shown.length<2} onClick={()=>{if(!replay)freeze(feed);if(at===shown.length-1)seek(0);play(!playing)}}>{playing?"Pause":at===shown.length-1?"Replay":"Play"}</button>
 <button disabled={at>=shown.length-1} onClick={()=>jump(at+1)}>Next</button>
 <span>{at+1} / {shown.length}</span>{replay&&<button onClick={()=>{play(false);freeze(null)}}>Return to latest</button>}</footer>
 </>:!failed&&!!stamp&&<p>No matching entries or exits.</p>}
 <p>Events play in order, not at actual speed. No vehicle locations or camera footage.</p>
 </section>
}
ADMIN91
cat > "$target/apps/admin/components/Sidebar.tsx" <<'ADMIN91'
"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { logout } from "@/lib/auth";

const NAV = [
  { href: "/overview",   label: "Overview" },
  { href: "/incident-map", label: "Estate monitor" },
  { href: "/emergency-services", label: "Emergency services" },
  { href: "/visitors",   label: "Visitors" },
  { href: "/residents",  label: "Residents" },
  { href: "/community", label: "Community" },
  { href: "/service-requests", label: "Jobs and services" },
  { href: "/onboarding", label: "Onboard estate" }
];

export default function Sidebar() {
  const path = usePathname();
  return (
    <aside className="app-sidebar w-56 bg-navy text-white min-h-screen p-4 flex flex-col">
      <h1 className="text-xl font-bold mb-6">OikusNexus</h1>
      <nav aria-label="Admin navigation" className="flex-1 space-y-1">
        {NAV.map((n,i) => (<div key={n.href}>{[0,3,7].includes(i)&&<p className="group90">{i===0?"Operations":i===3?"Estate services":"Setup"}</p>}
          <Link key={n.href} href={n.href} aria-current={path === n.href ? "page" : undefined}
            className={`block px-3 py-2 rounded ${path === n.href ? "bg-amber text-navy font-semibold" : "hover:bg-white/10"}`}>
            {n.label}
          </Link></div>
        ))}
      </nav>
      <button onClick={logout} className="text-left px-3 py-2 text-white/70 hover:text-white">
        Sign out
      </button>
    </aside>
  );
}
ADMIN91
cat > "$target/apps/admin/app/globals.css" <<'ADMIN91'
@tailwind base;
@tailwind components;
@tailwind utilities;
body { font-family: system-ui, -apple-system, sans-serif; }

/* Estate overview */
.estate-shell{--ink:#3d2119;--muted:#714d3e;--line:#e8d6ca;--green:#99381e;--paper:#fff8f2;display:flex;min-height:100vh;color:var(--ink);background:var(--paper)}
.estate-shell *:focus-visible{outline:3px solid #649a78;outline-offset:4px}
.estate-shell .app-sidebar{width:218px;flex:0 0 218px;min-height:100vh;padding:27px 16px 19px;background:#3d2119;color:#fff8f2}
.estate-shell .app-sidebar h1{display:flex;align-items:center;gap:9px;font-size:18px;letter-spacing:-.045em;margin:0 0 33px;padding:0 4px;white-space:nowrap}
.estate-shell .app-sidebar h1:before{content:'O';display:grid;place-items:center;width:34px;height:34px;border-radius:10px;background:#ffdec9;color:#3d2119;font-size:21px;font-weight:850}
.estate-shell .app-sidebar nav a{border-radius:10px;color:#ffdec9;font-size:14px;font-weight:600;transition:background .2s,color .2s}
.estate-shell .app-sidebar nav a[aria-current=page]{background:#ffdec9;color:#3d2119}
.estate-main{width:100%;min-width:0;max-width:1440px;margin:0 auto;padding:25px clamp(20px,3.8vw,56px) 16px}
.estate-header,.estate-utility,.estate-panel-header,.estate-gallery-footer{display:flex;align-items:center;justify-content:space-between;gap:12px}
.estate-header{margin-bottom:20px}
.estate-kicker{display:flex;align-items:center;gap:6px;color:#714d3e;font-size:10px;font-weight:800;letter-spacing:.14em;text-transform:uppercase}
.estate-header h1{font-size:clamp(30px,3.2vw,46px);line-height:1.06;font-weight:810;letter-spacing:-.066em;margin-top:6px}
.estate-utility{justify-content:flex-end}
.estate-data-status,.estate-button{display:inline-flex;align-items:center;justify-content:center;gap:7px;font-size:12px;font-weight:680;white-space:nowrap}
.estate-data-status{color:#714d3e}
.estate-data-status i{width:8px;height:8px;border-radius:50%;background:#448459}
.estate-data-status i[data-tone=amber]{background:#996116}
.estate-data-status i[data-tone=red]{background:#b02935}
.estate-button{min-height:40px;padding:0 11px;border-radius:9px;border:1px solid #e8d6ca;background:#fff}
.estate-button svg,.estate-panel .estate-kicker svg{width:15px;height:15px}
.estate-button:disabled{opacity:.68;cursor:wait}
.estate-button:hover:not(:disabled){background:#e4efe3}
.estate-hero{position:relative;isolation:isolate;display:flex;align-items:center;min-height:clamp(265px,28vw,340px);padding:30px clamp(22px,4vw,56px);overflow:hidden;border-radius:21px;background:#3d2119;color:#fff;box-shadow:0 15px 24px -20px #193b2a70}
.estate-hero:after{content:'';position:absolute;z-index:-1;inset:0;background:linear-gradient(90deg,#3d2119e8 0%,#3d2119c5 31%,#3d211948 68%,#3d211915 100%)}
.estate-hero-photo,.estate-gallery-photo img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.estate-hero-photo{z-index:-2;object-position:50% 52%;animation:estate-pan 4.6s cubic-bezier(.23,.65,.35,1) both}
.estate-hero-copy{max-width:470px;animation:estate-in .62s cubic-bezier(.18,.7,.38,1) both}
.estate-hero-tag{display:inline-flex;align-items:center;gap:6px;padding:5px 9px;background:#3d2119c7;border:1px solid #d7eadd66;border-radius:100px;color:#fff8f2;font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase}
.estate-hero-tag svg{width:14px;height:14px}
.estate-hero h2{max-width:16ch;font-family:Georgia,serif;font-weight:400;font-size:clamp(37px,4.6vw,72px);line-height:.98;letter-spacing:-.056em;margin:12px 0}
.estate-hero-copy>p:not(.estate-hero-tag){color:#fff8f2;font-size:14px;line-height:1.5;max-width:34ch}
.estate-hero-action,.estate-link{display:inline-flex;align-items:center;justify-content:center;gap:7px;font-weight:750;white-space:nowrap;transition:background .2s,color .2s}
.estate-hero-action{background:#ffdec9;color:#3d2119;padding:9px 12px;min-height:42px;font-size:13px;border-radius:9px;margin-top:17px}
.estate-hero-action:hover{background:#fff}
.estate-hero-action svg,.estate-link svg{width:17px;height:17px}
.estate-stats{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px;margin:18px 0}
.estate-stat,.estate-panel{background:#fff;border:1px solid var(--line);border-radius:15px;box-shadow:0 4px 9px #193b2a07}
.estate-stat{padding:14px 15px 15px;animation:estate-in .46s both}
.estate-stat:nth-child(2){animation-delay:.09s}
.estate-stat:nth-child(3){animation-delay:.18s}
.estate-stat-heading{display:flex;align-items:center;gap:8px}
.estate-icon{display:grid;flex:0 0 36px;width:36px;height:36px;place-items:center;border-radius:10px;background:#e5f0e4;color:#99381e}
.estate-icon[data-tone=amber]{background:#fcf1dd;color:#775019}
.estate-icon[data-tone=red]{background:#fbe7e8;color:#9a2835}
.estate-stat h2{font-size:13px;font-weight:750}
.estate-stat strong{display:block;font-size:36px;letter-spacing:-.062em;line-height:1.1;margin:8px 0 4px}
.estate-stat strong.estate-value-danger{color:#a32634}
.estate-stat p,.estate-empty{font-size:12px;line-height:1.4;color:var(--muted)}
.estate-detail-grid{display:grid;grid-template-columns:minmax(0,1.6fr) minmax(0,1fr);gap:14px}
.estate-panel{min-width:0;animation:estate-in .55s .18s both}
.estate-panel-header{padding:15px 16px 11px}
.estate-panel h2{font-size:clamp(18px,2vw,24px);font-weight:790;letter-spacing:-.042em;line-height:1.1;margin-top:4px}
.estate-link{font-size:12px;color:#99381e;min-height:38px;padding:0 6px;border-radius:6px}
.estate-link:hover{background:#e7f2e6}
.estate-empty{padding:20px 16px}
.estate-table-scroll{overflow-x:auto;border-radius:0 0 15px 15px}
.estate-table{width:100%;font-size:12px;text-align:left;border-collapse:collapse}
.estate-table th{color:#714d3e;background:#fff8f2;font-weight:700}
.estate-table th,.estate-table td{padding:9px 10px;overflow-wrap:anywhere}
.estate-table th:first-child,.estate-table td:first-child{padding-left:16px}
.estate-table td{border-top:1px solid #fff8f2}
.estate-table td:first-child{font-weight:700}
.estate-table time{color:#714d3e;white-space:normal}
.estate-badge{display:inline-flex;align-items:center;gap:5px;border-radius:99px;padding:3px 7px;font-size:10px;line-height:1.2;font-weight:760;background:#fff8f2;color:#714d3e;white-space:nowrap}
.estate-badge:before{content:'';width:5px;height:5px;border-radius:100%;background:currentColor}
.estate-badge[data-tone=green]{background:#e5f1e4;color:#215b39}
.estate-badge[data-tone=amber]{background:#fcf0d4;color:#785117}
.estate-badge[data-tone=red]{background:#fae5e7;color:#8e2632}
.estate-gallery-photo{position:relative;overflow:hidden;isolation:isolate;height:clamp(126px,14vw,184px);margin:0 12px;border-radius:11px;background:#3d2119}
.estate-gallery-photo:after{content:'';position:absolute;inset:45% 0 0;background:linear-gradient(transparent,#3d2119e8)}
.estate-gallery-photo img{opacity:0;transition:opacity .48s ease,transform .55s ease;transform:scale(1.045)}
.estate-gallery-photo img.is-visible{opacity:1;transform:scale(1)}
.estate-gallery-photo figcaption{position:absolute;z-index:1;left:12px;bottom:10px;color:#fff;font-size:14px;font-weight:740}
.estate-gallery-footer{padding:3px 10px 4px}
.estate-gallery-dots,.estate-gallery-controls{display:flex;align-items:center}
.estate-gallery-footer button{display:grid;place-items:center;width:40px;height:40px;border-radius:8px;color:#99381e}
.estate-gallery-footer button:hover{background:#e8f2e6}
.estate-gallery-controls button:first-child svg{transform:rotate(180deg)}
.estate-gallery-controls svg{width:17px;height:17px}
.estate-gallery-dots button{width:35px}
.estate-gallery-dots span{width:8px;height:8px;background:#97aa9b;border-radius:50%}
.estate-gallery-dots button[aria-pressed=true] span{background:#99381e;width:14px;border-radius:20px}
.estate-footer{display:flex;gap:10px;color:#714d3e;font-size:11px;font-weight:750;margin-top:15px}
.estate-footer span{font-weight:500}
.estate-error{background:#fae9ea;color:#82242e;padding:12px 15px;border-radius:9px;margin-top:12px;font-size:13px;font-weight:640}
@keyframes estate-pan{from{transform:scale(1.075) translateX(-.5%)}to{transform:scale(1) translateX(0)}}
@keyframes estate-in{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:translateY(0)}}
@media(max-width:1000px){.estate-shell .app-sidebar{width:175px;flex-basis:175px}.estate-main{padding-inline:19px}.estate-stat{padding-inline:11px}}
@media(max-width:800px){.estate-shell{display:block}.estate-shell .app-sidebar{width:100%;min-height:0;padding:8px 14px;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:5px 8px}.estate-shell .app-sidebar h1{margin:0;grid-column:1;grid-row:1}.estate-shell .app-sidebar>button{grid-column:2;grid-row:1;font-size:12px;min-height:42px}.estate-shell .app-sidebar nav{grid-column:1/-1;display:flex;gap:4px;flex-wrap:wrap}.estate-shell .app-sidebar nav a{margin:0;font-size:12px;padding:8px;min-height:34px}.estate-main{padding:16px 15px 15px}.estate-hero{min-height:265px}}
@media(max-width:600px){.estate-header{align-items:flex-start;margin-bottom:15px}.estate-utility{flex-direction:column;align-items:flex-end;gap:5px}.estate-hero{border-radius:15px}.estate-hero:after{background:linear-gradient(90deg,#3d2119e8,#3d211965)}.estate-stats{gap:6px;margin:12px 0}.estate-stat{padding:8px;border-radius:11px}.estate-stat-heading{flex-direction:column;align-items:flex-start;gap:5px}.estate-icon{width:30px;height:30px;flex-basis:30px}.estate-icon svg{width:17px;height:17px}.estate-stat h2{font-size:11px}.estate-stat strong{font-size:29px;margin-top:5px}.estate-stat p{font-size:10px}.estate-detail-grid{grid-template-columns:minmax(0,1fr);gap:12px}.estate-gallery-photo{height:175px}}
@media(prefers-reduced-motion:reduce){.estate-shell *,.estate-shell *:before,.estate-shell *:after{animation:none!important;transition:none!important}}

/* M77–78: shared management surfaces and accessible motion */
body.bg-gray-50,body .bg-gray-50,body .bg-slate-50{background-color:#fff8f2;color:#39251f}
body .bg-navy,body .bg-stone-800{background-color:#402219}
body .text-navy{color:#402219}
body .bg-amber{background-color:#ffdcc4;color:#442219}
body button.bg-amber{background:#94351d;color:white;border-radius:12px;min-height:44px}
body .text-blue-700,body .text-amber{color:#94351d}
body .bg-navy .text-amber{color:#ffdcc4}
body .text-gray-500,body .text-gray-600,body .text-gray-700{color:#68463a}
body .border-gray-200,body .border-gray-100{border-color:#ead9cc}
body .bg-gray-100,body .bg-slate-100{background-color:#f7eae0}
body .app-sidebar{background-color:#402219;background-image:linear-gradient(#fff1df0a 1px,transparent 1px),linear-gradient(90deg,#fff1df08 1px,transparent 1px);background-size:68px 34px}
body .app-sidebar nav a{border-radius:10px;min-height:44px}
body :is(input,textarea,select):not([type=checkbox]):not([type=radio]){border-color:#d6b8a7;border-radius:10px}
body :is(button,a,input,textarea,select):focus-visible{outline:3px solid #b6532c;outline-offset:3px}
body .app-sidebar :focus-visible{outline-color:#ffdcc4}
@media(prefers-reduced-motion:no-preference){
 body button,body .app-sidebar a{transition:background-color .16s ease,box-shadow .16s ease}
 body button:enabled:active{transform:translateY(1px)}
}
@media(prefers-reduced-motion:reduce){body *,body *::before,body *::after{scroll-behavior:auto!important;transition:none!important;animation:none!important}}

.nx-ops{padding:20px;overflow-wrap:anywhere}
.nx-ops h2{font-size:20px;font-weight:750}
.nx-ops div{border-top:1px solid var(--line);margin-top:14px;padding-top:12px}
.nx-ops h3{font-size:13px;font-weight:700;color:var(--green)}
.nx-ops strong{font-size:clamp(19px,2vw,26px);font-variant-numeric:tabular-nums}
.nx-ops p{color:var(--muted);font-size:13px}
.estate-hero:after{background:linear-gradient(90deg,#37190ffc 0%,#37190fea 32%,transparent 73%)}
@media(max-width:1050px){.estate-hero:after{background:linear-gradient(90deg,#37190ffa,#37190fc9 55%,#37190f22)}}
@media(max-width:600px){.estate-hero:after{background:#321409c9}}

/* White press state, including nested captions and navigation actions. */
body :is(button,[role="button"],[role="tab"],a,input[type="submit"],input[type="button"]):not(:disabled):not([aria-disabled="true"]):active,
body :is(button,[role="button"],[role="tab"],a):not(:disabled):not([aria-disabled="true"]):active * {
 background:#fff!important;color:#572b1c!important;border-color:#572b1c!important;transition:none!important;opacity:1!important;
}
body :is(button,[role="button"],[role="tab"],a):not(:disabled):not([aria-disabled="true"]):active{box-shadow:inset 0 0 0 1px #572b1c!important}

main :is(section,article,form).bg-white:not(.estate-hero){border:1px solid #ead9cc;border-radius:18px;box-shadow:0 4px 14px #47251908;padding:clamp(14px,2vw,24px);margin-bottom:16px}
main :is(section,article).bg-white > h2{border-left:4px solid #a04424;padding-left:12px;margin-bottom:14px;color:#4a261c}
main table thead{background:#fbece2;color:#612c1d}
main table tbody tr+tr{border-top:1px solid #ecdfd4}
main table td,main table th{padding:12px}
main :is(section,article) label{font-weight:600}

.group90{color:#efbfa4;font-size:10px;font-weight:750;letter-spacing:.13em;text-transform:uppercase;padding:14px 12px 4px}
.watch90,.layers90,.alarm90{display:flex;align-items:center;flex-wrap:wrap;gap:14px;background:#fff;border:1px solid #ead6c8;border-radius:18px;padding:18px;margin:14px 0;color:#402219}
.watch90>div{flex:1 1 128px}.watch90 p{font-size:13px;color:#714d3e}.watch90 b{font-size:25px}.go90{background:#92391e;color:white;padding:12px 16px;border-radius:12px;font-weight:700}
.alarm90{display:block;background:#fff1ee;color:#84241e;border-color:#d38a75;max-height:260px;overflow:auto}.alarm90 div{padding:10px 0;border-bottom:1px solid #eccbc0}.alarm90 h2,.alarm90 a{font-weight:bold}
.map90{background:#fff9f3;color:#422319}.map90>section{background:white;border:1px solid #ead6c8;border-radius:16px;padding:16px}.layers90 input{accent-color:#983821}.layers90 label{padding:6px}
.map90 .nxworld{background:#402219;border-color:#402219}.map90 .nxworld button,.map90 .nxworld select{background:#633727;color:white;border-color:#a5735d}.map90 .nxworld button:hover,.map90 .nxworld button:active{background:white;color:#402219}.map90 .nxworld .nxbar button:first-child{background:#ffe2ce;color:#402219}
.map90 .wide90{position:fixed;inset:0;z-index:9999;border-radius:0;overflow:auto;margin:0!important;display:flex;flex-direction:column}.map90 .wide90 .nxstage{flex:1;min-height:260px}.map90 .nxinfo,.map90 .nxfoot{color:#fff0e4}
@media(max-width:800px){.group90{display:none}.map90{padding:12px}.app-sidebar nav>div{flex:0 0 auto}.map90 .nxbar>*{font-size:13px!important}}

.map90 .gate91{border:1px solid #e8cdbb;background:#fffaf6;padding:20px;color:#422319}
.gate91 header,.gate91 footer,.event91{display:flex;gap:12px;flex-wrap:wrap;align-items:center;justify-content:space-between}
.gate91 small{letter-spacing:.15em;font-weight:800;color:#983820}.gate91 h2{font-weight:750;font-size:21px}
.gate91 p{font-size:13px;margin:9px 0;color:#704b3b}.event91{background:#422319;border-radius:14px;padding:16px;color:white}.event91 span{color:#ffe0c7;font-size:14px}
.gate91 input{accent-color:#963e24}.gate91 input[type=range]{width:100%;margin:16px 0}.gate91 footer{justify-content:flex-start}
.gate91 button{background:#943b23;color:white;border-radius:12px;padding:11px 16px}.gate91 button:disabled{opacity:.48}.gate91 button:active{background:white;color:#402219}
ADMIN91
