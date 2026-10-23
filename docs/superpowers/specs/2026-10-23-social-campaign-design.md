# Social campaign: the countdown and the first month, in the Shopfront look

Status: **approved, built, not run.** The shape was agreed in chat on 2026-10-23
(channels, length, call to action, approach, the three design sections), then
changed on Menna's notes: all posting manual, no times, dishes rotate through all 11.
The tooling is in `social/campaign/` (see its README). Menna then asked for more of everything on all three
channels; `docs/superpowers/plans/2026-10-23-social-campaign-more.md` records it: 33 posts, 14 videos, a story size,
two "coming soon" teasers and a full-bleed hero look. Nothing is scheduled or posted,
and the launch date is unset, so every command except `check` refuses until it is given.
This spec was corrected after the build to match what was built: weeks 2 to 4 run on
fixed days, no dish is pinned to a post idea, and there are eleven post kinds.

## Goal

Run a one-week countdown to launch and a month of posts after it, on Instagram,
TikTok and Facebook, in the new Shopfront look so the feed matches the new
landing page exactly. Arabic first, English alongside. 33 posts: 7 for the
countdown, then 26 from launch day through the first month.

## Decisions

1. **Channels:** Instagram, TikTok and Facebook, all posted by hand for now.
   Every post on every channel gets the same ready-to-post folder (the images or
   video, the caption, a short checklist). There is no queue, no scheduling and no
   posting time: Menna picks when each one goes out. The existing Instagram
   pipeline (`social/publish.py`, `queue.json`) is not used.
2. **Three phases.** Countdown (day -7 to -1), launch week (day 0 to +6), then
   weeks 2 to 4 at five posts a week (plus two 1.1 teasers).
3. **Call to action changes once, on launch day.**
   - Countdown: join the waitlist on the current page for the 90 days of
     Molokheya+. The old page stays up until launch.
   - From launch day: download, with the store badges. The waitlist is never
     mentioned again. The new landing page has no waitlist.
4. **Approach: HTML templates in the Shopfront look, rendered to images.** Each
   post is a small page that loads the landing page's own `landing/home.css`, so
   the sign, awning, stickers, shadows and anime plates are the real ones. Chosen
   over redrawing the look in the Pillow card renderers (an approximation, and
   Arabic would have to be shaped by hand) and over a hybrid (two looks in one
   feed).
5. **Brand:** the landing page's rules apply unchanged. Three greens, gold,
   `#FBF6EF` surface, `#122016` dark, IBM Plex Sans Arabic only. No em dashes,
   "free to start" never "free", never "nothing to install", EGP in English and
   جنيه in Arabic, Western digits.
6. **Anime dish art is in.** The old `render_video.py` note that "there is no
   food in any of them" predates commit `57b4159` and is superseded: the anime
   dishes are the approved art.
7. **Everything is date-driven.** One launch-date setting moves every date and
   every "N days to go". With no date set the tool refuses to plan, render or
   hand anything off.
8. **Nothing posts on its own.** All posting is manual. This spec never posts,
   schedules or deploys.
9. **Dishes rotate through all 11 before any comes back.** The 11 anime dishes are
   the only dish art. Posts use them in a fixed circle: each post takes the next
   dishes in the circle (a group post takes several), so no dish reappears until
   the other ten have appeared. Over the whole calendar each dish shows up about
   five times, spread several posts apart. No post idea pins a dish: the circle
   decides, so the rule holds by construction, and a test proves it.

## The calendar

Day 0 is launch day. Every post has an Arabic and an English version, a 4:5 feed
size (1080 x 1350) and a 9:16 vertical size (1080 x 1920). A star marks a post
that also gets a short video (14 of the 33). Every post is one of eleven kinds: `sign`, `prices`,
`board`, `ticket`, `card`, `collage`, `dish`, `recipe` (four slides), `statement`, `hero` (full-bleed dish) and `teaser`
("coming soon"). Every post also has a story version, and the starred ones a video.
Dishes are dealt from the circle in calendar order, so none is named here.

