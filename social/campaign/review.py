"""The review sheet: every post, in both languages and for every channel, on one local page.

Each post shows its images, the caption it will go out with and the TikTok cut of it, and the
catalog value beside every dish figure so a wrong number is visible without opening the app.
It also shows the digest `approve` will freeze and any rule problems. A local file for you to
read; it is never published.

    python social/campaign/cli.py review
"""

import html
import json
from pathlib import Path

import paths  # noqa: F401

import figures
import handoff
import plan
import rules

STYLE = """
body{font-family:system-ui,sans-serif;margin:24px;background:#faf6ee;color:#142016}
h1{margin:0 0 4px}.meta{color:#4a5a4e;margin:0 0 20px}
.post{border:2px solid #142016;border-radius:14px;padding:16px;margin:0 0 24px;background:#fff}
.post>h2{margin:0 0 4px}.figures{border-collapse:collapse;margin:8px 0 12px}
.figures td,.figures th{border:1px solid #c9bfa6;padding:4px 10px;text-align:start}
.langs{display:grid;grid-template-columns:1fr 1fr;gap:16px}
.lang{border:1px solid #c9bfa6;border-radius:10px;padding:10px}
.shots{display:flex;gap:8px;flex-wrap:wrap}.shots img,.shots video{height:340px;border:1px solid #142016;border-radius:8px}
pre{white-space:pre-wrap;background:#f1ead8;padding:8px;border-radius:8px;font-family:inherit}
.bad{background:#fde4e1;border:2px solid #b3261e;padding:10px;border-radius:10px}
.ok{background:#e3f1e5;border:2px solid #1f8a4c;padding:10px;border-radius:10px}
"""


def _images(post, lang, fmt, root):
    base = "%s/%s/" % (post.id, lang)
    return "".join('<img src="%s" alt="%s %s %s">' % (html.escape(base + path.name), post.id, lang, fmt)
                   for path in handoff.post_files(post, lang, root, fmt=fmt))


def _figures(post, dishes):
    if not post.dishes:
        return ""
    rows = "".join("<tr><td>%s / %s</td><td>%s</td><td>%s</td><td>%d kcal</td></tr>" % (
        html.escape(dishes[i].en), html.escape(dishes[i].ar), figures.price("en", dishes[i].cost),
        figures.price("ar", dishes[i].cost), dishes[i].kcal) for i in post.dishes)
    return '<table class="figures"><tr><th>Dish (catalog)</th><th>Price</th><th>Price AR</th><th>Calories</th></tr>%s</table>' % rows


def _lang_block(post, lang, dishes, root):
    body, tags = handoff.caption_parts(post, lang, dishes)
    tiktok = handoff.tiktok_caption(body, tags, call=handoff._call_sentence(post, lang))
    video = ('<video controls src="%s/%s/video.mp4"></video>' % (post.id, lang)) if post.video else ""
    direction = "rtl" if lang == "ar" else "ltr"
    return ('<div class="lang" data-post="%s" data-lang="%s" dir="%s"><h3>%s</h3>'
            '<p><b>Instagram and Facebook (feed)</b></p><div class="shots">%s%s</div><pre>%s</pre>'
            '<p><b>Instagram and Facebook Stories</b></p><div class="shots">%s</div>'
            '<p><b>TikTok (vertical)</b></p><div class="shots">%s</div><pre>%s</pre></div>'
            % (post.id, lang, direction, "English" if lang == "en" else "Arabic",
               _images(post, lang, "feed", root), video, html.escape(body + "\n\n" + tags), _images(post, lang, "story", root),
               _images(post, lang, "vertical", root), html.escape(tiktok)))


def build(campaign, out_root, dishes):
    launch = plan.require_launch(campaign)
    root = Path(out_root)
    problems = rules.check_all(campaign, dishes) + handoff.file_problems(campaign, root)
    status = ('<div class="bad"><b>%d problem(s)</b><ul>%s</ul></div>' % (len(problems), "".join("<li>%s</li>" % html.escape(p) for p in problems))
              if problems else '<div class="ok">Rules pass and every file is rendered.</div>')
    sections = []
    for post in campaign.posts:
        date = plan.post_date(campaign, post).isoformat()
        sections.append('<section class="post" data-post="%s"><h2>%s <small>%s, %s, %s</small></h2>%s<div class="langs">%s</div></section>'
                        % (post.id, post.id, html.escape(post.kind), handoff.day_folder(post.offset), date, _figures(post, dishes),
                           "".join(_lang_block(post, lang, dishes, root) for lang in handoff.LANGS)))
    page = ('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Campaign review</title><style>%s</style></head><body>'
            '<h1>Campaign review</h1><p class="meta">Launch %s. %d posts. Digest %s (approving freezes this).</p>%s%s</body></html>'
            % (STYLE, launch.isoformat(), len(campaign.posts), handoff.digest(root)[:12], status, "".join(sections)))
    out = root / "review.html"
    out.write_text(page, encoding="utf-8")
    (root / handoff.REVIEWED).write_text(
        json.dumps({"digest": handoff.digest(root), "content": handoff.content_digest(campaign, dishes)}, indent=2) + "\n",
        encoding="utf-8")
    return out
