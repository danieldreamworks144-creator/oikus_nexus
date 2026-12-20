export type CallRole = 'RESIDENT' | 'GUARD' | 'ADMIN';
export type CallState = 'RINGING' | 'ACCEPTED' | 'DECLINED' | 'MISSED' | 'ENDED';
export type CallParty = { userId:string; estateId:string; role:CallRole; active:boolean };
export type CallSession = { id:string; caller:CallParty; callee:CallParty; state:CallState; startedAt:number; answeredAt?:number; endedAt?:number };
export function canCall(a:CallParty,b:CallParty) {
  return a.active && b.active && a.estateId===b.estateId && a.userId!==b.userId &&
    (a.role!=='RESIDENT'||b.role!=='RESIDENT');
}
export function createCall(id:string,a:CallParty,b:CallParty,now=Date.now()):CallSession {
  if(!canCall(a,b)) throw Error('Call not permitted');
  return {id,caller:a,callee:b,state:'RINGING',startedAt:now};
}
export function transition(c:CallSession,actor:string,next:CallState,now=Date.now()):CallSession {
  const caller=actor===c.caller.userId, callee=actor===c.callee.userId;
  if(!caller&&!callee) throw Error('Not a participant');
  if(c.state==='RINGING'&&next==='ACCEPTED'&&callee)return {...c,state:next,answeredAt:now};
  if(c.state==='RINGING'&&next==='DECLINED'&&callee)return {...c,state:next,endedAt:now};
  if(c.state==='RINGING'&&next==='MISSED'&&now-c.startedAt>=30000)return {...c,state:next,endedAt:now};
  if(next==='ENDED'&&(c.state==='ACCEPTED'||(c.state==='RINGING'&&caller)))return {...c,state:next,endedAt:now};
  throw Error('Invalid call transition');
}
