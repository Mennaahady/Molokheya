# Social Campaign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the tooling that turns one launch date and one calendar into 23 ready-to-post social posts (countdown, launch week, weeks 2 to 4) in the Shopfront look, in Arabic and English, with a review sheet and a hand-off folder per post.

**Architecture:** A new `social/campaign/` folder. A calendar (`campaign.json`) plus pure Python for dates and dish rotation; copy tables; HTML post templates that load the landing page's own `home.css`; headless Chrome renders them to PNG; ffmpeg stitches the three starred posts into videos; a review sheet, an approval step and a hand-off writer produce one folder per post and channel. Nothing posts, schedules or deploys.

**Tech Stack:** Python 3 `unittest` and Pillow (already required by `social/`), headless Chrome or Edge found the way `tools/ios_screenshots/capture.py` does, ffmpeg. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-10-23-social-campaign-design.md`. The look and every layout class come from the landing page branch: `landing/home.css`, `landing/assets/anime/`, `tools/landing_page/` (`build_data.py`, `stores.json`).

## Global Constraints

- Channels: Instagram, TikTok, Facebook, all posted by hand. No queue, no API, no scheduling, no clock times. The existing `social/publish.py` and `queue.json` are not used or changed.
- Phases and counts: countdown day -7 to -1 (7 posts), launch week day 0 to +6 (7 posts), weeks 2 to 4 at three posts a week (9 posts). 23 posts. Each post exists in Arabic and English, in a 4:5 feed size (1080 x 1350) and a 9:16 vertical size (1080 x 1920). The three starred posts (`cd-07`, `cd-01`, `launch-00`) also get a silent 8 second 1080 x 1920 H.264 video.
- Call to action: before day 0, join the waitlist (90 days of Molokheya+) and nothing about downloading; from day 0, download with the store badges and never the waitlist.
- Brand: three greens, gold, `#FBF6EF` surface, `#122016` dark, IBM Plex Sans Arabic only (bundled in `app/assets/fonts/`, loaded locally, never from the network). No em dashes. "Free to start", never "free" alone. Never "nothing to install". EGP in English and جنيه in Arabic. Western digits.
- No diacritics on drawn Arabic text. Every character must be covered by the font.
- Dishes: only the 11 with art in `social/art/anime/` (served as `landing/assets/anime/<id>.jpg`). They rotate through all 11 before any returns: in the calendar-order list of every dish appearance, any 11 consecutive appearances are different dishes.
- Every figure on a post (price, calories) is read from the catalog at build time, never typed. Dishes held back by `render_cards.unverified_nutrition` cannot appear.
- With no launch date set, plan, render, review, approve and hand-off all refuse.
- Output goes under `social/out/campaign/` (git-ignored). Tests live beside the code as `social/campaign/test_*.py`, run with `python3 -m unittest discover -s social/campaign -p "test_*.py"`.

## Review Focus

1. No launch date, or output changed after approval: every command refuses with a clear message, and hand-off refuses when the rendered files no longer match what was approved (Tasks 1 and 7).
2. Arabic on the images: prices and quantities keep their order (Western digits, a number before its unit in the right place, mixed fractions as decimals as `qty_text` does), no diacritics, no uncovered glyph (Tasks 3 and 4).
3. A figure that drifted, or a dish the nutrition gate holds back, reaching a post: the check fails and names the post and dish (Task 2).
4. Phase rules in both languages: no download or store words before day 0, no waitlist words from day 0 (Task 3).
5. Chrome or ffmpeg missing or failing: a clear message, and a failed render never leaves a half-written file that hand-off would pick up (Tasks 5, 6, 7).

## Rulings the plan makes where the spec was silent

- **Weeks 2 to 4 days:** first, second and third post of each week fall on day +8, +10, +12; +15, +17, +19; +22, +24, +26. The spec's Mon/Wed/Fri cannot be fixed to weekdays before the launch date is known.
- **No pinned dishes.** Dishes are assigned by walking a fixed circle of the 11 in calendar order, each post taking its `dish_count`. The spec's koshari/ful/fattah price trio example cannot hold under the rotation rule, so the price posts show whichever three dishes come up, with their real prices; no post claims "cheapest".
- **Nine post kinds:** `sign`, `prices`, `board`, `ticket`, `card`, `collage`, `dish`, `recipe` (4 slides), `statement`.
- **Module name** `plan.py`, not `calendar.py`, which would shadow the standard library.

