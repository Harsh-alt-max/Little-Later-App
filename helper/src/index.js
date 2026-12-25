// Little Later helper (a free Cloudflare Worker).
//
//  /key   the public key phones need to allow notifications
//  /sync  a phone sends WHEN to wake it, never what the reminder says
//  /test  one test notification
//  /meta  title and picture of a link (a web page can't read other sites)
//  /img   the picture itself
//
// Each phone gets its own Device object with its own alarm clock, so
// reminders go out to the second. The titles stay on the phone.
import { DurableObject } from 'cloudflare:workers';
import { newKeys, sendPush } from './push.js';

const SITES = ['https://harsh-alt-max.github.io'];
const PUSH_HOSTS = /(^|\.)(push\.apple\.com|fcm\.googleapis\.com|push\.services\.mozilla\.com|notify\.windows\.com)$/;
const MAX_TIMES = 500;

/// Makes the notification key once and keeps it.
export class Keys extends DurableObject {
  async get() {
    let k = await this.ctx.storage.get('k');
    if (!k) {
      k = await newKeys();
      await this.ctx.storage.put('k', k);
    }
    return k;
  }
}

export class Device extends DurableObject {
  async sync(sub, times) {
    const now = Date.now();
    const next = [...new Set(times)].filter((t) => t > now).sort((a, b) => a - b).slice(0, MAX_TIMES);
    if (!next.length && !sub) return this.forget();
    await this.ctx.storage.put({ sub, times: next, fails: 0 });
    if (next.length) await this.ctx.storage.setAlarm(next[0]);
    else await this.ctx.storage.deleteAlarm();
    return next.length;
  }

  async forget() {
    await this.ctx.storage.deleteAlarm();
    await this.ctx.storage.deleteAll();
    return 0;
  }

  async push(data) {
    const sub = await this.ctx.storage.get('sub');
    if (!sub) return 0;
    const keys = await this.env.KEYS.get(this.env.KEYS.idFromName('v1')).get();
    const status = await sendPush(keys, sub, data);
    if (status === 404 || status === 410) await this.forget();
    return status;
  }

  async alarm() {
    const now = Date.now() + 500;
    const times = (await this.ctx.storage.get('times')) || [];
    const due = times.filter((t) => t <= now), left = times.filter((t) => t > now);
    if (due.length) {
      let status = 0;
      try { status = await this.push({ t: due[due.length - 1] }); } catch (_) {}
      if (status === 404 || status === 410) return;
      const fails = (await this.ctx.storage.get('fails')) || 0;
      // The push service had a hiccup: try again in a minute, three times.
      if ((status === 0 || status === 429 || status >= 500) && fails < 3) {
        await this.ctx.storage.put('fails', fails + 1);
        await this.ctx.storage.setAlarm(Date.now() + 60000);
        return;
      }
    }
    await this.ctx.storage.put({ times: left, fails: 0 });
    if (left.length) await this.ctx.storage.setAlarm(left[0]);
  }
}

const clean = (s) => s.replace(/&(#x?[0-9a-f]+|amp|quot|apos|lt|gt|nbsp);/gi, (m, e) => {
  const n = { amp: '&', quot: '"', apos: "'", lt: '<', gt: '>', nbsp: ' ' }[e.toLowerCase()];
  if (n) return n;
  const c = /^#x/i.test(e) ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10);
  return c > 0 && c < 0x110000 ? String.fromCodePoint(c) : '';
}).replace(/\s+/g, ' ').trim();

export function readMeta(html, base) {
  const m = {};
  for (const tag of html.match(/<meta\b[^>]*>/gi) || []) {
    const k = /(?:property|name)\s*=\s*["']([^"']+)["']/i.exec(tag)?.[1]?.toLowerCase();
    const c = /content\s*=\s*"([^"]*)"/i.exec(tag)?.[1] ?? /content\s*=\s*'([^']*)'/i.exec(tag)?.[1];
    if (k && c && !m[k]) m[k] = clean(c);
  }
  const title = m['og:title'] || m['twitter:title'] || clean(/<title[^>]*>([^<]{1,300})<\/title>/i.exec(html)?.[1] || '');
  let image = m['og:image'] || m['og:image:url'] || m['og:image:secure_url'] || m['twitter:image'] || '';
  try { image = image ? new URL(image, base).href : ''; } catch (_) { image = ''; }
  return { title: title.slice(0, 300), image };
}

