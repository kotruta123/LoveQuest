"""Assemble a portable, offline gallery from the checked-out commit and synthetic captures.

Run from the repository root. The destination must be new. Only the named
screens and tracked documents are copied. No environment or local reviews
are included.
"""

import argparse
import re
from html import escape
from pathlib import Path, PurePosixPath
from posixpath import normpath
from shutil import copy2
from subprocess import check_output
from urllib.parse import quote, unquote, urlsplit

from report_page import render

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("screens", type=Path, help="Folder from check_play_web.py")
parser.add_argument("dates", type=Path, help="Folder from check_pocket_web.py")
parser.add_argument("destination", type=Path, help="New output directory")
parser.add_argument("--android", type=Path, help="Optional Android emulator screenshot")
parser.add_argument("--ios", type=Path, help="Optional iPhone simulator screenshot")
args = parser.parse_args()
base = args.destination
base.mkdir(parents=True, exist_ok=False)
web = base / "screens"
native = base / "native"
fonts = base / "fonts"
for directory in (web, native, fonts):
    directory.mkdir()


def capture(folder, name):
    file = folder / name
    if not file.is_file() or file.is_symlink():
        raise ValueError(f"Expected screenshot {file}")
    with file.open("rb") as stream:
        if stream.read(8) != bytes.fromhex("89504e470d0a1a0a"):
            raise ValueError(f"Expected a PNG at {file}")
    copy2(file, web / name)


# Match the source archive even if the working tree contains unpublished edits.
def git(*args):
    return check_output(["git", *args])


revision = git("rev-parse", "HEAD").decode().strip()
tracked = set(git("ls-tree", "-r", "--name-only", "-z", revision).decode().split("\0"))
docs = {
    p
    for p in tracked
    if p.endswith(".md") and str(PurePosixPath(p).parent) in {".", "store"}
}
attachments = {
    "research/review-counts.json",
    "research/reviews06.json",
    "research/home-06.png",
    "research/chat-06.png",
    "research/reflection-06.png",
    "research/street-06.png",
    "research/duo-ru.png",
    "research/games-ru.png",
    "research/android-05.png",
    "research/ios-05.png",
    "research/android-06.png",
    "research/ios-06.png",
    "research/duo-ro.png",
    "print/Pocket-dates.pdf",
    "tool/release_review.html",
    "assets/pair.png",
    "assets/OFL.txt",
    "assets/Emoji_LICENSE.txt",
    "assets/Roboto_LICENSE.txt",
}
links = re.compile(r'(\]\(|\b(?:src|href)=")([^)"\s]+)')


def reference(doc, match):
    prefix, ref = match.groups()
    url = urlsplit(ref)
    if url.scheme or url.netloc or not url.path:
        return match[0]
    target = normpath(str(PurePosixPath(doc).parent / unquote(url.path)))
    if target in docs or target in attachments:
        return match[0]
    if target in tracked:
        kind = "blob"
    elif any(name.startswith(target + "/") for name in tracked):
        kind = "tree"
    else:
        raise ValueError(f"Unresolved link in {doc}: {ref}")
    suffix = ref[len(url.path) :]
    return f"{prefix}https://github.com/kotruta123/LoveQuest/{kind}/{revision}/{quote(target)}{suffix}"


for name in sorted(docs | attachments):
    dest = base / name
    dest.parent.mkdir(exist_ok=True, parents=True)
    data = git("show", f"{revision}:{name}")
    if name in docs:
        data = links.sub(lambda m, doc=name: reference(doc, m), data.decode()).encode()
    dest.write_bytes(data)
for name in ["Nunito400.ttf", "Nunito800.ttf", "OFL.txt"]:
    (fonts / name).write_bytes(git("show", f"{revision}:assets/{name}"))
reports = {
    "RESEARCH.md": "research.html",
    "RESEARCH05.md": "games.html",
    "RESEARCH06.md": "communication.html",
    "LIVE.md": "rooms.html",
}
for article, output in reports.items():
    content = (base / article).read_text()
    for doc, page in reports.items():
        content = content.replace(f"]({doc})", f"]({page})")
    (base / output).write_text(render(content))
version = (
    git("show", f"{revision}:pubspec.yaml").decode().split("version: ")[1].split("+")[0]
)
titles = {
    "home": "Daily question",
    "play": "Choose a game",
    "arcade": "Couples arcade",
    "bloom": "Four in Bloom",
    "result": "The winning move",
    "lineup": "Game night",
    "card": "Love notes",
}


def figure(url, title, label):
    return f'<figure><a href="{url}"><img loading="lazy" src="{url}" alt="{escape(title)} on {label}"></a><figcaption>{escape(title)}<small>{label}</small></figcaption></figure>'


devices = [("android", "Android emulator"), ("ios", "iPhone simulator")]
native_cards = ""
for platform, label in devices:
    screen = getattr(args, platform)
    if screen is not None:
        copy2(screen, native / (platform + ".png"))
        native_cards += figure("native/" + platform + ".png", "First launch", label)
