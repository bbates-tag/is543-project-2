#!/usr/bin/env python3
"""Builds docs/HW8.pdf from the Markdown files in docs/.

Run from the project root:  python3 docs/build_pdf.py
Needs Google Chrome and an internet connection (Mermaid is loaded from a CDN).
Screenshots: save them as docs/screenshots/1.png ... 4.png and run again;
each one replaces the matching placeholder box.
"""
import json, pathlib, re, subprocess, tempfile

DOCS = pathlib.Path(__file__).resolve().parent
ORDER = ["ai-ide-setup.md", "storyboard.md", "spec.md", "grill-notes.md", "erd.md"]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def with_screenshots(md: str) -> str:
    def swap(m):
        img = DOCS / "screenshots" / f"{m.group(1)}.png"
        if not img.exists():
            return m.group(0)
        caption = m.group(2).split("—", 1)[-1].strip()   # placeholder text after the dash
        return f'<figure><img class="shotimg" src="{img.as_uri()}"><figcaption>{caption}</figcaption></figure>'
    return re.sub(r'<div class="shot" data-n="(\d)">(.*?)</div>', swap, md)


def with_storyboard(md: str) -> str:
    # Use the vector SVG in the PDF (the Markdown links the PNG so it shows on GitHub).
    return md.replace("](storyboard.png)", f"]({(DOCS / 'storyboard.svg').as_uri()})")


docs = [with_storyboard(with_screenshots((DOCS / f).read_text())) for f in ORDER]

HTML = """<!doctype html><html><head><meta charset="utf-8"><title>HW 8</title>
<script src="https://cdn.jsdelivr.net/npm/marked@12.0.2/marked.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/mermaid@10.9.1/dist/mermaid.min.js"></script>
<style>
@page { size: Letter; margin: 0.75in; }
@page wide { size: Letter landscape; margin: 0.4in; }
.wide { page: wide; } .wide img { display: block; width: 100%; max-height: 6.3in; object-fit: contain; }
.wide h1 { margin: 0 0 4px; } .wide p { margin: 4px 0; }
body { font: 10.5pt/1.45 -apple-system, Helvetica, Arial, sans-serif; color: #111; }
h1 { font-size: 20pt; border-bottom: 2px solid #333; padding-bottom: 4px; }
h2 { font-size: 14pt; margin-top: 1.3em; } h3 { font-size: 12pt; }
section { break-before: page; } section:first-of-type { break-before: auto; }
table { border-collapse: collapse; width: 100%; margin: 0.8em 0; font-size: 9.5pt; }
th, td { border: 1px solid #999; padding: 4px 6px; vertical-align: top; text-align: left; }
th { background: #eee; } tr { break-inside: avoid; }
code { font: 9pt Menlo, monospace; background: #f2f2f2; padding: 0 2px; }
blockquote { color: #555; border-left: 3px solid #bbb; margin-left: 0; padding-left: 10px; }
.mermaid { text-align: center; break-inside: avoid; margin: 1em 0; }
.mermaid svg { max-width: 100%; max-height: 8.6in; height: auto; }
.shot { border: 2px dashed #888; height: 2.6in; display: flex; align-items: center; justify-content: center;
        text-align: center; padding: 0 1in; color: #555; margin: 0.25in 0; break-inside: avoid; }
figure { margin: 0.2in 0; break-inside: avoid; text-align: center; }
figcaption { font-size: 9pt; color: #555; margin-top: 4px; }
.shotimg { display: block; max-width: 100%; max-height: 3.4in; margin: 0 auto; border: 1px solid #999; }
.cover { text-align: center; margin: 0 0 0.3in; } .cover h1 { border: 0; font-size: 24pt; margin-bottom: 0; }
a { color: inherit; text-decoration: none; }
</style></head><body>
<div class="cover"><h1>HW 8: Project 2 Milestone</h1>
<p>Dish-Level Restaurant Reviews &middot; IS 543 &middot; Option 2 (own full-stack app)</p></div>
<div id="out"></div>
<script>
const docs = __DOCS__;
const out = document.getElementById('out');
for (const md of docs) {
  const s = document.createElement('section');
  s.innerHTML = marked.parse(md);
  s.querySelectorAll('pre > code.language-mermaid').forEach(c => {
    const d = document.createElement('div'); d.className = 'mermaid'; d.textContent = c.textContent;
    c.parentElement.replaceWith(d);
  });
  // The storyboard heading, intro, and image go together on a landscape page.
  const board = s.querySelector('img[src$="storyboard.svg"]');
  if (board) {
    const wide = document.createElement('div'); wide.className = 'wide';
    const last = board.closest('p');
    while (s.firstChild) { const n = s.firstChild; wide.appendChild(n); if (n === last) break; }
    s.prepend(wide);
  }
  out.appendChild(s);
}
mermaid.initialize({ startOnLoad: false, theme: 'neutral' });
mermaid.run();
</script></body></html>"""

with tempfile.TemporaryDirectory() as tmp:
    page = pathlib.Path(tmp) / "hw8.html"
    page.write_text(HTML.replace("__DOCS__", json.dumps(docs).replace("</", "<\\/")))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    "--allow-file-access-from-files", "--virtual-time-budget=20000",
                    f"--print-to-pdf={DOCS / 'HW8.pdf'}", page.as_uri()],
                   check=True, stderr=subprocess.DEVNULL)
print("Wrote", DOCS / "HW8.pdf")
