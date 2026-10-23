# Social campaign tooling

The countdown and the first month after launch, in the Shopfront look: 33 posts, each in
Arabic and English, in a feed size (1080 x 1350), a vertical size (1080 x 1920) and a story size
(1080 x 1920 with the Instagram and Facebook interface zones kept clear). Fourteen starred posts
(all seven countdown posts, `launch-00`, `lw-01`, `lw-03`, `lw-04` and the three dish-of-the-week
heroes) also get an 8 second silent video. Four teaser posts (days +11, +14, +18, +21: Ask Molokheya, World Kitchens, Snap your plate, Log what you ate) say a
feature is "coming soon", with no version and no date.

**Nothing here posts, schedules or publishes.** It writes files into `social/out/`, which
git ignores. You post by hand and choose every time. The older Instagram pipeline
(`social/publish.py`, `queue.json`) is not used.

The design is in `docs/superpowers/specs/2026-10-23-social-campaign-design.md`.

## One-time setup

- Python packages: `pip install -r social/requirements.txt`
- Chrome or Edge. It is found by itself on Windows, macOS and Linux; if yours is somewhere
  else, set `CHROME` to its path (`CHROME=/path/to/chrome`).
- `ffmpeg` on the PATH, for the 14 videos only (`ffprobe` too, if you run the tests).

## The launch date

`campaign.json` has `"launch": null`. Until you set it (`"launch": "2026-12-01"`), every
command except `check` refuses, because a countdown with no date is a countdown to nowhere.
`--launch YYYY-MM-DD` overrides the date for one run without editing the file.

## The five commands, in order

Run from the repo root.

| Command | What it does | What it refuses |
|---|---|---|
| `python social/campaign/cli.py check` | Copy, figure, rotation and shape rules. No Chrome, no date needed. Exit 1 if anything is wrong. | n/a |
| `python social/campaign/cli.py render [--only cd-07 ...]` | Runs the rules, then every post, language and size (feed, vertical, story) to PNG and the 14 videos, under `social/out/campaign/<id>/<lang>/`. A post is listed in `manifest.json` only when all its files are done. | No launch date, a rule failing, no Chrome, no ffmpeg (checked before the first shot). A failed shot leaves no half file. |
| `python social/campaign/cli.py review` | Writes `social/out/campaign/review.html`: every post per channel and language with its caption and the catalog value beside each figure. Open it and read all of it. | No launch date. |
| `python social/campaign/cli.py approve` | Freezes what you reviewed: the launch date, a digest of every image and video, a digest of every caption, checklist and the calendar, in `approved.json`. | No launch date, any rule failing, any file missing or empty, a post rendered from older copy than now, or no review sheet for exactly this render and these captions. |
| `python social/campaign/cli.py handoff [--dest DIR] [--replace]` | Copies the approved render into `social/out/handoff/` (or `--dest`). | Not approved; any image, caption, checklist, day, dish or catalog price changed since approval; a changed launch date; a rule failing now; a destination that is a file, inside the render folder, or a folder it did not make. |

Change anything (copy, a template, the date, a catalog price) and you render, review and approve
again. That is the point: what you post is what you looked at, words and pictures both.
`--replace` deletes and rebuilds a hand-off this tool made earlier, including anything you saved in it.

## What comes out

```
social/out/handoff/<channel>/<day>/<lang>/
    feed.png | feed-1.png ... feed-4.png      Instagram and Facebook (feed size)
    story.png | story-1.png ...               Instagram and Facebook Stories (add the link sticker)
    vertical.png | vertical-1.png ...         TikTok (vertical, photo mode)
    video.mp4                                 the 14 starred posts (a Reel, and TikTok posts it as a video)
    caption.txt                               Instagram and Facebook share one, with the tags
    caption-tiktok.txt                        TikTok: at most 150 characters, with the tags
    checklist.txt                             the files to attach, the caption, the bio link
```

`<channel>` is `instagram`, `tiktok` or `facebook`. `<day>` is the day relative to launch:
`day-07` to `day-01` for the countdown, `day+00` for launch day, then `day+01` ... `day+06`,
and for weeks 2 to 4 `day+08`, `day+10`, `day+12`, `day+15` and so on. No folder, file or
caption holds a clock time.

## Launch day: swap the bio link by hand

The call to action changes once:

- `day-07` to `day-01`: every caption asks for the **waitlist**. The bio link on Instagram,
  TikTok and Facebook is the current page's waitlist.
- `day+00`: the post carries the store badges and the caption names the stores, both only for
  stores whose URL is set in `tools/landing_page/stores.json`. Both are unset until the listings are
  live, so until then the words say "Download Molokheya" and name no store. Set a URL and the captions
  and badges name it, and you render, review and approve again. Change the bio link to the **new
  landing page** on each platform *before* you post it. That is a manual step on each platform.
- `day+01` onward: download only. The waitlist is never mentioned again.
- The 90 days of Molokheya+ is for the waitlist only: `check` fails any post from launch day on that mentions it.
- The four teaser posts (`t-bot`, `t-world`, `t-photo`, `t-log`) say "coming soon" and nothing else about timing;
  `check` fails a teaser that names a version or a date. The assistant may be named only in `t-bot` and the camera
  only in `t-photo`; no post may say calories are counted from a photo (the camera finds the dish in our catalog and
  shows the calories we computed for it).

## How it is put together

| File | Job |
|---|---|
| `campaign.json` | The launch date, the circle of 11 dishes and the 33 posts |
| `plan.py` | Loads the calendar, deals the dishes out by walking the circle, checks shape and rotation |
| `figures.py` | Prices, calories and the nutrition gate from the catalog, so a post cannot disagree with the app |
| `posts_copy.py` | All Arabic and English text; placeholders are filled from the catalog |
| `rules.py` | The checks `check` runs and `approve` insists on |
| `templates.py`, `posts.css` | The post layouts, on the landing page's own `landing/home.css` |
| `render.py` | Chrome shots, the layout-fit measurement and the videos |
| `review.py`, `handoff.py`, `cli.py` | The review sheet, approval and hand-off, and the command line |

Tests: `python3 -m unittest discover -s social/campaign -p "test_*.py"` (about two minutes;
the render, fit and video tests skip with a reason if Chrome or ffmpeg is missing).