| Id | Day | Kind | What is on it |
|---|---|---|---|
| cd-07 ★ | -7 | sign | A week to go: the gold-framed sign, "Your week of meals, sorted", six feature stickers on six dishes |
| cd-06 ★ | -6 | prices | "What does a meal cost?": three plates with price stickers |
| cd-05 ★ | -5 | board | "Your week, on one board": five meals and the week's total in EGP |
| cd-04 ★ | -4 | ticket | "One shopping list, made for you": an example list in the ticket style |
| cd-03 ★ | -3 | card | "Your numbers, worked out": the Molokheya card with calories and macros, marked Molokheya+ |
| cd-02 ★ | -2 | collage | "The food you grew up eating": four plates |
| cd-01 ★ | -1 | sign | "Tomorrow.": the sign again, last call for the waitlist |
| launch-00 ★ | 0 | sign | "It's here.": store badges instead of the waitlist ask |
| lw-01 ★ | +1 | prices | "Three meals, three prices" |
| lw-02 | +2 | dish | One dish with its price |
| lw-03 ★ | +3 | board | "Your week for N EGP": five meals and the total |
| lw-04 ★ | +4 | ticket | "Plan. List. Shop.": how it works, as three steps |
| lw-05 | +5 | statement | "Free to start. Molokheya+ is optional." |
| lw-06 | +6 | statement | "Thank you for your first week." |
| w2-4, w3-4, w4-4 ★ | +9, +16, +23 | hero | Dish of the week: the plate edge to edge, price on a gold tag |
| w2-5, w3-5, w4-5 | +13, +20, +27 | collage | Four plates to try |
| t-bot | +11 | teaser | "Ask Molokheya, coming soon": where is it, how do I; plan and calories with Molokheya+ (wording drafted, not yet approved) |
| t-photo | +18 | teaser | "Snap your plate, coming soon": the dish is found in our catalog, you confirm the portion, you see our calories (wording drafted, not yet approved; never calories counted from a photo) |
| t-world | +14 | teaser | "World Kitchens, coming soon": 40 dishes from Italy, Mexico, Asia and Lebanon (approved wording) |
| t-log | +21 | teaser | "Log what you ate", Molokheya+ only, coming soon (approved wording) |
| w2-1, w3-1, w4-1 | +8, +15, +22 | recipe | Recipe of the week: cover, ingredients, nutrition, cost; the cooking steps stay out, as today |
| w2-2, w3-2, w4-2 | +10, +17, +24 | prices | Three dishes at three prices |
| w2-3, w3-3, w4-3 | +12, +19, +26 | board | A board of meals with the total |

The weeks-2-to-4 days are offsets from launch rather than weekdays, because the launch
weekday is not known yet; they keep a gap of one or two days between posts.

Captions: Egyptian dialect for Arabic with English alongside, in the voice of the
current Arabic site. Instagram and Facebook share a caption and hashtags; TikTok
gets a shorter one.

## Parts

All new code lives in `social/campaign/`, separate from the current pipeline.

- `campaign.json`: the launch date and every post (id, day offset, kind, how many
  dishes, video, slides). The order of the dish circle is fixed here so it can be
  read and argued with. It holds no posting times.
