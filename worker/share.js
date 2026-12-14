// v0.79 link previews. GET /p/<sightingId>, /l/<lineId>, /s/<stationId>  (+ ?l=ar|fr|en  ?r=INVITECODE  ?v=anything)
// The page is a tiny HTML file: Open Graph tags for crawlers (Facebook, WhatsApp, Telegram, X...) that do NOT run JavaScript,
// and a script that sends a real person to the app (/?j=<line> or /?st=<station>). The preview text carries the CLOCK TIME
// (Tunis time), never 'x min ago', because a preview is cached by the other app and a relative time would be wrong later.
// Nothing is trusted from the link except the id: texts come from the database (a hidden / old / unknown sighting = the plain site preview).
const LANGS = ['ar', 'fr', 'en'], ST = 45, TZ = 'Africa/Tunis', REFRE = /^[A-HJ-NP-Z2-9]{8}$/;
const OGL = ['1', '2', '3', '4', '5', '6', 'TGM']; // lines that have web/img/og/<id>.png
const X = {
  ar: { loc: 'ar_TN', site: 'MitroHelper', home: 'وين المترو توّا؟', homed: 'شوف تبليغات الركاب المباشرة وبلّغ في ثواني.', line: 'خط', bus: 'حافلة', to: 'في اتجاه', rep: 'تبليغ على الساعة', st: 'الحالة على الساعة', none: 'ما فماش تبليغ في آخر 45 دقيقة', old: 'تبليغ قديم', open: 'افتح التطبيق للحالة المباشرة', tz: 'توقيت تونس' },
  fr: { loc: 'fr_FR', site: 'MitroHelper', home: 'Où est le métro ?', homed: 'Signalements des voyageurs en direct. Signalez en quelques secondes.', line: 'Ligne', bus: 'Bus', to: 'vers', rep: 'Signalé à', st: 'État à', none: 'aucun signalement ces 45 dernières minutes', old: 'ancien signalement', open: 'Ouvrez l’application pour l’état en direct', tz: 'heure de Tunis' },
  en: { loc: 'en_US', site: 'MitroHelper', home: 'Where is the metro?', homed: 'Live reports from riders. Check and report in seconds.', line: 'Line', bus: 'Bus', to: 'toward', rep: 'Reported at', st: 'Status at', none: 'no report in the last 45 minutes', old: 'old report', open: 'Open the app for the live status', tz: 'Tunis time' },
};
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const hhmm = d => new Intl.DateTimeFormat('en-GB', { timeZone: TZ, hour: '2-digit', minute: '2-digit', hour12: false }).format(d);
const dmy = d => new Intl.DateTimeFormat('en-GB', { timeZone: TZ, day: '2-digit', month: '2-digit' }).format(d);
const when = (d, now) => hhmm(d) + (dmy(d) == dmy(now) ? '' : ' ' + dmy(d)); // '14:32' or '14:32 12/12' when not today

