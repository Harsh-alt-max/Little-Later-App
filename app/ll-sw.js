// Little Later on iPhone: opens without internet, keeps photos, and shows a
// reminder when the helper wakes the phone.
const APP = 'll-app-1', LIB = 'll-lib-1', PHOTOS = 'll-photos', DATA = 'll-data';
const scope = self.registration.scope;

// What the page loads before this file is running, so it opens offline from the first visit.
const FIRST = ['./', 'll-web.js', 'flutter_bootstrap.js', 'manifest.json', 'icons/Icon-192.png', 'assets/AssetManifest.bin.json', 'assets/FontManifest.json'];
self.addEventListener('install', (e) => {
  self.skipWaiting();
  e.waitUntil(caches.open(APP).then((c) => Promise.allSettled(FIRST.map((f) => c.add(new Request(new URL(f, scope).href, { cache: 'no-cache' }))))));
});
self.addEventListener('activate', (e) => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith('ll-') && ![APP, LIB, PHOTOS, DATA].includes(k)) await caches.delete(k);
  await self.clients.claim();
})()));

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const u = new URL(req.url);
  if (u.href.startsWith(scope + 'photos/')) {
    e.respondWith(caches.open(PHOTOS).then((c) => c.match(u.href)).then((r) => r || new Response('', { status: 404 })));
  } else if (u.href.startsWith(scope)) {
    // Always the newest version when online; the saved copy when not.
    e.respondWith((async () => {
      const cache = await caches.open(APP);
      const key = req.mode === 'navigate' ? scope : u.origin + u.pathname;
      const hit = await cache.match(key);
      const fresh = fetch(req.mode === 'navigate' ? req.url : req, { cache: 'no-cache' }).then(async (r) => {
        if (r.ok) await cache.put(key, r.clone());
        return r;
      });
      if (!hit) return fresh;
      e.waitUntil(fresh.catch(() => {}));
      // On a slow connection, open with the saved copy.
      return Promise.race([fresh.catch(() => hit), new Promise((ok) => setTimeout(() => ok(hit), 4000))]);
    })());
  } else if (/^(www|fonts)\.gstatic\.com$/.test(u.hostname) && /flutter-canvaskit|firebasejs|\/s\//.test(u.pathname)) {
    // Versioned files: they never change.
    e.respondWith((async () => {
      const cache = await caches.open(LIB);
      const hit = await cache.match(req.url);
      if (hit) return hit;
      const r = await fetch(req);
      if (r.ok) e.waitUntil(cache.put(req.url, r.clone()));
      return r;
    })());
  }
});

const read = async (name, or) => {
  try { return await (await (await caches.open(DATA)).match(scope + name)).json(); } catch (_) { return or; }
};
const write = async (name, v) => (await caches.open(DATA)).put(scope + name, new Response(JSON.stringify(v)));

self.addEventListener('push', (e) => e.waitUntil((async () => {
  let msg = {};
  try { msg = e.data.json(); } catch (_) {}
  const now = Date.now(), from = Math.min(msg.t || now, now) - 60000;
  const list = await read('due.json', []);
  const seen = await read('shown.json', []);
  const due = [];
  for (const it of list) for (const t of it.times) {
    const k = it.id + '@' + t;
    if (t >= from && t <= now + 60000 && !seen.includes(k)) due.push({ ...it, k });
  }
  const show = (title, body, id, tag) => self.registration.showNotification(title, { body, tag, icon: 'icons/Icon-192.png', data: { id } });
  // iOS switches notifications off for apps that wake up and show nothing.
  if (!due.length) return show('Little Later', msg.test ? 'Reminders are on.' : 'Something you saved is waiting.', '', 'll');
  await write('shown.json', [...seen, ...due.map((d) => d.k)].slice(-200));
  if (due.length > 3) return show('Little Later', `${due.length} things are waiting.`, '', 'll');
  await Promise.all(due.map((d) => show(d.title, d.body, d.id, d.k)));
})()));

self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const id = e.notification.data?.id || '';
  e.waitUntil((async () => {
    const open = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (open.length) {
      open[0].postMessage({ open: id });
      return open[0].focus();
    }
    return self.clients.openWindow(scope + (id ? '?open=' + encodeURIComponent(id) : ''));
  })());
});
