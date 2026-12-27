#!/usr/bin/env bash
# Oikus Nexus M127. Restore the published M126 base, then apply verified updates.
set -euo pipefail
target=${1:-.}
temp127=$(mktemp -d)
trap 'rm -rf -- "$temp127"' EXIT
base127="$temp127/base.sh"
rev127=8d94ef14703273638bf0508592ddb69bab04843e
path127=.github/workflows/m20-guard-position.sh
if ! git show "$rev127:$path127" > "$base127" 2>/dev/null; then
  curl -fsSL --retry 3 --max-time 50 "https://raw.githubusercontent.com/danieldreamworks144-creator/oikus_nexus/$rev127/$path127" -o "$base127"
fi
node -e 'const b=require("fs").readFileSync(process.argv[1]);if(require("crypto").createHash("sha256").update(b).digest("hex")!=="8e60eea6bd85a49f59a6f936b44ec28d10def4dc95dd957c0bcb4196531918af")throw Error("Wrong M126 base")' "$base127"
# M130: distinguish README scaffolds from generated apps. Check the pinned source first.
node - "$base127" <<'PATCH130'
const fs=require('fs'),path=process.argv[2];let src=fs.readFileSync(path,'utf8');
function change(a,b){if(src.split(a).length!==2)throw Error('M130 base mismatch: '+a);src=src.replace(a,()=>b)}
change("if(!fs.existsSync(root+name.split('/')[0]))continue;", "if(name.startsWith('mobile-')&&!fs.existsSync(root+name.split('/')[0]+'/App.tsx'))continue;");
change('if(fs.existsSync(app)){',"if(fs.existsSync(app+'/App.tsx')){");
change("if(file.startsWith('mobile-guard/')&&!fs.existsSync(path))continue;", "if(file.startsWith('mobile-guard/')&&!fs.existsSync(path))continue; if(file.startsWith('admin/')&&!fs.existsSync(root+'admin/package.json'))continue;");
fs.writeFileSync(path,src);
PATCH130
bash "$base127" "$target" 
node - "$target" "$temp127" <<'NEXUS127'
const fs=require("fs"),root=process.argv[2]+"/apps/";
const hash=b=>require("crypto").createHash("sha256").update(b).digest("hex");
const writes=[];
const text=[
 [
  "export type CallRole = 'RESIDENT' | 'GUARD' | 'ADMIN';\n",
  "export type CallState = 'RINGING' | 'ACCEPTED' | 'DECLINED' | 'MISSED' | 'ENDED';\n",
  "export type CallParty = { userId:string; estateId:string; role:CallRole; active:boolean };\n",
  "export type CallSession = { id:string; caller:CallParty; callee:CallParty; state:CallState; startedAt:number; answeredAt?:number; endedAt?:number };\n",
  "export const RING_MS = 30_000;\n",
  "function eligible(p:CallParty) {\n",
  "  return p.active===true && !!p.estateId?.trim() && !!p.userId?.trim() &&\n",
  "    ['RESIDENT','GUARD','ADMIN'].includes(p.role);\n",
  "}\n",
  "export function canCall(a:CallParty,b:CallParty) {\n",
  "  return eligible(a) && eligible(b) && a.estateId===b.estateId && a.userId!==b.userId &&\n",
  "    (a.role!=='RESIDENT'||b.role!=='RESIDENT');\n",
  "}\n",
  "export function createCall(id:string,a:CallParty,b:CallParty,now=Date.now()):CallSession {\n",
  "  if(!canCall(a,b)) throw Error('Call not permitted');\n",
  "  return {id,caller:a,callee:b,state:'RINGING',startedAt:now};\n",
  "}\n",
  "// For use by the server timer and when loading history.\n",
  "export function expireCall(c:CallSession,now=Date.now()):CallSession {\n",
  "  const expires=c.startedAt+RING_MS;\n",
  "  return c.state==='RINGING' && now>=expires\n",
  "    ? {...c,state:'MISSED',endedAt:expires} : c;\n",
  "}\n",
  "\n",
  "// Use only with a server-loaded call and authenticated user.\n",
  "export function signalRecipient(c:CallSession,actor:CallParty,kind:'offer'|'answer'|'ice'):string {\n",
  "  const outgoing=actor.userId===c.caller.userId;\n",
  "  const own=outgoing?c.caller:c.callee;\n",
  "  if(c.state!=='ACCEPTED'||!canCall(c.caller,c.callee)||!eligible(actor)||\n",
  "     actor.userId!==own.userId||actor.estateId!==own.estateId||actor.role!==own.role)\n",
  "    throw Error('Call unavailable');\n",
  "  if(kind!=='ice' && kind!==(outgoing?'offer':'answer'))throw Error('Invalid signal');\n",
  "  return outgoing?c.callee.userId:c.caller.userId;\n",
  "}\n",
  "export function transition(c:CallSession,actor:string,next:CallState,now=Date.now()):CallSession {\n",
  "  const caller=actor===c.caller.userId, callee=actor===c.callee.userId;\n",
  "  if(!caller&&!callee) throw Error('Not a participant');\n",
  "  const current=expireCall(c,now);\n",
  "  if(current!==c)return current;\n",
  "  if(c.state==='RINGING'&&next==='ACCEPTED'&&callee)return {...c,state:next,answeredAt:now};\n",
  "  if(c.state==='RINGING'&&next==='DECLINED'&&callee)return {...c,state:next,endedAt:now};\n",
  "  if(next==='ENDED'&&(c.state==='ACCEPTED'||(c.state==='RINGING'&&caller)))return {...c,state:next,endedAt:now};\n",
  "  throw Error('Invalid call transition');\n",
  "}\n"
 ],
 [
  "import {NotificationsService} from \"../notifications/notifications.service\";\n",
  "import {Optional,Body,Controller,Post,Header,ForbiddenException,ConflictException,BadRequestException,ServiceUnavailableException} from \"@nestjs/common\";\n",
  "import {IsString,IsIn,MaxLength,IsOptional} from \"class-validator\";\n",
  "import {randomUUID,createHmac} from \"node:crypto\";\n",
  "import {CurrentUser} from \"../auth/decorators/current-user.decorator\";\n",
  "import {Roles} from \"../auth/decorators/roles.decorator\";\n",
  "import {AuthUser,requireEstate} from \"../auth/types\";\n",
  "import {withTenant} from \"../prisma/tenant\";\n",
  "import {CallParty,CallSession,createCall,transition,expireCall,signalRecipient} from \"./calling-core\";\n",
  "const roles:Record<string,CallParty[\"role\"]>={RESIDENT:\"RESIDENT\",HOUSEHOLD_MEMBER:\"RESIDENT\",GUARD:\"GUARD\",SUPERVISOR:\"GUARD\",ESTATE_ADMIN:\"ADMIN\"};\n",
  "class VoiceRequest {\n",
  " @IsIn([\"sleep\",\"join\",\"poll\",\"leave\",\"call\",\"accept\",\"decline\",\"end\",\"offer\",\"answer\",\"ice\"]) action!:string;\n",
  " @IsOptional() @IsString() @MaxLength(40) session?:string;\n",
  " @IsOptional() @IsString() @MaxLength(40) id?:string;\n",
  " @IsOptional() @IsString() @MaxLength(32000) data?:string;\n",
  "}\n",
  "type Peer=CallParty & {name:string,session:string,last:number,asleep?:boolean};\n",
  "type Signal={kind:string,data:string};\n",
  "type Room={call:CallSession,a:Peer,b:Peer,fromA:Signal[],fromB:Signal[]};\n",
  "const brief=(p:Peer)=>({id:p.userId,name:p.name,role:p.role});\n",
  "function servers(){\n",
  " const host=process.env.NEXUS_TURN_HOST,key=process.env.NEXUS_TURN_SECRET;\n",
  " if(!host||!key||!/^[a-z0-9.-]+$/i.test(host))return [];\n",
  " const username=Math.floor(Date.now()/1000+3600)+\":\"+randomUUID();\n",
  " return [{urls:[\"turn:\"+host+\":3478?transport=udp\",\"turns:\"+host+\":5349?transport=tcp\"],username,credential:createHmac(\"sha1\",key).update(username).digest(\"base64\")}];\n",
  "}\n",
  "@Controller(\"me/voice\")\n",
  "@Roles(...Object.keys(roles))\n",
  "export class VoiceController{\n",
  " constructor(@Optional() private readonly alerts?:NotificationsService){}\n",
  " private peers=new Map<string,Peer>();\n",
  " private rooms=new Map<string,Room>();\n",
  " private recent=new Map<string,{peer:ReturnType<typeof brief>,state:string,at:number}>();\n",
  " private attempts=new Map<string,number[]>();\n",
  " private finish(r:Room,now:number){\n",
  "  this.rooms.delete(r.call.id);\n",
  "  for(const p of [r.a,r.b])this.recent.set(p.estateId+\":\"+p.userId,{peer:brief(p===r.a?r.b:r.a),state:r.call.state===\"MISSED\"&&p===r.a?\"NO ANSWER\":r.call.state,at:now});\n",
  "  r.fromA.length=r.fromB.length=0;\n",
  " }\n",
  " private sweep(now:number){\n",
  "  for(const [k,p] of this.peers)if(now-p.last>(p.asleep?600000:15000))this.peers.delete(k);\n",
  "  for(const r of this.rooms.values()){\n",
  "   r.call=expireCall(r.call,now);\n",
  "   if(r.call.state===\"MISSED\"){this.finish(r,now);continue}\n",
  "   if([r.a,r.b].some(p=>!this.peers.has(p.userId))||now-r.call.startedAt>=1800000){\n",
  "    r.call.state=\"ENDED\";this.finish(r,now);\n",
  "   }\n",
  "  }\n",
  "  for(const [k,x] of this.recent)if(now-x.at>900000)this.recent.delete(k);\n",
  "  for(const [k,x] of this.attempts)if(now-x[x.length-1]>60000)this.attempts.delete(k);\n",
  " }\n",
  " private timer=setInterval(()=>this.sweep(Date.now()),5000);\n",
  " onModuleDestroy(){clearInterval(this.timer)}\n",
  " @Post() @Header(\"Cache-Control\",\"no-store\")\n",
  " async run(@CurrentUser() u:AuthUser & {impersonatedBy?:string},@Body() req:VoiceRequest){\n",
  "  if(process.env.NEXUS_VOICE_PILOT===\"0\")throw new ServiceUnavailableException(\"Voice pilot off\");\n",
  "  const estateId=requireEstate(u),role=roles[u.role],userId=u.userId;\n",
  "  if(!role||!userId||u.impersonatedBy)throw new ForbiddenException();\n",
  "  const row=await withTenant(estateId,tx=>tx.user.findFirst({where:{id:userId,estateId,role:u.role as any,status:\"ACTIVE\",deletedAt:null},select:{name:true}}));\n",
  "  if(!row)throw new ForbiddenException();\n",
  "  const now=Date.now();this.sweep(now);\n",
  "  let me=this.peers.get(userId);\n",
  "  if(req.action===\"join\"){\n",
  "   if(me)throw new ConflictException(\"Already available\");\n",
  "   me={userId,estateId,role,name:row.name||role,active:true,last:now,session:randomUUID()};\n",
  "   this.peers.set(userId,me);\n",
  "  }\n",
  "  if(!me||me.estateId!==estateId||me.role!==role||(req.action!==\"join\"&&me.session!==req.session))throw new ForbiddenException();\n",
  "  me.last=now;if(req.action===\"poll\")me.asleep=false;\n",
  "  const room=(p:Peer)=>Array.from(this.rooms.values()).find(r=>r.a===p||r.b===p);\n",
  "  let r=room(me);\n",
  "  if(req.action===\"sleep\"){\n",
  "   if(r?.call.state===\"ACCEPTED\"||r?.a===me)throw new ConflictException();\n",
  "   me.asleep=true;return {sleeping:true};\n",
  "  }\n",
  "  if(req.action===\"leave\"){this.peers.delete(userId);this.sweep(now);return {left:true}}\n",
  "  if(req.action===\"call\"){\n",
  "   const other=this.peers.get(req.id||\"\");\n",
  "   if(!other||other.estateId!==estateId||role===other.role)throw new ForbiddenException();\n",
  "   if(r||room(other))throw new ConflictException(\"Busy\");\n",
  "   const times=(this.attempts.get(userId)||[]).filter(t=>now-t<60000);\n",
  "   if(times.length>=5)throw new ConflictException(\"Wait before calling again\");\n",
  "   this.attempts.set(userId,[...times,now]);\n",
  "   r={call:createCall(randomUUID(),me,other,now),a:me,b:other,fromA:[],fromB:[]};\n",
  "   this.rooms.set(r.call.id,r);\n",
  "   if(other.asleep&&this.alerts)void this.alerts.notifyUser(estateId,other.userId,{title:\"Incoming estate call\",body:\"Open Nexus to answer.\",data:{type:\"voice127\"}}).catch(()=>{});\n",
  "  }else if(![\"poll\",\"join\"].includes(req.action)){\n",
  "   if(!r||r.call.id!==req.id)throw new ConflictException(\"Call closed\");\n",
  "   const kind=req.action;\n",
  "   if(kind===\"offer\"||kind===\"answer\"||kind===\"ice\"){\n",
  "    try{signalRecipient(r.call,me,kind)}catch{throw new ForbiddenException()}\n",
  "    const list=r.a===me?r.fromA:r.fromB;\n",
  "    if(!req.data||list.length>=100||kind!==\"ice\"&&list.some(x=>x.kind===kind)||kind===\"answer\"&&!r.fromA.some(x=>x.kind===\"offer\"))throw new BadRequestException();\n",
  "    list.push({kind,data:req.data});return {sent:true};\n",
  "   }\n",
  "   try{r.call=transition(r.call,userId,kind===\"accept\"?\"ACCEPTED\":kind===\"decline\"?\"DECLINED\":\"ENDED\",now)}catch{throw new ConflictException()}\n",
  "   if(r.call.endedAt){this.finish(r,now);r=undefined}\n",
  "  }\n",
  "  const outgoing=r?.a===me;\n",
  "  return {session:me.session,servers:r?.call.state===\"ACCEPTED\"&&now-(r.call.answeredAt||0)<20000?servers():undefined,recent:this.recent.get(estateId+\":\"+userId),\n",
  "   contacts:r?[]:Array.from(this.peers.values()).filter(p=>p.estateId===estateId&&p.role!==role&&!room(p)).map(brief),\n",
  "   call:r?{id:r.call.id,peer:brief(outgoing?r.b:r.a),outgoing,state:r.call.state,signals:outgoing?r.fromB:r.fromA}:null};\n",
  " }\n",
  "}\n"
 ],
 [
  "import {VoiceController} from \"./voice.controller\";\n"
 ],
 [
  "@Module({ controllers: [MeController,VoiceController], providers: [MeService, PrismaService] })\n"
 ],
 [
  "    });\n"
 ],
 [
  "import React,{useEffect,useState} from \"react\";\n",
  "import {AppState,Modal,Pressable,ScrollView,Text,View,Vibration,PermissionsAndroid,Platform} from \"react-native\";\n",
  "import {RTCPeerConnection,RTCSessionDescription,RTCIceCandidate,mediaDevices} from \"react-native-webrtc\";\n",
  "import {api} from \"../api\";\n",
  "import {useVoice} from \"./useVoice\";\n",
  "const media={\n",
  " async mic(){\n",
  "  if(Platform.OS===\"android\"&&await PermissionsAndroid.request(PermissionsAndroid.PERMISSIONS.RECORD_AUDIO)!==\"granted\")throw Error();\n",
  "  return mediaDevices.getUserMedia({audio:true,video:false});\n",
  " },\n",
  " create:(servers:any)=>new RTCPeerConnection({iceServers:servers}),\n",
  " desc:(d:any)=>new RTCSessionDescription(d),candidate:(c:any)=>new RTCIceCandidate(c),\n",
  " play:()=>{},clear:()=>{}\n",
  "};\n",
  "import * as Notifications from \"expo-notifications\";\n",
  "import {registerForPush} from \"../lib/notifications\";\n",
  "const VoiceContext=React.createContext(()=>{});\n",
  "export default function Voice127(){\n",
  " const open=React.useContext(VoiceContext);\n",
  " return <Pressable accessibilityRole=\"button\" onPress={open} style={{backgroundColor:\"#873921\",padding:12,borderRadius:16,marginVertical:5}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>Estate calls</Text></Pressable>\n",
  "}\n",
  "export function VoiceHost({children}:{children:React.ReactNode}){\n",
  " const [open,set]=useState(false),v=useVoice(api,media);\n",
  " const current=React.useRef(v),push=React.useRef(false);current.current=v;\n",
  " function leave(){v.close();set(false)}\n",
  " useEffect(()=>{\n",
  "  let alive=true;\n",
  "  const listener=AppState.addEventListener(\"change\",s=>{\n",
  "   if(s===\"background\")current.current.background(push.current);\n",
  "   if(s===\"active\")current.current.resume();\n",
  "  });\n",
  "  const tap=Notifications.addNotificationResponseReceivedListener(response=>{\n",
  "   if(response.notification.request.content.data?.type===\"voice127\"){current.current.resume();set(true)}\n",
  "  });\n",
  "  return()=>{alive=false;listener.remove();tap.remove()};\n",
  " },[]);\n",
  " useEffect(()=>{\n",
  "  if(!v.active){push.current=false;return}\n",
  "  let alive=true;\n",
  "  void (async()=>{\n",
  "   if(Platform.OS!==\"android\"||!(await Notifications.getPermissionsAsync()).granted)return;\n",
  "   await Notifications.setNotificationChannelAsync(\"calls127\",{name:\"Estate calls\",importance:Notifications.AndroidImportance.HIGH,sound:\"default\"});\n",
  "   const token=await registerForPush();if(alive)push.current=!!token;\n",
  "  })().catch(()=>{});\n",
  "  return()=>{alive=false};\n",
  " },[v.active]);\n",
  " useEffect(()=>{if(v.ring){Vibration.vibrate([0,350,800],true);return()=>Vibration.cancel()}},[v.ring]);\n",
  " function button(label:string,fn:()=>void,disabled=false,index=0){\n",
  " return <Pressable key={index+label} accessibilityRole=\"button\" disabled={disabled} onPress={fn} style={{backgroundColor:disabled?\"#775547\":\"#873921\",padding:13,borderRadius:16,marginVertical:4}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>{label}</Text></Pressable>}\n",
  " return <VoiceContext.Provider value={()=>set(true)}>\n",
  " {children}\n",
  " {!open&&v.active&&<Pressable accessibilityRole=\"button\" onPress={()=>set(true)} style={{backgroundColor:v.ring?\"#146048\":\"#552B1D\",padding:12}}>\n",
  " <Text accessibilityLiveRegion=\"assertive\" style={{color:\"white\",fontWeight:\"700\",textAlign:\"center\"}}>{v.title} · {v.ring?\"Answer or decline\":\"Open calls\"}</Text></Pressable>}\n",
  " <Modal visible={open} animationType=\"slide\" onRequestClose={()=>set(false)}>\n",
  " <View style={{backgroundColor:\"#FFF8EF\",flex:1,paddingHorizontal:22,paddingTop:50,paddingBottom:28}}>\n",
  " <Text style={{fontSize:12,color:\"#8B3920\",letterSpacing:2}}>OIKUS NEXUS</Text>\n",
  " <Text accessibilityLiveRegion=\"polite\" style={{fontWeight:\"800\",fontSize:26,marginVertical:15,color:\"#39251F\"}}>{v.title}</Text>\n",
  " <Text style={{color:\"#614336\",marginBottom:18}}>{v.hint}</Text>\n",
  " <ScrollView>{v.items.map(([name,fn],i)=>button(name,fn,v.busy,i))}</ScrollView>\n",
  " {v.active&&button(\"Return to Nexus\",()=>set(false))}\n",
  " {button(v.active?\"Go offline and close\":\"Close\",leave)}\n",
  " </View></Modal></VoiceContext.Provider>\n",
  "}\n"
 ],
 [
  "import {VoiceHost} from \"./src/screens/Voice127\";\n"
 ],
 [
  " return <><Dialog88/><StatusBar style=\"dark\"/>{page===\"home\"?<VoiceHost><HomeScreen onLogout={account}/></VoiceHost>:page===\"login\"?<LoginScreen onLoggedIn={()=>show(\"home\")}/>:<View style={{flex:1,justifyContent:\"center\",padding:28,backgroundColor:\"#FFF9F3\"}}>\n"
 ],
 [
  "import {useState,useRef,useEffect} from \"react\";\n",
  "export function useVoice(api:any,media:any){\n",
  " const [view,show]=useState<any>({}),[note,say]=useState(\"\"),[muted,mute]=useState(false),[busy,wait]=useState(false);\n",
  " const live=useRef<any>(null);\n",
  " function stop(x:any){\n",
  "  if(x!==live.current)return;\n",
  "  live.current=null;clearInterval(x.timer);clearTimeout(x.watch);\n",
  "  x.stream?.getTracks().forEach((t:any)=>t.stop());x.pc?.close();media.clear();\n",
  "  if(x.session)void post(x,\"leave\").catch(()=>{});\n",
  " }\n",
  " function close(message=\"\"){const x=live.current;if(x)stop(x);show({});mute(false);wait(false);say(message)}\n",
  " useEffect(()=>()=>{if(live.current)stop(live.current)},[]);\n",
  " function post(x:any,action:string,id?:string,data?:string){\n",
  "  return api(\"/me/voice\",{method:\"POST\",body:JSON.stringify({session:x.session,action,id,data})});\n",
  " }\n",
  " async function connect(x:any,c:any){\n",
  "  if(!x.pc){\n",
  "   x.watch=setTimeout(()=>{if(live.current===x)close(\"Audio timed out. Check your connection.\")},30000);\n",
  "   const stream=await media.mic();\n",
  "   if(live.current!==x){stream.getTracks().forEach((t:any)=>t.stop());return}\n",
  "   x.stream=stream;\n",
  "   const pc=x.pc=media.create(x.servers);\n",
  "   const send=(kind:string,data:string)=>post(x,kind,c.id,data);\n",
  "   pc.onicecandidate=(e:any)=>{if(e.candidate&&live.current===x&&x.pc===pc)void send(\"ice\",JSON.stringify(e.candidate.toJSON())).catch(()=>{if(live.current===x&&x.pc===pc)close(\"Connection interrupted.\")})};\n",
  "   pc.ontrack=(e:any)=>{if(live.current===x&&x.pc===pc)media.play(e.streams[0])};\n",
  "   pc.onconnectionstatechange=()=>{if(live.current!==x||x.pc!==pc)return;\n",
  "    if(pc.connectionState===\"connected\"){clearTimeout(x.watch);say(\"Connected\")}\n",
  "    if(pc.connectionState===\"failed\")close(\"Could not connect audio.\");\n",
  "   };\n",
  "   stream.getTracks().forEach((t:any)=>pc.addTrack(t,stream));\n",
  "   if(c.outgoing){\n",
  "    const offer=await pc.createOffer();await pc.setLocalDescription(offer);\n",
  "    await send(\"offer\",offer.sdp);\n",
  "   }\n",
  "  }\n",
  "  const pc=x.pc;\n",
  "  const desc=c.signals.find((s:any)=>s.kind!==\"ice\");\n",
  "  if(desc&&!x.remote){\n",
  "   await pc.setRemoteDescription(media.desc({type:desc.kind,sdp:desc.data}));x.remote=true;\n",
  "   if(!c.outgoing){\n",
  "    const answer=await pc.createAnswer();await pc.setLocalDescription(answer);\n",
  "    await post(x,\"answer\",c.id,answer.sdp);\n",
  "   }\n",
  "  }\n",
  "  if(x.remote)for(const s of c.signals)if(s.kind===\"ice\"&&!x.ice.has(s.data)){\n",
  "   await pc.addIceCandidate(media.candidate(JSON.parse(s.data)));x.ice.add(s.data);\n",
  "  }\n",
  " }\n",
  " async function run(action:string,id?:string){\n",
  "  if(action===\"join\"&&live.current)return;\n",
  "  if(action===\"join\"&&!live.current){\n",
  "   const obj:any={last:Date.now(),ice:new Set()};live.current=obj;\n",
  "   obj.timer=setInterval(()=>{if(live.current!==obj||obj.asleep)return;if(Date.now()-obj.last>14000)close(\"Session expired. Reopen calls.\");else void run(\"poll\")},1800);\n",
  "  }\n",
  "  const x=live.current;if(!x||x.asleep)return;\n",
  "  if(x.lock){if(action===\"end\"||action===\"decline\")close();else if(action!==\"poll\")x.pending=[action,id];return}\n",
  "  x.lock=true;if(action!==\"poll\"){wait(true);say(\"\")}\n",
  "  try{\n",
  "   const v=await post(x,action,id);\n",
  "   if(live.current!==x){if(action===\"join\")void post(v,\"leave\").catch(()=>{});return}\n",
  "   x.session=v.session;x.last=Date.now();if(v.servers)x.servers=v.servers;\n",
  "   x.call=v.call;show(v);\n",
  "   if(x.asleep)return;\n",
  "   if(!v.call&&x.pc){\n",
  "    clearTimeout(x.watch);const old=x.pc;x.pc=null;x.stream.getTracks().forEach((t:any)=>t.stop());old.close();media.clear();x.stream=null;x.ice.clear();x.remote=false;mute(false);say(\"\");\n",
  "   }\n",
  "   if(v.call?.state===\"ACCEPTED\"){\n",
  "    try{await connect(x,v.call)}catch{if(live.current===x)close(\"Audio unavailable. Check microphone access and network.\")}\n",
  "   }\n",
  "  }catch{if(live.current===x){if(action===\"call\")say(\"Contact unavailable or busy.\");else close(\"Voice session unavailable. Try again shortly.\")}}\n",
  "  finally{if(live.current===x){x.lock=false;wait(false);if(x.pending){const [next,key]=x.pending;x.pending=null;void run(next,key)}}}\n",
  " }\n",
  " function background(canNotify:boolean){\n",
  "  const x=live.current;if(!x)return;\n",
  "  if(x.pc||x.call||!x.session||!canNotify){close();return}\n",
  "  x.asleep=true;\n",
  "  void post(x,\"sleep\").then(()=>{if(live.current===x&&!x.asleep)void run(\"poll\")}).catch(()=>{if(live.current===x&&x.asleep)close()});\n",
  " }\n",
  " function resume(){\n",
  "  const x=live.current;\n",
  "  if(!x||!x.asleep)return;\n",
  "  x.asleep=false;x.last=Date.now();void run(\"poll\");\n",
  " }\n",
  " function toggle(){const stream=live.current?.stream;if(!stream)return;\n",
  " stream.getAudioTracks().forEach((t:any)=>t.enabled=muted);mute(!muted)}\n",
  " const c=view.call,items:[string,()=>void][]=[];\n",
  " if(!view.session)items.push([\"Become available\",()=>void run(\"join\")]);\n",
  " else if(c){\n",
  "  if(c.state===\"RINGING\"&&!c.outgoing)items.push([\"Answer\",()=>void run(\"accept\",c.id)],[\"Decline\",()=>void run(\"decline\",c.id)]);\n",
  "  else {if(c.state===\"ACCEPTED\")items.push([muted?\"Unmute\":\"Mute\",toggle]);items.push([\"Hang up\",()=>void run(\"end\",c.id)])}\n",
  " }else{\n",
  "  for(const p of view.contacts)items.push([(p.id===view.recent?.peer.id?\"Call back \":\"Call \")+p.name+\" · \"+p.role,()=>void run(\"call\",p.id)]);\n",
  " }\n",
  " const title=c?c.peer.name+\" · \"+(c.state===\"RINGING\"?(c.outgoing?\"Ringing\":\"Incoming call\"):\"Voice call\"):view.session?\"Available for calls\":\"Estate calls\";\n",
  " const hint=note||(c?\"Connecting securely…\":view.session?(view.recent?view.recent.state+\" · \"+view.recent.peer.name:view.contacts.length?\"Choose a contact\":\"No contacts available\"):\"Your name and role will be visible to other eligible people in your estate until you go offline.\");\n",
  " return {title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n",
  "}\n"
 ],
 [
  "import Voice127 from \"./Voice127\";\n"
 ],
 [
  " <Voice127/>\n"
 ],
 [
  "const {withGradleProperties}=require(\"expo/config-plugins\");\n",
  "module.exports=config=>withGradleProperties(config,mod=>{\n",
  " const key=\"android.minSdkVersion\";\n",
  " const current=mod.modResults.find(x=>x.type===\"property\"&&x.key===key);\n",
  " if(current)current.value=String(Math.max(24,Number(current.value)||24));\n",
  " else mod.modResults.push({type:\"property\",key,value:\"24\"});\n",
  " return mod;\n",
  "});\n"
 ],
 [
  "        \"RECORD_AUDIO\",\n",
  "        \"MODIFY_AUDIO_SETTINGS\",\n",
  "        \"VIBRATE\",\n",
  "        \"ACCESS_NETWORK_STATE\",\n",
  "        \"INTERNET\"\n"
 ],
 [
  "      ],\n",
  "      \"./withVoice127.js\"\n"
 ],
 [
  "    \"expo-image-manipulator\": \"~12.0.5\",\n",
  "    \"react-native-webrtc\": \"124.0.7\"\n"
 ],
 [
  "    \"icon\": \"./src/screens/mark.png\",\n",
  "    \"plugins\": [\n",
  "      \"./withVoice127.js\"\n",
  "    ]\n"
 ],
 [
  "\"use client\";\n",
  "import {useRef,useState,useEffect} from \"react\";\n",
  "import {api} from \"@/lib/api\";\n",
  "import {useVoice} from \"./useVoice\";\n",
  "export default function Voice127(){\n",
  " const ref=useRef<HTMLAudioElement>(null),[blocked,set]=useState(false);\n",
  " const v=useVoice(api,{\n",
  "  mic:()=>navigator.mediaDevices.getUserMedia({audio:true,video:false}),\n",
  "  create:(servers:any)=>new RTCPeerConnection({iceServers:servers}),\n",
  "  desc:(d:any)=>d,candidate:(c:any)=>c,\n",
  "  play:(s:MediaStream)=>{if(ref.current){ref.current.srcObject=s;void ref.current.play().catch(()=>set(true))}},\n",
  "  clear:()=>{if(ref.current)ref.current.srcObject=null;set(false)}\n",
  " });\n",
  " useEffect(()=>{const leave=()=>v.close();window.addEventListener(\"pagehide\",leave);return()=>window.removeEventListener(\"pagehide\",leave)},[]);\n",
  " return <section style={{background:\"#fff7ed\",padding:\"16px 4%\",color:\"#482317\"}}>\n",
  " <strong aria-live=\"polite\">{v.title}</strong><p>{v.hint}</p>\n",
  " <audio autoPlay ref={ref} controls={blocked}/>\n",
  " {v.items.map(([label,go],i)=><button key={i} disabled={v.busy} onClick={go} style={{background:\"#853B24\",color:\"white\",padding:12,borderRadius:12,margin:4}}>{label}</button>)}\n",
  " {v.active&&<button onClick={()=>v.close()}>Go offline</button>}\n",
  " </section>\n",
  "}\n"
 ],
 [
  " <Voice127/><Command98/><Insights113/>\n"
 ],
 [
  "        ...(payload.data?.type===\"voice127\"?{channelId:\"calls127\",priority:\"high\",sound:\"default\",ttl:25}:{}),\n"
 ]
].map(parts=>parts.join(""));
const updates=[
 [
  "api/src/me/calling-core.ts",
  null,
  "c82c1574327d573ba7b94ab27953fbf1a8da6c36318f9e24db287e6a8c3af35b",
  [
   [
    0,
    0,
    0
   ]
  ]
 ],
 [
  "api/src/me/voice.controller.ts",
  null,
  "5394ae39bf5c85cb1ad36b94d1c97f425300acfafe6d4ae5d9534691b19d931f",
  [
   [
    0,
    0,
    1
   ]
  ]
 ],
 [
  "api/src/me/me.module.ts",
  "092bdd09c670baf57bdd07ea7ed17463816249bf4217573280bc188a433d68c3",
  "e09cc469b4397185f730200fc774beda082e5c5eba2a418228f4de07b9eea6de",
  [
   [
    4,
    1,
    3
   ],
   [
    0,
    0,
    2
   ]
  ]
 ],
 [
  "mobile-resident/src/lib/notifications.ts",
  "c6407b80ec7db4bc6a6d9b6108ab6dbacd5e55e0f3d49b2b6d0041d623b782a8",
  "58a30c5e399f23a2dadccf181d581f0174ac4ec6af187edd625c97ea463cacbf",
  [
   [
    48,
    1,
    4
   ]
  ]
 ],
 [
  "mobile-resident/src/screens/Voice127.tsx",
  null,
  "205bbc9bbd77ce4e5e838c08dd4818d92153f2761dffe9403986e95f2a710bfc",
  [
   [
    0,
    0,
    5
   ]
  ]
 ],
 [
  "mobile-resident/App.tsx",
  "4fb128d7a899b41ff9b5e3e5584d38c63f03833da1ea05d4de539cf7b314cd00",
  "e18f107fe98bd0492e9402dcf04cfbd16b106f1e1dfe107d2a53de9eea347714",
  [
   [
    30,
    1,
    7
   ],
   [
    6,
    0,
    6
   ]
  ]
 ],
 [
  "mobile-resident/src/screens/useVoice.ts",
  null,
  "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1",
  [
   [
    0,
    0,
    8
   ]
  ]
 ],
 [
  "mobile-resident/src/screens/HomeScreen.tsx",
  "8af4071c17f7e5c3189cae40ddfc0cd92a0a9411ff7bc1225eecc1eef2e6c5e1",
  "846ece70a53489364a9e0dd4d1f1f0ea72137127fac791e1197a395c58e7d8c9",
  [
   [
    730,
    0,
    10
   ],
   [
    4,
    0,
    9
   ]
  ]
 ],
 [
  "mobile-resident/withVoice127.js",
  null,
  "4bab7f5ee14b7119d694d6fa22a33f2e5e6f3184bf5f13e6270566a7f346f4df",
  [
   [
    0,
    0,
    11
   ]
  ]
 ],
 [
  "mobile-resident/app.json",
  "08311d4ad10d700a72915c32ac0fe7aad9b8e03f2ae98e6f32c9921bbd808790",
  "7881907b640b5d61870878f1b582223379f155171b568138ac664448a8ccee23",
  [
   [
    40,
    1,
    13
   ],
   [
    26,
    1,
    12
   ]
  ]
 ],
 [
  "mobile-resident/package.json",
  "39712c6ecc754b63a5cab87f927120e7fc70b450d165b332f0a657870ba1fdfc",
  "3fd0b916503fc1a112cfa2b3c9520389cec9aa4139735369291b1fac66adcb0e",
  [
   [
    30,
    1,
    14
   ]
  ]
 ],
 [
  "mobile-guard/src/lib/notifications.ts",
  "c6407b80ec7db4bc6a6d9b6108ab6dbacd5e55e0f3d49b2b6d0041d623b782a8",
  "58a30c5e399f23a2dadccf181d581f0174ac4ec6af187edd625c97ea463cacbf",
  [
   [
    48,
    1,
    4
   ]
  ]
 ],
 [
  "mobile-guard/src/screens/Voice127.tsx",
  null,
  "205bbc9bbd77ce4e5e838c08dd4818d92153f2761dffe9403986e95f2a710bfc",
  [
   [
    0,
    0,
    5
   ]
  ]
 ],
 [
  "mobile-guard/App.tsx",
  "cf6bf4e9e8828d81a8d078fb3ee6427fae18c97683a79dfbe5569384eb3dd035",
  "183633a9e6fd5f91106700ee4ee901ee6970f3421ef622f7609300a48cc6088e",
  [
   [
    30,
    1,
    7
   ],
   [
    6,
    0,
    6
   ]
  ]
 ],
 [
  "mobile-guard/src/screens/useVoice.ts",
  null,
  "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1",
  [
   [
    0,
    0,
    8
   ]
  ]
 ],
 [
  "mobile-guard/src/screens/HomeScreen.tsx",
  "12553f694e220e050c488cfdf524347769b217767e2c02714cb5d1bd2c5a1f82",
  "3f89ca77dce7914f999e638c500cd399a1141d7e1545d9c143026eae011af3b4",
  [
   [
    366,
    0,
    10
   ],
   [
    5,
    0,
    9
   ]
  ]
 ],
 [
  "mobile-guard/withVoice127.js",
  null,
  "4bab7f5ee14b7119d694d6fa22a33f2e5e6f3184bf5f13e6270566a7f346f4df",
  [
   [
    0,
    0,
    11
   ]
  ]
 ],
 [
  "mobile-guard/app.json",
  "0f4a5e9ed4e57aa7c51dc90e7087d1293a4608fb8a47bbfd753e129465eef641",
  "b4af3fe357f635e8e13a27217cbefb72fcdd33b4d75e48145fabccc9eca182c5",
  [
   [
    38,
    1,
    15
   ],
   [
    30,
    1,
    12
   ]
  ]
 ],
 [
  "mobile-guard/package.json",
  "bed82e0b231f0c8c71fe69f624decd113c78a2e69640c23e5f87558d607224a9",
  "2046c9f2ebfc7b5a71a52d18e5d1ca70e8e55adc9f0d6cdc844df3875329d626",
  [
   [
    27,
    1,
    14
   ]
  ]
 ],
 [
  "admin/components/Voice127.tsx",
  null,
  "469d7c3d43196e56d3afeb288f63c5b7902e9fcad0213ceecac21cf0c6538b9f",
  [
   [
    0,
    0,
    16
   ]
  ]
 ],
 [
  "admin/components/useVoice.ts",
  null,
  "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1",
  [
   [
    0,
    0,
    8
   ]
  ]
 ],
 [
  "admin/components/Hub105.tsx",
  "bb1c465316bdd727c26b0a0018562dcd868cedc98a54a5074c71ece9f982d5bf",
  "2eafe3c4985096aa74b5ac24d8ba46381b1657eafd7d257e33dce4b79873887c",
  [
   [
    14,
    1,
    17
   ],
   [
    1,
    0,
    9
   ]
  ]
 ],
 [
  "api/src/notifications/adapters/expo.adapter.ts",
  "15f1e15124ef85d872260e4e8bae4157b9842ff99560966a32f78b038b8871d9",
  "e9b72ac704fc4ba785daf0e41c84718b82912783c4eb31a3eb985ada75fd9801",
  [
   [
    23,
    0,
    18
   ]
  ]
 ]
];
for(const [name,before,after,ops] of updates){
 if(!fs.existsSync(root+name.split('/')[0]+(name.startsWith('mobile-')?'/App.tsx':'/package.json')))continue;
 const file=root+name;
 const old=fs.existsSync(file)?fs.readFileSync(file):null;
 if((old?hash(old):null)!==before)throw Error("Unexpected base: "+name);
 const lines=old?(old.toString().match(/[^\n]*\n|[^\n]+$/g)||[]):[];
 for(const [start,count,index] of ops)lines.splice(start,count,text[index]);
 const bytes=Buffer.from(lines.join(""));
 if(hash(bytes)!==after)throw Error("Incomplete update: "+name);
 writes.push([file,bytes]);
}
for(const [file,bytes] of writes){
 if(file.endsWith('/app.json')&&process.env.NEXUS_EXPO_PROJECT_ID){
  const config=JSON.parse(bytes.toString());
  config.expo.extra={...config.expo.extra,eas:{projectId:process.env.NEXUS_EXPO_PROJECT_ID}};
  fs.writeFileSync(file,JSON.stringify(config,null,2));
 }else fs.writeFileSync(file,bytes);
}
console.log('Integrated voice files:',writes.length);
NEXUS127