export async function shareRoute(req, env, ctx, u) {
  const m = /^\/([pls])\/([^/]+)\/?$/.exec(u.pathname);
  const kind = m[1], id = decodeURIComponent(m[2]);
  const L = LANGS.includes(u.searchParams.get('l')) ? u.searchParams.get('l') : 'ar', T = X[L];
  const rc = (u.searchParams.get('r') || '').toUpperCase(), r = REFRE.test(rc) ? rc : '';
  const H = { apikey: env.SUPABASE_SERVICE_KEY, Authorization: 'Bearer ' + env.SUPABASE_SERVICE_KEY, 'Content-Type': 'application/json' };
  const rest = async (path, body) => { const x = await fetch(env.SUPABASE_URL + '/rest/v1/' + path, { method: body ? 'POST' : 'GET', headers: H, body: body ? JSON.stringify(body) : undefined }); if (!x.ok) throw 0; return x.json() };
  const cj = async (key, ttl, build) => { const c = caches.default, k = new Request(u.origin + key); const hit = await c.match(k); if (hit) return hit.json(); const v = await build(); ctx.waitUntil(c.put(k, new Response(JSON.stringify(v), { headers: { 'content-type': 'application/json', 'cache-control': 'public, max-age=' + ttl } }))); return v };
  const now = new Date();
  let title = T.site + ' · ' + T.home, desc = T.homed, line = '', go = '/?src=sh' + (r ? '&r=' + r : ''), cache = 'public, max-age=300';
  try {
    const { lines, stations } = await cj('/__share/data', 300, async () => { const [lines, stations] = await Promise.all([rest('lines?select=id,color,kind,sort&order=sort'), rest('stations?select=id,line_id,pos,ar,fr,en&order=line_id,pos')]); return { lines, stations } });
    const nm = s => (s && (s[L] || s.fr)) || '';
    const lineName = l => l == 'TGM' ? 'TGM' : (lines.find(z => z.id == l) || {}).kind == 'bus' ? T.bus + ' ' + l : T.line + ' ' + l;
    const byId = new Map(stations.map(s => [s.id, s]));
    const ends = l => { const x = stations.filter(s => s.line_id == l).sort((a, b) => a.pos - b.pos); return { a: x[x.length - 1], b: x[0] } };
    const liveNow = () => cj('/__share/live', 20, async () => { const d = await rest('rpc/live_all', {}); return (d && Array.isArray(d.s)) ? d.s : [] });
    const fresh = (arr, f) => arr.filter(f).filter(z => now - new Date(z.seen_at) < ST * 6e4).sort((a, b) => new Date(b.seen_at) - new Date(a.seen_at));
    const dirTxt = (l, d, sight, withStation) => { const e = ends(l), arrow = d == 'a' ? '↓' : '↑'; return arrow + ' ' + T.to + ' ' + nm(e[d]) + ': ' + (sight ? (withStation ? nm(byId.get(sight.station_id)) + ', ' : '') + hhmm(new Date(sight.seen_at)) : T.none) };
    if (kind == 'p' && /^\d{1,12}$/.test(id)) {
      const rows = await rest('sightings?select=id,station_id,dir,seen_at,up,down,dev&id=eq.' + id);
      const s = rows && rows[0];
      if (s && s.down - s.up < 2 && now - new Date(s.seen_at) < 7 * 864e5 && (s.dir == 'a' || s.dir == 'b')) {
        const banned = await rest('banned?select=k&k=eq.' + encodeURIComponent(s.dev || '-')); // a banned device's report gets no preview
        const st = byId.get(s.station_id);
        if (st && !(Array.isArray(banned) && banned.length)) {
          const e = ends(st.line_id), at = new Date(s.seen_at), old = now - at >= ST * 6e4;
          line = st.line_id; go = '/?src=sh&j=' + encodeURIComponent(line) + (r ? '&r=' + r : '');
          title = '🚇 ' + nm(st) + ' · ' + lineName(line) + ' ' + T.to + ' ' + nm(e[s.dir]);
          desc = T.rep + ' ' + when(at, now) + ' (' + T.tz + ')' + (old ? ' · ' + T.old : '') + '. ' + T.open; cache = 'public, max-age=3600';
        }
      }
    } else if (kind == 'l' && stations.some(s => s.line_id == id)) {
      const lv = await liveNow(), e = ends(id), A = fresh(lv, z => z.line_id == id && z.dir == 'a')[0], B = fresh(lv, z => z.line_id == id && z.dir == 'b')[0];
      line = id; go = '/?src=sh&j=' + encodeURIComponent(id) + (r ? '&r=' + r : ''); cache = 'no-store';
      title = '🚇 ' + lineName(id) + ' · ' + nm(e.b) + ' ⇄ ' + nm(e.a);
      desc = T.st + ' ' + hhmm(now) + ' (' + T.tz + ') — ' + dirTxt(id, 'a', A, true) + ' | ' + dirTxt(id, 'b', B, true);
    } else if (kind == 's' && /^\d{1,12}$/.test(id) && byId.has(+id)) {
      const st = byId.get(+id), lv = await liveNow(), A = fresh(lv, z => z.station_id == st.id && z.dir == 'a')[0], B = fresh(lv, z => z.station_id == st.id && z.dir == 'b')[0];
      line = st.line_id; go = '/?src=sh&st=' + st.id + (r ? '&r=' + r : ''); cache = 'no-store';
      title = '🚇 ' + nm(st) + ' · ' + lineName(line);
      desc = T.st + ' ' + hhmm(now) + ' (' + T.tz + ') — ' + dirTxt(line, 'a', A, false) + ' | ' + dirTxt(line, 'b', B, false);
    }
  } catch (_) { /* any failure = the plain site preview below, never an error page for a crawler */ }
  const img = u.origin + '/img/og' + (OGL.includes(line) ? '/' + line : '') + '.png', canon = u.origin + u.pathname;
  const html = '<!doctype html><html lang="' + L + '"' + (L == 'ar' ? ' dir="rtl"' : '') + '><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
    + '<title>' + esc(title) + '</title><meta name="description" content="' + esc(desc) + '"><meta name="robots" content="noindex,nofollow">'
    + '<meta property="og:type" content="website"><meta property="og:site_name" content="MitroHelper"><meta property="og:locale" content="' + T.loc + '">'
    + '<meta property="og:url" content="' + esc(canon) + '"><meta property="og:title" content="' + esc(title) + '"><meta property="og:description" content="' + esc(desc) + '">'
    + '<meta property="og:image" content="' + esc(img) + '"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">'
    + '<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="' + esc(title) + '"><meta name="twitter:description" content="' + esc(desc) + '"><meta name="twitter:image" content="' + esc(img) + '">'
    + '<style>body{font:16px system-ui,sans-serif;margin:0;display:grid;place-items:center;min-height:100vh;background:#f1f4f2;color:#13211a;text-align:center}a{color:#00793f;font-weight:800}</style></head>'
    + '<body><p><a href="' + esc(go) + '">MitroHelper</a></p><script>location.replace(' + JSON.stringify(go).replace(/</g, '\\u003c') + ')</script></body></html>';
  return new Response(req.method == 'HEAD' ? null : html, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': cache, 'x-robots-tag': 'noindex', 'referrer-policy': 'no-referrer' } });
}
