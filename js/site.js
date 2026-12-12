// Little Later website: smooth scroll, scroll-linked motion, the iPhone
// waitlist and anonymous counts by device. No cookies, no IDs, no names.
(() => {
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const root = document.documentElement;

  // ---------------------------------------------------------------- device
  const ua = navigator.userAgent;
  const platform = /iPhone|iPad|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
    ? 'ios' : /Android/i.test(ua) ? 'android' : 'desktop';
  root.dataset.platform = platform;

  // ---------------------------------------------------------------- counts
  // Each write adds 1 to one counter in "total" and in today's doc. The
  // database refuses anything else (firebase/firestore.rules, section 6).
  const PROJECT = 'littlelater-61969';
  const KEY = 'AIzaSyB892SNxeXdCML_APdGchJzF6k6hAVtbsE';
  const DOCS = `projects/${PROJECT}/databases/(default)/documents`;
  const COMMIT = `https://firestore.googleapis.com/v1/${DOCS}:commit?key=${KEY}`;
  const today = () => new Date().toISOString().slice(0, 10).replace(/-/g, '');
  const local = { get: (k) => { try { return localStorage.getItem(k); } catch (_) { return null; } }, set: (k, v) => { try { localStorage.setItem(k, v); } catch (_) {} } };
  const local_or_dev = /^(localhost|127\.)/.test(location.hostname);

  function count(kind, { keepalive = false } = {}) {
    if (local_or_dev) return Promise.resolve();
    const field = `${kind}_${platform}`;
    const write = (doc) => ({ update: { name: `${DOCS}/site_stats/${doc}`, fields: {} }, updateMask: { fieldPaths: [] }, updateTransforms: [{ fieldPath: field, increment: { integerValue: '1' } }] });
    const one = (doc) => fetch(COMMIT, { method: 'POST', keepalive, headers: { 'content-type': 'application/json' }, body: JSON.stringify({ writes: [write(doc)] }) }).catch(() => {});
    return Promise.all([one('total'), one('d' + today())]);
  }
  // One visit per browser per day.
  if (local.get('ll_seen') !== today()) { local.set('ll_seen', today()); count('visit'); }
  document.addEventListener('click', (e) => {
    const a = e.target.closest('[data-count]');
    if (a) count(a.dataset.count, { keepalive: true });
  });

  // ---------------------------------------------------------------- waitlist
  const modal = $('#wl');
  const openWaitlist = (source) => {
    if (!modal) return;
    modal.dataset.source = source || 'button';
    modal.classList.remove('done');
    modal.showModal();
    requestAnimationFrame(() => modal.classList.add('open'));
    setTimeout(() => $('#wlEmail')?.focus(), 250);
  };
  const closeWaitlist = () => {
    modal.classList.remove('open');
    setTimeout(() => modal.close(), 320);
  };
  $$('[data-waitlist]').forEach((b) => b.addEventListener('click', (e) => { e.preventDefault(); openWaitlist(b.dataset.waitlist); }));
  modal?.addEventListener('click', (e) => { if (e.target === modal) closeWaitlist(); });
  modal?.addEventListener('cancel', (e) => { e.preventDefault(); closeWaitlist(); });
  $$('[data-close]', modal || document).forEach((b) => b.addEventListener('click', closeWaitlist));

  async function joinWaitlist(email, source, form) {
    const btn = $('button[type=submit]', form);
    const msg = $('.msg', form);
    const id = Array.from(crypto.getRandomValues(new Uint8Array(12)), (x) => x.toString(16).padStart(2, '0')).join('');
    btn.disabled = true; btn.dataset.label ??= btn.textContent; btn.textContent = 'Adding you…'; msg.textContent = '';
    try {
      const r = await fetch(COMMIT, {
        method: 'POST', headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ writes: [{
          update: { name: `${DOCS}/waitlist/${id}`, fields: { email: { stringValue: email }, platform: { stringValue: platform }, source: { stringValue: source.slice(0, 40) } } },
          updateTransforms: [{ fieldPath: 'ts', setToServerValue: 'REQUEST_TIME' }],
          currentDocument: { exists: false },
        }] }),
      });
      if (!r.ok) throw new Error(String(r.status));
      count('waitlist');
      local.set('ll_waitlist', '1');
      return true;
    } catch (_) {
      msg.innerHTML = 'That didn’t go through. Try again, or <a href="mailto:harshksingh100@gmail.com?subject=iPhone%20waitlist&body=Add%20me%3A%20' + encodeURIComponent(email) + '">email us</a>.';
      return false;
    } finally {
      btn.disabled = false; btn.textContent = btn.dataset.label;
    }
  }
  $$('form.wlform').forEach((form) => form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const email = $('input[type=email]', form).value.trim();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) { $('.msg', form).textContent = 'That email looks off. Check it once?'; return; }
    const ok = await joinWaitlist(email, form.dataset.source || modal?.dataset.source || 'form', form);
    if (ok) (form.closest('.wlbox') || form.closest('dialog'))?.classList.add('done');
  }));
  if (local.get('ll_waitlist') === '1') $$('.wlbox').forEach((b) => b.classList.add('done'));

  // On iPhone the APK is no use: lead with the list and the browser version.
  if (platform === 'ios') {
    $$('[data-apk]').forEach((a) => {
      a.removeAttribute('href'); a.removeAttribute('data-count');
      a.querySelector('span').textContent = 'Get it first on iPhone';
      a.addEventListener('click', (e) => { e.preventDefault(); openWaitlist('ios-button'); });
    });
  }

  // ---------------------------------------------------------------- version
  fetch('https://api.github.com/repos/Harsh-alt-max/Little-Later-App/releases/latest').then((r) => r.ok ? r.json() : null).then((j) => {
    if (!j) return;
    const v = (j.tag_name || '').replace(/^v/, '').replace(/-\d+$/, '');
    const apk = (j.assets || []).find((a) => a.name.endsWith('.apk'));
    $$('.ver').forEach((e) => { e.textContent = 'Version ' + v + (apk ? ' · ' + Math.round(apk.size / 1048576) + ' MB' : ''); });
  }).catch(() => {});

  // ---------------------------------------------------------------- headline
  // Words rise out of a mask, one after another.
  $$('[data-split]').forEach((el) => {
    let i = 0;
    const walk = (node) => {
      [...node.childNodes].forEach((n) => {
        if (n.nodeType === 3) {
          const frag = document.createDocumentFragment();
          n.textContent.split(/(\s+)/).forEach((w) => {
            if (!w) return;
            if (/^\s+$/.test(w)) { frag.append(w); return; }
            const o = document.createElement('span'); o.className = 'w';
            const inner = document.createElement('span'); inner.textContent = w; inner.style.setProperty('--i', i++);
            o.append(inner); frag.append(o);
          });
          n.replaceWith(frag);
        } else if (n.nodeType === 1 && n.tagName !== 'BR') walk(n);
      });
    };
    walk(el);
  });
  requestAnimationFrame(() => root.classList.add('ready'));

  // ---------------------------------------------------------------- smooth scroll
  let lenis = null;
  if (!still && window.Lenis && matchMedia('(pointer: fine)').matches) {
    lenis = new window.Lenis({ duration: 1.15, easing: (t) => 1 - Math.pow(1 - t, 4), smoothWheel: true });
    $$('a[href^="#"]').forEach((a) => a.addEventListener('click', (e) => {
      const id = a.getAttribute('href');
      if (id.length < 2) return;
      const t = $(id); if (!t) return;
      e.preventDefault(); lenis.scrollTo(t, { offset: -70 });
    }));
  }

  // ---------------------------------------------------------------- reveal
  const io = new IntersectionObserver((es) => es.forEach((e) => {
    if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); }
  }), { rootMargin: '0px 0px -10% 0px' });
  $$('[data-r]').forEach((el) => io.observe(el));

  // ---------------------------------------------------------------- scroll-linked
  // Elements with data-p get --p from 0 (entering at the bottom) to 1
  // (leaving at the top); data-p="pin" measures across a tall section.
  const tracked = $$('[data-p]');
  const header = $('.top'), dock = $('.dock');
  let vh = innerHeight;
  addEventListener('resize', () => { vh = innerHeight; }, { passive: true });
  const lerp = (a, b, t) => a + (b - a) * t;
  const state = new Map(tracked.map((el) => [el, 0]));
  function frame(time) {
    if (lenis) lenis.raf(time);
    const y = lenis ? lenis.scroll : scrollY;
    header?.classList.toggle('on', y > 8);
    if (dock) {
      const heroEnd = $('.hero').offsetHeight - 120, end = document.body.scrollHeight - vh - 600;
      dock.classList.toggle('on', y > heroEnd && y < end);
    }
    for (const el of tracked) {
      const r = el.getBoundingClientRect();
      let p = el.dataset.p === 'pin'
        ? (-r.top) / Math.max(1, r.height - vh)
        : (vh - r.top) / (vh + r.height);
      p = Math.min(1, Math.max(0, p));
      const prev = state.get(el);
      const next = still ? p : lerp(prev, p, 0.16);
      if (Math.abs(next - prev) > 0.0004) { state.set(el, next); el.style.setProperty('--p', next.toFixed(4)); }
    }
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);

  // ---------------------------------------------------------------- how it works (pinned)
  const how = $('#how');
  if (how) {
    const steps = $$('.step', how), screens = $$('.scr', how);
    let cur = -1;
    const set = (i) => {
      if (i === cur) return; cur = i;
      steps.forEach((s, k) => s.classList.toggle('on', k === i));
      screens.forEach((s, k) => s.classList.toggle('on', k === i));
      how.style.setProperty('--step', i);
    };
    const pick = () => {
      const r = how.getBoundingClientRect();
      const p = Math.min(.999, Math.max(0, -r.top / Math.max(1, r.height - vh)));
      set(Math.floor(p * steps.length));
      requestAnimationFrame(pick);
    };
    if (matchMedia('(min-width: 900px)').matches) requestAnimationFrame(pick); else set(0);
  }

  // ---------------------------------------------------------------- hero ping
  const pings = [
    ['Best cafés in Assagao', 'Instagram · Sun, 5:00 pm'],
    ['DIY floating shelf', 'YouTube · Sat, 10:00 am'],
    ['Call mom', 'Reminder · Tonight, 9:00 pm'],
    ['Kurta for the wedding', 'Myntra · Payday, 1 Dec'],
  ];
  const ping = $('#ping');
  if (ping && !still) {
    let k = 0;
    setInterval(() => {
      ping.classList.add('out');
      setTimeout(() => {
        k = (k + 1) % pings.length;
        $('b', ping).textContent = pings[k][0];
        $('small', ping).textContent = pings[k][1];
        ping.classList.remove('out');
      }, 450);
    }, 3800);
  }

  // Lil blinks now and then.
  $$('img[data-blink]').forEach((img) => {
    if (still) return;
    const open = img.src, shut = img.dataset.blink;
    new Image().src = shut;
    const blink = () => { img.src = shut; setTimeout(() => { img.src = open; }, 140); setTimeout(blink, 2600 + Math.random() * 3200); };
    setTimeout(blink, 2200);
  });

  // ---------------------------------------------------------------- voice line
  const said = $('#said');
  if (said) {
    const lines = [
      ['call mom ', 'tomorrow 9pm', ' and pay rent ', 'friday'],
      ['kal ', '3 baje', ' doodh lana aur ', '5 baje', ' gym'],
      ['book train tickets ', 'tonight'],
    ];
    const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
    let go = false;
    new IntersectionObserver((es) => { go = es[0].isIntersecting; }).observe(said);
    (async () => {
      for (let n = 0; ; n = (n + 1) % lines.length) {
        while (!go) await sleep(300);
        let html = '';
        for (let j = 0; j < lines[n].length; j++) {
          const hot = j % 2 === 1, txt = lines[n][j];
          for (let c = 1; c <= txt.length; c++) {
            said.innerHTML = html + (hot ? '<mark>' + txt.slice(0, c) + '</mark>' : txt.slice(0, c)) + '<i></i>';
            await sleep(still ? 0 : 42);
          }
          html += hot ? '<mark>' + txt + '</mark>' : txt;
        }
        said.innerHTML = html;
        await sleep(2600);
      }
    })();
  }

  // ---------------------------------------------------------------- try it
  const start = $('#start');
  if (start) start.addEventListener('click', () => {
    const f = document.createElement('iframe');
    f.src = 'preview/app/?v=' + Date.now(); f.title = 'Little Later, running in your browser';
    f.allow = 'microphone; clipboard-read; clipboard-write';
    $('#frame').append(f);
    setTimeout(() => $('#cover')?.remove(), 1600);
  });

  const cp = $('#copyExt');
  if (cp) cp.addEventListener('click', async () => {
    try { await navigator.clipboard.writeText('chrome://extensions'); cp.textContent = 'Copied'; } catch (_) { cp.textContent = 'Type it'; }
  });
})();