# M128 Resident Home
if [ -f "$target/apps/mobile-resident/App.tsx" ]; then
node - "$target" <<'NEXUS128'
const fs=require('fs'),hash=s=>require('crypto').createHash('sha256').update(s).digest('hex');
const edits=[["HomeScreen.tsx", "846ece70a53489364a9e0dd4d1f1f0ea72137127fac791e1197a395c58e7d8c9", "3ec9ca52efbf2b73d86116157ed36714a1b5b828ae1f35ae0617c57f68e946aa", [[791, 7, "function Banner({open}:{open:()=>void}){\n const {width,fontScale}=useWindowDimensions();\n const narrow=width<360||fontScale>1.15;\n const hour=new Date().getHours(),night=hour>=18||hour<6;\n return <TouchableOpacity accessibilityRole=\"button\" accessibilityLabel=\"Invite visitor\" onPress={open} style={{borderRadius:21,overflow:\"hidden\",backgroundColor:\"#783322\"}}>\n <ImageBackground source={require(\"./hero80.png\")} resizeMode=\"stretch\" style={{minHeight:154,justifyContent:\"center\",padding:16,gap:10}}>\n {night&&<View pointerEvents=\"none\" style={{...StyleSheet.absoluteFillObject,backgroundColor:\"rgba(42,12,24,0.35)\"}}/>}\n {night&&<View pointerEvents=\"none\" style={{position:\"absolute\",left:\"76.6%\",top:\"72.6%\",width:\"4.8%\",height:\"9.7%\",backgroundColor:\"#FFE098\",shadowColor:\"#FFBF51\",shadowOpacity:1,shadowRadius:8}}/>}\n <Text style={{color:\"#FFE7CF\",fontSize:11,letterSpacing:1,fontWeight:\"800\"}}>VISITOR ACCESS</Text>\n <Text style={{color:\"#FFFAEF\",width:narrow?\"61%\":\"92%\",fontSize:narrow?18:20,fontWeight:\"800\",letterSpacing:-0.4}}>Expecting a guest?</Text>\n <View style={{alignSelf:\"flex-start\",maxWidth:\"63%\",minHeight:44,backgroundColor:\"#FFF9F1\",paddingVertical:9,paddingHorizontal:10,borderRadius:15,flexDirection:\"row\",alignItems:\"center\",gap:4}}><Motion103 icon><Glyph n={8}/></Motion103><Text style={{flexShrink:1,color:ink80,fontSize:14,fontWeight:\"800\"}}>Invite visitor</Text></View>\n"], [274, 1, "      </ScrollView>{buttons120}</Motion103>\n"], [239, 1, "            <Stamp103 priority={notices[0].priority} read={!!notices[0].read} sentAt={notices[0].sentAt}/><Text style={dash.nt}>{notices[0].title}</Text><Text numberOfLines={2} style={dash.nb}>{notices[0].body}</Text></TouchableOpacity>:<Text style={dash.nb}>No announcements yet.</Text>}\n"], [237, 1, "          <View style={[ui80.row,{flexWrap:\"wrap\"}]}><Text style={[dash.sec,{marginBottom:0}]}>Latest announcement</Text><TouchableOpacity accessibilityRole=\"button\" onPress={()=>go80(\"Notices\")}><Text style={ui80.link}>{unread?unread+\" unread ›\":\"All notices ›\"}</Text></TouchableOpacity></View>\n"], [234, 1, "          {me?.role===\"RESIDENT\"&&<TouchableOpacity accessibilityRole=\"button\" style={dash.notice} onPress={()=>setScreen({kind:\"dues\"})}><View style={{flexDirection:\"row\",alignItems:\"center\",gap:10}}><Glyph n={5}/><Text style={[dash.nt,{flex:1}]}>Estate dues</Text><Text style={dash.nt}>Balance ›</Text></View></TouchableOpacity>}\n"], [228, 4, "          <Quick large={look.large} dark={look.dark} wide={compact||look.large} n={4} title=\"Parcels\" hint=\"Check deliveries\" open={()=>setScreen({kind:\"parcels\"})}/>\n          <Quick large={look.large} dark={look.dark} wide={compact||look.large} n={12} title=\"Report incident\" hint=\"Security and safety\" open={()=>setScreen({kind:\"report-issue\"})}/>\n          <Quick large={look.large} dark={look.dark} wide={compact||look.large} n={6} title=\"Repairs\" hint=\"Jobs and requests\" open={()=>setScreen({kind:\"service-requests\"})}/>\n          <Quick large={look.large} dark={look.dark} wide={compact||look.large} n={7} title=\"Facilities\" hint=\"Book a space\" open={()=>setScreen({kind:\"spaces\"})}/>\n"], [226, 1, "          <View style={ui80.row}><Text style={[ui80.title,{fontSize:19}]}>At a glance</Text><TouchableOpacity onPress={()=>go80(\"Services\")}><Text style={ui80.link}>All services ›</Text></TouchableOpacity></View>\n"], [214, 2, "<TouchableOpacity accessibilityRole=\"button\" accessibilityLabel=\"Notices\" onPress={()=>go80(\"Notices\")} style={{padding:10}}><Glyph n={2}/>{!!unread&&<Text style={{position:\"absolute\",right:0,top:0,color:rust80,fontWeight:\"800\"}}>{unread}</Text>}</TouchableOpacity>\n{tab===\"Home\"&&!compact&&<TouchableOpacity accessibilityRole=\"button\" onPress={()=>setScreen({kind:\"profile\"})}><Text style={ui80.link}>Account</Text></TouchableOpacity>}\n</View><View style={[dash.c,look.dark&&{backgroundColor:\"#F6EEE7\",borderRadius:20,marginHorizontal:6}]}><Motion103 key={tab}><ScrollView refreshControl={tab===\"Services\"?undefined:<RefreshControl refreshing={pulling} onRefresh={reload128} colors={[\"#963B22\"]} tintColor=\"#963B22\"/>} style={{flex:1}} keyboardShouldPersistTaps=\"handled\" contentContainerStyle={{paddingTop:12,paddingBottom:86}}>\n"], [208, 1, "    onPress={()=>x[0]===\"messages\"?ask128():setScreen({kind:x[0]})}>\n"], [206, 1, "  const tile=(x:typeof destinations[number])=><TouchableOpacity key={x[0]} accessibilityRole=\"button\" accessibilityLabel={x[1]} accessibilityHint={x[2]}\n"], [121, 0, "  const [pulling,pull]=useState(false);\n  async function reload128(){if(pulling)return;pull(true);try{await refresh()}finally{pull(false)}}\n"], [102, 1, "   {!home&&!chat120&&<View pointerEvents=\"box-none\" style={{height:68,marginRight:12}}>{buttons120}</View>}\n   {choose128&&<Sheet128 transparent animationType=\"fade\" onRequestClose={()=>show128(false)}>\n    <View style={{flex:1,justifyContent:\"flex-end\",backgroundColor:\"rgba(38,16,8,.38)\"}}>\n    <Tap128 accessibilityLabel=\"Dismiss chat menu\" onPress={()=>show128(false)} style={{flex:1}}/>\n    <ScrollView style={{flexGrow:0,maxHeight:\"85%\",backgroundColor:\"#FFFAF4\",borderTopLeftRadius:26,borderTopRightRadius:26}} contentContainerStyle={{padding:20,paddingBottom:36,gap:10}}>\n    <Text accessibilityRole=\"header\" style={{fontSize:21,color:ink80,fontWeight:\"800\"}}>Chat with</Text>\n    {([\"SECURITY\",\"MANAGEMENT\"] as const).map(d=><Tap128 key={d} accessibilityRole=\"button\" onPress={()=>{show128(false);open120(d)}} style={{padding:16,borderRadius:16,backgroundColor:d===\"SECURITY\"?\"#973C24\":\"#523022\"}}><Text style={{color:\"white\",fontSize:17,fontWeight:\"700\"}}>{d===\"SECURITY\"?\"Security\":\"Management\"}{counts121[d]?\" · \"+counts121[d]+\" unread\":\"\"}</Text></Tap128>)}\n    <Tap128 accessibilityRole=\"button\" onPress={()=>show128(false)} style={{alignItems:\"center\",minHeight:46}}><Text style={ui80.link}>Cancel</Text></Tap128>\n    </ScrollView></View></Sheet128>}\n"], [98, 1, " const [choose128,show128]=useState(false);\n const total128=counts121.SECURITY+counts121.MANAGEMENT;\n function ask128(){Keyboard120.dismiss();show128(true)}\n const buttons120=<View style={{position:\"absolute\",right:4,bottom:8,zIndex:20}}>\n <Motion103 icon><Tap128 accessibilityRole=\"button\" accessibilityLabel={\"Open chat\"+(total128?\", \"+total128+\" unread\":\"\")} onPress={ask128} style={({pressed})=>({width:54,height:54,borderRadius:27,borderWidth:2,borderColor:\"#FFF8F0\",backgroundColor:pressed?\"#FFF8F0\":\"#973C24\",alignItems:\"center\",justifyContent:\"center\",elevation:6,shadowColor:\"#442113\",shadowOpacity:.23,shadowRadius:6,shadowOffset:{width:0,height:4}})}>\n {({pressed})=><><Svg128 width={30} height={30} viewBox=\"0 0 32 32\"><Path128 d=\"M8 4H24Q29 4 29 10V19Q29 24 23 24H15L7 29L8 24Q3 24 3 19V10Q3 4 8 4Z M10 14h.3 M16 14h.3 M22 14h.3\" fill=\"none\" stroke={pressed?\"#973C24\":\"white\"} strokeWidth={2.5} strokeLinecap=\"round\" strokeLinejoin=\"round\"/></Svg128>\n {total128>0&&<Text style={{position:\"absolute\",top:-5,right:-4,minWidth:21,lineHeight:19,textAlign:\"center\",paddingHorizontal:3,fontWeight:\"800\",fontSize:12,color:\"white\",backgroundColor:\"#A32020\",borderRadius:12,borderWidth:1,borderColor:\"#FFF8F0\"}}>{total128>99?\"99+\":total128}</Text>}</>}\n </Tap128></Motion103></View>;\n"], [5, 1, "import {RefreshControl, Keyboard as Keyboard120} from \"react-native\";\n"], [3, 1, "import type {Desk101} from \"./Chat101\";\nimport {Modal as Sheet128,Pressable as Tap128} from \"react-native\";\nimport Svg128,{Path as Path128} from \"react-native-svg\";\n"]]], ["Dash103.tsx", "d7cee1169cf41edc6a4351ff5a258dae6f4efbe62c4be4a484ae34fa87c38bc7", "26b60642653ea6c90e97da5b0b033c2611e4ca550f6ebdea9ae3d9e43ce802f2", [[25, 1, " <Text style={{fontSize:large?21:17,fontWeight:\"800\",color:dark&&!pressed?\"white\":ink,marginTop:6}}>{title}</Text>\n"], [23, 1, " <View style={{backgroundColor:pressed?\"#F5CFB3\":\"#F6E4D7\",padding:9,borderRadius:16}}>{children}</View>\n"], [21, 1, " return <Pressable accessibilityRole=\"button\" accessibilityLabel={title+\", \"+hint} onPress={open} style={({pressed})=>({width:wide?\"100%\":\"48.6%\",borderRadius:22,borderWidth:1,borderColor:pressed?brick:dark?\"#764A39\":\"#EBD8C7\",backgroundColor:pressed?\"#FFEAD6\":dark?\"#432921\":\"#FFF9F2\",padding:13,minHeight:114,elevation:1,shadowColor:\"#66341C\",shadowOffset:{width:0,height:3},shadowOpacity:0.08,shadowRadius:7,transform:[{scale:pressed?.97:1}]})}>\n"]]]];
const writes=edits.map(([name,before,after,ops])=>{
 const file=process.argv[2]+'/apps/mobile-resident/src/screens/'+name,src=fs.readFileSync(file,'utf8');
 if(hash(src)!==before)throw Error('Unexpected M127 '+name);
 const lines=src.split(/(?<=\n)/);
 for(const [i,n,value] of ops)lines.splice(i,n,value);
 const out=lines.join('');
 if(hash(out)!==after)throw Error('M128 mismatch '+name);
 return [file,out];
});
for(const [file,out] of writes)fs.writeFileSync(file,out);
console.log('M128 Resident Home verified');
NEXUS128
fi

