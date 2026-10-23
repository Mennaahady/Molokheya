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
REVIEWED = "reviewed.json"
TIKTOK_TAG_BUDGET = 60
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


def content_digest(campaign, dishes):
    """sha256 over everything a hand-off writes besides the pictures (every caption, TikTok cut and
    checklist) and over what each post is: its id, day, kind and dishes. A caption edit, a moved
    post, a shifted dish or a changed catalog price all change it."""
    posts = [[p.id, p.offset, p.kind, list(p.dishes), p.video, p.slides] for p in campaign.posts]
    blob = json.dumps({"posts": posts, "texts": text_files(campaign, dishes)}, sort_keys=True, ensure_ascii=False)
    return hashlib.sha256(blob.encode("utf-8")).hexdigest()


def render_problems(campaign, root, dishes):
    """Posts whose files were not drawn from today's copy, or whose render never finished."""
    manifest = render.load_manifest(root)
    if not manifest:
        return ["no %s in %s: render has not completed here" % (render.MANIFEST, root)]
    out = []
    for post in campaign.posts:
        if post.id not in manifest:
            out.append("%s: its render did not finish; render again" % post.id)
        elif manifest[post.id] != render.source_hash(post, dishes):
            out.append("%s: rendered from different copy than now; render again" % post.id)
    return out


def review_problems(root, dishes, campaign):
    path = Path(root) / REVIEWED
    if not path.exists():
        return ["no review sheet for this render: run review first, and read it"]
    seen = json.loads(path.read_text(encoding="utf-8"))
    out = []
    if seen.get("digest") != digest(root):
        out.append("the review sheet showed digest %s but the render is now %s: run review again"
                   % (str(seen.get("digest"))[:12], digest(root)[:12]))
    if seen.get("content") != content_digest(campaign, dishes):
        out.append("the captions, calendar or figures changed since the review sheet was written: run review again")
    return out


def approve(campaign, root, dishes=None):
    launch = plan.require_launch(campaign)
    dishes = dishes or figures.load_dishes()
    root = Path(root)
    problems = (rules.check_all(campaign, dishes) + file_problems(campaign, root) + render_problems(campaign, root, dishes)
                + review_problems(root, dishes, campaign))
    if problems:
        raise HandoffRefused("not approved, %d problem(s):\n  %s" % (len(problems), "\n  ".join(problems)))
    path = root / APPROVAL
    path.write_text(json.dumps({"launch": launch.isoformat(), "digest": digest(root),
                                "content": content_digest(campaign, dishes),
                                "posts": [p.id for p in campaign.posts]}, indent=2) + "\n", encoding="utf-8")
    return path


def check_approval(campaign, root, dishes):
    launch = plan.require_launch(campaign)
    root = Path(root)
    path = root / APPROVAL
    if not path.exists():
        raise HandoffRefused("nothing to hand off: run approve first (no %s in %s)" % (APPROVAL, root))
    approved = json.loads(path.read_text(encoding="utf-8"))
    if approved.get("launch") != launch.isoformat():
        raise HandoffRefused("the launch date changed from %s (approved) to %s: render and approve again"
                             % (approved.get("launch"), launch.isoformat()))
    problems = file_problems(campaign, root)
    if problems:
        raise HandoffRefused("cannot hand off:\n  %s" % "\n  ".join(problems))
    now = digest(root)
    if now != approved.get("digest"):
        raise HandoffRefused("the render changed after approval (approved digest %s, now %s): review and approve again"
                             % (str(approved.get("digest"))[:12], now[:12]))
    if content_digest(campaign, dishes) != approved.get("content"):
        raise HandoffRefused("the captions, calendar or figures changed after approval: review and approve again")
    problems = render_problems(campaign, root, dishes) + rules.check_all(campaign, dishes)
    if problems:
        raise HandoffRefused("cannot hand off, %d problem(s):\n  %s" % (len(problems), "\n  ".join(problems)))


# --------------------------------------------------------------------- captions ---