const webUrl = (s) => {
  try {
    const u = new URL(s);
    return /^https?:$/.test(u.protocol) && u.hostname.includes('.') && !/^[\d.]+$/.test(u.hostname) && !u.port ? u : null;
  } catch (_) { return null; }
};

const agent = (u) => /(^|\.)(instagram|facebook|threads)\.(com|net)$/.test(u.hostname)
  ? 'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)'
  : 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/130 Mobile Safari/537.36 LittleLater/1.4';

async function meta(u) {
  const r = await fetch(u, { headers: { 'User-Agent': agent(u), 'Accept-Language': 'en' }, signal: AbortSignal.timeout(7000), cf: { cacheTtl: 3600 } });
  if (!r.ok || !/html/.test(r.headers.get('content-type') || '')) return { title: '', image: '' };
  // Only the start of the page matters.
  let html = '';
  const reader = r.body.pipeThrough(new TextDecoderStream()).getReader();
  while (html.length < 400000) {
    const { value, done } = await reader.read();
    if (done) break;
    html += value;
    if (/<\/head>/i.test(value) && /og:image/i.test(html)) break;
  }
  reader.cancel().catch(() => {});
  return readMeta(html, r.url || u.href);
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const origin = req.headers.get('Origin') || '';
    const allowed = SITES.includes(origin) || /^http:\/\/localhost:\d+$/.test(origin);
    const cors = { 'Access-Control-Allow-Origin': allowed ? origin : SITES[0], 'Access-Control-Allow-Headers': 'content-type', Vary: 'Origin' };
    const json = (o, status = 200, extra = {}) => Response.json(o, { status, headers: { ...cors, ...extra } });
    if (req.method === 'OPTIONS') return new Response(null, { headers: { ...cors, 'Access-Control-Max-Age': '86400' } });
    if (url.pathname === '/') return new Response('Little Later helper is running.');
    if (!allowed) return json({ error: 'not allowed' }, 403);
    try {
      if (url.pathname === '/key') return json({ key: (await env.KEYS.get(env.KEYS.idFromName('v1')).get()).pub });

      if (req.method === 'POST' && (url.pathname === '/sync' || url.pathname === '/test')) {
        const text = await req.text();
        if (text.length > 20000) return json({ error: 'too big' }, 413);
        const b = JSON.parse(text);
        if (!/^[A-Za-z0-9_-]{22,64}$/.test(b.id || '')) return json({ error: 'bad id' }, 400);
        const dev = env.DEVICE.get(env.DEVICE.idFromName(b.id));
        if (url.pathname === '/test') return json({ status: await dev.push({ test: true }) });
        if (b.off) return json({ count: await dev.forget() });
        const s = b.sub, host = webUrl(s?.endpoint || '')?.hostname || '';
        if (!PUSH_HOSTS.test(host) || !s.keys?.p256dh || !s.keys?.auth) return json({ error: 'bad subscription' }, 400);
        const times = (Array.isArray(b.times) ? b.times : []).filter((t) => Number.isInteger(t));
        return json({ count: await dev.sync({ endpoint: s.endpoint, keys: { p256dh: s.keys.p256dh, auth: s.keys.auth } }, times) });
      }

      if (url.pathname === '/meta' || url.pathname === '/img') {
        const u = webUrl(url.searchParams.get('url') || '');
        if (!u) return json({ error: 'bad url' }, 400);
        if (url.pathname === '/meta') return json(await meta(u), 200, { 'Cache-Control': 'public, max-age=3600' });
        const r = await fetch(u, { headers: { 'User-Agent': agent(u) }, signal: AbortSignal.timeout(9000), cf: { cacheTtl: 86400, cacheEverything: true } });
        const type = r.headers.get('content-type') || '';
        if (!r.ok || !/^image\/(jpeg|png|webp|gif|avif)/.test(type) || Number(r.headers.get('content-length') || 0) > 6e6) return json({ error: 'no picture' }, 404);
        return new Response(r.body, { headers: { ...cors, 'Content-Type': type, 'Cache-Control': 'public, max-age=604800' } });
      }
      return json({ error: 'not found' }, 404);
    } catch (_) {
      return url.pathname === '/meta' ? json({ title: '', image: '' }) : json({ error: 'failed' }, 500);
    }
  },
};