- `plan.py` and `figures.py`: the calendar and the catalog figures (see below).
- `posts_copy.py`: all Arabic and English text, in two tables, with the head,
  support, caption and hashtag fields apart from what is drawn. (Named so it does not
  shadow Python's `copy`.) Placeholders are filled from the catalog.
- `rules.py`: the guardrails below, as code.
- `templates.py` and `posts.css`: the post layouts, one builder per kind. Posts link
  `landing/home.css` for the look and add only what a post needs.
- `render.py`: finds Chrome or Edge the way `tools/ios_screenshots/capture.py`
  does, renders each post, language and size to PNG under
  `social/out/campaign/<id>/<lang>/`, measures that every post fits its canvas, and stitches the starred posts into 8 second
  silent H.264 videos with ffmpeg, as `render_video.py` does. Video transitions
  are slides and crossfades in this version; the landing page's sticker-slap
  animation is not carried into video.
- `review.py`: a local HTML sheet of every post per channel with its caption and
  the catalog values beside each figure, in the style of `publish.py review`.
- `handoff.py` and `cli.py`: after you approve the review sheet (a digest of every
  image and video is frozen), writes one folder per post, channel (Instagram, TikTok,
  Facebook) and language holding the images or video, the caption text and a posting
  checklist, named by the post's day relative to launch (`day-07`, `day+01`) so you
  can see what goes out when. It refuses if anything changed since approval. It
  touches no API and no queue.
- Dishes, prices, calories and allergen tags come from the landing page's
  generator (`tools/landing_page/build_data.py`), so a post cannot disagree with
  the app or the site. The existing nutrition gate stays on: dishes held back by
  `render_cards.py`, such as `kahk` and `ghorayebah`, cannot appear.

## Guardrails (tests that run before anything is rendered)

- Every price and calorie figure on a post equals the catalog value.
- No post dated before day 0 carries a store badge, "download" or "open app". No
  post from day 0 mentions the waitlist.
- A store badge is built only if its URL is set in `tools/landing_page/stores.json`,
  the file the landing launch gate already uses.
- No diacritics on drawn Arabic (they collide with the letters), every character
  covered by IBM Plex Sans Arabic, no em dashes, "free" only as "free to start".
- The 90 days of Molokheya+ is a reward for joining the waitlist only: no post from launch day on mentions it.
- Captions and footers name only stores whose URL is set in `stores.json`; with none set they say "Download Molokheya" and name no store.
- Every post has an Arabic and an English version of every line.
- Dish rotation: in the calendar-order list of every dish appearance, any 11
  consecutive appearances are all different dishes.
- With no launch date set, planning, rendering and the handoff all refuse.

## Behaviour details

- **Times:** none. Menna chooses when each post goes out. Folders are labelled by
  day relative to launch, not by clock time.
- **TikTok:** the 14 starred posts are videos. The other days go up as
  photo-mode posts from the vertical stills.
- **Failure:** missing Chrome or ffmpeg stops with a message. A render never half
  succeeds silently.
- **Videos** are silent, 1080 x 1920, about 8 seconds. Sound is picked inside
  TikTok, as `render_video.py` already does.
- **Bio link:** during the countdown it points to the current page's waitlist. On
  launch day someone changes it to the new page. That is a manual step on each
  platform and is in the launch checklist.

## Testing

- Unit tests on the calendar: the launch date drives every date; the phases come
  to exactly 7 countdown, 7 launch-week and 19 weeks 2 to 4 posts (no two on the same day).
- Unit tests on the guardrails above, including a fixture that breaks each rule.
- A smoke test renders every template in both languages and both sizes and checks
  the image dimensions.
- A contact sheet of all 33 posts for a human look before anything is approved.

## Open questions

1. **Launch date.** Not set. Nothing can be scheduled until it is.
2. **Anime art covers 11 dishes.** Decided: use them, rotating through all 11
   before any returns (decision 9). More art would mean fewer repeats and uses
   Superdesign credits; not needed to proceed.
3. **Hashtags and captions** need a native read, as the landing page copy did.
4. **Accounts.** Instagram is `@Molokheya.eg`. The TikTok and Facebook accounts
   and who posts to them are not recorded in the repo.

## Not in this change

Posting or scheduling automation of any kind, including the existing Instagram
API queue. Paid ads, influencer or creator outreach, WhatsApp Status as a
channel, filmed footage, and animated sticker video. Recipe art for the other 84
dishes.

## Depends on

The landing page branch (`landing/home.css`, `landing/assets/anime/`,
`tools/landing_page/`), approved but not launched. Rendering reads those files
from the repo, so it does not depend on what is deployed.
