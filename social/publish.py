#!/usr/bin/env python3
"""Schedule, review and publish Molokheya's Instagram carousels.

The cards and captions already exist: render_cards.py draws four slides per recipe
straight from seed/seed_data, and captions.py writes the post text beside them.
This is the part that carries them to @Molokheya.eg, through Meta's official
Content Publishing API and nothing else. No browser automation, no unofficial
endpoint, no second account: the only account this touches is Molokheya's own.

A post moves through four states and cannot skip one:

    plan     draft      picked, rendered, captioned, given a time
    review   draft      a local HTML sheet with every slide and caption on it
    approve  approved   a human read it and said yes
    publish  posted     the carousel is live, with its permalink recorded

`publish` refuses to touch a draft, and prints what it would do unless it is given
--live. A bot that can publish to the brand account on its own is one bad recipe
away from an apology, so the approval step is the point of the whole file rather
than a formality on the way to it.

    python social/publish.py plan --count 7 --lang ar
    python social/publish.py review
    python social/publish.py approve --all
    python social/publish.py stage
    python social/publish.py publish            # says what it would post
    python social/publish.py publish --live     # posts it

Credentials live in social/.env, which is gitignored. See README.md for how to get
them. Nothing here prints a token, including in an error.
"""

import argparse
import datetime as dt
import html
import json
import os
import random
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import captions
import render_cards

# A Windows console defaults to cp1252, which cannot encode a single Arabic letter,
# so printing a caption preview killed the run before anything was posted. The
# renderer never hit this because it only ever prints meal ids. If the terminal
# still shows boxes, `chcp 65001` fixes the display; nothing here depends on it.
for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")
    except (AttributeError, ValueError):
        pass

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
MEDIA = os.path.join(OUT, "media")
QUEUE = os.path.join(HERE, "queue.json")
ENVFILE = os.path.join(HERE, ".env")

# Meta keeps a version alive for about two years. Bump IG_API_VERSION in .env when
# this one is close to its sunset rather than editing the file.
DEFAULT_API_VERSION = "v23.0"
GRAPH_HOST = "https://graph.facebook.com"

SLIDES = ["1-cover", "2-ingredients", "3-nutrition", "4-cta"]

# One post a day, in the evening. Egyptian phones are busiest after dinner, but
# this is an assumption rather than a measurement: the market study has the
# platform split, not the hour. Replace it from Instagram Insights once the
# account has three or four weeks of its own data, and pass --slots meanwhile.
DEFAULT_SLOTS = ["20:00"]


class Stop(Exception):
    """Something the operator needs to fix, reported without a traceback."""


