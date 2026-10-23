"""Approval and hand-off: what you actually post from.

Nothing here posts anything. `approve` freezes a reviewed render (a digest of every image and
video, the launch date, the post ids); `write` copies it into one folder per channel and day,
with the caption and a short checklist beside the files, and only if what is on disk still
matches what was approved. Edit one PNG after approving and the hand-off refuses, naming the
stale digest, so what you post is always what you looked at. No clock times anywhere: you pick
when each one goes out.

    python social/campaign/cli.py approve
    python social/campaign/cli.py handoff
"""

import hashlib
import json
import re
import shutil
from pathlib import Path

import paths  # noqa: F401

import captions
import figures
import plan
import posts_copy
import render
import render_cards
import rules
import templates

CHANNELS = ("instagram", "tiktok", "facebook")
LANGS = ("en", "ar")
TIKTOK_LIMIT = 150
APPROVAL = "approved.json"
MARKER = ".handoff"
CHANNEL_NAMES = {"instagram": "Instagram", "tiktok": "TikTok", "facebook": "Facebook"}
LANG_NAMES = {"en": "English", "ar": "Arabic"}


class HandoffRefused(Exception):
    pass


def day_folder(offset):
    """day-07, day+00, day+01, day+08: sorts in calendar order."""
    return "day%+03d" % offset


def post_files(post, lang, root, fmt=None):
    """Where the render put this post's files. Without `fmt`, every size plus the video."""
    folder = Path(root) / post.id / lang
    formats = (fmt,) if fmt else tuple(templates.SIZES)
    out = [folder / name for f in formats for name in render.png_names(f, post.slides)]
    if not fmt and post.video:
        out.append(folder / "video.mp4")
    return out


def expected_files(campaign, root):
    return [path for post in campaign.posts for lang in LANGS for path in post_files(post, lang, root)]


def digest(root):
    """sha256 over every PNG and MP4 under `root`, by relative path then content, in sorted order."""
    root = Path(root)
    h = hashlib.sha256()
    for path in sorted(p for p in root.rglob("*") if p.is_file() and p.suffix in (".png", ".mp4")):
        h.update(path.relative_to(root).as_posix().encode("utf-8") + b"\0")
        h.update(path.read_bytes() + b"\0")
    return h.hexdigest()


def file_problems(campaign, root):
    return ["%s is missing or empty" % path.relative_to(root).as_posix()
            for path in expected_files(campaign, root) if not path.exists() or path.stat().st_size == 0]


def approve(campaign, root, dishes=None):
    launch = plan.require_launch(campaign)
    dishes = dishes or figures.load_dishes()
    problems = rules.check_all(campaign, dishes) + file_problems(campaign, Path(root))
    if problems:
        raise HandoffRefused("not approved, %d problem(s):\n  %s" % (len(problems), "\n  ".join(problems)))
    path = Path(root) / APPROVAL
    path.write_text(json.dumps({"launch": launch.isoformat(), "digest": digest(root),
                                "posts": [p.id for p in campaign.posts]}, indent=2) + "\n", encoding="utf-8")
    return path


def check_approval(campaign, root):
    launch = plan.require_launch(campaign)
    path = Path(root) / APPROVAL
    if not path.exists():
        raise HandoffRefused("nothing to hand off: run approve first (no %s in %s)" % (APPROVAL, root))
    approved = json.loads(path.read_text(encoding="utf-8"))
    if approved["launch"] != launch.isoformat():
        raise HandoffRefused("the launch date changed from %s (approved) to %s: render and approve again"
                             % (approved["launch"], launch.isoformat()))
    problems = file_problems(campaign, Path(root))
    if problems:
        raise HandoffRefused("cannot hand off:\n  %s" % "\n  ".join(problems))
    now = digest(root)
    if now != approved["digest"]:
        raise HandoffRefused("the render changed after approval (approved digest %s, now %s): review and approve again"
                             % (approved["digest"][:12], now[:12]))


# --------------------------------------------------------------------- captions ---

def caption_parts(post, lang, dishes):
    """(body, tags) as they are posted. Recipe posts use the recipe caption builder, whose last
    paragraph is its hashtags."""
    if post.kind == "recipe":
        meals, _ = render_cards.load()
        meal = next(m for m in meals if m["id"] == post.dishes[0])
        body, _, tags = captions.build(meal, lang)["caption"].rpartition("\n\n")
        return body, tags
    return (posts_copy.render_text(post, lang, "caption", dishes), posts_copy.render_text(post, lang, "tags", dishes))


def full_caption(post, lang, dishes):
    body, tags = caption_parts(post, lang, dishes)
    return body + "\n\n" + tags