def caption_parts(post, lang, dishes):
    """(body, tags) as they are posted. Recipe posts use the recipe caption builder, whose last
    paragraph is its hashtags."""
    if post.kind == "recipe":
        return posts_copy.recipe_caption(post, lang)
    return (posts_copy.render_text(post, lang, "caption", dishes), posts_copy.render_text(post, lang, "tags", dishes))


def full_caption(post, lang, dishes):
    body, tags = caption_parts(post, lang, dishes)
    return body + "\n\n" + tags


def _call_sentence(post, lang):
    return re.split(r"(?<=[.!?؟])\s+", posts_copy.call_text(post, lang).strip())[0]


def _fit_tags(tags, budget):
    kept = []
    for tag in tags.split():
        if len(" ".join(kept + [tag])) > budget:
            break
        kept.append(tag)
    return " ".join(kept)


def tiktok_caption(caption, tags, call=None, limit=TIKTOK_LIMIT):
    """The first paragraph plus the tags in at most `limit` characters. Whole sentences: the ask first
    (so it survives the cut), then the opening sentence, then more in their original order. Tags are
    trimmed to whole hashtags so they cannot crowd the words out. Repeated sentences are dropped."""
    tags = _fit_tags(tags, TIKTOK_TAG_BUDGET)
    budget = limit - len(tags) - 1 if tags else limit
    sentences = []
    for sentence in re.split(r"(?<=[.!?؟])\s+", caption.split("\n\n")[0].strip()):
        if sentence and sentence not in sentences:
            sentences.append(sentence)
    if call and not any(call in sentence for sentence in sentences):
        sentences.append(call)          # the ask lives in a later paragraph (recipe captions): bring it along
    ask = next((i for i, sentence in enumerate(sentences) if call and call in sentence), None)
    order = ([ask] if ask is not None else []) + [0] + list(range(1, len(sentences)))
    chosen = []
    for i in order:
        if i < len(sentences) and i not in chosen:
            trial = sorted(chosen + [i])
            if len(" ".join(sentences[j] for j in trial)) <= budget:
                chosen = trial
    if chosen:
        text = " ".join(sentences[j] for j in chosen)
    elif sentences:
        text = sentences[order[0]][:max(budget, 0)]
        if len(sentences[order[0]]) > budget and " " in text:
            text = text.rsplit(" ", 1)[0]
    else:
        text = ""
    return (text + " " + tags).strip()


# ------------------------------------------------------------------------ files ---

def channel_files(post, lang, root, channel):
    """The files a channel's folder holds for this post, in posting order: the stills (feed and story
    for Instagram and Facebook, vertical for TikTok), then the video of a starred post."""
    formats = ("vertical",) if channel == "tiktok" else ("feed", "story")
    files = [path for fmt in formats for path in post_files(post, lang, root, fmt=fmt)]
    if post.video:
        files.append(Path(root) / post.id / lang / "video.mp4")
    return files


def attach_names(post, lang, channel):
    return [p.name for p in channel_files(post, lang, Path("."), channel)]


