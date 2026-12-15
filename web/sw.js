const V='mh100',F=['./','index.html','ar.js','app.js','style.css','config.js','manifest.webmanifest','img/hero-sm.webp','fx.js','icons/logo.svg'];
// v0.74: CACHE FIRST. The whole release is stored together under V (fetched with cache:'reload'), so page, JS and CSS always match; no waiting on a slow network.
// A new release is picked up when the browser sees a changed sw.js (checked on every visit and whenever the app comes to the front): it installs in the background and applies from the next open. ALWAYS bump V.
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>c.addAll(F.map(u=>new Request(u,{cache:'reload'})))));self.skipWaiting()});
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==V).map(x=>caches.delete(x)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{const u=new URL(e.request.url);if(u.origin!==location.origin||u.pathname.startsWith('/api/')||u.pathname.startsWith('/admin')||/^\/[pls]\//.test(u.pathname)||e.request.method!=='GET')return;
 const k=e.request.mode=='navigate'?u.origin+u.pathname:e.request; // pages are cached WITHOUT their query (?r=, ?src=): an invite link works offline and does not create one cache entry per code
 e.respondWith(caches.open(V).then(c=>c.match(k).then(m=>m||fetch(e.request).then(r=>{if(r.ok)c.put(k,r.clone());return r}))))});
