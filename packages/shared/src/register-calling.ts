import type { CallingApi } from './calling-api';
import { callingRoutes } from './calling-routes';

export interface HttpRouter {
  post(path:string,handler:(req:any,res:any,next:any)=>unknown):unknown;
  patch(path:string,handler:(req:any,res:any,next:any)=>unknown):unknown;
  get(path:string,handler:(req:any,res:any,next:any)=>unknown):unknown;
}
export function registerCalling(router:HttpRouter,api:CallingApi){
 const routes=callingRoutes(api);
 const run=(fn:(req:any)=>Promise<unknown>)=>async(req:any,res:any,next:any)=>{
  try{const result=await fn(req);res.status(200).json(result)}
  catch(error){next(error)}
 };
 router.post('/calls',run(routes.start));
 router.patch('/calls/:id',run(routes.change));
 router.get('/calls',run(routes.history));
}
