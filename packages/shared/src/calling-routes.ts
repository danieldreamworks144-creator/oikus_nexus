import type { CallingApi } from './calling-api';
export type Request={auth?:{userId:string;estateId:string};params:Record<string,string>;body?:Record<string,unknown>};
function auth(req:Request){if(!req.auth?.userId||!req.auth.estateId)throw Error('Authentication required');return req.auth;}
export function callingRoutes(api:CallingApi){
 return {
  start:(req:Request)=>api.start(auth(req),String(req.body?.calleeId||'')),
  change:(req:Request)=>api.change(auth(req),req.params.id,String(req.body?.state) as any),
  history:(req:Request)=>api.history(auth(req))
 };
}
