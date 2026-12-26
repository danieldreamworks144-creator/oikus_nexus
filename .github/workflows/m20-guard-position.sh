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
 if(!fs.existsSync(root+name.split('/')[0]))continue;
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
