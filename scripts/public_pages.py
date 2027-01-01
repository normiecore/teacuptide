"""Makes the public pages for teacuptide.com in a folder of their own: privacy.html and support.html, which the App Store asks
for, and visit.html, which the link in an invitation opens.

    python3 scripts/public_pages.py OUT_FOLDER
    python3 scripts/public_pages.py --old OUT_FOLDER

--old makes the pages for the address they had before, on GitHub Pages. Each only sends people on to the same page at
teacuptide.com. Invitations from older builds go there, so they have to stay.

The policy's words are the game's own privacy page (game/data/privacy.json), so the two always agree. Only what is switched
on for players goes in: the switches are read from game/project.godot. pages.yml puts the old ones online. The others are put on
teacuptide.com by hand, before a change to them is merged.
"""
import html
import json
import re
import shutil
import sys
from pathlib import Path

OLD = sys.argv[1] == "--old"
OUT = Path(sys.argv[-1])
GAME = Path(__file__).parent.parent / "game"
EMAIL = "hello@teacuptide.com"
SITE = "https://teacuptide.com"

HEAD = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<link rel="stylesheet" href="pages.css"></head><body><main>
"""

# In files of their own, because teacuptide.com runs and draws nothing that is written inside a page.
CSS = """:root{color-scheme:light dark;--paper:#fdf6e6;--ink:#143040;--link:#1f5a4c}
@media(prefers-color-scheme:dark){:root{--paper:#143040;--ink:#fdf6e6;--link:#f2c46b}}
body{margin:0;background:var(--paper);color:var(--ink);font:1.0625rem/1.6 Georgia,serif}
main{max-width:38rem;margin:0 auto;padding:2rem 1.25rem 4rem}
h1{font-size:1.9rem;line-height:1.2;margin:0 0 .5rem}h2{font-size:1.2rem;margin:2rem 0 .25rem}p{margin:.5rem 0}
a{color:var(--link)}footer{margin-top:3rem}
.visit{text-align:center}.visit img{width:100%;max-width:15rem;aspect-ratio:1;object-fit:cover;object-position:50% 74%;border-radius:1.25rem;display:block;margin:0 auto 1.5rem}
.open{display:block;max-width:19rem;margin:1.5rem auto;padding:1rem;border-radius:1rem;background:#1c4d55;color:#fdf6e6;border:2px solid #fdf6e6;outline:1px solid #1c4d55;
font-size:1.25rem;font-weight:bold;text-decoration:none}
.small{font-size:1rem}[hidden]{display:none}
"""

SUPPORT = [
    ("How do I open Settings?", "Touch the cog at the top right."),
    ("I don't know what to do next.", "Touch Nipper, the small blue crab, for an idea. If the ideas have gone quiet, turn on Ideas in Settings."),
    ("Can I steer the crab?", "Yes. Touch its eyes to sit up front, then touch a place on the coast, or Where to? for the list. The crab takes you there."),
    ("Will anything go wrong if I stay away?", "No. Plants keep growing, nothing withers, and your crabs are happy to wait."),
    ("The words are too small, or there is too much movement.", "Settings has larger text and less movement. Both follow your phone's own settings until you change them."),
    ("Can I play without sound?", "Yes. Open Settings, then Volume, and turn off Sound or Music."),
    ("Where are the postcards and the crab book?", "In the satchel. They turn up there once you have made your first thing."),
    ("How do I move my home to a new phone?", "From iPhone to iPhone: on the old phone, open Settings and turn on Save to iCloud. Then put the game away while you have signal. "
     "On the new phone, sign in to the same Apple Account and open the game. Turn on Save to iCloud there too. It can take a few minutes for your home to arrive. "
     "From Android to Android: turn on Save to Google backup in Settings, and check that backup is on in the phone's own settings. Set up the new phone from that backup, open the game and turn it on there too."),
    ("How do I start again?", "Settings, then Your homes, then Create a new home. The home you had stays in that list, in case you change your mind."),
    ("What happens if I delete the game?", "The homes on that phone go with it. If you want to keep one, turn on Save to iCloud in Settings first, or Save to Google backup on Android."),
    ("Who can play with friends?", "Anybody who is 16 or over. Open Friends in the satchel and touch Ask my phone. On an iPhone that needs iOS 26. Everybody can play everything else."),
    ("What does it cost?", "Nothing. There are no ads and nothing to buy."),
]


# The code of the invitation is after a # in the address, which browsers keep to themselves, so whoever
# hosts the page never gets it. The
# page only hands it to the game, and only if it looks like a code. Messages shows the picture and the title under the link.
PREVIEW = """<meta property="og:title" content="Come and see my home in Teacup Tide">
<meta property="og:description" content="An invitation to visit, whether I'm in or out.">
<meta property="og:image" content="https://teacuptide.com/poster.jpg">
<meta property="og:site_name" content="Teacup Tide">
<meta name="robots" content="noindex"><meta name="referrer" content="no-referrer">
"""
VISIT = """</head><body><main class="visit">
<img src="poster.jpg" alt="A giant hermit crab at sea with a small garden on its back">
<h1>You're invited</h1>
<div id="whole" hidden><p>A friend would like you to see their home.</p>
<a class="open" id="open" href="#">Open Teacup Tide</a>
<p class="small">Nothing happens? You need the newest Teacup Tide on this iPhone. Get it or update it, then come back and touch the button again.</p>
<p class="small">You can also type this in the game, in Friends, under Add a friend: <b id="code"></b></p></div>
<p id="broken">Part of this link is missing. Ask your friend to send the invitation again.</p>
<footer class="small"><a href="/privacy">Privacy policy</a></footer></main><script src="visit.js"></script></body></html>
"""
VISIT_JS = """let code = "";
try { code = decodeURIComponent(location.hash.slice(1)).toUpperCase(); } catch {}
if (/^[A-Z0-9]{12}$/.test(code)) {
  document.getElementById("open").href = "teacuptide://visit/" + code;
  document.getElementById("code").textContent = code.match(/.{4}/g).join(" ");
  document.getElementById("whole").hidden = false;
  document.getElementById("broken").hidden = true;
}
"""

# The script takes the invitation's code along. Without it a touch on the link still gets there, but the code is left behind.
ON = """<link rel="canonical" href="{to}">
<meta name="robots" content="noindex">
<script>location.replace("{to}" + location.hash)</script></head><body>
<p>This page has moved to <a href="{to}">teacuptide.com</a>.</p>
<script>document.querySelector("a").href += location.hash</script></body></html>
"""


def switches():
    text = (GAME / "project.godot").read_text()
    on = {k: f"\n{k}=true" in text for k in ("friends", "visits", "chat")}
    # Settings > Homes is on every iPhone, whether or not copies are on from the start. The testers' pages are not in the store, but testers read this policy too.
    return {**on, "no_visits": not on["visits"], "visits_no_chat": on["visits"] and not on["chat"], "visits_chat": on["visits"] and on["chat"], "homes": True, "testing": True, "server": '\nfriends_server="http' in text}


def words(text):
    text = html.escape(text.replace("{game}", "Teacup Tide"), quote=False)
    text = text.replace(EMAIL, f'<a href="mailto:{EMAIL}">{EMAIL}</a>')
    return text.replace("apple.com/legal/privacy", '<a href="https://www.apple.com/legal/privacy/">apple.com/legal/privacy</a>')


def canonical(name, head):
    """Says which address is the real one, for search engines. The page answers at www and with .html as well."""
    return head.replace("<link rel", f'<link rel="canonical" href="{SITE}/{name}">\n<link rel', 1)


def privacy():
    data, on = json.loads((GAME / "data/privacy.json").read_text()), switches()
    out = [canonical("privacy", HEAD.format(title="Teacup Tide privacy policy")), "<h1>Teacup Tide privacy policy</h1>", f"<p>Last updated {data['updated']}</p>",
           "<p>This is for the iPhone game Teacup Tide, made by the developer named on its App Store page. The same words are in the game, in Settings, under Privacy.</p>"]
    for part in data["parts"]:
        # The page is for both phones, but nobody has the game on Android before our server is on.
        if (on["server"] or part.get("phone") != "Android") and on.get(part.get("when", ""), True) and part.get("server", on["server"]) == on["server"]:
            if "title" in part:
                out.append(f"<h2>{html.escape(part['title'])}</h2>")
            out.append(f"<p>{words(part['text'])}</p>")
    out += ["<h2>This web page</h2>", "<p>This page has no cookies and no tracking of ours. Cloudflare hosts it, and may record the internet address of anyone who "
            'visits, for security. See <a href="https://www.cloudflare.com/privacypolicy/">Cloudflare\'s privacy policy</a>.</p>',
            '<footer><a href="/support">Help with Teacup Tide</a></footer>', "</main></body></html>\n"]
    return "\n".join(out)


def support():
    out = [canonical("support", HEAD.format(title="Help with Teacup Tide")), "<h1>Help with Teacup Tide</h1>",
           f'<p>Write to <a href="mailto:{EMAIL}">{EMAIL}</a>. Tell us which phone you have and the version shown in Settings, under More, and we will write back.</p>']
    for asked, answer in SUPPORT:
        out += [f"<h2>{html.escape(asked, quote=False)}</h2>", f"<p>{words(answer)}</p>"]
    out += ['<footer><a href="/privacy">Privacy policy</a></footer>', "</main></body></html>\n"]
    return "\n".join(out)


def visit():
    return HEAD.format(title="An invitation to Teacup Tide").replace("</head><body><main>\n", "\n") + PREVIEW + VISIT


def old(name):
    head = HEAD.split("<link", 1)[0].format(title="Teacup Tide")
    return head + (PREVIEW if name == "visit" else "") + ON.replace("{to}", f"{SITE}/{name}")


OUT.mkdir(parents=True, exist_ok=True)
for name, make in {"privacy": privacy, "support": support, "visit": visit}.items():
    page = old(name) if OLD else make()
    if re.search(r"shellbound|github|\{\w+\}|\[", page if not OLD else "", re.I):
        sys.exit(f"{name}: the old name, GitHub or an unfilled gap is in it")
    (OUT / f"{name}.html").write_text(page)
    print(f"{name}.html written")
shutil.copy(GAME.parent / "web/poster.jpg", OUT / "poster.jpg")  # Invitations sent before the move show it from the old address.
if not OLD:
    (OUT / "pages.css").write_text(CSS)
    (OUT / "visit.js").write_text(VISIT_JS)
