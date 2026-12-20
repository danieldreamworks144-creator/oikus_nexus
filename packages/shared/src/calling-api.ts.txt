import { canCall, createCall, transition, type CallParty, type CallSession, type CallState } from './calling-core';

export interface CallingStore {
  getParty(userId:string,estateId:string):Promise<CallParty|null>;
  getCall(id:string):Promise<CallSession|null>;
  saveCall(call:CallSession):Promise<void>;
  listCalls(userId:string,estateId:string):Promise<CallSession[]>;
}
export type AuthContext={userId:string;estateId:string};
export class CallingApi {
  constructor(private db:CallingStore,private makeId:()=>string,private now=()=>Date.now()){}
  async start(auth:AuthContext,calleeId:string) {
    const a=await this.db.getParty(auth.userId,auth.estateId);
    const b=await this.db.getParty(calleeId,auth.estateId);
    if(!a||!b||!canCall(a,b))throw Error('Call not permitted');
    const c=createCall(this.makeId(),a,b,this.now());
    await this.db.saveCall(c);return c;
  }
  async change(auth:AuthContext,callId:string,next:CallState) {
    const c=await this.db.getCall(callId);
    if(!c||c.caller.estateId!==auth.estateId||c.callee.estateId!==auth.estateId)throw Error('Call unavailable');
    const updated=transition(c,auth.userId,next,this.now());
    await this.db.saveCall(updated);return updated;
  }
  async history(auth:AuthContext){return this.db.listCalls(auth.userId,auth.estateId);}
}
