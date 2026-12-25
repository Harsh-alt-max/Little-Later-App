// The bits of the iPhone web app that Flutter can't do by itself.
window.LL = (() => {
  // The helper's address (helper/README.md). Empty: reminders ring only while
  // the app is open, and links from apps other than YouTube get no picture.
  const HELPER = '';
  const CLIENT = '239842393149-7hjnknoijcmb7uvejp1soe8fbco09u47.apps.googleusercontent.com';
  const HOME = location.origin + location.pathname.replace(/[^/]*$/, '');
  const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  const standalone = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches;
  const get = (k) => { try { return localStorage.getItem(k); } catch (_) { return null; } };
  const set = (k, v) => { try { localStorage.setItem(k, v); } catch (_) {} };

  // Back from Google: take the token out of the address before anything else sees it.
  let token = '';
  const hash = new URLSearchParams(location.hash.slice(1));
  if (hash.has('state') && (hash.has('access_token') || hash.has('error'))) {
    const s = JSON.parse(get('ll_g') || '{}');
    set('ll_g', '{}');
    if (s.state && s.state === hash.get('state')) token = hash.get('access_token') || 'error';
    history.replaceState(null, '', HOME + (s.search || ''));
  }
  let openId = new URLSearchParams(location.search).get('open') || '';
  if (openId) history.replaceState(null, '', HOME);

  let onOpen = null;
  navigator.serviceWorker?.addEventListener('message', (e) => { if (e.data?.open && onOpen) onOpen(e.data.open); });
  if (standalone) navigator.storage?.persist?.();
  const worker = navigator.serviceWorker ? navigator.serviceWorker.register('ll-sw.js').then(() => navigator.serviceWorker.ready).catch(() => null) : Promise.resolve(null);

  // Ready to keep a copy of everything that loads from here on (offline opening).
  const watching = worker.then((r) => r && !navigator.serviceWorker.controller && new Promise((ok) => navigator.serviceWorker.addEventListener('controllerchange', ok, { once: true })));

  const post = (path, body) => fetch(HELPER + path, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }).then((r) => r.json());
  const device = () => {
    let id = get('ll_device');
    if (!id) {
      id = Array.from(crypto.getRandomValues(new Uint8Array(16)), (x) => x.toString(16).padStart(2, '0')).join('');
      set('ll_device', id);
    }
    return id;
  };
  const canPush = () => !!HELPER && 'PushManager' in window && 'Notification' in window;
  const bytes = (s) => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));

  let list = '[]';
  async function sync() {
    const reg = await worker;
    if (!reg || !canPush() || Notification.permission !== 'granted') return false;
    let sub = await reg.pushManager.getSubscription();
    if (!sub) {
      const { key } = await fetch(HELPER + '/key').then((r) => r.json());
      sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) });
    }
    const times = JSON.parse(list).flatMap((i) => i.times);
    const r = await post('/sync', { id: device(), sub: sub.toJSON(), times });
    return typeof r.count === 'number';
  }

  return {
    ios, standalone, helper: HELPER, home: HOME, worker, watching,
    /// none: can't (open in Safari, or no helper) · default · granted · denied
    permission: () => (canPush() ? Notification.permission : 'none'),
    /// Must run straight from a tap: iOS only asks then.
    async enable() {
      if (!canPush()) return 'none';
      const p = await Notification.requestPermission();
      if (p === 'granted') try { if (!(await sync())) return 'failed'; } catch (_) { return 'failed'; }
      return p;
    },
    /// What's due and when. Titles stay on the phone; the helper gets the times.
    async schedule(json) {
      list = json;
      try { await (await caches.open('ll-data')).put(HOME + 'due.json', new Response(json)); } catch (_) {}
      try { return await sync(); } catch (_) { return false; }
    },
    async show(title, body, id) {
      const reg = await worker;
      if (reg && 'Notification' in window && Notification.permission === 'granted') reg.showNotification(title, { body, icon: 'icons/Icon-192.png', data: { id } });
    },
    async keepPhoto(src) {
      const blob = await (await fetch(src)).blob();
      const url = HOME + 'photos/' + Date.now() + '.jpg';
      await (await caches.open('ll-photos')).put(url, new Response(blob, { headers: { 'content-type': blob.type || 'image/jpeg' } }));
      return url;
    },
    google() {
      const state = Array.from(crypto.getRandomValues(new Uint8Array(12)), (x) => x.toString(16).padStart(2, '0')).join('');
      set('ll_g', JSON.stringify({ state, search: location.search }));
      location.href = 'https://accounts.google.com/o/oauth2/v2/auth?' + new URLSearchParams({ client_id: CLIENT, redirect_uri: HOME, response_type: 'token', scope: 'openid email profile', prompt: 'select_account', state });
    },
    takeToken() { const t = token; token = ''; return t; },
    takeOpen() { const o = openId; openId = ''; return o; },
    listenOpen(f) { onOpen = f; },
    theme(c) {
      set('ll_bg', c);
      document.querySelectorAll('meta[name=theme-color]').forEach((m) => { m.content = c; });
      // Keeps the iPhone from zooming in when a text box is tapped.
      document.querySelector('meta[flt-viewport]')?.setAttribute('content', 'width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover');
      document.documentElement.style.background = document.body.style.background = c;
    },
  };
})();