def _call_sentence(post, lang):
    calls = posts_copy.WAITLIST_CALL if post.phase == "countdown" else posts_copy.DOWNLOAD_CALL
    return re.split(r"(?<=[.!?؟])\s+", calls[lang].strip())[0]


def tiktok_caption(caption, tags, call=None, limit=TIKTOK_LIMIT):
    """The first paragraph plus the tags in at most `limit` characters. Whole sentences only: the
    opening one, then the ask if there is room, then more in their original order."""
    budget = limit - len(tags) - 1
    sentences = [s for s in re.split(r"(?<=[.!?؟])\s+", caption.split("\n\n")[0].strip()) if s]
    order = [0]
    if call in sentences:
        order.append(sentences.index(call))
    order += [i for i in range(len(sentences)) if i not in order]
    chosen = []
    for i in order:
        trial = sorted(chosen + [i])
        if len(" ".join(sentences[j] for j in trial)) <= budget:
            chosen = trial
    if chosen:
        text = " ".join(sentences[j] for j in chosen)
    else:
        text = (sentences[0] if sentences else "")[:max(budget, 0)]
        text = text.rsplit(" ", 1)[0] if " " in text and len(sentences[0]) > budget else text
    return (text + " " + tags).strip()


# ------------------------------------------------------------------------ files ---

def checklist(campaign, post, lang, channel, attach):
    date = plan.post_date(campaign, post).isoformat()
    when = ("%d days before launch" % -post.offset if post.offset < -1 else "the day before launch" if post.offset == -1
            else "launch day" if post.offset == 0 else "day %d after launch" % post.offset)
    kinds = {"instagram": ("feed post", "Reel"), "facebook": ("feed post", "Reel"), "tiktok": ("photo post, slides in order", "video")}[channel]
    lines = ["%s, %s, %s (%s)" % (post.id, CHANNEL_NAMES[channel], LANG_NAMES[lang], post.kind),
             "Post on: %s, %s. Pick your own time." % (date, when), "", "Attach, in this order:"]
    for n, name in enumerate(attach, 1):
        lines.append("  %d. %s   (%s)" % (n, name, kinds[1] if name.endswith(".mp4") else kinds[0]))
    caption_file = "caption-tiktok.txt" if channel == "tiktok" else "caption.txt"
    lines += ["", "Caption: open %s, copy all of it, paste." % caption_file, ""]
    if post.phase == "countdown":
        lines.append("Bio link: the waitlist page (the current landing page) until launch day.")
    elif post.offset == 0:
        lines.append("Bio link: switch it to the new download page BEFORE you post this one.")
    else:
        lines.append("Bio link: the new download page.")
    lines.append("")
    return "\n".join(lines)


def _safe_destination(dest, replace):
    dest = Path(dest)
    if not dest.exists():
        return
    if not any(dest.iterdir()):
        return
    if not (dest / MARKER).exists():
        raise HandoffRefused("%s exists and was not made by a hand-off; choose another folder or empty it yourself" % dest)
    if not replace:
        raise HandoffRefused("%s already holds a hand-off; pass replace to swap it" % dest)
    shutil.rmtree(dest)


def write(campaign, root, dest, dishes, replace=False):
    """One folder per channel, day and language under `dest`. Returns the folders written."""
    root = Path(root)
    check_approval(campaign, root)
    _safe_destination(dest, replace)
    dest = Path(dest)
    dest.mkdir(parents=True, exist_ok=True)
    (dest / MARKER).write_text("made by social/campaign hand-off; safe to replace\n", encoding="utf-8")
    folders = []
    for post in campaign.posts:
        for lang in LANGS:
            body, tags = caption_parts(post, lang, dishes)
            for channel in CHANNELS:
                folder = dest / channel / day_folder(post.offset) / lang
                folder.mkdir(parents=True, exist_ok=True)
                files = post_files(post, lang, root, fmt="vertical" if channel == "tiktok" else "feed")
                if post.video:
                    files.append(root / post.id / lang / "video.mp4")
                for path in files:
                    shutil.copy2(path, folder / path.name)
                if channel == "tiktok":
                    text = tiktok_caption(body, tags, call=_call_sentence(post, lang))
                    (folder / "caption-tiktok.txt").write_text(text + "\n", encoding="utf-8")
                else:
                    (folder / "caption.txt").write_text(body + "\n\n" + tags + "\n", encoding="utf-8")
                (folder / "checklist.txt").write_text(checklist(campaign, post, lang, channel, [p.name for p in files]), encoding="utf-8")
                folders.append(folder)
    return folders
