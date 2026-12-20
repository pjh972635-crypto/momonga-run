// Firebase (Firestore + anonymous auth) over plain REST — no SDK, no libraries.
// It exposes the same small interface the game already uses (window.claude.use('db'|'user')),
// so game.js runs unchanged on GitHub Pages.
(()=>{
 const C=window.FIREBASE_CONFIG;if(!C||!C.apiKey||!C.projectId||/YOUR_/.test(C.apiKey))return;
 const DOC=`https://firestore.googleapis.com/v1/projects/${C.projectId}/databases/(default)/documents`;
 const KEY='momongaRun.fbauth';let auth=null,authP=null;
 async function signIn(){
  try{const s=JSON.parse(localStorage.getItem(KEY)||'null');
   if(s&&s.refresh){const r=await fetch(`https://securetoken.googleapis.com/v1/token?key=${C.apiKey}`,{method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:'grant_type=refresh_token&refresh_token='+encodeURIComponent(s.refresh)});
    if(r.ok){const j=await r.json();auth={uid:j.user_id,token:j.id_token,exp:Date.now()+(+j.expires_in-120)*1000,refresh:j.refresh_token};localStorage.setItem(KEY,JSON.stringify({refresh:auth.refresh}));return auth}}}catch(e){}
  const r=await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${C.apiKey}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({returnSecureToken:true})});
  if(!r.ok)throw new Error('auth');const j=await r.json();
  auth={uid:j.localId,token:j.idToken,exp:Date.now()+(+j.expiresIn-120)*1000,refresh:j.refreshToken};try{localStorage.setItem(KEY,JSON.stringify({refresh:auth.refresh}))}catch(e){}return auth;
 }
 async function getAuth(){if(auth&&Date.now()<auth.exp)return auth;if(!authP)authP=signIn().finally(()=>{authP=null});return authP}
 // ---- Firestore value encoding ----
 const enc=v=>v===null||v===undefined?{nullValue:null}:typeof v==='boolean'?{booleanValue:v}:typeof v==='number'?(Number.isInteger(v)?{integerValue:String(v)}:{doubleValue:v})
  :typeof v==='string'?{stringValue:v}:Array.isArray(v)?{arrayValue:{values:v.map(enc)}}:{mapValue:{fields:encF(v)}};
 const encF=o=>{const f={};for(const k in o)if(o[k]!==undefined)f[k]=enc(o[k]);return f};
 const dec=v=>'integerValue'in v?Number(v.integerValue):'doubleValue'in v?v.doubleValue:'stringValue'in v?v.stringValue:'booleanValue'in v?v.booleanValue:'arrayValue'in v?(v.arrayValue.values||[]).map(dec):'mapValue'in v?decF(v.mapValue.fields||{}):null;
 const decF=f=>{const o={};for(const k in f)o[k]=dec(f[k]);return Object.freeze(o)};
 const snapOf=(id,fields)=>({id,exists:!!fields,data:()=>fields?decF(fields):undefined,metadata:{fromCache:false}});
 const err=(code)=>{const e=new Error(code);e.code=code;return e};
 async function req(url,opt={},needAuth){const h=Object.assign({'Content-Type':'application/json'},opt.headers||{});
  if(needAuth){const a=await getAuth();h.Authorization='Bearer '+a.token}
  let r;try{r=await fetch(url,Object.assign({},opt,{headers:h}))}catch(e){throw err('unavailable')}
  if(r.status===404)return null;if(r.status===403||r.status===401)throw err('permission_denied');if(r.status===429)throw err('quota_exceeded');if(!r.ok)throw err(r.status>=500?'unavailable':'invalid_argument');
  return r.json()}
 function poll(fn,ms){let stop=false;const tick=async()=>{if(stop)return;try{await fn()}catch(e){}if(!stop)setTimeout(tick,document.hidden?ms*3:ms)};tick();return()=>{stop=true}}
 function query(coll){
  const st={o:null,l:50};
  const q={orderBy:(f,d)=>{st.o=[f,d];return q},limit:n=>{st.l=n;return q},get:()=>queryRun(coll,st.o,st.l),
   onSnapshot:(next,fail)=>poll(async()=>{try{next(await queryRun(coll,st.o,st.l))}catch(e){fail&&fail(e);throw e}},15000)};
  return q;
 }
 async function queryRun(coll,ord,lim){const body={structuredQuery:{from:[{collectionId:coll}],limit:lim||50}};if(ord)body.structuredQuery.orderBy=[{field:{fieldPath:ord[0]},direction:ord[1]==='desc'?'DESCENDING':'ASCENDING'}];
  const j=await req(DOC+':runQuery',{method:'POST',body:JSON.stringify(body)});const docs=(j||[]).filter(x=>x.document).map(x=>snapOf(x.document.name.split('/').pop(),x.document.fields||{}));
  return{docs,size:docs.length,empty:!docs.length,metadata:{fromCache:false}}}
 function docRef(path){const id=path.split('/').pop();
  const get=async()=>{const j=await req(DOC+'/'+path,{method:'GET'});return snapOf(id,j?j.fields||{}:null)};
  return{id,get,
   set:async(data)=>{await req(DOC+'/'+path,{method:'PATCH',body:JSON.stringify({fields:encF(data)})},true)},
   onSnapshot:(next,fail)=>poll(async()=>{try{next(await get())}catch(e){fail&&fail(e);throw e}},20000)};
 }
 const db=Object.freeze({collection:c=>query(c),doc:p=>docRef(p)});
 const user=Object.freeze({id:async()=>(await getAuth()).uid,can:async()=>true,isOwner:async()=>false,canEdit:async()=>false});
 // ---- public counters (visits / unique visitors / plays) ----
 const bump=async(fields)=>{try{await req(DOC+':commit',{method:'POST',body:JSON.stringify({writes:[{transform:{document:`projects/${C.projectId}/databases/(default)/documents/stats/global`,fieldTransforms:fields.map(f=>({fieldPath:f,increment:{integerValue:'1'}}))}}]})},true)}catch(e){}};
 window.FB_STATS={bump,get:async()=>{try{const j=await req(DOC+'/stats/global',{method:'GET'});return j?decF(j.fields||{}):{}}catch(e){return{}}}};
 const first=!localStorage.getItem('momongaRun.visited');try{localStorage.setItem('momongaRun.visited','1')}catch(e){}
 setTimeout(()=>bump(first?['visits','visitors']:['visits']),1500);
 window.claude={use:async n=>n==='db'?db:n==='user'?user:null};
})();