## File Structure

| Path | Responsibility |
|---|---|
| `social/campaign/campaign.json` | Launch date, dish circle, the 23 posts |
| `social/campaign/plan.py` | Load the calendar, dates, dish assignment, shape and rotation checks |
| `social/campaign/figures.py` | Dish figures from the catalog, price text, the nutrition gate |
| `social/campaign/copy.py` | Arabic and English text for every post and caption |
| `social/campaign/rules.py` | Copy, phase and figure checks |
| `social/campaign/templates.py`, `posts.css` | HTML for each post kind, language, size and slide |
| `social/campaign/render.py` | Chrome lookup, PNG rendering, video stitching |
| `social/campaign/review.py`, `handoff.py` | Review sheet, approval, per-channel folders |
| `social/campaign/cli.py` | `check`, `render`, `review`, `approve`, `handoff` |
| `social/campaign/README.md` | How to run it, and the launch-day bio-link swap |

---

### Task 1: The calendar

**Files:**
- Create: `social/campaign/campaign.json`, `social/campaign/plan.py`, `social/campaign/test_plan.py`

**Interfaces:**
- Produces: `@dataclass(frozen=True) Post(id: str, phase: str, offset: int, kind: str, dish_count: int, dishes: tuple[str, ...], video: bool, slides: int)` with `phase` one of `countdown`, `launch`, `later`. `@dataclass(frozen=True) Campaign(launch: date | None, circle: tuple[str, ...], posts: tuple[Post, ...])`. `class LaunchDateMissing(Exception)`.
- `load_campaign(path: str = CAMPAIGN_JSON) -> Campaign` (posts sorted by `offset`, `dishes` filled by walking `circle`, wrapping), `post_date(campaign, post) -> date` (raises `LaunchDateMissing`), `days_to_go(post) -> int` (`-offset` for countdown, else 0), `require_launch(campaign) -> date`, `check_shape(campaign) -> list[str]`, `check_rotation(campaign, window: int = 11) -> list[str]`.
- `campaign.json`: `{"launch": null, "circle": [<the 11 ids in this order: koshari, om_ali, molokhia_chicken, fattah, ful_medames, kofta_meshwiya, taameya, mahshi_wara2_enab, hawawshi, bamia_lahma, basbousa>], "posts": [{id, offset, kind, dish_count, video?, slides?}]}`. The 23 posts: `cd-07` (-7, sign, 6, video), `cd-06` (-6, prices, 3), `cd-05` (-5, board, 5), `cd-04` (-4, ticket, 0), `cd-03` (-3, card, 0), `cd-02` (-2, collage, 4), `cd-01` (-1, sign, 0, video), `launch-00` (0, sign, 0, video), `lw-01` (+1, prices, 3), `lw-02` (+2, dish, 1), `lw-03` (+3, board, 5), `lw-04` (+4, ticket, 0), `lw-05` (+5, statement, 0), `lw-06` (+6, statement, 0), then `w2-1`, `w2-2`, `w2-3` at +8, +10, +12 as recipe (1 dish, 4 slides), prices (3), board (5), the same for `w3-*` at +15, +17, +19 and `w4-*` at +22, +24, +26.

- [ ] **Step 1: Write failing tests** in `test_plan.py`: `test_shape` (7 countdown with offsets -7 to -1, 7 launch posts with offsets 0 to +6, 9 later posts, 23 in all, ids unique, `check_shape` returns `[]`); `test_dish_appearances_total_54` (sum of `dish_count` is 54); `test_rotation_holds` (`check_rotation` returns `[]` for the real file); `test_rotation_catches_a_repeat` (a campaign built in the test with a 3-dish circle and a post taking 4 dishes fails with the dish named); `test_dates_follow_the_launch_date` (launch 2026-12-01: `cd-07` is 2026-11-24, `lw-01` is 2026-12-02, `w4-3` is 2026-12-27, and `days_to_go` is 7 for `cd-07`, 1 for `cd-01`, 0 for `launch-00`); `test_no_launch_date_refuses` (`post_date` and `require_launch` raise `LaunchDateMissing` with a message naming `campaign.json`); `test_recipe_posts_have_four_slides_and_one_dish`; `test_starred_posts` (exactly `cd-07`, `cd-01`, `launch-00` have `video`).
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_plan.py"`. Expected: FAIL, `plan` missing.
- [ ] **Step 3: Implement** `plan.py` and `campaign.json` to the interface above. Dish assignment is a single pass over posts in offset order with one running index into the circle.
- [ ] **Step 4: Run** the same command. Expected: all pass.
- [ ] **Step 5: Commit**