# M129 Communications, ID, patrols, map, SOS and evening dashboard
node - "$target" <<'NEXUS129'
const fs=require('fs'),hash=s=>require('crypto').createHash('sha256').update(s).digest('hex');
const edits=[["mobile-resident/src/screens/useVoice.ts", "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1", "2b991a4476e0fbc4e0cbecf21ffdf81ac81d8a36f59442271ff7f837c4cc7064", [[97, 0, "\nexport function useMeter129(ref:()=>any){\n const [reading,set]=useState({clock:\"00:00\",power:-1});\n useEffect(()=>{\n  let alive=true,pending=false,prev:any;\n  async function sample(){\n   const x=ref(),pc=x?.pc;\n   if(!pc||pending||!x.since)return;\n   pending=true;\n   let power=-1;\n   try{\n    const stats=await pc.getStats();\n    stats.forEach((r:any)=>{\n     if(r.type!==\"inbound-rtp\"||(r.kind||r.mediaType)!==\"audio\")return;\n     if(Number.isFinite(r.audioLevel))power=r.audioLevel;\n     else if(prev&&r.totalSamplesDuration>prev.t&&r.totalAudioEnergy>=prev.e)\n      power=Math.sqrt((r.totalAudioEnergy-prev.e)/(r.totalSamplesDuration-prev.t));\n     prev={t:r.totalSamplesDuration,e:r.totalAudioEnergy};\n    });\n   }catch{}finally{pending=false}\n   if(!alive||ref()?.pc!==pc)return;\n   const n=Math.max(0,Math.floor((Date.now()-x.since)/1000));\n   set({clock:String(Math.floor(n/60)).padStart(2,\"0\")+\":\"+String(n%60).padStart(2,\"0\"),power:power<0?-1:Math.min(1,Math.sqrt(power)*2)});\n  }\n  void sample();const id=setInterval(sample,280);return()=>{alive=false;clearInterval(id)}\n },[]);\n return reading;\n}\nexport function tone129(label:string){\n return [\"Hang up\",\"Decline\"].includes(label)?\"#AC2436\":label===\"Answer\"||label.startsWith(\"Call \")||label===\"Become available\"?\"#076347\":\"#673422\"\n}\n"], [95, 1, " return {connected:note===\"Connected\",sessionRef:()=>live.current,muted,peer:c?.peer,callId:c?.id,title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n"], [64, 1, "    clearTimeout(x.watch);const old=x.pc;x.pc=null;x.since=null;x.stream.getTracks().forEach((t:any)=>t.stop());old.close();media.clear();x.stream=null;x.ice.clear();x.remote=false;mute(false);say(\"\");\n"], [26, 1, "    if(pc.connectionState===\"connected\"){clearTimeout(x.watch);x.since??=Date.now();say(\"Connected\")}\n    if(pc.connectionState===\"disconnected\")say(\"Reconnecting…\");\n"]]], ["mobile-resident/src/screens/Voice127.tsx", "205bbc9bbd77ce4e5e838c08dd4818d92153f2761dffe9403986e95f2a710bfc", "44e06446b5bf2af6fd01cf5c4d3c3d13693fbbd309c3ba8e44e58c3f9742cbe0", [[63, 0, "\nfunction Halo129({ring,name}:{ring:boolean;name:string}){\n const a=React.useRef(new Animated.Value(0)).current;\n useEffect(()=>{\n  if(!ring)return;\n  let live=true;\n  const fx=Animated.loop(Animated.timing(a,{toValue:1,duration:1450,useNativeDriver:true,isInteraction:false}));\n  function sync(reduce:boolean){if(!live)return;fx.stop();a.setValue(0);if(!reduce){fx.reset();fx.start()}}\n  const sub=AccessibilityInfo.addEventListener(\"reduceMotionChanged\",sync);\n  AccessibilityInfo.isReduceMotionEnabled().then(sync).catch(()=>{});\n  return()=>{live=false;sub.remove();fx.stop();a.setValue(0)}\n },[ring,a]);\n return <View style={{padding:9}}><Animated.View style={{position:\"absolute\",top:9,left:9,width:66,height:66,borderRadius:33,backgroundColor:\"#88E7AE\",opacity:a.interpolate({inputRange:[0,1],outputRange:[.7,0]}),transform:[{scale:a.interpolate({inputRange:[0,1],outputRange:[1,1.38]})}]}}/>\n <Text style={{backgroundColor:\"#076347\",color:\"white\",borderRadius:33,width:66,lineHeight:66,textAlign:\"center\",fontSize:28,fontWeight:\"800\"}}>{Array.from(name)[0]}</Text></View>\n}\nfunction Meter129({link}:{link:()=>any}){\n const m=useMeter129(link);\n return <View style={{alignItems:\"center\"}}><Text style={{color:\"white\",fontSize:21}}>{m.clock}</Text>\n {m.power>=0&&<View accessibilityLabel=\"Incoming voice level\" style={{flexDirection:\"row\",gap:4,height:32,alignItems:\"center\"}}>{[10,18,25,16,28,19,12,22,15].map((h,i)=><View key={i} style={{height:3+h*m.power,width:5,borderRadius:3,backgroundColor:\"#91E4BB\"}}/>)}</View>}</View>\n}\n"], [57, 2, " <Text style={{color:v.connected?\"#076347\":v.inCall?\"#884803\":\"#614336\",marginBottom:12}}>{v.ring?\"Answer or decline this call\":v.hint}</Text>\n <ScrollView>{v.inCall&&<View style={{backgroundColor:\"#35221D\",borderRadius:24,padding:18,alignItems:\"center\",marginBottom:14}}>\n <Halo129 ring={v.ring} name={v.peer?.name||\"?\"}/>\n <Text style={{color:\"#F4D59B\",fontWeight:\"700\",marginTop:9}}>{v.peer?.role} {v.muted?\" · Mic muted\":\"\"}</Text>\n {v.connected&&<Meter129 key={v.callId} link={v.sessionRef}/>}</View>}{v.items.map(([name,fn],i)=>button(name,fn,v.busy,i))}</ScrollView>\n"], [48, 1, " return <Pressable key={index+label} accessibilityRole=\"button\" disabled={disabled} onPress={fn} style={{backgroundColor:disabled?\"#775547\":tone129(label),padding:13,borderRadius:16,marginVertical:4}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>{label}</Text></Pressable>}\n"], [46, 1, " useEffect(()=>{if(v.ring){set(true);Vibration.vibrate([0,350,800],true);return()=>Vibration.cancel()}},[v.ring]);\n"], [19, 1, " return <Pressable accessibilityRole=\"button\" onPress={open} style={{backgroundColor:\"#076347\",padding:12,borderRadius:16,marginVertical:5}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>Estate calls</Text></Pressable>\n"], [4, 1, "import {useVoice,useMeter129,tone129} from \"./useVoice\";\n"], [1, 1, "import {Animated,AccessibilityInfo,AppState,Modal,Pressable,ScrollView,Text,View,Vibration,PermissionsAndroid,Platform} from \"react-native\";\n"]]], ["mobile-guard/src/screens/useVoice.ts", "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1", "2b991a4476e0fbc4e0cbecf21ffdf81ac81d8a36f59442271ff7f837c4cc7064", [[97, 0, "\nexport function useMeter129(ref:()=>any){\n const [reading,set]=useState({clock:\"00:00\",power:-1});\n useEffect(()=>{\n  let alive=true,pending=false,prev:any;\n  async function sample(){\n   const x=ref(),pc=x?.pc;\n   if(!pc||pending||!x.since)return;\n   pending=true;\n   let power=-1;\n   try{\n    const stats=await pc.getStats();\n    stats.forEach((r:any)=>{\n     if(r.type!==\"inbound-rtp\"||(r.kind||r.mediaType)!==\"audio\")return;\n     if(Number.isFinite(r.audioLevel))power=r.audioLevel;\n     else if(prev&&r.totalSamplesDuration>prev.t&&r.totalAudioEnergy>=prev.e)\n      power=Math.sqrt((r.totalAudioEnergy-prev.e)/(r.totalSamplesDuration-prev.t));\n     prev={t:r.totalSamplesDuration,e:r.totalAudioEnergy};\n    });\n   }catch{}finally{pending=false}\n   if(!alive||ref()?.pc!==pc)return;\n   const n=Math.max(0,Math.floor((Date.now()-x.since)/1000));\n   set({clock:String(Math.floor(n/60)).padStart(2,\"0\")+\":\"+String(n%60).padStart(2,\"0\"),power:power<0?-1:Math.min(1,Math.sqrt(power)*2)});\n  }\n  void sample();const id=setInterval(sample,280);return()=>{alive=false;clearInterval(id)}\n },[]);\n return reading;\n}\nexport function tone129(label:string){\n return [\"Hang up\",\"Decline\"].includes(label)?\"#AC2436\":label===\"Answer\"||label.startsWith(\"Call \")||label===\"Become available\"?\"#076347\":\"#673422\"\n}\n"], [95, 1, " return {connected:note===\"Connected\",sessionRef:()=>live.current,muted,peer:c?.peer,callId:c?.id,title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n"], [64, 1, "    clearTimeout(x.watch);const old=x.pc;x.pc=null;x.since=null;x.stream.getTracks().forEach((t:any)=>t.stop());old.close();media.clear();x.stream=null;x.ice.clear();x.remote=false;mute(false);say(\"\");\n"], [26, 1, "    if(pc.connectionState===\"connected\"){clearTimeout(x.watch);x.since??=Date.now();say(\"Connected\")}\n    if(pc.connectionState===\"disconnected\")say(\"Reconnecting…\");\n"]]], ["mobile-guard/src/screens/Voice127.tsx", "205bbc9bbd77ce4e5e838c08dd4818d92153f2761dffe9403986e95f2a710bfc", "44e06446b5bf2af6fd01cf5c4d3c3d13693fbbd309c3ba8e44e58c3f9742cbe0", [[63, 0, "\nfunction Halo129({ring,name}:{ring:boolean;name:string}){\n const a=React.useRef(new Animated.Value(0)).current;\n useEffect(()=>{\n  if(!ring)return;\n  let live=true;\n  const fx=Animated.loop(Animated.timing(a,{toValue:1,duration:1450,useNativeDriver:true,isInteraction:false}));\n  function sync(reduce:boolean){if(!live)return;fx.stop();a.setValue(0);if(!reduce){fx.reset();fx.start()}}\n  const sub=AccessibilityInfo.addEventListener(\"reduceMotionChanged\",sync);\n  AccessibilityInfo.isReduceMotionEnabled().then(sync).catch(()=>{});\n  return()=>{live=false;sub.remove();fx.stop();a.setValue(0)}\n },[ring,a]);\n return <View style={{padding:9}}><Animated.View style={{position:\"absolute\",top:9,left:9,width:66,height:66,borderRadius:33,backgroundColor:\"#88E7AE\",opacity:a.interpolate({inputRange:[0,1],outputRange:[.7,0]}),transform:[{scale:a.interpolate({inputRange:[0,1],outputRange:[1,1.38]})}]}}/>\n <Text style={{backgroundColor:\"#076347\",color:\"white\",borderRadius:33,width:66,lineHeight:66,textAlign:\"center\",fontSize:28,fontWeight:\"800\"}}>{Array.from(name)[0]}</Text></View>\n}\nfunction Meter129({link}:{link:()=>any}){\n const m=useMeter129(link);\n return <View style={{alignItems:\"center\"}}><Text style={{color:\"white\",fontSize:21}}>{m.clock}</Text>\n {m.power>=0&&<View accessibilityLabel=\"Incoming voice level\" style={{flexDirection:\"row\",gap:4,height:32,alignItems:\"center\"}}>{[10,18,25,16,28,19,12,22,15].map((h,i)=><View key={i} style={{height:3+h*m.power,width:5,borderRadius:3,backgroundColor:\"#91E4BB\"}}/>)}</View>}</View>\n}\n"], [57, 2, " <Text style={{color:v.connected?\"#076347\":v.inCall?\"#884803\":\"#614336\",marginBottom:12}}>{v.ring?\"Answer or decline this call\":v.hint}</Text>\n <ScrollView>{v.inCall&&<View style={{backgroundColor:\"#35221D\",borderRadius:24,padding:18,alignItems:\"center\",marginBottom:14}}>\n <Halo129 ring={v.ring} name={v.peer?.name||\"?\"}/>\n <Text style={{color:\"#F4D59B\",fontWeight:\"700\",marginTop:9}}>{v.peer?.role} {v.muted?\" · Mic muted\":\"\"}</Text>\n {v.connected&&<Meter129 key={v.callId} link={v.sessionRef}/>}</View>}{v.items.map(([name,fn],i)=>button(name,fn,v.busy,i))}</ScrollView>\n"], [48, 1, " return <Pressable key={index+label} accessibilityRole=\"button\" disabled={disabled} onPress={fn} style={{backgroundColor:disabled?\"#775547\":tone129(label),padding:13,borderRadius:16,marginVertical:4}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>{label}</Text></Pressable>}\n"], [46, 1, " useEffect(()=>{if(v.ring){set(true);Vibration.vibrate([0,350,800],true);return()=>Vibration.cancel()}},[v.ring]);\n"], [19, 1, " return <Pressable accessibilityRole=\"button\" onPress={open} style={{backgroundColor:\"#076347\",padding:12,borderRadius:16,marginVertical:5}}><Text style={{color:\"white\",textAlign:\"center\",fontWeight:\"700\"}}>Estate calls</Text></Pressable>\n"], [4, 1, "import {useVoice,useMeter129,tone129} from \"./useVoice\";\n"], [1, 1, "import {Animated,AccessibilityInfo,AppState,Modal,Pressable,ScrollView,Text,View,Vibration,PermissionsAndroid,Platform} from \"react-native\";\n"]]], ["admin/components/useVoice.ts", "edfad15d35fbc126d071533961802443cb5a619090bebcd3a7910ca50dbc0ac1", "2b991a4476e0fbc4e0cbecf21ffdf81ac81d8a36f59442271ff7f837c4cc7064", [[97, 0, "\nexport function useMeter129(ref:()=>any){\n const [reading,set]=useState({clock:\"00:00\",power:-1});\n useEffect(()=>{\n  let alive=true,pending=false,prev:any;\n  async function sample(){\n   const x=ref(),pc=x?.pc;\n   if(!pc||pending||!x.since)return;\n   pending=true;\n   let power=-1;\n   try{\n    const stats=await pc.getStats();\n    stats.forEach((r:any)=>{\n     if(r.type!==\"inbound-rtp\"||(r.kind||r.mediaType)!==\"audio\")return;\n     if(Number.isFinite(r.audioLevel))power=r.audioLevel;\n     else if(prev&&r.totalSamplesDuration>prev.t&&r.totalAudioEnergy>=prev.e)\n      power=Math.sqrt((r.totalAudioEnergy-prev.e)/(r.totalSamplesDuration-prev.t));\n     prev={t:r.totalSamplesDuration,e:r.totalAudioEnergy};\n    });\n   }catch{}finally{pending=false}\n   if(!alive||ref()?.pc!==pc)return;\n   const n=Math.max(0,Math.floor((Date.now()-x.since)/1000));\n   set({clock:String(Math.floor(n/60)).padStart(2,\"0\")+\":\"+String(n%60).padStart(2,\"0\"),power:power<0?-1:Math.min(1,Math.sqrt(power)*2)});\n  }\n  void sample();const id=setInterval(sample,280);return()=>{alive=false;clearInterval(id)}\n },[]);\n return reading;\n}\nexport function tone129(label:string){\n return [\"Hang up\",\"Decline\"].includes(label)?\"#AC2436\":label===\"Answer\"||label.startsWith(\"Call \")||label===\"Become available\"?\"#076347\":\"#673422\"\n}\n"], [95, 1, " return {connected:note===\"Connected\",sessionRef:()=>live.current,muted,peer:c?.peer,callId:c?.id,title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n"], [64, 1, "    clearTimeout(x.watch);const old=x.pc;x.pc=null;x.since=null;x.stream.getTracks().forEach((t:any)=>t.stop());old.close();media.clear();x.stream=null;x.ice.clear();x.remote=false;mute(false);say(\"\");\n"], [26, 1, "    if(pc.connectionState===\"connected\"){clearTimeout(x.watch);x.since??=Date.now();say(\"Connected\")}\n    if(pc.connectionState===\"disconnected\")say(\"Reconnecting…\");\n"]]], ["admin/components/Voice127.tsx", "469d7c3d43196e56d3afeb288f63c5b7902e9fcad0213ceecac21cf0c6538b9f", "5c079bc1a38811730f3740a384a93e7bb0d462d157271478c81dcdf46f9d716f", [[21, 0, "\nfunction Meter129({link}:{link:()=>any}){\n const m=useMeter129(link);\n return <div>Connected · {m.clock} {m.power>=0&&<meter aria-label=\"Incoming voice level\" min={0} max={1} value={m.power}/>}</div>\n}\n"], [17, 1, " {v.items.map(([label,go],i)=><button key={i} disabled={v.busy} onClick={go} style={{background:tone129(label),color:\"white\",padding:12,borderRadius:12,margin:4}}>{label}</button>)}\n"], [16, 0, " {v.ring&&<div role=\"alert\" style={{color:\"#076347\",fontWeight:800}}>Incoming estate call · {v.peer?.role}</div>}\n {v.connected&&<Meter129 key={v.callId} link={v.sessionRef}/>}\n"], [3, 1, "import {useVoice,useMeter129,tone129} from \"./useVoice\";\n"]]], ["api/src/me/identity129.controller.ts", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "c5df70c261a144b246e2a1a4649a7a7a6b1e925bb89fbeb1d8b04abcc7c68a85", [[0, 0, "import {Body,Controller,ForbiddenException,Header,Post,Get} from \"@nestjs/common\";\nimport {IsString,MaxLength} from \"class-validator\";\nimport {randomUUID} from \"node:crypto\";\nimport {CurrentUser} from \"../auth/decorators/current-user.decorator\";\nimport {Roles} from \"../auth/decorators/roles.decorator\";\nimport type {AuthUser} from \"../auth/types\";\nimport {requireEstate} from \"../auth/types\";\nimport {withTenant} from \"../prisma/tenant\";\nclass Scan129 { @IsString() @MaxLength(60) code!:string }\nconst residents=[\"RESIDENT\",\"HOUSEHOLD_MEMBER\"],guards=[\"GUARD\",\"SUPERVISOR\"];\n@Controller(\"me/identity\")\nexport class Identity129 {\n private cards=new Map<string,{user:string,estate:string,until:number}>();\n private async member(tx:any,u:AuthUser & {impersonatedBy?:string},roles:string[]){\n  if(!roles.includes(u.role)||!u.userId||u.impersonatedBy||!await tx.user.findFirst({where:{id:u.userId,role:u.role,estateId:requireEstate(u),status:\"ACTIVE\",deletedAt:null},select:{id:true}}))throw new ForbiddenException()\n }\n private async household(tx:any,estateId:string,userId:string){\n  const rows=await tx.householdMember.findMany({where:{userId,estateId,user:{estateId,status:\"ACTIVE\",deletedAt:null,role:{in:residents}},unit:{estateId,deletedAt:null}},select:{unit:{select:{displayName:true}},user:{select:{name:true}}}});\n  if(!rows.length)throw new ForbiddenException();\n  return {name:rows[0].user.name,units:rows.map((r:any)=>r.unit.displayName)}\n }\n @Post() @Roles(...residents) @Header(\"Cache-Control\",\"no-store\")\n async issue(@CurrentUser() u:AuthUser){\n  const estate=requireEstate(u);\n  const data=await withTenant(estate,async tx=>{await this.member(tx,u,residents);return this.household(tx,estate,u.userId)});\n  const now=Date.now();\n  for(const [k,v] of this.cards)if(v.until<=now||v.estate===estate&&v.user===u.userId)this.cards.delete(k);\n  const code=\"NXID:\"+randomUUID();\n  this.cards.set(code,{estate,user:u.userId,until:now+30000});\n  return {...data,code}\n }\n @Post(\"verify\") @Roles(...guards) @Header(\"Cache-Control\",\"no-store\")\n async verify(@CurrentUser() u:AuthUser,@Body() b:Scan129){\n  const estate=requireEstate(u);\n  return withTenant(estate,async tx=>{\n   await this.member(tx,u,guards);\n   const card=this.cards.get(b.code);\n   if(!card||card.estate!==estate||card.until<=Date.now())throw new ForbiddenException();\n   this.cards.delete(b.code);\n   return this.household(tx,estate,card.user)\n  })\n }\n @Get(\"activity\") @Roles(...guards) @Header(\"Cache-Control\",\"no-store\")\n async activity(@CurrentUser() u:AuthUser){\n  const estateId=requireEstate(u);\n  return withTenant(estateId,async tx=>{\n   await this.member(tx,u,guards);\n   const alarms=await tx.alarm.findMany({where:{estateId,status:{not:\"RESOLVED\"}},select:{id:true,type:true,status:true,unitId:true,createdAt:true,silent:true,triggeredBy:true},orderBy:{createdAt:\"desc\"},take:100});\n   const units=await tx.unit.findMany({where:{estateId,deletedAt:null,id:{in:alarms.map(a=>a.unitId)}},select:{id:true,displayName:true,block:true}});\n   const stored=await tx.estateMapPlan.findUnique({where:{estateId},select:{plan:true}});\n   const plan=stored?.plan as any;\n   const points:any[]=[];\n   if(plan?.bounds&&plan.features){\n    const [w,s,e,n]=plan.bounds;\n    for(const f of plan.features){\n     if(f.kind===\"road\")continue;\n     const g=f.geometry,pts=g.type===\"Polygon\"?g.coordinates[0].slice(0,-1):g.type===\"Point\"?[g.coordinates]:[];\n     if(!pts.length)continue;\n     const avg=(i:number)=>pts.reduce((a:number,v:number[])=>a+v[i],0)/pts.length;\n     const x=(avg(0)-w)/(e-w),y=(n-avg(1))/(n-s);\n     if(x>=0&&x<=1&&y>=0&&y<=1)points.push({x,y,label:f.label})\n    }\n   }\n   return {points,rows:alarms.map(a=>{const unit=units.find(x=>x.id===a.unitId);return {...a,alarmId:a.id,block:unit?.block||\"Other units\",label:unit?.displayName||\"Unit unavailable\"}})}\n  })\n }\n}\n"]]], ["api/src/me/me.module.ts", "e09cc469b4397185f730200fc774beda082e5c5eba2a418228f4de07b9eea6de", "adb8eadf85a3b7dcefddcf2f46b653842f78554f19a7920737f5e28164dd6fa4", [[5, 1, "@Module({ controllers: [MeController,VoiceController,Identity129], providers: [MeService, PrismaService] })\n"], [0, 0, "import {Identity129} from \"./identity129.controller\";\n"]]], ["mobile-resident/src/screens/HomeScreen.tsx", "3ec9ca52efbf2b73d86116157ed36714a1b5b828ae1f35ae0617c57f68e946aa", "53cfa9af59de70b468c9bf5ae80787fa263295f73cf61f0abd572acf2ab6ea95", [[847, 0, "\nimport SvgCard,{Path as Ink129} from \"react-native-svg\";\nfunction Card129({user,vehicles}:{user:any;vehicles:()=>void}){\n const [open,set]=useState(false),[qr,draw]=useState<any>(),[err,fail]=useState(false),[visits,show]=useState<any[]|null>(),[cars,park]=useState<string[]>();\n useEffect(()=>{let live=true;\n if(user.role===\"RESIDENT\")api<any>(\"/me/gate\").then(v=>{if(live)park(v.rows.filter((r:any)=>r.kind===\"CAR\"&&!r.closed).map((r:any)=>r.label))}).catch(()=>{});\n return()=>{live=false}},[]);\n useEffect(()=>{\n  if(!open)return;\n  let live=true,timer:ReturnType<typeof setTimeout>;\n  async function issue(){\n   draw(null);fail(false);\n   const start=Date.now();\n   try{\n    const v=await api<any>(\"/me/identity\",{method:\"POST\",body:\"{}\"});\n    if(!live)return;\n    if(Date.now()-start>18000||!v.code?.startsWith(\"NXID:\"))throw Error();\n    const q=require(\"qrcode-generator\")(0,\"M\");q.addData(v.code);q.make();\n    const n=q.getModuleCount();let path=\"\";\n    for(let y=0;y<n;y++)for(let x=0;x<n;x++)if(q.isDark(y,x))path+=\"M\"+(x+4)+\" \"+(y+4)+\"h1v1h-1z\";\n    draw({path,n:n+8});timer=setTimeout(issue,25000-(Date.now()-start))\n   }catch{if(live)fail(true)}\n  }\n  const sub=AppState.addEventListener(\"change\",x=>{if(x!==\"active\"){live=false;clearTimeout(timer);draw(null);set(false)}});\n  void issue();return()=>{live=false;clearTimeout(timer);sub.remove();draw(null)}\n },[open]);\n return <View style={{backgroundColor:\"#36211C\",borderRadius:24,padding:18,marginBottom:16,gap:10}}>\n <Text style={{color:\"#F4D199\",letterSpacing:2,fontWeight:\"800\"}}>OIKUS  /  RESIDENT ID</Text>\n <Text style={{fontSize:23,color:\"white\",fontWeight:\"800\"}}>{user.name}</Text>\n <Text style={{color:\"#FFE6CB\"}}>{user.household.map((h:any)=>h.unit.displayName).join(\" · \")||\"No linked unit\"}</Text>\n {open&&(err?<Text style={{color:\"white\"}}>ID unavailable. Close and try again online.</Text>:qr?<View style={{backgroundColor:\"white\",alignSelf:\"center\",width:\"90%\",maxWidth:270,aspectRatio:1}}><SvgCard width=\"100%\" height=\"100%\" viewBox={\"0 0 \"+qr.n+\" \"+qr.n}><Ink129 fill=\"black\" d={qr.path}/></SvgCard></View>:<Text style={{color:\"white\"}}>Updating code…</Text>)}\n <TouchableOpacity style={{padding:14,borderRadius:16,backgroundColor:\"#FFE5BE\"}} onPress={()=>set(!open)}><Text style={{fontWeight:\"800\",color:\"#442419\"}}>{open?\"Hide ID\":\"Show rotating QR\"}</Text></TouchableOpacity>\n {open&&<Text style={{color:\"white\"}}>Single scan · refreshes every 25 seconds. Identity only, not an entry pass.</Text>}\n {user.role===\"RESIDENT\"&&<TouchableOpacity style={{paddingVertical:12}} onPress={vehicles}><Text style={{color:\"#F9D9A9\"}}>Vehicles › {cars?.join(\", \")}</Text></TouchableOpacity>}\n <TouchableOpacity style={{paddingVertical:12}} onPress={async()=>{if(visits){show(undefined);return}try{show(await api<any[]>(\"/visits/mine\"))}catch{show(null)}}}><Text style={{color:\"#F9D9A9\"}}>{visits?\"Hide visits\":\"Recent visitor history ›\"}</Text></TouchableOpacity>\n {visits===null&&<Text style={{color:\"white\"}}>Visits unavailable. Tap to retry.</Text>}\n {visits?.length===0&&<Text style={{color:\"white\"}}>No recent visitors.</Text>}\n {visits?.slice(0,6).map(v=><Text key={v.id} style={{color:\"white\"}}>{v.visitorName} · {new Date(v.enteredAt).toLocaleString()} · {v.checkOutAt?\"Left\":\"Inside\"}</Text>)}\n </View>\n}\n"], [405, 1, " {user?<><Card129 user={user} vehicles={vehicles}/><Panel title=\"Contact details\"><Text style={dash.nb}>Name</Text>\n"], [388, 1, "function Profile({back,update,vehicles}:{vehicles:()=>void;back:()=>void;update:(x:any)=>void}){\n"], [197, 1, "  if(screen.kind===\"profile\")return wrap120(<Profile vehicles={()=>setScreen({kind:\"register\"})} back={()=>setScreen({kind:\"home\"})} update={setMe}/>);\n"]]], ["mobile-guard/src/screens/ScanScreen.tsx", "0aebea1ba1dcd2f4b520dafb3d4ca5baf6d95b01467ff9882c793495e84b904c", "c48169403aca06afa904f61b91f3b8242f63c101889a2c338fdedd5202ac86e1", [[107, 1, "            </View></Motion103>\n"], [96, 1, "            <Motion103 icon><View style={[s.res, { backgroundColor: result.valid && checkIn !== \"left\" ? \"#146444\" : \"#A61930\" }]}>\n"], [94, 1, "        {result?.identity?<><Motion103 icon><View style={[s.res,{backgroundColor:\"#14533F\"}]}><Text style={s.resT}>RESIDENT ID VERIFIED</Text><Text style={s.resSub}>{result.identity.name} · {result.identity.units.join(\", \")}</Text><Text style={s.resSub}>Confirm the person and entry permission separately.</Text></View></Motion103><TouchableOpacity style={s.secondary} onPress={reset}><Text style={s.bt}>Scan again</Text></TouchableOpacity></>:result ? (\n"], [34, 1, "      setError(payload.qrPayload?.startsWith(\"NXID:\")?\"Resident ID not verified. Ask for a fresh code and check your connection.\":`Could not verify pass: ${(e as Error).message}`);\n"], [29, 0, "      if(payload.qrPayload?.startsWith(\"NXID:\")){\n       const identity=await api<any>(\"/me/identity/verify\",{method:\"POST\",body:JSON.stringify({code:payload.qrPayload})});\n       if(!identity?.name||!identity.units?.length)throw Error();\n       setResult({identity});return;\n      }\n"], [0, 0, "import {Motion103} from \"./Desk104\";\n"]]], ["mobile-guard/src/screens/HomeScreen.tsx", "3f89ca77dce7914f999e638c500cd399a1141d7e1545d9c143026eae011af3b4", "e24ebda33e8f3422c98b82484ebcdbf2ba1231d2feb3ebbf004088eb972dfe27", [[423, 0, "\nfunction Watch129({respond,patrol}:{respond:(a:AlarmEvent)=>void;patrol:()=>void}){\n const [points,plot]=useState<any[]>([]),[rows,set]=useState<any[]>([]),[block,pick]=useState(\"\"),[status,note]=useState(\"Loading activity…\");\n useEffect(()=>{let live=true,busy=false;\n async function refresh(){\n  if(!live||busy||AppState.currentState!==\"active\")return;busy=true;\n  try{const list=await api<any>(\"/me/identity/activity\");if(live){set(list.rows);plot(list.points);note(\"Updated \"+new Date().toLocaleTimeString())}}\n  catch{if(live){set([]);plot([]);note(\"Activity unavailable · retrying\")}}finally{busy=false}\n }\n void refresh();const timer=setInterval(refresh,15000),sub=AppState.addEventListener(\"change\",v=>{if(v===\"active\")void refresh()});\n return()=>{live=false;clearInterval(timer);sub.remove()}\n },[]);\n const blocks=Array.from(new Set(rows.map(x=>String(x.block))));\n const chosen=blocks.includes(block)?block:\"\";\n const match=(v:string)=>{const same=points.filter(p=>p.label.trim().toLowerCase()===v.trim().toLowerCase());return same.length===1?same[0]:null};\n const pins=rows.map(a=>({a,p:match(a.label)||match(a.block)})).filter(v=>v.p);\n\n return <View style={{backgroundColor:\"#302221\",borderRadius:20,padding:16,marginVertical:12,gap:9}}>\n <Text style={{color:\"#F4CC98\",letterSpacing:1,fontWeight:\"800\"}}>COMMAND CENTRE</Text>\n <Text style={{color:\"white\"}}>Active alerts by block · {status}</Text>\n {points.length>0?<><Text style={{color:\"#F3D4A4\"}}>Estate landmarks · North ↑ · {pins.length}/{rows.length} alerts matched</Text>\n <View style={{padding:20,backgroundColor:\"#F3E2CB\",borderRadius:18}}><View style={{height:145}}>\n {points.map((p,i)=><View key={i} style={{position:\"absolute\",left:(p.x*100+\"%\") as any,top:(p.y*100+\"%\") as any,margin:-4,width:8,height:8,borderRadius:2,backgroundColor:\"#946F58\"}}/>)}\n {pins.map(({a,p})=><TouchableOpacity key={a.id} accessibilityLabel={a.label+\" \"+a.type} onPress={()=>respond(a)} style={{position:\"absolute\",left:(p.x*100+\"%\") as any,top:(p.y*100+\"%\") as any,margin:-18,width:36,height:36,borderRadius:18,backgroundColor:a.status===\"OPEN\"?\"#AD1735\":a.status===\"ARRIVED\"?\"#11624B\":\"#875111\",justifyContent:\"center\",alignItems:\"center\"}}><Text style={{color:\"white\",fontWeight:\"900\"}}>!</Text></TouchableOpacity>)}\n </View></View></>:status.startsWith(\"Updated\")?<Text style={{color:\"white\"}}>No mapped landmarks. Use the block list.</Text>:null}\n <View style={{flexDirection:\"row\",flexWrap:\"wrap\",gap:7}}>{blocks.map(b=><TouchableOpacity key={b} onPress={()=>pick(chosen===b?\"\":b)} style={{backgroundColor:b===chosen?\"#F1C890\":\"#624739\",padding:13,borderRadius:12}}><Text style={{color:b===chosen?\"#332018\":\"white\"}}>{b} · {rows.filter(r=>r.block===b).length}</Text></TouchableOpacity>)}</View>\n {rows.filter(a=>!chosen||a.block===chosen).map(a=><TouchableOpacity key={a.id} onPress={()=>respond(a)} style={{backgroundColor:a.status===\"OPEN\"?\"#A92136\":a.status===\"ARRIVED\"?\"#11624B\":\"#875111\",padding:14,borderRadius:12}}><Text style={{color:\"white\",fontWeight:\"700\"}}>{a.label} · {a.type} · {a.status.replace(/_/g,\" \")} ›</Text></TouchableOpacity>)}\n {status.startsWith(\"Updated\")&&!rows.length&&<Text style={{color:\"#ACE6C8\"}}>No active alarms</Text>}\n <TouchableOpacity onPress={patrol} style={{paddingVertical:12}}><Text style={{color:\"#FFD69D\",fontWeight:\"800\"}}>Open patrol route ›</Text></TouchableOpacity></View>\n}\n"], [256, 0, " {round&&<View style={{backgroundColor:\"#3C241F\",borderRadius:18,padding:14}}>\n <Text style={{color:\"#F7D49C\",fontWeight:\"800\"}}>PATROL ROUTE · BY DUE TIME</Text>\n {data.rows.filter((r:any)=>r.kind===\"ROUND\"&&!r.closed).sort((a:any,b:any)=>Date.parse(a.due)-Date.parse(b.due)).map((r:any,i:number)=><TouchableOpacity key={r.id} disabled={busy} onPress={async()=>{if(perm?.granted||(await ask()).granted)focus(r);else notify(\"Camera permission required\")}} style={{paddingVertical:14}}><Text style={{color:r.late?\"#FFB6A1\":\"white\"}}>{i+1} · {r.label} · {r.late?\"Overdue\":new Date(r.due).toLocaleTimeString()} › Scan</Text></TouchableOpacity>)}\n {!data.rows.some((r:any)=>r.kind===\"ROUND\"&&!r.closed)&&<Text style={{color:\"white\"}}>No open checkpoints loaded</Text>}\n </View>}\n"], [129, 1, "    <Banner guard open={()=>setScreen({kind:\"scan\"})}/><View style={{height:12}}/><Shift94/><Watch129 respond={a=>setScreen({kind:\"alarm\",alarm:a})} patrol={()=>gate(\"ROUND\")}/>{!online&&<Text style={ui80.red}>Gate and parcel updates need a connection.</Text>}\n"]]], ["mobile-resident/src/screens/PanicScreen.tsx", "30a67b15a4235360882db54743712ddff3a6a2a9780246dc64553ffdf13792c5", "8c50160816c111d89eea8ffe5f6fe3ba74047781c1a16d28e782139446722022", [[116, 1, "    </ScrollView>\n"], [101, 1, "      <Hold129 accessibilityRole=\"button\" accessibilityLabel=\"Hold for two seconds to send a security alarm\" delayLongPress={2000} onLongPress={()=>{if(AppState.currentState===\"active\")void trigger(\"SECURITY\")}} style={({pressed})=>({backgroundColor:pressed?\"#F5CC8D\":\"#FFFAF2\",padding:18,borderRadius:24,marginVertical:12})}>{({pressed})=><Text style={{textAlign:\"center\",color:\"#8B1524\",fontWeight:\"900\",fontSize:18}}>{pressed?\"Keep holding · release to cancel\":\"Hold 2 seconds · Security SOS\"}</Text>}</Hold129>\n      <Text style={s.sub}>Or tap a category to alert guards immediately.</Text>\n"], [98, 1, "    <ScrollView style={{flex:1,backgroundColor:\"#A7192C\"}} contentContainerStyle={[s.c,{flex:undefined,flexGrow:1,paddingBottom:64}]}>\n"], [85, 1, "          {stale&&<Text style={{color:\"#FFE0B2\"}} accessibilityLiveRegion=\"polite\">Updates delayed. Retrying automatically.</Text>}\n"], [80, 0, "        <Motion103 icon key={timeline.length}><Text accessibilityLiveRegion=\"polite\" style={{color:\"#FFF1C6\",fontWeight:\"800\",fontSize:21}}>{timeline.length?prettyEvent(timeline[timeline.length-1].eventType):\"Waiting for guard\"}</Text></Motion103>\n"], [0, 0, "import {Pressable as Hold129} from \"react-native\";\nimport {Motion103} from \"./Dash103\";\n"]]], ["mobile-resident/src/screens/Personal111.tsx", "a8cb24da8ecd07c974c5de79851ace724b0c77b563a141b5078394fd687ca229", "e77c51ceebac47ca0d7e13984c9e248d0bdb15b8a400d6a50611a95c7cad7fa1", [[50, 1, " {!!pic&&btn(\"Remove photo\",()=>void save(dark,large,\"\"))}</>:<Text style={{color:dark?\"#F6D59E\":\"#502419\"}}>Connect to load account preferences.</Text>}\n"], [47, 1, " {id?<>{btn(dark?\"Use light dashboard\":\"Use dark dashboard\",()=>void save(!dark,large,pic,false))}\n {btn(look.auto?\"Automatic · 6 pm to 6 am ✓\":\"Use automatic day & night\",()=>void save(dark,large,pic,!look.auto))}\n"], [41, 2, " <View style={{flex:1,justifyContent:\"flex-end\",backgroundColor:\"#24130f77\"}}><ScrollView style={{maxHeight:\"85%\",backgroundColor:dark?\"#232022\":\"#FFF9F4\",borderTopLeftRadius:25,borderTopRightRadius:25}} contentContainerStyle={{padding:22,paddingBottom:45}}>\n <Text style={{fontWeight:\"800\",color:dark?\"#F6D59E\":\"#502419\",fontSize:22}}>Profile &amp; settings</Text>\n"], [25, 1, " return {dark,large,pic,id,save,auto}\n"], [23, 1, "  try{await Store.setItemAsync(\"prefs111.\"+id,JSON.stringify({dark:d,large:l,pic:p,auto:a}));automatic(a);tint(d);size(l);face(p)}catch{notify(\"Settings could not be saved\")}\n"], [21, 1, " async function save(d=dark,l=large,p=pic,a=auto){\n"], [19, 1, " if(!alive)return;who(u.id);tint(!!opts.dark);automatic(opts.auto??(opts.dark===undefined));size(!!opts.large);face(opts.pic||\"\")\n"], [16, 1, " const [manual,tint]=useState(false),[auto,automatic]=useState(true),[hour,clock]=useState(new Date().getHours());\n const dark=auto?(hour>=18||hour<6):manual;\n useEffect(()=>{const update=()=>clock(new Date().getHours()),id=setInterval(update,60000),sub=AppState.addEventListener(\"change\",update);return()=>{clearInterval(id);sub.remove()}},[]);\n const [large,size]=useState(false),[pic,face]=useState(\"\"),[id,who]=useState(\"\");\n"]]], ["mobile-resident/src/screens/Dash103.tsx", "26b60642653ea6c90e97da5b0b033c2611e4ca550f6ebdea9ae3d9e43ce802f2", "cd2b17ab30b9872f546624d0eca2988924eab585538aea585924efe78a39c5e5", [[25, 1, " <Text style={{fontSize:large?21:17,fontWeight:\"800\",color:dark&&!pressed?\"#FFDDA5\":ink,marginTop:6}}>{title}</Text>\n"], [21, 1, " return <Pressable accessibilityRole=\"button\" accessibilityLabel={title+\", \"+hint} onPress={open} style={({pressed})=>({width:wide?\"100%\":\"48.6%\",borderRadius:22,borderWidth:1,borderColor:pressed?brick:dark?\"#916F49\":\"#EBD8C7\",backgroundColor:pressed?\"#FFEAD6\":dark?\"#352522\":\"#FFF9F2\",padding:13,minHeight:114,elevation:1,shadowColor:\"#66341C\",shadowOffset:{width:0,height:3},shadowOpacity:0.08,shadowRadius:7,transform:[{scale:pressed?.97:1}]})}>\n"]]], ["mobile-guard/src/screens/Personal111.tsx", "a8cb24da8ecd07c974c5de79851ace724b0c77b563a141b5078394fd687ca229", "e77c51ceebac47ca0d7e13984c9e248d0bdb15b8a400d6a50611a95c7cad7fa1", [[50, 1, " {!!pic&&btn(\"Remove photo\",()=>void save(dark,large,\"\"))}</>:<Text style={{color:dark?\"#F6D59E\":\"#502419\"}}>Connect to load account preferences.</Text>}\n"], [47, 1, " {id?<>{btn(dark?\"Use light dashboard\":\"Use dark dashboard\",()=>void save(!dark,large,pic,false))}\n {btn(look.auto?\"Automatic · 6 pm to 6 am ✓\":\"Use automatic day & night\",()=>void save(dark,large,pic,!look.auto))}\n"], [41, 2, " <View style={{flex:1,justifyContent:\"flex-end\",backgroundColor:\"#24130f77\"}}><ScrollView style={{maxHeight:\"85%\",backgroundColor:dark?\"#232022\":\"#FFF9F4\",borderTopLeftRadius:25,borderTopRightRadius:25}} contentContainerStyle={{padding:22,paddingBottom:45}}>\n <Text style={{fontWeight:\"800\",color:dark?\"#F6D59E\":\"#502419\",fontSize:22}}>Profile &amp; settings</Text>\n"], [25, 1, " return {dark,large,pic,id,save,auto}\n"], [23, 1, "  try{await Store.setItemAsync(\"prefs111.\"+id,JSON.stringify({dark:d,large:l,pic:p,auto:a}));automatic(a);tint(d);size(l);face(p)}catch{notify(\"Settings could not be saved\")}\n"], [21, 1, " async function save(d=dark,l=large,p=pic,a=auto){\n"], [19, 1, " if(!alive)return;who(u.id);tint(!!opts.dark);automatic(opts.auto??(opts.dark===undefined));size(!!opts.large);face(opts.pic||\"\")\n"], [16, 1, " const [manual,tint]=useState(false),[auto,automatic]=useState(true),[hour,clock]=useState(new Date().getHours());\n const dark=auto?(hour>=18||hour<6):manual;\n useEffect(()=>{const update=()=>clock(new Date().getHours()),id=setInterval(update,60000),sub=AppState.addEventListener(\"change\",update);return()=>{clearInterval(id);sub.remove()}},[]);\n const [large,size]=useState(false),[pic,face]=useState(\"\"),[id,who]=useState(\"\");\n"]]], ["mobile-guard/src/screens/Desk104.tsx", "d7cee1169cf41edc6a4351ff5a258dae6f4efbe62c4be4a484ae34fa87c38bc7", "7aa7d2e5f3c59689042a7b3d00c70395b9ed8d84ff84c36f15dcb9302b9eda65", [[25, 1, " <Text style={{fontSize:large?21:17,fontWeight:\"800\",color:dark&&!pressed?\"#FFDDA5\":ink,marginTop:9}}>{title}</Text>\n"], [21, 1, " return <Pressable accessibilityRole=\"button\" accessibilityLabel={title+\", \"+hint} onPress={open} style={({pressed})=>({width:wide?\"100%\":\"48.6%\",borderRadius:22,borderWidth:1,borderColor:pressed?brick:dark?\"#916F49\":\"#EBD8C7\",backgroundColor:pressed?\"#FFEAD6\":dark?\"#352522\":\"#FFFEFB\",padding:14,minHeight:124,elevation:2,shadowColor:\"#66341C\",shadowOffset:{width:0,height:3},shadowOpacity:0.08,shadowRadius:7,transform:[{scale:pressed?.97:1}]})}>\n"]]], ["admin/app/incident-map/page.tsx", "b32ff3408a51899ab7f7931ceeed6908fd8fc849f27e5226b1c18dcce6f0f5ef", "e9a641c4d3885dd4ec22b2042360e3b7160a85d32ec93289aa38dd8acc09938f", [[256, 1, "        <p>{sync} {plan&&\" · \"+works.filter(w=>!locate(w,plan)).length+\" without a unique map match\"}</p>\n        {plan && <MapView works={works} positions={positions} key={data?.plan?.updatedAt} plan={plan} rows={rows} selected={selected} onSelect={setSelected} />}\n"], [198, 3, "    let busy=false;\n    async function refresh129(){\n     if(busy||document.hidden||!active)return;busy=true;\n     const [map,work]=await Promise.allSettled([api<Data>(\"/incident-map?page=\"+page,{cache:\"no-store\"}),api<{rows:{label:string;id:string;kind:string;start:string;end:string|null}[];limited:boolean}>(\"/me/works\",{cache:\"no-store\"})]);\n     busy=false;if(!active)return;\n     if(map.status===\"fulfilled\"){setData(map.value);setError(\"\")}else{setData(null);setError(errorMessage(map.reason))}\n     if(work.status===\"fulfilled\"){\n      put(work.value.rows.filter(w=>!w.end).map(w=>({id:w.id,location:{label:w.label.split(\"·\")[0].trim()},category:w.kind+\" · \"+w.label,createdAt:w.start,status:\"OPEN\"})));\n      state(\"Maintenance updated \"+new Date().toLocaleTimeString()+(work.value.limited?\" · partial list\":\"\"));\n     }else{put([]);state(\"Maintenance unavailable\")}\n    }\n    void refresh129();const timer=setInterval(refresh129,20000);\n    document.addEventListener(\"visibilitychange\",refresh129);\n    return () => { active = false;clearInterval(timer);document.removeEventListener(\"visibilitychange\",refresh129) };\n"], [190, 0, "  const [works,put]=useState<Report[]>([]),[sync,state]=useState(\"Loading maintenance…\");\n"], [161, 0, "          {works.map(w=>{const pos=locate(w,plan);if(!pos)return null;const [x,y]=project(pos.point);return <g key={\"work\"+w.id} role=\"button\" tabIndex={0} data-marker=\"true\" aria-label={w.category} onClick={()=>inspect(w.category)} onKeyDown={ev=>{if(ev.key===\"Enter\"||ev.key===\" \")inspect(w.category)}}><path d={\"M\"+x+\" \"+y+\" v-20\"} stroke=\"#794210\"/><rect x={x-7} y={y-27} width={14} height={14} transform={\"rotate(45 \"+x+\" \"+(y-20)+\")\"} fill=\"#F5B63A\" stroke=\"#603400\"><title>{w.category}</title></rect></g>})}\n"], [148, 1, "            return <g {...pick(feature)} key={feature.id}>\n"], [136, 1, "              return <g {...pick(feature)} key={feature.id}>\n"], [131, 1, "            if (g.type === \"LineString\") return <polyline {...pick(feature)} key={feature.id} points={points(g.coordinates)} stroke=\"#a0aec0\" strokeWidth=\"5\" strokeLinecap=\"round\" strokeLinejoin=\"round\" fill=\"none\">{title}</polyline>;\n"], [105, 0, "      {info&&<p aria-live=\"polite\" style={{background:\"#42261D\",color:\"#FFE4AB\",padding:12,borderRadius:14}}>{info}</p>}\n      <p>Tap a building or road for details. Gold diamonds show open maintenance matched by landmark.</p>\n"], [62, 1, "  const [tilted, setTilted] = useState(true);\n  const [info,inspect]=useState(\"\");\n  const focus=(feature:Feature)=>inspect(feature.label+\" · \"+feature.kind+(feature.heightM?\" · \"+feature.heightM+\" m\":\"\"));\n  const pick=(feature:Feature)=>({\"data-marker\":\"true\",role:\"button\",tabIndex:0,onClick:()=>focus(feature),onKeyDown:(ev:import(\"react\").KeyboardEvent)=>{if(ev.key===\"Enter\"||ev.key===\" \"){ev.preventDefault();focus(feature)}}});\n"], [59, 1, "function MapView({ plan, rows, selected, onSelect, positions,works }: {works:Report[]; positions: Position[]; plan: Plan; rows: Report[]; selected?: string; onSelect: (id: string) => void }) {\n"]]]];
const writes=edits.filter(([name])=>fs.existsSync(process.argv[2]+'/apps/'+name.split('/')[0]+(name.startsWith('mobile-')?'/App.tsx':'/package.json'))).map(([name,before,after,ops])=>{
 const file=process.argv[2]+'/apps/'+name,src=fs.existsSync(file)?fs.readFileSync(file,'utf8'):'';
 if(hash(src)!==before)throw Error('Unexpected source '+name);
 const lines=src.split(/(?<=\n)/);
 for(const [i,n,value] of ops)lines.splice(i,n,value);
 const out=lines.join('');
 if(hash(out)!==after)throw Error('M129 mismatch '+name);
 return [file,out];
});
for(const [file,out] of writes)fs.writeFileSync(file,out);
console.log('M129 verified',writes.length);
NEXUS129