intro = """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>HugShuffle · Review gallery</title>
<style>
@font-face{font-family:Nunito;src:url(fonts/Nunito400.ttf);font-weight:400}
@font-face{font-family:Nunito;src:url(fonts/Nunito800.ttf);font-weight:800}
*{box-sizing:border-box}
body{margin:auto;max-width:1150px;padding:clamp(16px,3.5vw,40px);color:#36253e;background:#fffaf8;font:17px/1.5 Nunito,system-ui,sans-serif}
header{background:linear-gradient(135deg,#ffe1eb,#e3d9ff);padding:clamp(20px,4vw,45px);border-radius:28px}
header span,small{font-weight:800;color:#9a2451}small{display:block;font-size:14px;letter-spacing:.02em}
h1,h2{font-weight:800;line-height:1.16;letter-spacing:-.035em;margin:8px 0 14px}
h1{font-size:clamp(32px,5vw,50px)}
h2{font-size:clamp(23px,4vw,30px);margin-top:32px}
p{max-width:710px;margin:6px 0 14px}
a{color:#9a2451;font-weight:800;text-underline-offset:3px}
nav{display:flex;gap:8px;flex-wrap:wrap}
nav a{display:block;background:white;padding:10px 16px;border-radius:30px;text-decoration:none;font-size:16px}
a:focus-visible{outline:3px solid #4c207c;outline-offset:4px}
nav a:hover{background:#ad244f;color:white}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,215px),1fr));gap:24px}
.duo{display:grid;grid-template-columns:1.6fr 1fr;gap:20px}.duo a{display:block;margin-bottom:12px}
figure{margin:0;max-width:340px;justify-self:center}
figcaption{text-align:center;margin-top:9px;font-weight:800}
img{width:100%;height:auto;border-radius:20px;border:1px solid #efdee4;background:white;box-shadow:0 5px 18px #67416a0c;display:block}
figure a{display:block;border-radius:20px}
footer{margin-top:36px;border-top:1px solid #e4dbe0;font-size:15px}
@media(max-width:520px){.grid{grid-template-columns:1fr 1fr;gap:16px 10px}figcaption{font-size:15px}small{font-size:12px}}
</style></head><body id="top"><header><span>HugShuffle · APP_VERSION</span><h1>Play for two</h1>
<p>See two people play in different languages, then browse a guest game night from the daily question to a folded love note. Select any screenshot to open it at full size.</p>
<nav><a href="communication.html">Chat, maps &amp; research</a><a href="games.html">Game design</a><a href="rooms.html">Online play guide</a><a href="#pocket">Pocket dates</a><a href="print/Pocket-dates.pdf">Print 48 cards</a><a href="research.html">Research &amp; pricing</a><a href="#phone390">390 px</a><a href="#phone360">360 px</a><a href="#phone440">440 px</a>"""
if native_cards:
    intro += '<a href="#native">Native builds</a>'
intro += '<a href="#docs">Review guides</a><a href="tool/release_review.html">Checklist</a></nav></header>'
intro += """<section id="connection"><h2>Chat, shared places and private reflection</h2>
<p>A temporary room for two people, a saved date idea and a personal exercise that clears on exit.</p>
<div class="grid">
<a href="research/chat-06.png"><img src="research/chat-06.png" alt="Sticker reply to a synthetic message"></a>
<a href="research/street-06.png"><img src="research/street-06.png" alt="Optional street layer for a pin in Bucharest"></a>
<a href="research/reflection-06.png"><img src="research/reflection-06.png" alt="First question in a private reflection"></a>
</div></section><section id="duo"><h2>One room, two languages</h2>
<p>The person playing in Russian chooses a game. The other person joins in Romanian. Each sees the same board and can suggest a time to meet.</p>
<div class="duo">
<div><a href="research/duo-ru.png"><img src="research/duo-ru.png" alt="Home in Russian"></a>
<a href="research/games-ru.png"><img src="research/games-ru.png" alt="Game choices in Russian"></a></div>
<a href="research/duo-ro.png"><img src="research/duo-ro.png" alt="Berry basket and date invitation in Romanian"></a>
</div></section>"""
intro += '<section id="pocket"><h2>Pocket dates</h2><p>Private matching and a shared card code across two independent guest profiles.</p><div class="grid">'
for key, caption in [
    ("dates", "Find an activity"),
    ("pass", "Pass the phone"),
    ("cardplay", "Start a shared pick"),
    ("join", "Enter the public code"),
    ("respond", "Take turns"),
    ("finish", "Finish together"),
]:
    capture(args.dates, f"390-{key}.png")
    intro += figure("screens/390-" + key + ".png", caption, "390 px web preview")
intro += "</div></section>"
for width, height, scale in [(390, 844, 1), (360, 800, 3), (440, 956, 3)]:
    intro += f'<section id="phone{width}"><h2>Web · {width} × {height}</h2><p>Chromium preview at {scale}× pixel density. Each image is {width * scale} × {height * scale} pixels.</p><div class="grid">'
    for key, title in titles.items():
        capture(args.screens, f"{width}-{key}.png")
        intro += figure(f"screens/{width}-{key}.png", title, f"{width} px viewport")
    intro += '</div><p><a href="#top">Back to sizes ↑</a></p></section>'
if native_cards:
    intro += (
        '<section id="native"><h2>Native test builds</h2><p>First launch with test data on virtual devices. Check real phones before submitting to stores.</p><div class="grid">'
        + native_cards
        + "</div></section>"
    )
intro += """<footer id="docs"><h2>Review guides</h2>
<p>The listing, privacy notice, terms and support instructions are drafts for review. Confirm the operator details, launch regions and store disclosures before publication.</p><nav>
<a href="tool/release_review.html">Interactive checklist</a><a href="TASKS.md">Release status</a><a href="TESTING.md">Test results</a>
<a href="store/LISTING.md">Listing and review steps</a><a href="store/PRIVACY.md">Privacy</a><a href="store/TERMS.md">Terms</a>
<a href="store/SUPPORT.md">Support and deletion</a></nav><p><a href="#top">Back to sizes ↑</a></p>
</footer></body></html>"""
(base / "index.html").write_text(intro.replace("APP_VERSION", escape(version)))
print(f"Created a review of {revision} in {base}")