```bash
git add social/campaign
git commit -m "Add the campaign calendar with dish rotation"
```

### Task 2: Figures from the catalog

**Files:**
- Create: `social/campaign/figures.py`, `social/campaign/test_figures.py`

**Interfaces:**
- Consumes: `tools/landing_page/build_data.py` (`load_meals()`, `art_ids(anime_dir)`, `planner_rows(meals, ids)`, `ANIME_DIR`); `render_cards.load() -> (meals, ing_index)` and `render_cards.unverified_nutrition(meal, ing_index) -> grams` (import both by adding `social/` and `tools/landing_page/` to `sys.path`).
- Produces: `@dataclass(frozen=True) Dish(id, en, ar, cost, kcal, protein, carbs, fat, tags)`; `load_dishes() -> dict[str, Dish]` (the 11 art dishes); `price(lang: str, cost: int) -> str` (`"21 EGP"` or `"21 جنيه"`); `week_total(dishes) -> int`; `held_back(ids: Iterable[str]) -> list[str]` (ids the gate would hold back); `check_figures(campaign, dishes) -> list[str]`, which fails for any post dish that is missing from `dishes` or held back, naming the post and the dish.

- [ ] **Step 1: Write failing tests:** `test_values_match_the_catalog` (`load_dishes()["koshari"]` has cost 21, kcal 717; `fattah` cost 52; `ful_medames` cost 8); `test_price_text` (`price("en", 21) == "21 EGP"`, `price("ar", 21) == "21 جنيه"`, digits are Western); `test_week_total` (the default landing board of koshari, ful_medames, taameya, om_ali, molokhia_chicken totals 104); `test_held_back_dish_is_caught` (with `render_cards.REVIEWED_FAT_OK` untouched, `held_back(["kahk"])` is `["kahk"]`; a fixture campaign putting `kahk` on a post makes `check_figures` fail naming the post and `kahk`); `test_real_campaign_passes` (`check_figures(load_campaign(), load_dishes()) == []`).
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_figures.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** `figures.py`. `load_dishes` wraps `planner_rows(load_meals(), art_ids(ANIME_DIR))`.
- [ ] **Step 4: Run** the same command. Expected: pass.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Read campaign figures from the catalog"`.

### Task 3: Copy and the rules that police it

**Files:**
- Create: `social/campaign/copy.py`, `social/campaign/rules.py`, `social/campaign/test_rules.py`

**Interfaces:**
- Consumes: `plan.Campaign`, `plan.Post`; `brand.font_path`, `brand.has_arabic`; the font coverage helper `render_cards.check_glyphs` is read for its method, not called.
- Produces: `copy.COPY: dict[str, dict[str, dict[str, str]]]`, `COPY[post_id][lang]` with `head` (the big words, at most 3 lines separated by `\n`), `support` (one sentence), `caption` (at most 600 characters; absent for `recipe` posts, whose caption comes from `captions.build(meal, lang)["caption"]`) and `tags` (hashtags). `lang` is `"ar"` or `"en"`. `copy.STORE_WORDS` and `copy.WAITLIST_WORDS`: lists of English and Arabic words for each side of the phase rule (for example `download`, `App Store`, `Google Play`, `open app`, `تحميل`, `حمّل`, `نزّل` and `waitlist`, `قائمة الانتظار`).
- `rules.check_copy(campaign) -> list[str]` and `rules.check_all(campaign, dishes) -> list[str]` (copy, phase and figure checks together). Each problem string names the post, the language and the rule.