def checklist(campaign, post, lang, channel, attach):
    date = plan.post_date(campaign, post).isoformat()
    when = ("%d days before launch" % -post.offset if post.offset < -1 else "the day before launch" if post.offset == -1
            else "launch day" if post.offset == 0 else "day %d after launch" % post.offset)
    kinds = {"instagram": ("feed post", "Reel"), "facebook": ("feed post", "Reel"), "tiktok": ("photo post, slides in order", "video")}[channel]
    lines = ["%s, %s, %s (%s)" % (post.id, CHANNEL_NAMES[channel], LANG_NAMES[lang], post.kind),
             "Post on: %s, %s. Pick your own time." % (date, when), ""]
    if channel == "tiktok" and post.video:
        lines += ["Post this one as a VIDEO:", "  1. video.mp4",
                  "The vertical still in this folder is a spare cover. TikTok cannot mix a video and photos:",
                  "do not mix them in one post."]
    elif channel == "tiktok":
        lines.append("Attach, in this order:")
        for n, name in enumerate(attach, 1):
            lines.append("  %d. %s   (%s)" % (n, name, kinds[0]))
    else:
        page = "waitlist page" if post.phase == "countdown" else "download page"
        stills = [n for n in attach if n.startswith("feed")]
        stories = [n for n in attach if n.startswith("story")]
        lines.append("These are separate posts. Post any or all of them:")
        lines.append("  %s: %s   (caption: caption.txt)" % ("Feed carousel" if len(stills) > 1 else "Feed post", ", ".join(stills)))
        lines.append("  Story: %s   (no caption; add the link sticker, to the %s)" % (", ".join(stories), page))
        if "video.mp4" in attach:
            lines.append("  Reel: video.mp4   (caption: caption.txt)")
    caption_file = "caption-tiktok.txt" if channel == "tiktok" else "caption.txt"
    lines += ["", "Caption: open %s, copy all of it, paste." % caption_file, ""]
    if post.phase == "countdown":
        lines.append("Bio link: the waitlist page (the current landing page) until launch day.")
    elif post.offset == 0:
        lines.append("Bio link: switch it to the new download page BEFORE you post this one.")
    else:
        lines.append("Bio link: the new download page.")
    if post.phase != "countdown":
        lines.append("Stores: the captions name only stores whose link is set in tools/landing_page/stores.json. If you")
        lines.append("set one after approving, render, review and approve again, so the words match the badges.")
    lines.append("")
    return "\n".join(lines)


def text_files(campaign, dishes):
    """{relative path: text} for every caption, TikTok cut and checklist a hand-off writes."""
    out = {}
    for post in campaign.posts:
        for lang in LANGS:
            body, tags = caption_parts(post, lang, dishes)
            for channel in CHANNELS:
                folder = "%s/%s/%s" % (channel, day_folder(post.offset), lang)
                if channel == "tiktok":
                    out[folder + "/caption-tiktok.txt"] = tiktok_caption(body, tags, call=_call_sentence(post, lang)) + "\n"
                else:
                    out[folder + "/caption.txt"] = body + "\n\n" + tags + "\n"
                out[folder + "/checklist.txt"] = checklist(campaign, post, lang, channel, attach_names(post, lang, channel))
    return out


def _safe_destination(dest, root, replace):
    dest = Path(dest)
    if dest.is_symlink() or (dest.exists() and not dest.is_dir()):
        raise HandoffRefused("%s is a file or a link, not a folder; choose another destination" % dest)
    resolved, base = dest.resolve(), Path(root).resolve()
    if resolved == base or base in resolved.parents:
        raise HandoffRefused("%s is inside the render folder %s; its copies would change the digest. Choose a folder outside it" % (dest, root))
    if resolved in base.parents:
        raise HandoffRefused("%s contains the render folder %s; replacing it would delete the render. Choose another folder" % (dest, root))
    if not dest.exists() or not any(dest.iterdir()):
        return
    if not (dest / MARKER).exists():
        raise HandoffRefused("%s exists and was not made by a hand-off; choose another folder or empty it yourself" % dest)
    if not replace:
        raise HandoffRefused("%s already holds a hand-off; pass --replace to rebuild it" % dest)
    shutil.rmtree(dest)


def write(campaign, root, dest, dishes, replace=False):
    """One folder per channel, day and language under `dest`. Returns the folders written."""
    root = Path(root)
    check_approval(campaign, root, dishes)
    _safe_destination(dest, root, replace)
    dest = Path(dest)
    texts = text_files(campaign, dishes)
    dest.mkdir(parents=True, exist_ok=True)
    (dest / MARKER).write_text("made by social/campaign hand-off; safe to replace\n", encoding="utf-8")
    folders = []
    for post in campaign.posts:
        for lang in LANGS:
            for channel in CHANNELS:
                folder = dest / channel / day_folder(post.offset) / lang
                folder.mkdir(parents=True, exist_ok=True)
                for path in channel_files(post, lang, root, channel):
                    shutil.copy2(path, folder / path.name)
                folders.append(folder)
    for rel, text in texts.items():
        (dest / rel).write_text(text, encoding="utf-8")
    return folders
