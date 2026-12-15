// ONE Worker = website (web/ via the ASSETS binding) + API (/api/*). The only thing allowed to write to Supabase.
// Plain vars live in wrangler.toml (SUPABASE_URL, ALLOWED_ORIGIN). Secrets (set once): SUPABASE_SERVICE_KEY, CRON_KEY, TURNSTILE_SECRET (optional).
import{adminRoute}from'./admin.js';import{shareRoute}from'./share.js'; // v0.79 link previews (/p/, /l/, /s/)
const int=x=>Number.isInteger(x)&&x>0&&x<1e12, TAGS=[1,2,4,5,6,8,9,10], tagsOf=x=>x==null||x===0?0:TAGS.includes(x)?x:null, // v0.67 tags bit mask: 1 crowded, 2 empty (exclusive), 4 old train, 8 new train (exclusive); absent = 0, anything else = null = refused
  devOk=d=>typeof d=='string'&&d.length>=16&&d.length<=64;
// v0.66 invite code = 8 symbols of HMAC-SHA256(secret, device id): the device id is never in a link and cannot be recovered from the code. Secret = INVITE_SECRET (wrangler secret put INVITE_SECRET); until it is set the service key is used as the key, so nothing breaks. Alphabet has no I/O (matches the SQL regex).
const IA='ABCDEFGHJKLMNPQRSTUVWXYZ23456789',REFRE=/^[A-HJ-NP-Z2-9]{8}$/;
async function icode(env,dev){const e=new TextEncoder(),k=await crypto.subtle.importKey('raw',e.encode(env.INVITE_SECRET||('inv|'+env.SUPABASE_SERVICE_KEY)),{name:'HMAC',hash:'SHA-256'},false,['sign']),s=new Uint8Array(await crypto.subtle.sign('HMAC',k,e.encode('inv|'+dev)));let c='';for(let i=0;i<8;i++)c+=IA[s[i]&31];return c}
export default{async fetch(req,env,ctx){
 const u=new URL(req.url),p=u.pathname;
 if(p=='/admin'||p=='/admin/'||p.startsWith('/api/admin/')){ // v0.35 admin: own auth, own headers, NO cors (see worker/admin.js)
  const ah={apikey:env.SUPABASE_SERVICE_KEY,Authorization:'Bearer '+env.SUPABASE_SERVICE_KEY,'Content-Type':'application/json'};
  const asb=async(path,body)=>(await fetch(env.SUPABASE_URL+'/rest/v1/'+path,{method:'POST',headers:ah,body:JSON.stringify(body||{})})).json();
  return adminRoute(req,env,ctx,u,asb).catch(e=>{console.log('admin error',String(e));return new Response('{"r":"err"}',{status:500,headers:{'content-type':'application/json','cache-control':'no-store'}})})}
 if((req.method=='GET'||req.method=='HEAD')&&/^\/[pls]\/[^/]+\/?$/.test(p))return shareRoute(req,env,ctx,u).catch(e=>{console.log('share error',String(e));return env.ASSETS.fetch(new Request(u.origin+'/',{method:'GET'}))}); // v0.79: share links = Open Graph preview page for crawlers + redirect for people
 if(!p.startsWith('/api/'))return env.ASSETS.fetch(req); // everything else = the website files (web/)
 const o=req.headers.get('origin')||'',al=(env.ALLOWED_ORIGIN||'*').split(',').map(s=>s.trim());
 const cors={'access-control-allow-origin':al.includes('*')?'*':al.includes(o)?o:al[0],'access-control-allow-headers':'content-type','access-control-allow-methods':'GET,POST,OPTIONS',vary:'origin'};
 const J=(b,s=200,h={})=>new Response(JSON.stringify(b),{status:s,headers:{...cors,'content-type':'application/json',...h}});
 const hd={apikey:env.SUPABASE_SERVICE_KEY,Authorization:'Bearer '+env.SUPABASE_SERVICE_KEY,'Content-Type':'application/json'};
 const sb=async(path,body)=>(await fetch(env.SUPABASE_URL+'/rest/v1/'+path,{method:body?'POST':'GET',headers:hd,body:body?JSON.stringify(body):undefined})).json();
 const liveKey=new Request(u.origin+'/api/live');
 const cached=async(key,ttl,build)=>{const c=caches.default;let r=await c.match(key);if(r)return r;r=J(await build(),200,{'cache-control':'public, max-age='+ttl});ctx.waitUntil(c.put(key,r.clone()));return r};
 try{
  if(req.method=='OPTIONS')return new Response(null,{headers:cors});
  if(req.method=='GET'&&p=='/api/data')return cached(req,300,async()=>{const[lines,stations]=await Promise.all([sb('lines?select=*&order=sort'),sb('stations?select=*&order=line_id,pos')]);return{lines,stations}});
  if(req.method=='GET'&&p=='/api/hops'){ // v0.64 average travel time between neighbouring stations (crowd data), edge-cached 30 min
   return cached(new Request(u.origin+'/api/hops'),10800,async()=>{const r=await sb('rpc/hop_times',{});if(!r||!Array.isArray(r.rows))throw 0;return r})}
  if(req.method=='GET'&&p=='/api/live')return cached(liveKey,20,async()=>{let r=await sb('rpc/live_all',{}); // one query (supabase/archive/migrate_v4.sql, included in schema.sql); fallback to 2 queries if the function is not installed yet
   if(!r||!Array.isArray(r.s)){const[s,i]=await Promise.all([sb('live?select=*'),sb('live_incidents?select=*')]);if(!Array.isArray(s))throw 0;r={s,i}}const wc=await sb('rpc/waiting_counts',{});r.w=wc&&typeof wc=='object'&&!Array.isArray(wc)&&!wc.message&&!wc.code?wc:{};r.t=Date.now();return r}); // v0.58: r.w = {station_id: devices waiting}
  if(req.method=='GET'&&p=='/api/typ'){ // v0.34 typical headways, edge-cached 10 min
   return cached(new Request(u.origin+'/api/typ'),600,async()=>{const r=await sb('rpc/typical_gaps',{});if(!r||!Array.isArray(r.rows)){console.log('typ: typical_gaps() unusable (run supabase/archive/migrate_v13.sql if the function is missing):',JSON.stringify(r).slice(0,300));return{rows:[]}}return r})} // v0.81: was `throw 0` = a 500 + an unreadable '0' in the logs on every visit when typical_gaps() is missing; now the real DB error is logged and the app just gets no predictions (it already handles empty rows)
  if(req.method=='GET'&&p=='/api/lb'){const per=['week','last','month'].includes(u.searchParams.get('p'))?u.searchParams.get('p'):'week'; // v0.29 public top 10 (no device ids), edge-cached 60s per period
   return cached(new Request(u.origin+'/api/lb?p='+per),60,async()=>{const r=await sb('rpc/leaderboard',{p_period:per});if(!r||!Array.isArray(r.rows))throw 0;return r})}
  if(p=='/api/cron'){if(!env.CRON_KEY||req.headers.get('x-cron-key')!==env.CRON_KEY)return J({r:'denied'},403);return J({r:'ok',purged:await sb('rpc/purge_old',{})})}
  if(req.method!='POST')return J({r:'bad'},404);
  if(!al.includes('*')&&o&&!al.includes(o))return J({r:'bad'},403);
  const b=await req.json().catch(()=>null);if(!b||!devOk(b.dev))return J({r:'bad'},400);
  if(p=='/api/lite'){const y=typeof b.why=='string'&&/^[a-z0-9,]{1,30}$/.test(b.why)?b.why:'';if(!y)return J({r:'bad'},400);await sb('rpc/mark_lite',{p_dev:b.dev,p_why:y});return J({r:'ok'})} // v0.75: weak-device count (migrate_v39)
  if(p=='/api/hit'){const src=typeof b.src=='string'&&/^[a-z0-9_-]{0,20}$/i.test(b.src)?b.src:'';const a={p_dev:b.dev,p_src:src,p_sa:b.sa===true};const ref=typeof b.ref=='string'&&REFRE.test(b.ref)?b.ref:null,v2=await sb('rpc/hit_v2',{...a,p_code:await icode(env,b.dev),p_ref:ref});if(v2&&typeof v2=='object'&&typeof v2.r=='string')return J(v2.st?{r:v2.r,st:{c:+v2.st.c||0,b:+v2.st.b||0},iv:{c:REFRE.test(v2.iv&&v2.iv.c)?v2.iv.c:'',v:+(v2.iv&&v2.iv.v)||0}}:{r:v2.r}); /* v0.66: visit + streak + invite code/count in one call (migrate_v36); older SQL falls back to hit_streak, then hit */ const q=await sb('rpc/hit_streak',a);if(q&&typeof q=='object'&&typeof q.r=='string')return J(q.st?{r:q.r,st:{c:+q.st.c||0,b:+q.st.b||0}}:{r:q.r}); /* v0.65: visit + streak in one call; if migrate_v35 is not run yet, fall back to plain hit() */ const r=await sb('rpc/hit',a);return typeof r=='string'?J({r}):J({r:'db'},500)} // v0.28: anonymous once-a-day visit (no IP stored)
  if(p=='/api/mine'){const r=await sb('rpc/my_posts',{p_dev:b.dev});return r&&typeof r=='object'?J({r}):J({r:'db'},500)} // v0.47: ids of what this device posted/voted (private to the device id)
  if(p=='/api/me'){const r=await sb('rpc/my_stats',{p_dev:b.dev});return r&&typeof r=='object'?J({r}):J({r:'db'},500)} // v0.28: {reports,confirms} of this device, last 30 days
  const ip=req.headers.get('CF-Connecting-IP')||'?',base={p_dev:b.dev,p_ip:ip};let fn,args,human=false;
  if(p=='/api/report'&&int(b.station)&&(b.dir=='a'||b.dir=='b'||b.dir=='x')){const tg=tagsOf(b.tags);if(tg===null)return J({r:'bad'},400);fn='report';args={...base,p_station:b.station,p_dir:b.dir,...(tg?{p_tags:tg}:{})};human=true} // v0.67 optional tags (bit mask, validated again in SQL); sent only when non-zero, so an untagged report is exactly the old call
  else if(p=='/api/incident'&&int(b.station)){fn='report_incident';args={...base,p_station:b.station,...(['a','b','x'].includes(b.dir)?{p_dir:b.dir}:{})};human=true}
  else if((p=='/api/vote'||p=='/api/ivote')&&int(b.id)&&(b.v==1||b.v==-1)){fn=p=='/api/vote'?'vote':'vote_incident';args={...base,p_id:b.id,p_v:b.v}}
  else if((p=='/api/unpost'||p=='/api/unvote')&&int(b.id)&&(b.k=='s'||b.k=='i')){fn=p=='/api/unpost'?'remove_post':'remove_vote';args={...base,p_kind:b.k,p_id:b.id}} // v0.47: no CAPTCHA, rate limited in SQL
  else if(p=='/api/feedback'&&['idea','bug','other'].includes(b.kind)&&typeof b.msg=='string'&&b.msg.trim().length>=5&&b.msg.length<=1000){fn='send_feedback';args={...base,p_kind:b.kind,p_msg:b.msg,p_lang:['ar','fr','en'].includes(b.lang)?b.lang:'',p_ctx:typeof b.ctx=='string'&&/^[\w .:x-]{0,60}$/.test(b.ctx)?b.ctx:''};human=true} // v0.45
  else if(p=='/api/wait'&&int(b.station)){fn='wait_set';args={...base,p_station:b.station}} // v0.58 'I'm waiting here' (no CAPTCHA; limits in SQL)
   else if(p=='/api/unwait'){fn='wait_clear';args={...base}}
   else return J({r:'bad'},400);
  // v0.55 adaptive CAPTCHA: a valid token = verified. No/invalid token = allowed only while unverified_ok() (SQL, supabase/migrate_v27.sql) says the
  // device/IP is under its small quota and there is no spam surge; otherwise 403 'bot' and the app solves the CAPTCHA and retries. Fails closed (db error = CAPTCHA needed).
  if(human&&env.TURNSTILE_SECRET){let ok=false,cc=['captcha-needed'];
   if(b.ts){const f=new FormData();f.append('secret',env.TURNSTILE_SECRET);f.append('response',b.ts);f.append('remoteip',ip);
    const v=await(await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify',{method:'POST',body:f})).json();ok=!!v.success;if(!ok){cc=v['error-codes']||cc;console.log('turnstile rejected',JSON.stringify(v['error-codes']),'host',v.hostname)}}
   if(!ok){const g=await sb('rpc/unverified_ok',{p_dev:b.dev,p_ip:ip});if(g!==true)return J({r:'bot',c:cc},403)}}
  const r=await sb('rpc/'+fn,args);if(r==='ok'&&fn!='send_feedback')ctx.waitUntil(caches.default.delete(liveKey));
  if(typeof r!='string'){console.log('rpc failed',fn,JSON.stringify(r).slice(0,300));return J({r:'db'},500)}return J({r});
 }catch(e){console.log('worker error',String(e));return J({r:'err'},500)}}};