- [ ] **Step 1: Write failing tests** in `test_rules.py`, each with a small fixture that breaks one rule and a pass on the real copy: `test_every_post_has_both_languages_and_every_field`; `test_no_em_dash`; `test_no_diacritics_in_drawn_text` (`head` and `support` only, since captions may carry them; the harakat range U+064B to U+0652); `test_free_only_as_free_to_start` (English text); `test_no_nothing_to_install`; `test_countdown_has_no_store_words_and_launch_on_has_no_waitlist_words` (both languages, `head`, `support`, `caption`); `test_countdown_posts_ask_for_the_waitlist` (every countdown caption mentions the waitlist in both languages); `test_launch_on_posts_ask_to_download` (day 0 caption has a store word); `test_glyphs_are_covered` (every character of drawn Arabic is in IBM Plex Sans Arabic's cmap, read with Pillow's `ImageFont.truetype(font_path()).getmask`/`font.getbbox` or `fontTools` if present, otherwise by drawing and checking the mask is not the .notdef box); `test_caption_length` (at most 600); `test_real_copy_passes` (`check_all(load_campaign(), load_dishes()) == []`).
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_rules.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** `rules.py`, then write `copy.py` for all 23 posts in both languages following the calendar table in the spec. Arabic is Egyptian dialect in the voice of `landing/ar/index.html`; English is plain and short; captions end with the countdown call (waitlist, link in bio) before day 0 and with the download call from day 0. Figures are format placeholders (`{p1}`, `{total}`) filled from the catalog, never typed.
- [ ] **Step 4: Run** the same command. Expected: pass.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Write the campaign copy and the rules that check it"`.

### Task 4: Post templates

**Files:**
- Create: `social/campaign/posts.css`, `social/campaign/templates.py`, `social/campaign/test_templates.py`

**Interfaces:**
- Consumes: `plan.Post`, `copy.COPY`, `figures.Dish`, `figures.price`, `figures.week_total`; `landing/home.css` classes (`.awning`, `.signboard .big/.small`, `.sticker`, `.pic`, `.tagp`, `.board`, `.rows`, `.row`, `.ticket`, `.result`, `.kcal`, `.btn`); `render_cards.L10N`, `render_cards.qty_text(q, unit, t)`, `render_cards.dietary_chips(meal, t)` for recipe slides; `tools/landing_page/stores.json` for badges.
- Produces: `SIZES = {"feed": (1080, 1350), "vertical": (1080, 1920)}`; `build_html(post, lang, fmt, dishes, copy=COPY, slide=0, meals=None, beat=0) -> str`, a full document with `@font-face` rules pointing at the local files in `app/assets/fonts/`, links to `landing/home.css` and `posts.css` as `file://` URLs, images from `landing/assets/anime/<id>.jpg` as `file://` URLs, `<html lang dir>` set per language, and `<body class="f-feed|f-vertical k-<kind>">`. Store badges render only from day 0 and only for URLs set in `stores.json`.