# ------------------------------------------------------------------- config ---
def load_env():
    """Read social/.env, letting a real environment variable win over the file."""
    if not os.path.exists(ENVFILE):
        return
    with open(ENVFILE, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, _, val = line.partition("=")
            os.environ.setdefault(key.strip(), val.strip().strip('"').strip("'"))


def need(key, hint):
    val = os.environ.get(key, "").strip()
    if not val:
        raise Stop("%s is not set. %s\nPut it in social/.env, see social/README.md." % (key, hint))
    return val


def redact(text):
    """Access tokens turn up in Meta's own error strings. Never let one reach a log."""
    token = os.environ.get("IG_ACCESS_TOKEN", "")
    if token and len(token) > 8:
        text = text.replace(token, token[:4] + "..." + token[-4:])
    return re.sub(r"(access_token=)[^&\s\"']+", r"\1[redacted]", text)


# -------------------------------------------------------------------- graph ---
def graph(path, params=None, method="POST"):
    """One Graph API call. Returns parsed JSON or raises Stop with Meta's message."""
    version = os.environ.get("IG_API_VERSION", DEFAULT_API_VERSION)
    token = need("IG_ACCESS_TOKEN", "A long-lived Instagram access token.")
    params = dict(params or {})
    params["access_token"] = token
    url = "%s/%s/%s" % (GRAPH_HOST, version, path.lstrip("/"))
    data = urllib.parse.urlencode(params).encode()

    if method == "GET":
        req = urllib.request.Request(url + "?" + data.decode(), method="GET")
    else:
        req = urllib.request.Request(url, data=data, method="POST")

    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return json.loads(resp.read().decode())
    except urllib.error.HTTPError as exc:
        body = exc.read().decode(errors="replace")
        try:
            err = json.loads(body)["error"]
            msg = "%s (code %s%s)" % (err.get("message", "?"), err.get("code", "?"),
                                      ", subcode %s" % err["error_subcode"]
                                      if err.get("error_subcode") else "")
        except Exception:
            msg = body[:400]
        raise Stop("Graph API %s %s failed: %s" % (method, path, redact(msg)))
    except urllib.error.URLError as exc:
        raise Stop("could not reach the Graph API: %s" % redact(str(exc.reason)))


def reachable(url):
    """Meta fetches every image itself, so an undeployed URL fails deep in the flow
    with a message that does not say which slide was missing. Check here instead."""
    req = urllib.request.Request(url, method="HEAD")
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status == 200
    except Exception:
        return False


# -------------------------------------------------------------------- queue ---
def read_queue():
    if not os.path.exists(QUEUE):
        return {"version": 1, "account": os.environ.get("IG_USERNAME", "Molokheya.eg"),
                "posts": []}
    with open(QUEUE, encoding="utf-8") as fh:
        return json.load(fh)


def write_queue(q):
    with open(QUEUE, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(q, fh, ensure_ascii=False, indent=2)
        fh.write("\n")


def find(q, post_id):
    for p in q["posts"]:
        if p["id"] == post_id:
            return p
    return None


def slide_dir(post):
    return os.path.join(OUT, post["lang"], post["meal"])


def media_dir(post):
    return os.path.join(MEDIA, post["id"])


# --------------------------------------------------------------------- plan ---
def parse_slots(text):
    slots = []
    for piece in text.split(","):
        piece = piece.strip()
        if not re.fullmatch(r"\d{1,2}:\d{2}", piece):
            raise Stop("slot %r is not HH:MM" % piece)
        h, m = (int(x) for x in piece.split(":"))
        if h > 23 or m > 59:
            raise Stop("slot %r is not a real time" % piece)
        slots.append((h, m))
    return slots


def cmd_plan(args):
    q = read_queue()
    meals, ing_index = render_cards.load()
    by_id = {m["id"]: m for m in meals}

    spoken_for = {p["meal"] for p in q["posts"] if p["status"] != "skipped"}
    held = {m["id"] for m in meals if render_cards.unverified_nutrition(m, ing_index)}
    if held:
        print("nutrition gate holds back %d recipe(s): %s" % (len(held), ", ".join(sorted(held))))

    # Spread across categories the way --week does, so a fortnight does not turn
    # into five desserts in a row, and skip anything already queued or posted.
    buckets = {}
    for m in meals:
        if m["id"] in spoken_for or m["id"] in held:
            continue
        buckets.setdefault(m["category"], []).append(m["id"])
    if not any(buckets.values()):
        raise Stop("every eligible recipe is already queued or posted")

    rnd = random.Random(args.seed)
    chosen = []
    while len(chosen) < args.count and any(buckets.values()):
        for cat in sorted(buckets):
            if buckets[cat] and len(chosen) < args.count:
                chosen.append(buckets[cat].pop(rnd.randrange(len(buckets[cat]))))
    if len(chosen) < args.count:
        print("only %d recipe(s) left to pick from, planning those" % len(chosen))

    slots = parse_slots(args.slots)
    start = (dt.datetime.strptime(args.start, "%Y-%m-%d").date() if args.start
             else dt.date.today() + dt.timedelta(days=1))
    langs = {"ar": ["ar"], "en": ["en"], "alternate": ["ar", "en"]}[args.lang]

    when = []
    day = 0
    while len(when) < len(chosen):
        for h, m in slots:
            if len(when) < len(chosen):
                when.append(dt.datetime.combine(start + dt.timedelta(days=day), dt.time(h, m)))
        day += 1

    added = []
    for i, meal_id in enumerate(chosen):
        lang = langs[i % len(langs)]
        post_id = "%s-%s-%s" % (when[i].strftime("%Y-%m-%d"), meal_id, lang)
        if find(q, post_id):
            continue
        built = captions.build(by_id[meal_id], lang)
        render_cards.render_meal(by_id[meal_id], ing_index, lang, OUT)
        q["posts"].append({
            "id": post_id,
            "meal": meal_id,
            "lang": lang,
            "scheduled": when[i].strftime("%Y-%m-%dT%H:%M"),
            "status": "draft",
            "caption": built["caption"],
            "alt": built["alt"],
            "published": None,
        })
        added.append(q["posts"][-1])

    q["posts"].sort(key=lambda p: p["scheduled"])
    write_queue(q)
    print("planned %d post(s), %d slides rendered" % (len(added), len(added) * 4))
    for p in added:
        print("  %s  %s" % (p["scheduled"].replace("T", " "), p["id"]))
    print("\nnext: python social/publish.py review")


# ------------------------------------------------------------------- review ---
REVIEW_CSS = """
:root { --cream:#FDF8EC; --ink:#1F2421; --green:#1E8449; --green-text:#1C7A43; --gold:#F4C542; }
* { box-sizing: border-box; }
body { margin:0; padding:32px; background:var(--cream); color:var(--ink);
       font-family:"IBM Plex Sans Arabic","Segoe UI",system-ui,sans-serif; }
h1 { color:var(--green-text); margin:0 0 4px; font-size:26px; }
.sub { color:#5c635e; margin:0 0 28px; font-size:14px; }
.post { background:#fff; border:1px solid #e6e0d0; border-radius:14px;
        padding:20px; margin-bottom:22px; }
.head { display:flex; align-items:baseline; gap:12px; flex-wrap:wrap; margin-bottom:14px; }
.when { font-weight:600; color:var(--green-text); }
.pid { font-family:ui-monospace,Consolas,monospace; font-size:12px; color:#6b716c; }
.badge { font-size:11px; font-weight:700; letter-spacing:.06em; text-transform:uppercase;
         padding:3px 9px; border-radius:99px; }
.draft { background:#f1ede0; color:#6b716c; }
.approved { background:#F4C542; color:#4a3b00; }
.posted { background:#1E8449; color:#fff; }
.failed { background:#b3261e; color:#fff; }
.grid { display:grid; grid-template-columns:repeat(4,1fr); gap:10px; margin-bottom:14px; }
.grid img { width:100%; border-radius:8px; border:1px solid #e6e0d0; display:block; }
pre { background:var(--cream); border:1px solid #efe8d6; border-radius:8px;
      padding:14px; white-space:pre-wrap; font-size:14px; line-height:1.7;
      font-family:inherit; margin:0 0 10px; }
pre.rtl { direction:rtl; text-align:right; }
.alt { font-size:12px; color:#6b716c; margin:0 0 10px; }
code { background:#f1ede0; padding:2px 6px; border-radius:5px; font-size:12px; }
"""


def thumb_uri(path, width=460):
    """A slide small enough to embed. Used only by review --inline."""
    import base64
    import io
    from PIL import Image

    img = Image.open(path).convert("RGB")
    img.thumbnail((width, width * 2), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=80)
    return "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()


def cmd_review(args):
    q = read_queue()
    posts = [p for p in q["posts"] if args.all or p["status"] in ("draft", "approved")]
    if not posts:
        raise Stop("nothing to review. Run plan first.")

    rows = []
    for p in posts:
        rel = os.path.relpath(slide_dir(p), OUT).replace("\\", "/")
        # Each thumbnail links to the slide itself: a card has to be read at full
        # size to be reviewed, and an ingredient list is unreadable at a quarter width.
        # --inline embeds the thumbnails instead, which makes the sheet one portable
        # file that survives being sent to someone who does not have the repo.
        if args.inline:
            imgs = "".join('<img src="%s" alt="">'
                           % thumb_uri(os.path.join(slide_dir(p), s + ".png"))
                           for s in SLIDES)
        else:
            imgs = "".join('<a href="%s/%s.png" target="_blank"><img src="%s/%s.png" alt=""></a>'
                           % (rel, s, rel, s) for s in SLIDES)
        rtl = "rtl" if p["lang"] == "ar" else ""
        alt = "<br>".join("slide %d: %s" % (i, html.escape(a))
                          for i, a in enumerate(p["alt"], 1))
        link = ""
        published = p.get("published") or {}
        if published.get("permalink"):
            link = ' <a href="%s">open on Instagram</a>' % html.escape(published["permalink"])
        rows.append(
            '<div class="post"><div class="head">'
            '<span class="when">%s</span>'
            '<span class="badge %s">%s</span>'
            '<span class="pid">%s</span>%s</div>'
            '<div class="grid">%s</div>'
            '<pre class="%s">%s</pre>'
            '<p class="alt">%s</p>'
            '<p class="alt">approve with <code>python social/publish.py approve %s</code></p>'
            '</div>'
            % (html.escape(p["scheduled"].replace("T", " ")), p["status"], p["status"],
               html.escape(p["id"]), link, imgs, rtl,
               html.escape(p["caption"]), alt, html.escape(p["id"])))

    page = ('<!doctype html><html lang="en"><meta charset="utf-8">'
            '<title>Molokheya post review</title><style>%s</style>'
            '<h1>Post review</h1>'
            '<p class="sub">%d post(s) for @%s. Nothing here is live until it is '
            'approved and published.</p>%s</html>'
            % (REVIEW_CSS, len(posts), html.escape(q.get("account", "Molokheya.eg")),
               "".join(rows)))

    path = os.path.join(OUT, "review-inline.html" if args.inline else "review.html")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(page)
    print("review sheet: %s" % path)
    print("open it, read every caption, then approve the ones you want.")


# ------------------------------------------------------------------ approve ---
def cmd_approve(args):
    q = read_queue()
    if args.all:
        targets = [p for p in q["posts"] if p["status"] == "draft"]
    else:
        targets = []
        for pid in args.ids:
            p = find(q, pid)
            if p is None:
                raise Stop("no such post id: %s\nRun status to see the queue." % pid)
            targets.append(p)
    if not targets:
        raise Stop("nothing to approve")

    for p in targets:
        if p["status"] != "draft":
            print("  %s is already %s, left alone" % (p["id"], p["status"]))
            continue
        p["status"] = "approved"
        p["approved_at"] = dt.datetime.now().strftime("%Y-%m-%dT%H:%M")
        print("  approved %s" % p["id"])
    write_queue(q)
    print("\nnext: python social/publish.py stage")


def cmd_unapprove(args):
    q = read_queue()
    for pid in args.ids:
        p = find(q, pid)
        if p is None:
            raise Stop("no such post id: %s" % pid)
        if p["status"] == "posted":
            raise Stop("%s is already live. Take it down in the app, not here." % pid)
        p["status"] = "draft"
        p.pop("approved_at", None)
        print("  back to draft: %s" % pid)
    write_queue(q)


# -------------------------------------------------------------------- stage ---
def cmd_stage(args):
    """Write the JPEGs Meta will fetch.

    The API takes a public URL and only accepts JPEG, so the PNGs the renderer
    produces cannot be handed over as they are. Quality 92 on a 1080x1350 card of
    flat colour and text is visually lossless and keeps each slide well under a
    megabyte, which matters because Meta downloads all four before it will build
    the carousel.
    """
    from PIL import Image

    q = read_queue()
    posts = [p for p in q["posts"] if p["status"] == "approved"]
    if not posts:
        raise Stop("nothing approved to stage")

    count = 0
    for p in posts:
        dest = media_dir(p)
        os.makedirs(dest, exist_ok=True)
        for i, name in enumerate(SLIDES, 1):
            src = os.path.join(slide_dir(p), name + ".png")
            if not os.path.exists(src):
                raise Stop("missing slide %s. Re-render with:\n"
                           "  python social/render_cards.py --meal %s --lang %s"
                           % (src, p["meal"], p["lang"]))
            img = Image.open(src)
            if img.mode != "RGB":
                img = img.convert("RGB")
            img.save(os.path.join(dest, "%d.jpg" % i), "JPEG", quality=92, optimize=True)
            count += 1

    print("staged %d slide(s) for %d post(s) in %s" % (count, len(posts), MEDIA))
    print("\nDeploy them so Meta can fetch them, then publish:")
    print("  npx firebase-tools deploy --only hosting:media")


# ------------------------------------------------------------------ publish ---
def media_url(post, index):
    base = need("MEDIA_BASE_URL", "The public base URL the staged JPEGs deploy to.")
    return "%s/%s/%d.jpg" % (base.rstrip("/"), post["id"], index)


def wait_for_container(container_id, tries=20, delay=3):
    """Meta builds a container asynchronously. Publishing before it is FINISHED
    fails with a message that does not say why, so this waits and reports."""
    code = None
    for _ in range(tries):
        res = graph(container_id, {"fields": "status_code,status"}, method="GET")
        code = res.get("status_code")
        if code == "FINISHED":
            return
        if code in ("ERROR", "EXPIRED"):
            raise Stop("container %s came back %s: %s"
                       % (container_id, code, redact(str(res.get("status", "")))))
        time.sleep(delay)
    raise Stop("container %s was still %s after %d seconds"
               % (container_id, code, tries * delay))


def publish_one(post, ig_id, alt_text=True):
    children = []
    for i in range(1, len(SLIDES) + 1):
        url = media_url(post, i)
        params = {"image_url": url, "is_carousel_item": "true"}
        if alt_text and i <= len(post["alt"]):
            params["alt_text"] = post["alt"][i - 1][:1000]
        try:
            res = graph("%s/media" % ig_id, params)
        except Stop as exc:
            # alt_text landed on image containers in March 2025. If this token's
            # API version predates it, the post is still worth making without it.
            if alt_text and "alt_text" in str(exc):
                print("  alt_text rejected by this API version, posting without it")
                return publish_one(post, ig_id, alt_text=False)
            raise
        children.append(res["id"])
        print("  slide %d container %s" % (i, res["id"]))

    parent = graph("%s/media" % ig_id, {
        "media_type": "CAROUSEL",
        "children": ",".join(children),
        "caption": post["caption"],
    })["id"]
    print("  carousel container %s, waiting for Meta to build it" % parent)
    wait_for_container(parent)

    media_id = graph("%s/media_publish" % ig_id, {"creation_id": parent})["id"]
    info = graph(media_id, {"fields": "permalink,timestamp"}, method="GET")
    return {"media_id": media_id, "container_id": parent,
            "permalink": info.get("permalink"), "at": info.get("timestamp")}


def cmd_publish(args):
    q = read_queue()
    now = dt.datetime.now()
    due = [p for p in q["posts"] if p["status"] == "approved"
           and (args.now or dt.datetime.strptime(p["scheduled"], "%Y-%m-%dT%H:%M") <= now)]
    if args.ids:
        due = [p for p in due if p["id"] in args.ids]

    waiting = [p for p in q["posts"] if p["status"] == "draft"]
    if waiting:
        print("%d post(s) are still drafts and will not be touched." % len(waiting))
    if not due:
        raise Stop("nothing is approved and due. Use --now to publish an approved "
                   "post ahead of its slot.")

    ig_id = need("IG_USER_ID", "The Instagram professional account's numeric id.")

    if not args.live:
        print("DRY RUN. Nothing will be posted. Add --live to publish.\n")
        for p in due:
            print("would post %s at %s" % (p["id"], p["scheduled"].replace("T", " ")))
            for i in range(1, len(SLIDES) + 1):
                url = media_url(p, i)
                print("   %s  %s" % ("ok     " if reachable(url) else "MISSING", url))
            print("   caption: %s" % p["caption"].splitlines()[0])
        print("\nIf any slide says MISSING, stage and deploy before publishing.")
        return

    limit = graph("%s/content_publishing_limit" % ig_id,
                  {"fields": "config,quota_usage"}, method="GET")
    usage = (limit.get("data") or [{}])[0]
    print("publishing quota used in the last 24h: %s" % usage.get("quota_usage", "?"))

    for p in due:
        print("\n%s" % p["id"])
        missing = [i for i in range(1, len(SLIDES) + 1) if not reachable(media_url(p, i))]
        if missing:
            print("  slides %s are not reachable yet, skipped. Deploy them first."
                  % ", ".join(str(i) for i in missing))
            continue
        try:
            p["published"] = publish_one(p, ig_id)
            p["status"] = "posted"
            p.pop("error", None)
            print("  LIVE: %s" % p["published"]["permalink"])
        except Stop as exc:
            p["status"] = "failed"
            p["error"] = str(exc)
            print("  FAILED: %s" % exc)
        write_queue(q)

    posted = [p for p in due if p["status"] == "posted"]
    print("\n%d posted, %d not" % (len(posted), len(due) - len(posted)))


# ------------------------------------------------------------------- status ---
def cmd_status(args):
    q = read_queue()
    if not q["posts"]:
        print("queue is empty. Run plan.")
        return
    counts = {}
    for p in q["posts"]:
        counts[p["status"]] = counts.get(p["status"], 0) + 1
    print("@%s  %s" % (q.get("account", "Molokheya.eg"),
                       "  ".join("%s %d" % (k, v) for k, v in sorted(counts.items()))))
    print()
    for p in q["posts"]:
        line = "  %-9s %s  %-36s" % (p["status"], p["scheduled"].replace("T", " "), p["id"])
        published = p.get("published") or {}
        if published.get("permalink"):
            line += "  " + published["permalink"]
        elif p.get("error"):
            line += "  " + p["error"][:60]
        print(line)


def cmd_doctor(args):
    """Prove the credentials work before a batch depends on them."""
    ig_id = need("IG_USER_ID", "The Instagram professional account's numeric id.")
    me = graph(ig_id, {"fields": "username,name,followers_count,media_count"}, method="GET")
    print("account:   @%s (%s)" % (me.get("username", "?"), me.get("name", "")))
    print("followers: %s, media: %s" % (me.get("followers_count", "?"),
                                        me.get("media_count", "?")))
    limit = graph("%s/content_publishing_limit" % ig_id,
                  {"fields": "config,quota_usage"}, method="GET")
    usage = (limit.get("data") or [{}])[0]
    print("quota:     %s used of %s in 24h"
          % (usage.get("quota_usage", "?"),
             (usage.get("config") or {}).get("quota_total", "?")))
    base = os.environ.get("MEDIA_BASE_URL", "").strip()
    print("media:     %s" % (base or "MEDIA_BASE_URL is not set"))
    if me.get("username", "").lower() != "molokheya.eg":
        print("\nWARNING: this token does not belong to @Molokheya.eg. Check IG_USER_ID.")


# --------------------------------------------------------------------- main ---
def main():
    ap = argparse.ArgumentParser(description="Schedule and publish Molokheya's Instagram posts.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("plan", help="pick recipes, render them and give each a slot")
    p.add_argument("--count", type=int, default=7)
    p.add_argument("--lang", choices=["ar", "en", "alternate"], default="ar")
    p.add_argument("--slots", default=",".join(DEFAULT_SLOTS),
                   help="local times, e.g. 13:00,20:00")
    p.add_argument("--start", help="YYYY-MM-DD, defaults to tomorrow")
    p.add_argument("--seed", type=int, default=None, help="make the pick reproducible")
    p.set_defaults(fn=cmd_plan)

    p = sub.add_parser("review", help="write the HTML sheet to read before approving")
    p.add_argument("--all", action="store_true", help="include posted and failed")
    p.add_argument("--inline", action="store_true",
                   help="embed the slides so the sheet is one portable file")
    p.set_defaults(fn=cmd_review)

    p = sub.add_parser("approve", help="mark drafts as ready to publish")
    p.add_argument("ids", nargs="*")
    p.add_argument("--all", action="store_true")
    p.set_defaults(fn=cmd_approve)

    p = sub.add_parser("unapprove", help="send an approved post back to draft")
    p.add_argument("ids", nargs="+")
    p.set_defaults(fn=cmd_unapprove)

    p = sub.add_parser("stage", help="write the JPEGs Meta will fetch")
    p.set_defaults(fn=cmd_stage)

    p = sub.add_parser("publish", help="post what is approved and due")
    p.add_argument("ids", nargs="*")
    p.add_argument("--live", action="store_true", help="actually post")
    p.add_argument("--now", action="store_true", help="ignore the scheduled time")
    p.set_defaults(fn=cmd_publish)

    sub.add_parser("status", help="show the queue").set_defaults(fn=cmd_status)
    sub.add_parser("doctor", help="check the credentials and quota").set_defaults(fn=cmd_doctor)

    args = ap.parse_args()
    load_env()
    try:
        args.fn(args)
    except Stop as exc:
        sys.exit("\n%s" % exc)


if __name__ == "__main__":
    main()
