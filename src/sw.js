// Offline support for the web version. Native builds (Capacitor) load files from the device and skip this.
// The cache name carries the app version (stamped by scripts/build.mjs) so each release replaces the old cache.
const CACHE = 'sanad-__VERSION__';
// replaced at build time with every file in www/ (see scripts/build.mjs)
const CORE = ["__FILES__"];

// cache:'reload' skips the browser's HTTP cache (GitHub Pages sends max-age=600), or a new release could be filled with the old files
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(CORE.map(u => new Request(u, {cache: 'reload'})))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(
  caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())));

// stale-while-revalidate: answer from cache instantly, refresh it in the background (covers Google Fonts too)
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(caches.open(CACHE).then(async c => {
    const hit = await c.match(e.request);
    // by URL with no-cache: revalidate with the server (a navigate request can't take an init object)
    const net = fetch(e.request.url, {cache: 'no-cache', credentials: 'same-origin'}).then(r => { if (r.ok || r.type === 'opaque') c.put(e.request, r.clone()); return r; }).catch(() => hit);
    return hit || net;
  }));
});
