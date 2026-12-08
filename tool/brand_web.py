#!/usr/bin/env python3
"""Brand the generated Flutter web/ skeleton for SHIKHAR.

Copies the 1024px app icon into every icon slot and rewrites index.html /
manifest.json with SHIKHAR title, description and emerald theme colors.
Safe to run after any `flutter create --platforms=web`.
"""
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
icon = ROOT / 'app_icon.png'
web = ROOT / 'web'

if not icon.exists():
    sys.exit('app_icon.png not found')
if not (web / 'index.html').exists():
    sys.exit('web/index.html missing — run flutter create --platforms=web first')

# Icons
shutil.copy(icon, web / 'favicon.png')
for name in ('Icon-192.png', 'Icon-512.png', 'Icon-maskable-192.png', 'Icon-maskable-512.png'):
    shutil.copy(icon, web / 'icons' / name)

# index.html
index = web / 'index.html'
html = index.read_text()
html, n = re.subn(
    r'<title>.*?</title>',
    '<title>SHIKHAR — Learn • Grow • Achieve</title>',
    html,
    flags=re.S,
)
if n != 1:
    sys.exit('title tag not found in web/index.html')
if 'name="theme-color"' in html:
    html = re.sub(
        r'<meta name="theme-color"[^>]*>',
        '<meta name="theme-color" content="#087F5B">',
        html,
    )
else:
    html = html.replace(
        '<head>',
        '<head>\n  <meta name="theme-color" content="#087F5B">\n'
        '  <meta name="description" content="SHIKHAR — programme-aligned notes, PDFs, practice tests and progress tracking for Class 6-10 and NDA.">',
        1,
    )
index.write_text(html)
WATCHDOG = """
<script>
(function () {
  var t = setTimeout(showBootError, 12000);
  var mo = new MutationObserver(function () {
    if (document.querySelector('flt-glass-pane')) { clearTimeout(t); mo.disconnect(); }
  });
  mo.observe(document.documentElement, { childList: true, subtree: true });
  window.__shikharBootTimer = t;

  function showBootError() {
    var d = document.createElement('div');
    d.id = 'shikhar-boot-error';
    d.setAttribute('style', 'position:fixed;inset:0;z-index:99999;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;background:#08110D;color:#E7F5EE;font-family:system-ui,-apple-system,sans-serif;text-align:center;padding:24px');
    d.innerHTML =
      '<div style="font-size:40px;font-weight:800;letter-spacing:2px;color:#34D399">SHIKHAR</div>' +
      '<h2 style="margin:0;font-size:20px">App did not finish loading</h2>' +
      '<p style="margin:0;max-width:420px;color:#9FD8BC">Usually a stale cached copy. Clear it and reload:</p>' +
      '<button id="shikhar-reload" style="padding:12px 22px;border:0;border-radius:12px;background:#087F5B;color:#fff;font-size:15px;font-weight:700;cursor:pointer">Clear cache &amp; reload</button>' +
      '<p style="margin:0;font-size:12px;color:#6E9380">If this keeps happening, press F12 &rarr; Console and send us the first red error.</p>';
    document.body.appendChild(d);
    document.getElementById('shikhar-reload').addEventListener('click', async function () {
      try {
        var regs = await navigator.serviceWorker.getRegistrations();
        await Promise.all(regs.map(function (r) { return r.unregister(); }));
        var keys = await caches.keys();
        await Promise.all(keys.map(function (k) { return caches.delete(k); }));
      } catch (e) { /* best effort */ }
      location.reload();
    });
  }
})();
</script>
<noscript><div style="position:fixed;inset:0;display:flex;align-items:center;justify-content:center;background:#08110D;color:#E7F5EE;font-family:sans-serif;padding:24px;text-align:center">SHIKHAR needs JavaScript enabled to run.</div></noscript>
"""

# Boot watchdog: turns a silent white screen into an actionable error card.
watchdog_marker = '__shikharBootTimer'
if watchdog_marker not in html:
    if '</body>' in html:
        html = html.replace('</body>', WATCHDOG + '\n</body>', 1)
        index.write_text(html)
    else:
        print('warning: </body> not found — watchdog not injected', file=sys.stderr)
else:
    print('watchdog already present')

# manifest.json
manifest_path = web / 'manifest.json'
manifest = json.loads(manifest_path.read_text())
manifest['name'] = 'SHIKHAR'
manifest['short_name'] = 'SHIKHAR'
manifest['description'] = 'Programme-aligned notes, PDFs, practice tests and progress tracking.'
manifest['theme_color'] = '#087F5B'
manifest['background_color'] = '#08110D'
manifest['display'] = 'standalone'
manifest_path.write_text(json.dumps(manifest, indent=2))
print('web skeleton branded')