# M130: mobile navigation, independent from server builds
node - "$target" <<'UI130'
const fs=require('fs'),root=process.argv[2]+'/apps/';
for(const role of ['resident','guard']){
 const dir=root+'mobile-'+role+'/src/screens/';
 if(!fs.existsSync(dir+'../../App.tsx'))continue;
 function edit(name,fn){
  const path=dir+name;let s=fs.readFileSync(path,'utf8');
  function swap(a,b){if(s.split(a).length!==2)throw Error('M130: '+name+' mismatch '+a.slice(0,45));s=s.replace(a,()=>b)}
  fn(swap,()=>s);fs.writeFileSync(path,s);
 }
 edit('Personal111.tsx',r=>{
  r('[auto,automatic]=useState(true)','[auto,automatic]=useState(false)');
  r('automatic(opts.auto??(opts.dark===undefined))','automatic(opts.auto??false)');
 });
 edit('HomeScreen.tsx',(r,get)=>{
 if(role==='resident'){
  r('>At a glance<','>Quick actions<');
  r('title="Report incident" hint="Security and safety"','title="Report incident" hint="Notify security"');
  r('title="Repairs" hint="Jobs and requests"','title="Repairs" hint="Request or track"');
  const start=get().indexOf('          {me?.role==="RESIDENT"&&<TouchableOpacity accessibilityRole="button" style={dash.notice}');
  const end=get().indexOf('          <View style={[ui80.row,{flexWrap:"wrap"}]}',start);
  if(start<0||end<=start)throw Error('Home sections missing');
  r(get().slice(start,end),'          <Voice127/>\n');
  const services=get().split('{tab==="Services"&&<>')[1].split('          <TextInput accessibilityLabel="Search services"')[0];
  r('{tab==="Services"&&<>'+services,'{tab==="Services"&&<>\n');
  r('placeholder="Search services"','placeholder="Search passes, dues, repairs…" returnKeyType="search"');
  r('No matching services. Try another word.</Text>}','No matching services. Try another word.</Text>}\n{!term.trim()&&<>'+services+'</>}');
  r('const [term,searchFor]=useState("");','const [term,searchFor]=useState("");const scroll130=useRef<ScrollView>(null);');
  r('<ScrollView refreshControl={tab===','<ScrollView ref={scroll130} refreshControl={tab===');
  r('function switchTab(t:string){','function switchTab(t:string){scroll130.current?.scrollTo({y:0,animated:false});');
  r('>Chat with<','>Send a message<');
  r('>Latest announcement<','>Latest notice<');
 }else{
  const block='<Shift94/><Watch129 respond={a=>setScreen({kind:"alarm",alarm:a})} patrol={()=>gate("ROUND")}/>';
  r(block,'<Watch129 respond={a=>setScreen({kind:"alarm",alarm:a})} patrol={()=>gate("ROUND")}/>');
  r('title="Walk-in" hint="Register guest"','title="Walk-in" hint="Register a guest"');
  r('title="Inside now" hint="Visitors and exits"','title="Inside now" hint="View or check out"');
  r('title="Parcel desk"','title="Parcels"');
  r('    {([["Gate register"', '    <Voice127/><Text style={[ui80.title,{fontSize:19,marginVertical:12}]}>Shift &amp; access</Text><Shift94/>\n    {([["Gate register"');
  r(' const [points,plot]=',' const [showMap130,setMap130]=useState(false);\n const [points,plot]=');
  r(' return <View style={{backgroundColor:"#302221",borderRadius:20,padding:16,marginVertical:12,gap:9}}>',' if(!rows.length&&!showMap130)return <TouchableOpacity accessibilityRole="button" accessibilityState={{expanded:false}} onPress={()=>setMap130(true)} style={{padding:13,borderRadius:14,backgroundColor:"#F4E6D9",marginBottom:8}}><Text style={{color:"#45271D",fontWeight:"700"}}>{status.startsWith("Updated")?"No active alerts":status} · View map ›</Text></TouchableOpacity>;\n return <View style={{backgroundColor:"#302221",borderRadius:20,padding:16,marginVertical:12,gap:9}}>');
  r('>COMMAND CENTRE</Text>','>ESTATE ALERTS</Text>{!rows.length&&<TouchableOpacity accessibilityRole="button" onPress={()=>setMap130(false)} style={{paddingVertical:12}}><Text style={{color:"white"}}>Hide map</Text></TouchableOpacity>}');
 }
 });
 edit('useVoice.ts',r=>r('No contacts available','No one is available. Ask the other person to open Estate calls and tap Become available.'));
}
if(fs.existsSync(root+'api/package.json')&&!fs.readFileSync(root+'api/src/me/me.module.ts','utf8').includes('MeController,VoiceController,Identity129'))throw Error('Missing voice or identity controller');
console.log('M130 navigation and voice registration checked');
UI130

