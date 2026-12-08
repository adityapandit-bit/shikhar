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
