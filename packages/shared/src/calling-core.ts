export type CallRole = 'RESIDENT' | 'GUARD' | 'ADMIN';
export type CallState = 'RINGING' | 'ACCEPTED' | 'DECLINED' | 'MISSED' | 'ENDED';
export type CallParty = { userId:string; estateId:string; role:CallRole; active:boolean };
export type CallSession = { id:string; caller:CallParty; callee:CallParty; state:CallState; startedAt:number; answeredAt?:number; endedAt?:number };
export const RING_MS = 30_000;
function eligible(p:CallParty) {
  return p.active===true && !!p.estateId?.trim() && !!p.userId?.trim() &&
    ['RESIDENT','GUARD','ADMIN'].includes(p.role);
}
export function canCall(a:CallParty,b:CallParty) {
  return eligible(a) && eligible(b) && a.estateId===b.estateId && a.userId!==b.userId &&
    (a.role!=='RESIDENT'||b.role!=='RESIDENT');
}
export function createCall(id:string,a:CallParty,b:CallParty,now=Date.now()):CallSession {
  if(!canCall(a,b)) throw Error('Call not permitted');
  return {id,caller:a,callee:b,state:'RINGING',startedAt:now};
}
// For use by the server timer and when loading history.
export function expireCall(c:CallSession,now=Date.now()):CallSession {
  const expires=c.startedAt+RING_MS;
  return c.state==='RINGING' && now>=expires
    ? {...c,state:'MISSED',endedAt:expires} : c;
}

// Use only with a server-loaded call and authenticated user.
export function signalRecipient(c:CallSession,actor:CallParty,kind:'offer'|'answer'|'ice'):string {
  const outgoing=actor.userId===c.caller.userId;
  const own=outgoing?c.caller:c.callee;
  if(c.state!=='ACCEPTED'||!canCall(c.caller,c.callee)||!eligible(actor)||
     actor.userId!==own.userId||actor.estateId!==own.estateId||actor.role!==own.role)
    throw Error('Call unavailable');
  if(kind!=='ice' && kind!==(outgoing?'offer':'answer'))throw Error('Invalid signal');
  return outgoing?c.callee.userId:c.caller.userId;
}
export function transition(c:CallSession,actor:string,next:CallState,now=Date.now()):CallSession {
  const caller=actor===c.caller.userId, callee=actor===c.callee.userId;
  if(!caller&&!callee) throw Error('Not a participant');
  const current=expireCall(c,now);
  if(current!==c)return current;
  if(c.state==='RINGING'&&next==='ACCEPTED'&&callee)return {...c,state:next,answeredAt:now};
  if(c.state==='RINGING'&&next==='DECLINED'&&callee)return {...c,state:next,endedAt:now};
  if(next==='ENDED'&&(c.state==='ACCEPTED'||(c.state==='RINGING'&&caller)))return {...c,state:next,endedAt:now};
  throw Error('Invalid call transition');
}