node - "$target" <<'NEXUS132'
const fs=require("fs"),root=process.argv[2]+"/apps/", hash=s=>require("crypto").createHash("sha256").update(s).digest("hex"),writes=[];
for(const [name,before,after,ops] of [["mobile-resident/src/screens/useVoice.ts", "e81a36a66e7301ffcf25ba43b64084ddb4884469c1d1e1573a0947f48936f01c", "be0ca1e1624f3278d85904f65cdb41556e539243e0d944016cb9b702c19b999d", [[95, 2, " const hint=note||(c?c.state===\"RINGING\"?\"Waiting for an answer\u2026\":\"Connecting securely\u2026\":view.session?(view.recent?view.recent.state+\" \u00b7 \"+view.recent.peer.name:view.contacts.length?\"Security rings all available guards at once.\":\"No guards or managers available. Try Messages.\"):\"Your name and role will be visible to other eligible people in your estate until you go offline.\");\n return {join:()=>void run(\"join\"),connected:note===\"Connected\",sessionRef:()=>live.current,muted,peer:c?.peer,callId:c?.id,title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n"], [92, 1, "  if(view.contacts.some((p:any)=>p.role===\"GUARD\"))items.push([\"Call estate security\",()=>void run(\"call\",\"security\")]);\n  for(const p of view.contacts.filter((p:any)=>p.role!==\"GUARD\"))items.push([(p.id===view.recent?.peer.id?\"Call back \":\"Call \")+p.name+\" \u00b7 \"+p.role,()=>void run(\"call\",p.id)]);\n"], [70, 1, "  }catch{if(live.current===x){if(action===\"call\")say(\"No one available right now. Try again or send a message.\");else if(action===\"accept\")say(\"Call already taken or closed.\");else close(\"Voice session unavailable. Try again shortly.\")}}\n"], [62, 1, "   if(x.call&&!v.call)say(\"\");x.call=v.call;show(v);\n"]]], ["mobile-resident/src/screens/CreatePassScreen.tsx", "48af21f22624be8826e602f6dd23f86a5d2a23b24f86884dce352439274d30b6", "18c42984e651177cbcee6af5d70adb424bd4359d74764689caf04416745fe3d0", [[191, 1, "    finally { if(created.length){bundle(created);setResult(created[0]);editExtra(\"\");repeat(1);}setReview(null); issuing.current=false; setBusy(false); }\n"], [188, 1, "        notify(\"Pass not confirmed\",partial+(status>=500?\"Estate server error (\"+status+\"). \":\"The response did not arrive. \")+\"Check My passes before retrying.\",[{text:\"Close\"},{text:\"My passes\",onPress:()=>void loadPasses()}]);\n"], [181, 1, "      if(status===503&&message.includes(\"PASS_SIGNING_UNAVAILABLE\")){\n        notify(\"Visitor passes temporarily unavailable\",partial+\"Estate management needs to restore QR signing. Your current invitation was not issued.\");\n      }else if(status===429){\n        notify(\"Too many requests\",partial+\"Wait a minute and check My passes before trying again.\");\n      }else if(status===404){\n        notify(\"Unit or service unavailable\",partial+\"Refresh your household details and check with management.\");\n      }else if(status===409 || (!message.startsWith(\"NETWORK:\") && !(status>=500) && /duplicate|already exists|conflict/i.test(message))){\n"]]], ["mobile-resident/src/screens/CommunityScreen.tsx", "e5d7068b6236f79022b3478169defa69a7e280451e30f7270e7a478d9838c3c1", "6079d8e988b96018d745151c6d4c771d0449eb05362facc4e81306fe9baa6f01", [[109, 1, "      {!!rows?.data.length&&!visible?.length&&<Text style={note83.empty}>No {filter.toLowerCase()} posts on this page.</Text>}{visible?.map((post) => card(post))}\n"], [96, 2, "      </View></>}\n"], [92, 1, "      {!thread&&<View style={s.buttons}>{[\"All\",\"Pinned\",\"Liked\"].map(f=><Button key={f} title={(filter===f?\"\u2713 \":\"\")+f} onPress={()=>pick(f)}/>)}</View>}\n      <View style={s.buttons}><Button title={compose?\"Hide draft\":thread?\"Write a reply\":\"+ New post\"} onPress={()=>write(!compose)}/>\n      <Button title=\"Refresh\" disabled={busy} onPress={()=>setReload(n=>n+1)}/></View>\n      {compose&&<><Panel title={thread?\"Your reply\":\"New post\"}><TextInput accessibilityLabel={thread ? \"Write a reply\" : \"Write a post\"} style={s.input}\n"], [84, 0, "  const visible=rows?.data.filter(p=>thread||filter===\"All\"||(filter===\"Pinned\"?p.pinnedAt:p.liked));\n"], [43, 1, "      write(false);pick(\"All\");setDraft(\"\");\n"], [36, 1, "    write(false);pick(\"All\");setThread(next); setRows(null); setPage(1); setDraft(\"\"); setReport(null); setMessage(\"\");\n"], [15, 0, "  const [compose,write]=useState(false),[filter,pick]=useState(\"All\");\n"]]], ["mobile-resident/src/screens/HomeScreen.tsx", "1047280bba1d89579d3049ba8aee14e217d4e998563e8a280e1e2cc02c0a8a4c", "2eefca5d09475326e792beba6a06a7f62dcdbd6e0440d6592dadf2cad273fe22", [[881, 1, " <TouchableOpacity style={{paddingVertical:12}} onPress={async()=>{if(visits){show(undefined);return}try{show(await api<any[]>(\"/visits/mine\"))}catch{show(null)}}}><Text style={{color:\"#F9D9A9\"}}>{visits?\"Hide visits\":\"Visitor history \u203a\"}</Text></TouchableOpacity>\n"], [878, 1, " <TouchableOpacity style={{padding:14,borderRadius:16,backgroundColor:\"#FFE5BE\"}} onPress={()=>set(!open)}><Text style={{fontWeight:\"800\",color:\"#442419\"}}>{open?\"Hide ID\":\"Show resident QR\"}</Text></TouchableOpacity>\n"], [873, 1, " return <View style={{backgroundColor:\"#36211C\",borderRadius:18,padding:15,marginBottom:0,gap:6}}>\n"], [413, 1, " <Text style={dash.nb}>Ask your estate admin to change your registered number, unit or permissions.</Text></>}</>:!busy&&<TouchableOpacity onPress={load}><Text style={dash.nt}>Retry</Text></TouchableOpacity>}\n"], [409, 1, " </Panel>}{row(\"Household & permissions\")}{panel===\"Household & permissions\"&&<>\n"], [404, 2, " <Text style={{color:\"#39251F\",fontSize:24,fontWeight:\"800\"}}>My profile</Text>\n {user?<><Card129 user={user} vehicles={vehicles}/>{row(\"Contact details\")}{panel===\"Contact details\"&&<Panel title=\"Edit name\"><Text style={dash.nb}>Name</Text>\n"], [389, 0, " const [panel,selectPanel]=useState(\"\");\n const row=(title:string)=><TouchableOpacity accessibilityRole=\"button\" accessibilityState={{expanded:panel===title}} onPress={()=>selectPanel(panel===title?\"\":title)} style={{padding:16,borderRadius:14,backgroundColor:\"white\",flexDirection:\"row\",justifyContent:\"space-between\"}}><Text style={dash.nt}>{title}</Text><Text style={dash.nt}>{panel===title?\"\u2212\":\"+\"}</Text></TouchableOpacity>;\n\n"], [294, 1, "      </ScrollView>{tab!==\"Services\"&&buttons120}</Motion103>\n"], [261, 4, "          {!term.trim()&&<View style={{flexDirection:\"row\",flexWrap:\"wrap\",gap:5,marginBottom:12}}>{[\"Gate\",\"Services\",\"Community\",\"Account\"].map(g=><TouchableOpacity key={g} accessibilityRole=\"button\" accessibilityState={{selected:g===section}} onPress={()=>pickSection(g)} style={{paddingHorizontal:10,minHeight:44,justifyContent:\"center\",backgroundColor:g===section?\"#82351F\":\"white\",borderRadius:16}}><Text style={{fontWeight:\"700\",color:g===section?\"white\":\"#58372B\"}}>{g===\"Services\"?\"Estate\":g}</Text></TouchableOpacity>)}</View>}\n          <View style={{borderRadius:18,overflow:\"hidden\",marginBottom:14}}>{menu.filter(x=>term.trim()||x[3]===section).map(tile)}</View>\n          {section===\"Gate\"&&!term.trim()&&<Voice127/>}\n"], [228, 2, "    <View style={{backgroundColor:\"#FCE9DA\",borderRadius:13,padding:9}}><Glyph n={x[3]===\"Gate\"?12:x[3]===\"Community\"?9:x[3]===\"Account\"?3:1}/></View>\n    <View style={{flex:1}}><Text style={{fontSize:16,fontWeight:\"700\",color:\"#382019\"}}>{x[1]}</Text>\n    <Text style={{fontSize:13,marginTop:3,color:\"#75584C\"}}>{x[2]}</Text></View><Text style={{fontSize:22,color:rust80}}>\u203a</Text></TouchableOpacity>;\n"], [226, 1, "    style={{flexDirection:\"row\",alignItems:\"center\",gap:12,backgroundColor:\"white\",padding:14,minHeight:68,borderBottomWidth:1,borderColor:\"#F1E4DB\"}}\n"], [223, 1, "  const go80=(t:string)=>{switchTab(t);pickSection(\"Gate\");searchFor(\"\");filterBy(\"All\");expand(\"\")};\n"], [67, 1, "  const [section,pickSection]=useState(\"Gate\");const [term,searchFor]=useState(\"\");const scroll130=useRef<ScrollView>(null);\n"]]], ["mobile-resident/src/screens/Voice127.tsx", "44e06446b5bf2af6fd01cf5c4d3c3d13693fbbd309c3ba8e44e58c3f9742cbe0", "d1d2b9d055ba27884e729a2c8a936e73ce990cce9302633458d07ee6e7455220", [[63, 1, " {!v.inCall&&button(v.active?\"Go offline and close\":\"Close\",leave)}\n"], [58, 1, " <ScrollView>{v.inCall&&<View style={{backgroundColor:\"#35221D\",borderRadius:24,paddingVertical:36,paddingHorizontal:16,alignItems:\"center\",marginBottom:14}}>\n <Text style={{color:v.connected?\"#95EAC0\":\"#FFCA85\",fontWeight:\"800\",letterSpacing:2,marginBottom:12}}>{v.connected?\"CONNECTED\":v.ring?\"INCOMING\":v.hint.includes(\"Waiting\")?\"RINGING\":\"CONNECTING\"}</Text>\n"], [55, 1, " <Text style={{fontSize:12,color:\"#8B3920\",letterSpacing:2}}>OIKUS NEXUS   /   VOICE</Text>\n"], [49, 1, " return <VoiceContext.Provider value={()=>{offline.current=false;set(true);v.join()}}>\n"], [24, 1, " const offline=React.useRef(false);\n function leave(){offline.current=true;v.close();set(false)}\n"]]], ["mobile-guard/src/screens/useVoice.ts", "e81a36a66e7301ffcf25ba43b64084ddb4884469c1d1e1573a0947f48936f01c", "705072eb3f01ac5b75a7543df1f7e9291e1d729e9f65a671d3ce0862707841b7", [[95, 2, " const hint=note||(c?c.state===\"RINGING\"?\"Waiting for an answer\u2026\":\"Connecting securely\u2026\":view.session?(view.recent?view.recent.state+\" \u00b7 \"+view.recent.peer.name:view.contacts.length?\"Choose a contact\":\"No one is available. Ask the other person to open Estate calls and tap Become available.\"):\"Your name and role will be visible to other eligible people in your estate until you go offline.\");\n return {join:()=>void run(\"join\"),connected:note===\"Connected\",sessionRef:()=>live.current,muted,peer:c?.peer,callId:c?.id,title,hint,items,busy,close,background,resume,inCall:!!c,active:!!view.session,ring:!!c&&!c.outgoing&&c.state===\"RINGING\"};\n"], [70, 1, "  }catch{if(live.current===x){if(action===\"call\")say(\"Contact unavailable or busy.\");else if(action===\"accept\")say(\"Call already taken or closed.\");else close(\"Voice session unavailable. Try again shortly.\")}}\n"], [62, 1, "   if(x.call&&!v.call)say(\"\");x.call=v.call;show(v);\n"]]], ["mobile-guard/src/screens/Voice127.tsx", "44e06446b5bf2af6fd01cf5c4d3c3d13693fbbd309c3ba8e44e58c3f9742cbe0", "4a2f20bf3a4dbed8493361b7cbd465a750fcef1f6ee5ced613884d684ff522b2", [[63, 1, " {!v.inCall&&button(v.active?\"Go offline and close\":\"Close\",leave)}\n"], [58, 1, " <ScrollView>{v.inCall&&<View style={{backgroundColor:\"#35221D\",borderRadius:24,paddingVertical:36,paddingHorizontal:16,alignItems:\"center\",marginBottom:14}}>\n <Text style={{color:v.connected?\"#95EAC0\":\"#FFCA85\",fontWeight:\"800\",letterSpacing:2,marginBottom:12}}>{v.connected?\"CONNECTED\":v.ring?\"INCOMING\":v.hint.includes(\"Waiting\")?\"RINGING\":\"CONNECTING\"}</Text>\n"], [55, 1, " <Text style={{fontSize:12,color:\"#8B3920\",letterSpacing:2}}>OIKUS NEXUS   /   VOICE</Text>\n"], [49, 1, " return <VoiceContext.Provider value={()=>{offline.current=false;set(true);v.join()}}>\n"], [29, 1, "   if(s===\"active\"){current.current.resume();if(!offline.current)current.current.join();}\n"], [27, 0, "  if(AppState.currentState===\"active\")current.current.join();\n"], [24, 1, " const offline=React.useRef(false);\n function leave(){offline.current=true;v.close();set(false)}\n"]]], ["api/src/passes/passes.service.ts", "bffad8481137c30f3bd51670a6d9b5327619d2088a9049793851d645c41627f8", "8c5c11162b70f17d86e9b106bc13640424d548698835108051a7b7b9b7dd4267", [[72, 1, "          after: { guestName: dto.guestName, validFrom: from.toISOString(), validTo: to.toISOString() }, ip\n"], [67, 1, "      const u = await tx.guestPass.create({\n        data: {\n          id:pass.id, createdAt:pass.createdAt, estateId, unitId: dto.unitId, createdBy: userId,\n          guestName: dto.guestName, guestPhone: dto.guestPhone,\n          purpose: dto.purpose, guestsCount: dto.guestsCount ?? 1,\n          validFrom: from, validTo: to, type: (dto.type ?? \"ONE_TIME\") as any,\n          code, qrPayload: finalQr, status: \"ACTIVE\"\n        }\n      });\n\n"], [48, 12, "    const pass={id:randomUUID(),createdAt:new Date()};\n"], [0, 1, "import { randomUUID, randomInt } from \"node:crypto\";\n"]]], ["api/src/passes/public-key.controller.ts", "9f678474c0bc1bb31d5e7a5963ced51427af22718632853502ff686876e8a319", "2b2af8e9ac3a55a49e6ca283160d4518750caab063ea49b440f0d336f4f72d26", [[7, 3, "    return {publicKey:this.qr.publicPem()};\n"], [5, 0, "  constructor(private readonly qr:QrService){}\n"], [1, 1, "import { QrService } from \"./qr.service\";\n"]]], ["api/src/passes/qr.service.ts", "99280d1cd423230cbc30724f6e588fd1f4ca3cd52aa11119cd504898cbc82d1f", "214a661e7c4b056a42dd2acf6da7da22942a602bef2afe86e0805547e3f1db17", [[53, 0, "\nfunction loadSigningKey():KeyObject|null {\n try {\n  const pem=process.env.QR_PRIVATE_KEY_PEM?.trim();\n  const key=pem?createPrivateKey(pem.replace(/\\\\n/g,\"\\n\")):tryLoad(process.env.QR_PRIVATE_KEY_PATH||\"/etc/secrets/qr-private.pem\",\"private\");\n  if(key?.asymmetricKeyType!==\"ed25519\")return null;\n  const expected=tryLoad(process.env.QR_PUBLIC_KEY_PATH,\"public\");\n  if(expected&&!expected.export({format:\"der\",type:\"spki\"}).equals(createPublicKey(key).export({format:\"der\",type:\"spki\"})))return null;\n  return key;\n }catch{return null}\n}\n"], [25, 1, "    if (!this.privateKey) throw new ServiceUnavailableException(\"PASS_SIGNING_UNAVAILABLE\");\n"], [21, 2, "  private readonly privateKey = loadSigningKey();\n  private readonly publicKey = this.privateKey ? createPublicKey(this.privateKey) : tryLoad(process.env.QR_PUBLIC_KEY_PATH,\"public\");\n\n  publicPem(): string {\n    if(!this.publicKey || !this.privateKey) throw new ServiceUnavailableException(\"PASS_SIGNING_UNAVAILABLE\");\n    return this.publicKey.export({type:\"spki\",format:\"pem\"}).toString();\n  }\n"], [0, 1, "import { Injectable, Logger, ServiceUnavailableException } from \"@nestjs/common\";\n"]]], ["api/src/me/voice.controller.ts", "5394ae39bf5c85cb1ad36b94d1c97f425300acfafe6d4ae5d9534691b19d931f", "d8ba6b5b5d9bfa8c53bf737ef55dcac986b62e4e992b352f873aa26cebf58dda", [[100, 2, "   contacts:r?[]:Array.from(this.peers.values()).filter(p=>p.estateId===estateId&&p.role!==role&&!room(p)&&!(role===\"RESIDENT\"&&p.role===\"GUARD\"&&p.asleep)).map(brief),\n   call:r?{id:r.call.id,peer:outgoing&&r.guards?{id:\"security\",role:\"GUARD\",name:\"Estate security\"}:brief(outgoing?r.b:r.a),outgoing,state:r.call.state,signals:outgoing?r.fromB:r.fromA}:null};\n"], [95, 0, "   if(r.guards&&r.a!==me){\n    if(kind===\"decline\"||kind===\"end\"){\n     r.guards=r.guards.filter(p=>p!==me);\n     if(!r.guards.length){r.call.state=\"DECLINED\";this.finish(r,now)}\n     else{r.b=r.guards[0];r.call.callee=r.b}\n     return {session:me.session,contacts:[],call:null};\n    }\n    if(kind!==\"accept\")throw new ConflictException();\n    r.b=me;r.call.callee=me;delete r.guards;\n   }\n"], [83, 1, "   r={guards,call:createCall(randomUUID(),me,other,now),a:me,b:other,fromA:[],fromB:[]};\n"], [77, 1, "   const guards=req.id===\"security\"&&role===\"RESIDENT\"?Array.from(this.peers.values()).filter(p=>p.role===\"GUARD\"&&p.estateId===estateId&&!p.asleep&&!room(p)):undefined;\n   if(guards&&!guards.length)throw new ConflictException(\"No available guard\");\n   const other=guards?guards[0]:this.peers.get(req.id||\"\");\n"], [69, 1, "  const room=(p:Peer)=>Array.from(this.rooms.values()).find(r=>r.a===p||r.b===p||r.guards?.includes(p));\n"], [42, 0, "   if(r.guards){\n    r.guards=r.guards.filter(p=>this.peers.get(p.userId)===p&&!p.asleep);\n    if(!r.guards.length){r.call.state=\"MISSED\";this.finish(r,now);continue}\n    r.b=r.guards[0];r.call.callee=r.b;\n   }\n"], [36, 1, "  for(const p of r.guards?[r.a,...r.guards]:[r.a,r.b])this.recent.set(p.estateId+\":\"+p.userId,{peer:p===r.a&&r.guards?{id:\"security\",name:\"Estate security\",role:\"GUARD\" as const}:brief(p===r.a?r.b:r.a),state:r.call.state===\"MISSED\"&&p===r.a?\"NO ANSWER\":r.call.state,at:now});\n"], [18, 1, "type Room={guards?:Peer[],call:CallSession,a:Peer,b:Peer,fromA:Signal[],fromB:Signal[]};\n"]]]]){
 const app=name.split('/')[0];
 if(!fs.existsSync(root+app+(app==="api"?"/package.json":"/App.tsx")))continue;
 const file=root+name,src=fs.readFileSync(file,"utf8");
 if(hash(src)!==before)throw Error("M132 base mismatch "+name);
 const lines=src.split(/(?<=\n)/);
 for(const [i,n,s] of ops)lines.splice(i,n,s);
 const out=lines.join("");
 if(hash(out)!==after)throw Error("M132 incomplete "+name);
 writes.push([file,out]);
}
for(const [file,out] of writes)fs.writeFileSync(file,out);
console.log("M132 verified",writes.length);
NEXUS132