- [ ] **Step 1: Write failing tests** (no Chrome needed): `test_every_kind_builds_in_every_language_and_size` (all 23 posts x 2 languages x 2 sizes, recipe posts x 4 slides, no exception, non-empty); `test_arabic_pages_are_rtl_and_english_ltr`; `test_prices_come_from_the_catalog` (the `prices` post for `cd-06` contains `price(lang, d.cost)` for each of its three dishes and no other price figure); `test_board_total_is_the_sum` (the `cd-05` page contains `week_total` of its dishes); `test_fonts_and_images_are_local_files` (every `file://` URL in a built page points at an existing file, and no `http` URL appears); `test_only_ibm_plex_sans_arabic` (the only `font-family` in `posts.css` and the built pages is IBM Plex Sans Arabic); `test_badges_only_from_day_zero_and_only_when_configured`; `test_recipe_slides_use_the_apps_quantity_formatting` (a recipe page's ingredient line for a half-quantity in Arabic contains the fraction glyph and a mixed quantity such as 1.5 uses a decimal, as `qty_text` returns); `test_no_diacritics_on_the_page` (drawn text); `test_vertical_keeps_the_same_text_as_feed`.
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_templates.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** `build_html` with one builder function per kind and one shared document wrapper; sizes are set by the body class in `posts.css` (`.f-feed { width: 1080px; height: 1350px }`, `.f-vertical { width: 1080px; height: 1920px }`, margin 0, overflow hidden). Reuse landing classes; add only post-specific layout to `posts.css`. Keep the sticker slap animation and the ticker out of posts (stills only). `beat` is 0 for a normal post; for the three starred posts, beats 1 to 3 show the sign alone, the sign with its stickers or badges, and the closing line, so the video has frames to join.
- [ ] **Step 4: Run** the same command. Expected: pass.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Add the post templates in the Shopfront look"`.

### Task 5: Rendering to images

**Files:**
- Create: `social/campaign/render.py`, `social/campaign/test_render.py`

**Interfaces:**
- Consumes: `templates.build_html`, `templates.SIZES`, `plan.Campaign`, `plan.require_launch`.
- Produces: `find_chrome() -> str` (environment variable `CHROME` first, then the candidate paths from `tools/ios_screenshots/capture.py` plus the usual Linux and macOS locations; exits with the same message style as `capture.py` if none); `render_post(post, lang, fmt, out_dir, dishes, chrome=None) -> list[Path]` (one PNG per slide, named `<fmt>.png` or `<fmt>-<n>.png`, written to a temporary name and renamed only on success); `render_all(campaign, out_root, dishes, only=None) -> list[Path]` writing under `<out_root>/<post.id>/<lang>/`. Chrome is run with `--headless=new --hide-scrollbars --force-device-scale-factor=1 --window-size=W,H --virtual-time-budget=4000 --screenshot=<path> file://<html>`.

- [ ] **Step 1: Write failing tests:** `test_render_refuses_without_a_launch_date` (raises `LaunchDateMissing`, no Chrome needed); `test_find_chrome_honours_the_environment_variable`; `test_missing_chrome_gives_a_clear_message` (with `CHROME` pointing nowhere and no candidates, `find_chrome` exits and the message names `CHROME`); `test_a_failed_render_leaves_no_png` (chrome path set to a script that exits 1: no `.png` in the output folder, error raised); and, skipped with a printed reason when no Chrome is found, `test_smoke_renders_sizes` (render `cd-07` and `cd-06` in both languages and sizes: the PNGs exist, are non-empty, and Pillow reports 1080 x 1350 and 1080 x 1920), and `test_a_recipe_post_renders_four_slides`.
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_render.py"` (set `CHROME` to a Chrome or Edge binary for the smoke tests). Expected: FAIL.
- [ ] **Step 3: Implement** `render.py`. HTML is written to a temp file next to the output, rendered, then removed.
- [ ] **Step 4: Run** the same command. Expected: pass; then render `cd-07` and look at the PNG once, in both languages.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Render the campaign posts to images with headless Chrome"`.

### Task 6: Videos

**Files:**
- Modify: `social/campaign/render.py`
- Create: `social/campaign/test_video.py`

**Interfaces:**
- Consumes: `templates.build_html(..., beat=n)` and the Chrome rendering in `render.py`.
- Produces: `render_beat(post, lang, beat: int, out_path: Path, dishes) -> Path` (one vertical PNG for beat 1 to 3), and `build_video(post, lang, out_root, dishes) -> Path` writing `<out_root>/<post.id>/<lang>/video.mp4`: 1080 x 1920, 30 fps, about 8 seconds, silent, H.264, `yuv420p`, `+faststart`. It joins the post's three beat frames with ffmpeg `xfade` slides and crossfades. Raises a clear error if `ffmpeg` is not on the path, and writes to a temporary name renamed on success.

- [ ] **Step 1: Write failing tests:** `test_ffmpeg_missing_gives_a_clear_message`; `test_only_starred_posts_get_a_video` (`build_video` on `cd-06` raises); and, skipped with a printed reason when ffmpeg or Chrome is missing, `test_video_is_1080x1920_h264_about_eight_seconds_and_silent` (read with `ffprobe`: width 1080, height 1920, codec `h264`, duration between 7.5 and 8.5, no audio stream) for `cd-07` in both languages.
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_video.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** `build_video` in `render.py`. The beat frames come from `build_html(..., beat=n)`, not from new templates.
- [ ] **Step 4: Run** the same command. Expected: pass.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Build the three starred posts as videos"`.

### Task 7: Review, approval and hand-off

**Files:**
- Create: `social/campaign/review.py`, `social/campaign/handoff.py`, `social/campaign/cli.py`, `social/campaign/test_handoff.py`

**Interfaces:**
- Consumes: `plan`, `figures`, `copy`, `rules`, `render` (rendered files under `social/out/campaign/`), `captions.build(meal, lang)` for recipe posts.
- Produces: `review.build(campaign, out_root, dishes) -> Path` (a local `review.html` showing every post per channel and language with its images, its caption, and the catalog value beside each figure); `handoff.digest(out_root) -> str` (sha256 over every PNG and MP4 under the render folder, in sorted path order); `handoff.approve(campaign, out_root) -> Path` (writes `approved.json` with the launch date, the digest and the post ids; refuses without a launch date or if `rules.check_all` fails); `handoff.write(campaign, out_root, dest, dishes) -> list[Path]` (one folder per post and channel, `dest/<channel>/day-07/` (offset -7), `day+00`, `day+01`, holding the images or video, `caption.txt` (Instagram and Facebook share one; TikTok gets `caption-tiktok.txt`, the first paragraph plus tags, at most 150 characters), and `checklist.txt`; refuses if `approved.json` is missing, its digest does not match `digest(out_root)`, any expected file is missing or empty, or the launch date changed since approval). `cli.py` commands: `check` (rules and shape, no Chrome), `render [--only ID]`, `review`, `approve`, `handoff`; `--launch YYYY-MM-DD` overrides the date for one run without editing the file.

- [ ] **Step 1: Write failing tests** using a tiny fake render folder (a few small PNGs written by the test): `test_digest_changes_when_a_file_changes`; `test_approve_refuses_without_a_launch_date`; `test_handoff_refuses_before_approval`; `test_handoff_refuses_after_a_file_changes` (approve, change one PNG, hand-off raises naming the stale digest); `test_handoff_refuses_when_a_file_is_missing_or_empty`; `test_handoff_refuses_when_the_launch_date_changed`; `test_folder_layout_and_names` (`instagram`, `tiktok`, `facebook`; folders `day-07`, `day+00`, `day+01`; `caption.txt`, `caption-tiktok.txt`, `checklist.txt`); `test_tiktok_caption_is_short`; `test_tiktok_gets_vertical_stills_and_a_video_only_for_starred_posts` (every TikTok folder holds the vertical images, only the three starred posts also hold `video.mp4`; Instagram and Facebook folders hold the feed images and the same video for starred posts); `test_no_clock_times_anywhere` (no `HH:MM` in any written text); `test_review_sheet_lists_all_23_posts_and_both_languages`; `test_cli_check_runs_without_chrome`.
- [ ] **Step 2: Run** `python3 -m unittest discover -s social/campaign -p "test_handoff.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** the three modules. The checklist text per channel is short: the file names to attach, the caption to paste, the reminder that the bio link is the waitlist before day 0 and the download page from day 0.
- [ ] **Step 4: Run** the full suite `python3 -m unittest discover -s social/campaign -p "test_*.py"`, then with a throwaway launch date run `cli.py check`, `render`, `review`, `approve`, `handoff` end to end and open `review.html`. Expected: all pass, 23 posts reviewed.
- [ ] **Step 5: Commit** `git add social/campaign && git commit -m "Add the review sheet, approval and per-channel hand-off"`.

### Task 8: Docs and spec corrections

**Files:**
- Create: `social/campaign/README.md`
- Modify: `docs/superpowers/specs/2026-10-23-social-campaign-design.md`, `.gitignore`

- [ ] **Step 1: Write `README.md`:** one-time setup (Chrome or Edge, ffmpeg, `CHROME` variable), the five commands in order, what each refuses, the folder layout, the bio-link swap on launch day (waitlist page before day 0, the new page on day 0, changed by hand on each platform), and that nothing here posts.
- [ ] **Step 2: Correct the spec** to match the rulings: weeks 2 to 4 days (+8, +10, +12 and so on instead of Mon/Wed/Fri), no pinned dishes (replace the koshari/ful/fattah example and the "cheapest dinners" line), and the nine post kinds.
- [ ] **Step 3: Confirm `.gitignore`** covers `social/out/` (the README says it does; if not add `social/out/campaign/`).
- [ ] **Step 4: Run** the full suite and `python3 social/campaign/cli.py check`. Expected: all pass.
- [ ] **Step 5: Commit** `git add social/campaign/README.md docs/superpowers/specs/2026-10-23-social-campaign-design.md .gitignore && git commit -m "Document the campaign tooling and correct the spec"`.
