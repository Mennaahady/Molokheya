# Social campaign: more of everything (addendum)

Menna asked for all five extras on all three channels (Instagram, TikTok, Facebook), after seeing the
first 23 posts. Nothing posts, schedules or launches; nothing claims a feature that is not live.

Spec: `docs/superpowers/specs/2026-10-23-social-campaign-design.md` (corrected at the end of this work).

## Decisions (rulings, since the ask was "all")

1. **More posts:** weeks 2 to 4 go from 3 to 5 posts a week: a new `hero` (dish of the week, days +9, +16, +23) and a new
   `collage` (days +13, +20, +27) per week. 23 posts become 31 with the two teasers below.
2. **More video:** first 14 posts, then at Menna's request ("mostly reels and tiktoks") every post is a video; a recipe's beats are its cover, numbers and closing card.
   Every kind gets video beats (head, content, end card), not only the sign.
3. **Stories:** a third size `story` (1080 x 1920 with the Instagram safe zones kept clear: top 250, bottom 340) for every post
   and slide. Instagram and Facebook folders get it beside the feed images; the checklist says to add the link sticker.
4. **1.1 teasers:** two `teaser` posts, "coming soon", never a version number or date: World Kitchens (day +14) and
   Log what I ate, Molokheya+ only (day +21). Wording is the English and Arabic Menna approved. The assistant and the
   food camera are never mentioned. Teasers show no dishes (no anime art exists for the 40 world dishes).
5. **A different look:** `hero`, a full-bleed dish with a big price tag, unlike the sticker layouts.
6. All five apply to Instagram, TikTok and Facebook; TikTok keeps vertical stills (no stories) and videos for starred posts.

## Tasks

A. Calendar and kinds (plan.py, campaign.json, tests). B. Copy and rules for the 8 new posts. C. Templates: `hero`, `teaser`,
generic video beats, the `story` size, fit. D. Render and hand-off: story files, 14 videos, review sheet, checklists, README,
spec. E. Fresh final review and fixes.

## Round 2: videos that move (Menna: "they are boring")

The first videos were three still frames with slides between them. They are replaced by real motion graphics:
the story-size post is split into its parts (sign, headline, each sticker, price tag, board row, ticket line, card
figure, footer), each part is captured with a transparent background, and `motion.py` animates them in with pops,
spins, bounces and slides, staggered down the page, with floating stickers, a pulsing logo and footer, and a slow
camera push-in. The video is 8 seconds, silent, 1080 x 1920, built from the story layout so the Reels and TikTok
interface zones stay clear. A recipe video is three scenes (cover, numbers, closing card). The video beats and the
`beat` template parameter go away. Tests: the animation maths, that the end frame equals the still story post, that
frames differ over time, and the usual probe of the finished file.