node - "$target" <<'M134'
const fs=require('fs'),file=process.argv[2]+'/apps/mobile-resident/src/screens/CreatePassScreen.tsx';
if(fs.existsSync(file)){
const hash=x=>require('crypto').createHash('sha256').update(x).digest('hex');
if(hash(fs.readFileSync(file))!=='18c42984e651177cbcee6af5d70adb424bd4359d74764689caf04416745fe3d0')throw Error('M134 base mismatch');
const updated="import {Image as Mark134} from \"react-native\";\nimport {Visits107,plan107,reminder107} from \"./Visits107\";\nimport {VisitorHeader,VisitorNav} from \"./Visitor102\";\nimport Svg,{Path} from \"react-native-svg\";\nimport * as Sharing89 from \"expo-sharing\";\nimport {useMemo} from \"react\";\nfunction matrix89(raw:string){\n try{\n  const signed=JSON.parse(raw);\n  if(!signed.payload?.passId||!signed.sig)return null;\n  const q=require(\"qrcode-generator\")(0,\"M\");\n  q.addData(raw.replace(/[^\\x20-\\x7e]/g,c=>\"\\\\u\"+c.charCodeAt(0).toString(16).padStart(4,\"0\")),\"Byte\");\n  q.make();\n  const n=q.getModuleCount();\n  let path=\"\";\n  for(let y=0;y<n;y++)for(let x=0;x<n;){\n    if(!q.isDark(y,x)){x++;continue}\n    const start=x++;\n    while(x<n&&q.isDark(y,x))x++;\n    path+=\"M\"+(start+4)+\" \"+(y+4)+\"h\"+(x-start)+\"v1H\"+(start+4)+\"z\";\n  }\n  return {path,size:n+8};\n }catch{return null}\n}\nfunction pdf89(raw:string){\n const q=matrix89(raw);\n return q?'<svg xmlns=\"http://www.w3.org/2000/svg\" style=\"width:240px;max-width:100%;height:auto;display:block;margin:auto\" viewBox=\"0 0 '+q.size+' '+q.size+'\"><rect width=\"100%\" height=\"100%\" fill=\"white\"/><path d=\"'+q.path+'\" fill=\"black\"/></svg>':'';\n}\nfunction GateQR({raw}:{raw:string}){\n const q=useMemo(()=>matrix89(raw),[raw]);\n return q?<View style={{alignItems:\"center\",marginTop:10}}>\n\n <View accessible accessibilityLabel=\"Visitor QR code\" style={{backgroundColor:\"white\",width:\"100%\",maxWidth:330,aspectRatio:1}}>\n <Svg width=\"100%\" height=\"100%\" viewBox={\"0 0 \"+q.size+\" \"+q.size}><Path d={q.path} fill=\"black\"/></Svg></View></View>:<Text>QR unavailable. Use the gate code below.</Text>\n}\nimport {notify,Panel as Dialog88,useBack88} from \"./Panel88\";\nimport {Heading,Panel,note83} from \"./Press82\";\nimport * as Print from \"expo-print\";\nimport * as Files from \"expo-file-system\";\nimport {ImageBackground as Paper, ScrollView as Sheet} from \"react-native\";\nimport { useState, useEffect, useRef } from \"react\";\nimport { TouchableOpacity } from \"./Press82\";\nimport { View, Text, TextInput, StyleSheet, Alert, ScrollView, Linking, Share } from \"react-native\";\nimport { api } from \"../api\";\n\nfunction wat(ms:number){\n  return new Date(ms+3600000).toISOString().slice(0,16).replace(\"T\",\" \");\n}\nfunction startAt(day:string,time:string){\n  const value=day+\" \"+time;\n  const ms=Date.parse(day+\"T\"+time+\":00+01:00\");\n  return Number.isFinite(ms)&&wat(ms)===value?ms:NaN;\n}\n\nexport default function CreatePassScreen(props:Parameters<typeof Content>[0]){\n return <Paper source={require(\"./ivory.png\")} style={{flex:1,backgroundColor:\"#FFF9F3\"}}><Content {...props}/></Paper>;\n}\nfunction Content({ onBack }: { onBack: () => void }) {\n  const [me, setMe] = useState<any>(null);\n  const [guestName, setGuestName] = useState(\"\");\n  const [guestPhone, setGuestPhone] = useState(\"\");\n  const [purpose, setPurpose] = useState(\"\");\n  const [later,setLater]=useState(false);\n  const [day,setDay]=useState(()=>wat(Date.now()+86400000).slice(0,10));\n  const [time,setTime]=useState(\"09:00\");\n  const [hoursValid, setHoursValid] = useState(\"4\");\n  const [busy, setBusy] = useState(false);\n  const [more133,setMore133]=useState(false);\n  const [result, setResult] = useState<any>(null);\n\n  useEffect(() => { api(\"/me\").then(setMe).catch(() => {}); }, []);\n\n  type Entry={id:string;visitorName:string;enteredAt:string;checkOutAt:string|null};\n  const [entries,setEntries]=useState<Entry[]|null>(null);\n  const [openOnly,setOpenOnly]=useState(false);\n  const [search,setSearch]=useState(\"\");\n  const [returning,setReturning]=useState(false);\n  const [extra,editExtra]=useState(\"\"),[weeks,repeat]=useState(1),[remind,toggle]=useState(false),[batch,bundle]=useState<any[]>([]);\n  function inviteAgain(name:string){\n    function prepare(){\n      editExtra(\"\");repeat(1);bundle([]);toggle(false);      setGuestName(name.trim());setGuestPhone(\"\");setPurpose(\"\");\n      setLater(false);setDay(wat(Date.now()+86400000).slice(0,10));\n      setTime(\"09:00\");setHoursValid(\"4\");setResult(null);\n      setEntries(null);setHistory(null);setSearch(\"\");setFilter(\"All\");setOpenOnly(false);\n      setReturning(true);\n    }\n    if(guestName||guestPhone||purpose||later||hoursValid!==\"4\"){\n      notify(\"Start a new invitation?\", \"Replace the current form with a new invitation for \"+name+\"? Existing passes stay unchanged.\",[\n        {text:\"Keep form\",style:\"cancel\"},{text:\"Start new\",onPress:prepare}\n      ]);\n    }else prepare();\n  }\n  const [asOf,setAsOf]=useState(\"\");\n  async function activity(){\n    setBusy(true);\n    try {\n      const rows=await api<Entry[]>(\"/visits/mine\");\n      if(!Array.isArray(rows)) throw new Error();\n      setEntries(rows);setAsOf(wat(Date.now()));\n    }catch{notify(\"Could not refresh visitor activity\",\"Check your connection and try again. Any previous results may be outdated.\");}\n    finally{setBusy(false);}\n  }\n  const [history,setHistory]=useState<any[]|null>(null);\n  const [filter,setFilter]=useState(\"All\");\n  function stateOf(p:any){\n    if(p.used) return \"Used\";\n    if(p.status===\"REVOKED\") return \"Cancelled\";\n    if(p.status!==\"ACTIVE\" || !(Date.parse(p.validTo)>Date.now())) return \"Expired\";\n    return Date.parse(p.validFrom)<=Date.now()?\"Active\":\"Scheduled\";\n  }\n  async function loadPasses(){\n    setBusy(true);\n    try { setHistory(await api<any[]>(\"/passes\")); setResult(null); }\n    catch { notify(\"Could not load passes\",\"Check your connection and try again.\"); }\n    finally {setBusy(false);}\n  }\n  function cancelPass(p:any){\n    notify(\"Cancel visitor pass?\", \"Cancel the pass for \"+p.guestName+\"? This cannot be undone.\",[\n      {text:\"Keep pass\",style:\"cancel\"},\n      {text:\"Cancel pass\",style:\"destructive\",onPress:async()=>{\n        setBusy(true);\n        try {\n          const reply=await api<{status:string}>(\"/passes/\"+encodeURIComponent(p.id)+\"/revoke\",{method:\"POST\",body:\"{}\"});\n          if(reply.status!==\"REVOKED\") throw new Error();\n          setHistory(old=>old?.map(item=>item.id===p.id?{...item,status:\"REVOKED\"}:item)??null);\n          notify(\"Pass cancelled\");\n        } catch {notify(\"Cancellation not confirmed\",\"Refresh your passes before trying again.\");}\n        finally {setBusy(false);}\n      }}\n    ]);\n  }\n\n  const [selectedUnit,choose]=useState(\"\");\n  const allowed=(me?.household??[]).filter((h:any)=>h.permissions?.createPass!==false);\n  const unitName=(h:any)=>[h.unit.block,h.unit.label].filter(Boolean).join(\" \");\n  const [review,setReview]=useState<{unitId:string;start:number;hours:number}|null>(null);\n  const issuing=useRef(false);\n  function submit() {\n    const unitId=allowed.length===1?allowed[0].unit.id:allowed.find((h:any)=>h.unit.id===selectedUnit)?.unit.id;\n    if (!unitId) { notify(\"Visitor pass\",allowed.length?\"Choose your unit.\":\"No eligible unit found. Check with your estate admin.\"); return; }\n    if (!guestName.trim()) { notify(\"Missing\", \"Guest name required.\"); return; }\n    const hours = Number(hoursValid);\n    if (!Number.isInteger(hours) || hours < 1 || hours > 720) return notify(\"Enter 1 to 720 hours.\");\n    const now = later?startAt(day.trim(),time.trim()):Date.now();\n    if(later&&(!Number.isFinite(now)||now<=Date.now())) return notify(\"Choose a future start\",\"Use YYYY-MM-DD and 24-hour HH:MM in Abuja time.\");\n    if(guestName.trim().length>120||purpose.length>300) return notify(\"Use up to 120 characters for the name and 300 for the purpose.\");\n    const plan=plan107(guestName,extra,weeks,now);\n    if(plan.length>8||plan.some(x=>x.name.length>120)||new Set(plan.map(x=>x.name.toLowerCase()+\"|\"+x.start)).size!==plan.length)return notify(\"Use distinct names and no more than 8 passes.\");\n    if(weeks>1&&hours>168)return notify(\"Choose 168 hours or less for weekly passes.\");\n    setReview({unitId,start:now,hours});\n  }\n\n  async function issue(){\n    if(!review||issuing.current)return;\n    const {unitId,start,hours}=review;\n    if(later&&start<=Date.now()){\n      setReview(null);notify(\"Start time has passed\",\"Choose a new time and review again.\");return;\n    }\n    const now=later?start:Date.now();\n    const created:any[]=[];let missed=0;\n    issuing.current=true;\n    setBusy(true);\n    try {\n      for(const item of plan107(guestName,extra,weeks,now)){\n      const res = await api<any>(\"/passes\", {\n        method: \"POST\",\n        body: JSON.stringify({\n          unitId, guestName: item.name,\n          guestPhone: item.name===guestName.trim()?guestPhone.trim() || undefined:undefined,\n          purpose: purpose || undefined,\n          validFrom: new Date(item.start).toISOString(),\n          validTo: new Date(item.start + hours * 3600_000).toISOString()\n        })\n      });\n      if(!res?.id||!/^\\d{6}$/.test(res.code)||!Number.isFinite(Date.parse(res.validFrom))||!Number.isFinite(Date.parse(res.validTo)))throw Error(\"Invalid pass response\");\n      created.push(res);\n      }\n      if(remind)for(const pass of created){try{await reminder107(pass)}catch{missed++}}\n      if(missed)notify(\"Passes created\",missed+\" reminders could not be scheduled.\");\n\n    } catch (error:any) {\n      const message=String(error?.message||\"\");\n      const status=Number(error?.status || parseInt(message,10));\n      const partial=created.length ? created.length+\" created. Check My visitor passes before retrying. \" : \"\";\n      if(status===503&&message.includes(\"PASS_SIGNING_UNAVAILABLE\")){\n        notify(\"Visitor passes temporarily unavailable\",partial+\"Estate management needs to restore QR signing. Your current invitation was not issued.\");\n      }else if(status===429){\n        notify(\"Too many requests\",partial+\"Wait a minute and check My passes before trying again.\");\n      }else if(status===404){\n        notify(\"Unit or service unavailable\",partial+\"Refresh your household details and check with management.\");\n      }else if(status===409 || (!message.startsWith(\"NETWORK:\") && !(status>=500) && /duplicate|already exists|conflict/i.test(message))){\n        notify(\"Pass conflict\",partial+\"Check My visitor passes for an existing invitation.\");\n      }else if(status===401||status===403){\n        notify(\"Pass unavailable\",partial+\"Check your sign-in and unit access.\");\n      }else if(status===400||status===422){\n        notify(\"Check pass details\",partial+\"Review the guest, unit and visiting times.\");\n      }else{\n        notify(\"Pass not confirmed\",partial+(status>=500?\"Estate server error (\"+status+\"). \":\"The response did not arrive. \")+\"Check My passes before retrying.\",[{text:\"Close\"},{text:\"My passes\",onPress:()=>void loadPasses()}]);\n      }\n    }\n    finally { if(created.length){bundle(created);setResult(created[0]);editExtra(\"\");repeat(1);}setReview(null); issuing.current=false; setBusy(false); }\n  }\n\n  useBack88(()=>{if(busy||saving)return true;if(review){setReview(null);return true}if(entries!==null){setEntries(null);return true}if(history!==null){setHistory(null);return true}return false});\n  const savingPdf=useRef(false);\n  const [saving,setSaving]=useState(false);\n  async function download(selected:any,share=false){\n    if(savingPdf.current)return;\n    savingPdf.current=true;setSaving(true);\n    let temp=\"\",dest=\"\",complete=false;\n    try{\n      const fs=Files.StorageAccessFramework;\n      const folder=share?{granted:true,directoryUri:\"\"}:await fs.requestDirectoryPermissionsAsync();\n      if(!folder.granted)return;\n      const p=await api<any>(\"/passes/\"+encodeURIComponent(selected.id));\n      if(![\"Active\",\"Scheduled\"].includes(stateOf(p))||!/^\\d{6}$/.test(p.code))\n        return notify(\"Receipt unavailable\",\"Only active or scheduled passes can be downloaded. Refresh My visitor passes.\");\n      const file=await Print.printToFileAsync({html:receiptHtml(p)});\n      temp=file.uri;\n      if(share){\n        if(!matrix89(p.qrPayload))return notify(\"QR unavailable\",\"Share the six-digit code instead.\");\n        if(!await Sharing89.isAvailableAsync())return notify(\"Sharing unavailable\",\"Download the PDF instead.\");\n        await Sharing89.shareAsync(temp,{mimeType:\"application/pdf\",dialogTitle:\"Share visitor QR receipt\"});return;\n      }\n      const data=await Files.readAsStringAsync(temp,{encoding:Files.EncodingType.Base64});\n      const name=\"Nexus-Visitor-\"+Date.now();\n      dest=await fs.createFileAsync(folder.directoryUri,name,\"application/pdf\");\n      await fs.writeAsStringAsync(dest,data,{encoding:Files.EncodingType.Base64});\n      complete=true;\n      notify(\"Receipt saved\",name+\".pdf is in the folder you selected.\");\n    }catch{notify(\"Could not save receipt\",\"Check your connection and choose a writable folder such as a subfolder of Documents. You can retry without creating another pass.\");}\n    finally{\n      if(temp&&share){const uri=temp;setTimeout(()=>{void Files.deleteAsync(uri,{idempotent:true}).catch(()=>{})},300000)}\n      if(temp&&!share)await Files.deleteAsync(temp,{idempotent:true}).catch(()=>{});\n      if(dest&&!complete)await Files.deleteAsync(dest,{idempotent:true}).catch(()=>{});\n      savingPdf.current=false;setSaving(false);\n    }\n  }\n  const pdfButton=(p:any)=><><TouchableOpacity disabled={busy||saving} style={s.b} onPress={()=>download(p,true)}><Text style={s.bt}>Share QR receipt</Text></TouchableOpacity><TouchableOpacity accessibilityRole=\"button\" disabled={saving||busy} onPress={()=>download(p)} style={[s.b,{backgroundColor:\"#166647\",marginTop:10}]}><Text style={s.bt}>{saving?\"Preparing receipt\u2026\":\"Download receipt (PDF)\"}</Text></TouchableOpacity></>;\n\n  async function sendPass(whatsapp: boolean, selected=result) {\n    try {\n      const pass = await api<any>(\"/passes/\" + encodeURIComponent(selected.id));\n      if (![\"Active\",\"Scheduled\"].includes(stateOf(pass)) || !(Date.parse(pass.validTo) > Date.now()) || !/^\\d{6}$/.test(pass.code))\n        return notify(\"Pass unavailable\", \"Check the pass status before sharing.\");\n      const message = `Nexus visitor pass for ${pass.guestName}. Gate code: ${pass.code}. Valid from ${wat(Date.parse(pass.validFrom))} until ${wat(Date.parse(pass.validTo))} WAT (Abuja). Show this to the guard. Please do not forward it.`;\n      if (whatsapp) await Linking.openURL(\"whatsapp://send?text=\" + encodeURIComponent(message));\n      else await Share.share({ message });\n    } catch {\n      notify(\"Could not share\", \"Check your connection and try again, or use the other sharing option.\");\n    }\n  }\n\n  if(review) return <ScrollView key=\"review\" style={s.c} contentContainerStyle={{paddingBottom:110}}>\n    <Heading n={8} group=\"VISITOR ACCESS\">Review visitor pass</Heading>\n    <View style={s.card}>\n      <Text style={s.cardLbl}>Unit</Text><Text style={s.cardVal}>{unitName(allowed.find((h:any)=>h.unit.id===review.unitId))}</Text>\n      <Text style={s.cardLbl}>Guest</Text><Text style={s.cardVal}>{guestName.trim()}</Text>\n      {!!guestPhone.trim()&&<Text style={s.cardVal}>{guestPhone.trim()}</Text>}\n      {!!purpose.trim()&&<Text style={s.cardVal}>{purpose.trim()}</Text>}\n      <Text style={s.cardLbl}>Starts \u00b7 Abuja (WAT)</Text>\n      <Text style={s.cardVal}>{later?wat(review.start):\"When you confirm\"}</Text>\n      <Text style={s.cardLbl}>Duration</Text>\n      <Text style={s.cardVal}>{review.hours} {review.hours===1?\"hour\":\"hours\"}</Text>\n      <Text style={s.cardLbl}>{later?\"Expires\":\"Estimated expiry\"} \u00b7 Abuja (WAT)</Text>\n      <Text style={s.cardVal}>{wat(review.start+review.hours*3600000)}</Text>\n    </View>\n    <Text style={s.label}>Each visit gets a separate single-use code. Share each receipt privately.</Text>\n    {plan107(guestName,extra,weeks,review.start).map((v,i)=><Text key={i} style={s.label}>{i+1}. {v.name} \u00b7 {wat(v.start)} WAT</Text>)}\n    <TouchableOpacity style={s.b} disabled={busy} onPress={issue}><Text style={s.bt}>{busy?\"Creating\u2026\":\"Confirm and create pass\"}</Text></TouchableOpacity>\n    <TouchableOpacity style={{paddingVertical:24}} disabled={busy} onPress={()=>setReview(null)}><Text style={s.backT}>\u2190 Edit details</Text></TouchableOpacity>\n  </ScrollView>;\n\n  if(entries!==null){\n    const rows=entries.filter(e=>(!openOnly||!e.checkOutAt)&&e.visitorName.toLowerCase().includes(search.trim().toLowerCase()));\n    return <ScrollView key={entries!==null?\"activity\":\"history\"} style={s.c} contentContainerStyle={{paddingBottom:110}}>\n      <VisitorHeader busy={busy} back={()=>setEntries(null)} title=\"Visitor activity\"/>\n      <Text style={s.label}>Your last 100 recorded entries \u00b7 Abuja time</Text>\n      <Text style={s.label}>Last refreshed {asOf} WAT</Text>\n      <TouchableOpacity disabled={busy} onPress={activity} style={s.b}><Text style={s.bt}>{busy?\"Refreshing\u2026\":\"Refresh\"}</Text></TouchableOpacity>\n      <TouchableOpacity style={{paddingVertical:18}} onPress={()=>setOpenOnly(!openOnly)}><Text style={s.backT}>{openOnly?\"Show all visits\":\"Show only visits without checkout\"}</Text></TouchableOpacity>\n      <TextInput style={s.i} placeholder=\"Search visitor names\" accessibilityLabel=\"Search visitor names\" value={search} onChangeText={setSearch}/>\n      {!rows.length&&<Text style={s.label}>{search.trim()?\"No matching visitors.\":openOnly?\"No missing checkouts in these records.\":\"No entries recorded yet.\"}</Text>}\n      {rows.map(e=><View key={e.id} style={s.card}>\n        <Text style={s.cardVal}>{e.visitorName}</Text>\n        <Text style={s.cardLbl}>Entered: {wat(Date.parse(e.enteredAt))}</Text>\n        <Text style={s.cardLbl}>{e.checkOutAt?\"Checked out: \"+wat(Date.parse(e.checkOutAt)):\"No checkout recorded\"}</Text>\n        <TouchableOpacity disabled={busy} style={s.b} onPress={()=>inviteAgain(e.visitorName)}><Text style={s.bt}>Invite again</Text></TouchableOpacity>\n      </View>)}\n    </ScrollView>;\n  }\n  if(history!==null){\n    const shown=history.filter(p=>filter===\"All\"||stateOf(p)===filter);\n    return <ScrollView key={entries!==null?\"activity\":\"history\"} style={s.c} contentContainerStyle={{paddingBottom:110}}>\n      <VisitorHeader busy={busy} back={()=>setHistory(null)} title=\"My visitor passes\"/>\n      <VisitorNav activity={activity} busy={busy}/>\n      <TouchableOpacity disabled={busy} onPress={loadPasses}><Text style={s.backT}>{busy?\"Updating\u2026\":\"Refresh recent passes\"}</Text></TouchableOpacity>\n      <View style={{flexDirection:\"row\",flexWrap:\"wrap\",marginVertical:14}}>\n        {[\"All\",\"Active\",\"Scheduled\",\"Used\",\"Expired\",\"Cancelled\"].map(f=><TouchableOpacity key={f} onPress={()=>setFilter(f)} style={{backgroundColor:f===filter?\"#99371F\":\"white\",borderRadius:16,padding:11,margin:2}}><Text style={{fontWeight:\"700\",color:f===filter?\"white\":\"#523326\"}}>{f}</Text></TouchableOpacity>)}\n      </View>\n      {!shown.length&&<Text style={s.label}>No matching passes.</Text>}\n      {shown.map(p=><View key={p.id} style={s.card}>\n        <Text style={s.cardVal}>{p.guestName} \u00b7 {stateOf(p)}</Text>\n        <Text style={s.cardLbl}>From {wat(Date.parse(p.validFrom))} to {wat(Date.parse(p.validTo))} WAT</Text>\n        {[\"Active\",\"Scheduled\"].includes(stateOf(p))&&pdfButton(p)}\n        {[\"Active\",\"Scheduled\"].includes(stateOf(p))&&<TouchableOpacity disabled={busy} style={s.b} onPress={()=>sendPass(false,p)}><Text style={s.bt}>Share again</Text></TouchableOpacity>}\n        {[\"Active\",\"Scheduled\"].includes(stateOf(p))&&<TouchableOpacity disabled={busy} onPress={()=>cancelPass(p)}><Text style={{color:\"#982331\",paddingTop:20}}>Cancel pass</Text></TouchableOpacity>}\n        <TouchableOpacity disabled={busy} style={s.b} onPress={()=>inviteAgain(p.guestName)}><Text style={s.bt}>Invite again</Text></TouchableOpacity>\n      </View>)}\n    </ScrollView>;\n  }\n  if (result) {\n    const rust=\"#96391F\",ink=\"#30201B\",soft=\"#715C51\";\n    const stamp=(iso:string)=>{\n      const d=new Date(Date.parse(iso)+3600000),h=d.getUTCHours();\n      return {date:d.getUTCDate()+\" \"+(\"Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec\".split(\" \")[d.getUTCMonth()])+\" \"+d.getUTCFullYear(),time:(h%12||12)+\":\"+String(d.getUTCMinutes()).padStart(2,\"0\")+(h<12?\" am\":\" pm\")};\n    };\n    const a=stamp(result.validFrom),b=stamp(result.validTo);\n    return <ScrollView key=\"receipt133\" style={{flex:1,backgroundColor:\"#FAF6F0\"}} contentContainerStyle={{paddingHorizontal:18,paddingTop:24,paddingBottom:100}}>\n      <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>\n        <TouchableOpacity onPress={onBack} style={{padding:12}}><Text style={{fontWeight:\"700\",color:rust}}>\u2039 Back</Text></TouchableOpacity>\n        <TouchableOpacity disabled={busy||saving} onPress={loadPasses} style={{padding:12}}><Text style={{fontWeight:\"700\",color:rust}}>My passes</Text></TouchableOpacity>\n      </View>\n      <View style={{backgroundColor:\"white\",borderColor:\"#EADFD4\",borderWidth:1,borderRadius:25,marginTop:36,padding:16,alignItems:\"center\",gap:6}}>\n        <View style={{marginTop:-57,padding:7,backgroundColor:\"white\",borderRadius:26}}><Mark134 source={require(\"./mark.png\")} style={{width:68,height:68,borderRadius:20}}/></View>\n        <Text style={{color:rust,fontWeight:\"800\",letterSpacing:3,fontSize:13}}>OIKUS NEXUS</Text>\n        <Text accessibilityRole=\"header\" style={{fontSize:25,fontWeight:\"800\",color:ink,textAlign:\"center\"}}>Pass generated</Text>\n        <Text style={{color:\"#168440\",fontWeight:\"700\"}}>\u2713  Single-use visitor pass</Text>\n        <View style={{width:\"100%\",maxWidth:232}}><GateQR raw={result.qrPayload}/></View>\n        <Text style={{color:soft,fontWeight:\"700\",fontSize:12,letterSpacing:1}}>G A T E   C O D E</Text>\n        <Text selectable accessibilityLabel={String(result.code).split(\"\").join(\" \")} adjustsFontSizeToFit numberOfLines={1} style={{fontWeight:\"800\",fontSize:40,letterSpacing:5,color:rust}}>{String(result.code).slice(0,3)} {String(result.code).slice(3)}</Text>\n        <View style={{width:\"100%\",borderTopColor:\"#DDCDBD\",borderTopWidth:1,borderStyle:\"dashed\",marginVertical:8}}/>\n        <Text style={{fontSize:19,fontWeight:\"700\",color:ink,textAlign:\"center\"}}>{result.guestName}</Text>\n        <Text style={{color:soft,textAlign:\"center\"}}>{a.date===b.date?a.date:a.date+\" \u00b7 \"+a.time+\" WAT\"}</Text>\n        <Text style={{color:soft,textAlign:\"center\"}}>{a.date===b.date?a.time+\" \u2013 \"+b.time+\" WAT\":\"Until \"+b.date+\" \u00b7 \"+b.time+\" WAT\"}</Text>\n      </View>\n      <View style={{flexDirection:\"row\",gap:12,marginVertical:18}}>\n        <TouchableOpacity disabled={saving||busy} style={{flex:1,backgroundColor:\"#F6E3D6\",borderRadius:15,paddingVertical:17}} onPress={()=>sendPass(false)}><Text style={{color:rust,textAlign:\"center\",fontSize:16,fontWeight:\"700\"}}>Share pass</Text></TouchableOpacity>\n        <TouchableOpacity disabled={saving||busy} style={{flex:1,backgroundColor:rust,borderRadius:15,paddingVertical:17}} onPress={onBack}><Text style={{color:\"white\",textAlign:\"center\",fontSize:16,fontWeight:\"700\"}}>Done</Text></TouchableOpacity>\n      </View>\n      {batch.length>1&&batch.map((v,i)=><TouchableOpacity key={v.id||i} disabled={saving||busy} style={s.back} onPress={()=>{setResult(v)}}><Text style={s.backT}>{result===v?\"\u2713 \":\"\"}{v.guestName} \u00b7 {wat(Date.parse(v.validFrom))}</Text></TouchableOpacity>)}\n      <TouchableOpacity accessibilityRole=\"button\" accessibilityState={{expanded:more133}} onPress={()=>setMore133(!more133)} style={{paddingVertical:16}}><Text style={{color:rust,textAlign:\"center\",fontWeight:\"700\"}}>WhatsApp &amp; PDF options {more133?\"\u2212\":\"+\"}</Text></TouchableOpacity>\n      {more133&&<><TouchableOpacity style={s.b} onPress={()=>sendPass(true)}><Text style={s.bt}>Share via WhatsApp</Text></TouchableOpacity>{pdfButton(result)}</>}\n    </ScrollView>;\n  }\n\n  return (\n    <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n      <VisitorHeader back={onBack} title={returning?\"Invite again\":\"New guest pass\"}/>\n      <VisitorNav passes={loadPasses} activity={activity} busy={busy}/>\n      {allowed.length>1&&<Text style={s.label}>Choose your unit</Text>}\n      {allowed.map((h:any)=><TouchableOpacity key={h.id} style={s.back} onPress={()=>choose(h.unit.id)}><Text style={s.backT}>{allowed.length===1||selectedUnit===h.unit.id?\"\u2713 \":\"\u25cb \"}{unitName(h)}</Text></TouchableOpacity>)}\n      {returning&&<Text style={s.label}>Only the name was copied. Review the start time and duration, then tap Review pass. Any existing pass stays unchanged.</Text>}\n      <Panel title=\"Visitor details\"><Text style={s.label}>Guest name</Text>\n      <TextInput value={guestName} onChangeText={setGuestName} style={s.i} />\n      <Visits107 id={me?.id} name={guestName} choose={v=>{setGuestName(v);setGuestPhone(\"\")}} extra={extra} edit={editExtra} weeks={weeks} repeat={repeat} remind={remind} toggle={toggle}/>\n      <Text style={s.label}>First guest\u2019s phone (optional)</Text>\n      <TextInput value={guestPhone} onChangeText={setGuestPhone} keyboardType=\"phone-pad\" style={s.i} />\n      <Text style={s.label}>Purpose (optional)</Text>\n      <TextInput value={purpose} onChangeText={setPurpose} style={s.i} />\n      </Panel><Panel title=\"Visit schedule\"><Text style={s.label}>Start time \u00b7 Abuja (WAT)</Text>\n      <View style={{flexDirection:\"row\"}}>\n        {[\"Now\",\"Schedule\"].map((label,i)=><TouchableOpacity key={label} onPress={()=>setLater(i===1)} style={{padding:14,backgroundColor:later===(i===1)?\"#99371F\":\"#fff\",borderRadius:8,marginRight:10}}><Text style={[s.bt,{color:later===(i===1)?\"white\":\"#54251B\"}]}>{label}</Text></TouchableOpacity>)}\n      </View>\n      {later&&<View>\n        <Text style={s.label}>Date (YYYY-MM-DD)</Text>\n        <TextInput style={s.i} value={day} onChangeText={setDay} maxLength={10}/>\n        <TouchableOpacity onPress={()=>setDay(wat(Date.now()+86400000).slice(0,10))}><Text style={[s.backT,{paddingVertical:10}]}>Use tomorrow</Text></TouchableOpacity>\n        <Text style={s.label}>Time (24-hour HH:MM)</Text>\n        <TextInput style={s.i} value={time} onChangeText={setTime} maxLength={5}/>\n      </View>}\n      <Text style={s.label}>Valid for (hours)</Text>\n      <TextInput value={hoursValid} onChangeText={setHoursValid} keyboardType=\"number-pad\" style={s.i} />\n      </Panel><TouchableOpacity style={s.b} onPress={submit} disabled={busy}>\n        <Text style={s.bt}>{busy ? \"\u2026\" : \"Review pass\"}</Text>\n      </TouchableOpacity>\n    </ScrollView>\n  );\n}\n\nconst s = StyleSheet.create({\n  c: { flex: 1, backgroundColor: \"transparent\", padding: 16, paddingTop: 60 },\n  back: { minHeight:44, justifyContent:\"center\", marginBottom: 6 }, backT: { fontWeight:\"700\", color: \"#99371F\", fontSize: 16 },\n  t: { color: \"#39251F\", fontSize: 25, fontWeight: \"800\", marginBottom: 24 },\n  label: { color: \"#54382D\", fontSize: 14, marginTop: 12, marginBottom: 4 },\n  i: { backgroundColor: \"#fff\", borderWidth:1,borderColor:\"#CEB5A6\", color: \"#39251F\", padding: 14, fontSize: 16, borderRadius: 8 },\n  b: { backgroundColor: \"#99371F\", padding: 18, borderRadius: 12, alignItems: \"center\", marginTop: 24 },\n  bt: { color: \"#fff\", fontSize: 18, fontWeight: \"700\" },\n  card: { backgroundColor: \"#fff\", borderWidth:1,borderColor:\"#E7D1C1\",borderTopWidth:5,borderTopColor:\"#99371F\",borderRadius: 18, padding: 18, marginBottom: 16 },\n  cardLbl: { color: \"#715549\", fontSize: 12, marginTop: 8 },\n  cardVal: { color: \"#39251F\", fontSize: 18, fontWeight: \"600\" }\n});\n\nfunction receiptHtml(p:any){\n const escape=(v:string)=>String(v).replace(/&/g,\"&amp;\").replace(/</g,\"&lt;\").replace(/>/g,\"&gt;\").replace(/\"/g,\"&quot;\").replace(/'/g,\"&#39;\");\n return `<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><style>\n @page{margin:0}*{box-sizing:border-box;-webkit-print-color-adjust:exact;print-color-adjust:exact}\n body{margin:0;background:#fff8f1;color:#40231c;font:16px Arial,sans-serif;padding:2%}\n main{margin:auto;max-width:560px;background:white;border:1px solid #e7caba;border-radius:24px;overflow:hidden;text-align:center}\n header{background:#78301e;color:white;padding:26px 10px 48px;position:relative}\n header svg{position:absolute;inset:0;width:100%;height:100%}\n h1{position:relative;font-size:25px;margin:0 0 9px}small{position:relative;font-weight:bold;font-size:12px;letter-spacing:2px}\n section{padding:0 7% 22px}.check{display:block;margin:-34px auto 10px;position:relative}\n h2{font-size:22px;color:#146244;margin:0 0 20px}b{display:block;font-size:21px;overflow-wrap:anywhere;margin:6px 0}\n label{font-size:12px;letter-spacing:1px;text-transform:uppercase;color:#775248;font-weight:bold}\n article{margin:6px 0;padding:6px 4px;background:#fcece1;border-radius:16px}strong{display:block;font-size:36px;letter-spacing:6px;color:#92351d;margin-top:5px}\n div{padding:4px 0;border-bottom:1px dashed #dfc1ac}div b{font-size:18px}p{line-height:1.5;font-size:14px;color:#624138;margin:15px 0 0}\n </style></head><body><main><header><svg xmlns=\"http://www.w3.org/2000/svg\"><defs><pattern id=\"wall\" width=\"86\" height=\"44\" patternUnits=\"userSpaceOnUse\"><path d=\"M0 0H86M0 22H86M43 0V22M0 22V44\" stroke=\"#ac583c\" stroke-width=\"2\"/></pattern></defs><rect width=\"100%\" height=\"100%\" fill=\"url(#wall)\"/></svg><h1>Oikus Nexus</h1><small>VISITOR PASS RECEIPT</small></header>\n <section><svg class=\"check\" width=\"68\" height=\"68\" viewBox=\"0 0 68 68\"><circle cx=\"34\" cy=\"34\" r=\"31\" fill=\"#18734f\" stroke=\"white\" stroke-width=\"5\"/><path d=\"M20 34l10 10 19-21\" stroke=\"white\" stroke-width=\"6\" fill=\"none\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>\n <h2>Pass created</h2><label>Visitor</label><b>${escape(p.guestName)}</b>\n ${pdf89(p.qrPayload)}<article><label>Single-use gate code</label><strong>${escape(p.code)}</strong></article>\n <div><label>Valid from \u00b7 Abuja (WAT)</label><b>${wat(Date.parse(p.validFrom))}</b></div>\n <div><label>Valid until \u00b7 Abuja (WAT)</label><b>${wat(Date.parse(p.validTo))}</b></div>\n <p>Show the QR or gate code to the guard for verification.<br>Entry is not guaranteed. Please do not forward.</p>\n </section></main></body></html>`;\n}\n";
if(hash(updated)!=='6fc8dac603b14e5cbcb4e313c2ae06edd95042d1376ccfaf974b62e9b6494696')throw Error('M134 damaged');
fs.writeFileSync(file,updated);console.log('M134 receipt verified')
}
M134
