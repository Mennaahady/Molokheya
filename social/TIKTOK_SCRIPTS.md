# TikTok scripts

Two shoots, both single-take, both filmable on a phone in one evening.

Numbers here come from `seed/seed_data/meals.json` and `ingredients.json`, not from
memory. Re-derive them before filming if the seed has changed: the whole point of both
videos is a figure a stranger can check.

**Why TikTok, and why these two.** TikTok is 48.8M Egyptian adults, second only to
Facebook and more than double Instagram. The market is saturated with recipe video and
Molokheya will not win that. **Cost per serving is the one thing nobody in this market
publishes**, and these two lead with money and with a number, not with cooking.

House rules apply: no em dashes, "free to start" and never "free", and **never say there
is nothing to install** - the PWA installs to the home screen, so the obvious Arabic hook
for a web app is off limits. Western digits throughout, which is standard Egyptian usage
and what the app itself renders.

---

## All four end the same way, on the waitlist

`call_to_action()` in `render_video.py` is the only place any reel asks for anything:

```
سجل في قائمة الانتظار
90 يوم ملوخية+ مجانا
اضغط اللينك في البايو
```

Shared rather than repeated, because a call to action that says four slightly different
things across four videos is how a small account stops sounding like one voice. The 90 is
read from `waitlistGrantDays` in `firestore_service.dart` at render time, and it is the
same promise `landing/index.html` makes.

**Everything drives to the waitlist while the stores are pending**, not to the live web
app. That is a deliberate trade: a signup is worth less than a user today, but it is
worth more than a user who arrives, finds no Play listing, and leaves.

## They are meant to be fun, not a report

The numbers were always the point; the delivery was not. What changed:

- **Nothing moves in a straight line.** `pop()` springs text in past its size and lets it
  settle, `overshoot()` supplies the curve. Every hero number and punchline uses it.
- **Hooks are questions or setups, not statements.** "بتقول الطعمية بتتخن؟" rather than
  "لو حسبت زيت القلي كله". "مش الفراخ / ولا اللحمة" knocks out the obvious answers before
  the reveal, so ful lands as a punchline instead of a statistic.
- **Each one has a line to repeat.** الطعمية بريئة is worth more than another number at
  the end of a video full of them.

---

## The week promo, in white and gold

**Rendered. `python social/render_video.py --video week`.** 24.6s, no filming.

The first reel in the **white and gold** feed theme rather than the green. Green is for
stories and a launch moment; white is the grid. The palette is imported from
`promo_layouts.THEMES`, not restated, so a reel and a feed card cannot drift.

**Gold never carries text on white.** #F4C542 on white is about 1.7:1 against a 4.5 floor.
So in this reel gold is the slab under 447 and the pill under the offer, with near-black
type on top at roughly 9:1, and every small line that gold cannot carry is #1C7A43.

| beat | |
|---|---|
| 0.0 - 3.4s | أسبوع عشاء لبيت 4 أفراد / **بكام؟** |
| 3.4 - 7.0s | **1181** جنيه في الأسبوع, لو مختارتش وانت بتطبخ |
| 7.0 - 8.4s | ولا |
| 8.4 - 12.4s | **447** on a gold slab, 16 جنيه للفرد في العشاء |
| 12.4 - 16.2s | نفس 7 عشاءات, **فرق 734 جنيه** |
| 16.2 - 19.8s | إحنا بنحسبهالك قبل ما تطبخ / وقائمة التسوق بتتعمل لوحدها |
| 19.8 - 24.6s | Mark and the waitlist |

**Both weeks are seven main dishes at four servings.** The cheap week is the seven
cheapest; the typical week is the seven in the middle of the distribution, which is a
fairer comparison than the seven dearest and is closer to what a household lands on
without thinking about cost.

**The three numbers add up on screen.** Rounding each separately gave 447, 1181 and 735,
and 447 + 735 is 1182: three figures that do not reconcile, in a reel whose whole claim is
that somebody finally did the arithmetic. The gap is taken from the rounded totals.

**Caption**

```
أسبوع عشاء لبيت 4 أفراد: 447 جنيه ولا 1181؟
نفس 7 عشاءات، وفرق 734 جنيه في الأسبوع الواحد.
إحنا بنحسبهالك قبل ما تطبخ، وقائمة التسوق بتتعمل لوحدها.

سجل في قائمة الانتظار وخد 90 يوم ملوخية+ مجانا. اضغط اللينك في البايو.

#ميزانية_البيت #توفير #أكل_مصري #طبخ_مصري #اكلات_اقتصادية #مطبخ_مصري
```

---

## Launch teaser

**Rendered. `python social/render_video.py --video launch`.** 19.4s, no filming.

Brand-led rather than data-led: the mark opens it, a gold rule draws under it, three gold
chips arrive one at a time, then قريبا. Use it as a story, a pinned trailer, or the post
that goes out the day the stores go live.

| beat | |
|---|---|
| 0.0 - 3.6s | The mark, settling in, gold rule drawing out from the centre |
| 3.6 - 7.2s | خطة أكل أسبوعية / على ميزانيتك |
| 7.2 - 12.0s | Chips: 117 أكلة مصرية, تكلفة كل طبق, سعرات وبروتين |
| 12.0 - 15.4s | **قريبا** |
| 15.4 - 20.4s | Mark, **سجل في قائمة الانتظار**, 90 يوم ملوخية+ مجانا, اضغط اللينك |

**The call to action is the waitlist, and the offer is the reason to tap.** "Join our
waitlist" is a chore; "90 days of Molokheya+, free" is a trade. That number is read out of
`waitlistGrantDays` in `firestore_service.dart` at render time, and it is the same promise
`landing/index.html` already makes, so nobody arrives to something different from what the
video said.

**No date on screen, deliberately.** Web is already live, but Play cannot make
28 September: closed testing needs 12 testers opted in continuously for 14 days and is
stalled at 7, which puts production in mid-October at the earliest. A teaser that names a
day the stores then miss is a credibility cost that outlasts the post, and قريبا is true
whatever happens. To put a date on it, set `LAUNCH_DATE` in `render_video.py` and
re-render; it is one line and takes a minute.

**Caption**

```
ملوخية قريبا.
117 أكلة مصرية، بتكلفة كل طبق وسعراته وبروتينه، وخطة أسبوع كاملة على ميزانيتك.

سجل في قائمة الانتظار دلوقتي وخد 90 يوم ملوخية+ مجانا. اضغط اللينك في البايو.

#ملوخية #أكل_مصري #طبخ_مصري #ميزانية_البيت #توفير #مطبخ_مصري #تطبيق
```

---

## 0. The first post: "أرخص بروتين في مصر"

**Rendered. `python social/render_video.py --video protein`.** 25.2s, no filming.

**This is the one to post first, and to pin.** The 117-dishes reel below answers "what is
this app", which is a question nobody has asked yet. This one makes a claim a person can
argue with, pays it off with numbers they can check, and lets Molokheya arrive at the end
as the reason those numbers exist rather than as an announcement.

| beat | |
|---|---|
| 0.0 - 3.2s | أرخص بروتين في مصر / مش اللي في بالك |
| 3.2 - 8.0s | فول مدمس, **25 g protein**, 7.8 جنيه بس |
| 8.0 - 12.2s | **3.2** جرام بروتين في الجنيه الواحد |
| 12.2 - 17.6s | Bars: فول مدمس 3.2, فراخ مشوية 1.8, رز باللحمة 0.8 |
| 17.6 - 21.2s | من 117 أكلة مصرية, **الفول رقم 1** في البروتين بالجنيه |
| 21.2 - 25.2s | Brand mark and the call to action |

**The comparison is picked to be hard on us, not easy.** The chicken row is the *best*
chicken dish in the catalogue, not a weak one. Legume-based dishes are excluded from the
meat row: the first cut put فول باللحمة المفرومة there, which is a ful dish, and so
compared ful to itself.

**Caption**

```
أرخص بروتين في مصر مش اللي في بالك.
فول مدمس: 25 جرام بروتين بـ 7.8 جنيه. يعني 3.2 جرام بروتين في الجنيه.
فراخ مشوية 1.8. رز باللحمة 0.8.
من 117 أكلة مصرية حسبناها، الفول رقم 1.

ملوخية: خطة أكل أسبوعية بالتكلفة. ابدأ مجانا، اللينك في البايو.

#فول #أكل_مصري #بروتين #دايت #ميزانية_البيت #توفير #مطبخ_مصري #تغذية
```

---

## 0. The first post: "117 أكلة مصرية"

**Rendered. `python social/render_video.py --video intro`.** 26.2s, no filming needed.

This is the account's anchor and should be pinned. It introduces Molokheya by
demonstrating the one thing nobody else in the Egyptian market publishes, rather than by
announcing an app. Nobody stops scrolling for "welcome to our app".

No preamble: the first frame is a dish everyone knows and a price nobody publishes. Six
of them, hard-cut, climbing, then the payoff.

| beat | |
|---|---|
| 0.0 - 10.8s | Ticker: فول مدمس 7.8, ملوخية بالزيت 9.7, بامية بالزيت 10.1, طعمية 16.5, محشي ورق عنب 16.7, كشري 20.5 |
| 10.8 - 14.6s | **117 أكلة مصرية**, عرفنا كل واحدة بتكلف كام |
| 14.6 - 18.4s | وكمان السعرات والبروتين لكل طبق |
| 18.4 - 22.2s | وخطة أسبوع كاملة على ميزانيتك |
| 22.2 - 26.2s | Brand mark and the call to action |

The 117 is read from HEAD rather than the working tree, so it cannot claim dishes that are
not in a shipped build. This is the one video whose whole job is to be worth trusting.

**Caption**

```
117 أكلة مصرية، وعرفنا كل واحدة بتكلف كام للطبق.
فول مدمس 7.8 جنيه. طعمية 16.5. كشري 20.5.
وكمان السعرات والبروتين، محسوبة بالمكونات مش بالتخمين.

ملوخية: خطة أكل أسبوعية بالتكلفة. ابدأ مجانا، اللينك في البايو.

#أكل_مصري #طبخ_مصري #ميزانية_البيت #توفير #اكلات_اقتصادية #مطبخ_مصري #كشري #طعمية
```

---

## 1. "الطبق ده بكام؟"

**Dish:** Koshari. Everyone has a price intuition for it, which is what makes the guess
work.

**Verified figures**

| | |
|---|---|
| Cost per serving | **20.5 EGP** |
| Servings per batch | 4 |
| Calories | 717 per serving |
| Protein | 28 g |
| Total time | 60 min (20 prep, 40 cook) |

**Beats**

| Time | Shot | On-screen |
|---|---|---|
| 0-2s | The finished plate, close, no talking yet | `الطبق ده بكام؟` |
| 2-4s | Same shot, hold | `خمّن قبل ما تكمّل` |
| 4-10s | Quick cuts of the ingredients going in | ingredient names as they appear |
| 10-14s | The full pot, then four plates side by side | `الطبخة دي 4 أطباق` |
| 14-18s | Back to one plate | `20.5 جنيه للطبق` |
| 18-22s | You, to camera | `اكتب بكام الكشري عندكم` |

**The one thing that makes or breaks it:** do not name a takeaway price. You do not have
that number and inventing it is the kind of thing people screenshot. Ask instead. The
argument in the comments is the whole engine of this format.

**Caption**

```
كشري البيت طلع 20.5 جنيه للطبق، والطبخة بتعمل 4 أطباق.
حسبناها بالمكونات والأسعار، مش بالتخمين.
اكتب بكام الطبق عندكم؟

ملوخية: خطة أكل أسبوعية بالتكلفة. ابدأ مجانًا، اللينك في البايو.

#كشري #أكل_مصري #طبخ_مصري #توفير #ميزانية_البيت #اكلات_اقتصادية #مطبخ_مصري
```

---

## 2. "الطعمية مش 1304 سعرة"

The strongest one. It is true, it is counterintuitive, and it comes out of Molokheya's own
data work rather than from anyone's opinion.

**The arithmetic, all verified**

| | |
|---|---|
| Oil in the pan | 2 cups = **436 g** |
| Absorbed by the food | 15%, so **65 g** |
| Stays in the pan | **371 g** |
| Counting all the oil | **1304 kcal** per serving |
| Counting only what is eaten | **485 kcal** per serving |
| Difference | 819 kcal, **2.7x** |

Per serving it is also 25.3 g protein, 24.4 g fibre, 16.5 EGP.

**Beats**

| Time | Shot | On-screen |
|---|---|---|
| 0-3s | Ta'meya frying, loud | `لو حسبت الزيت كله، الطعمية 1304 سعرة` |
| 3-5s | Cut to you | `بس ده غلط` |
| 5-9s | The two cups of oil going into the pan | `2 كوب زيت = 436 جرام` |
| 9-14s | The ta'meya lifted out, oil dripping back | `الأكل بياخد 15% بس` |
| 14-18s | The pan, still full of oil | `371 جرام بيفضلوا في الحلة` |
| 18-24s | A finished plate | `485 سعرة للطبق` then `25 جرام بروتين، 24 جرام ألياف` |
| 24-28s | You, to camera | `الطعمية أحسن مما كنت فاكر` |

**Say the 10 to 15 percent as a range if you speak it.** The seed uses 0.15, the upper end.
Absorption varies with temperature, shape and time in the oil, and a stated range is
honest where a single number invites a correction in the comments.

**Caption**

```
الطعمية مش 1304 سعرة.
الرقم ده بيطلع لما تحسب زيت القلي كله، وده اللي بيحصل في أغلب الحسابات.
الأكل بياخد من 10 لـ 15% من الزيت بس، والباقي بيفضل في الحلة.
الطبق الحقيقي: 485 سعرة، 25 جرام بروتين، 24 جرام ألياف.

ملوخية: خطة أكل أسبوعية بالتكلفة. ابدأ مجانًا، اللينك في البايو.

#طعمية #أكل_مصري #سعرات_حرارية #دايت #تغذية #فطار_مصري #مطبخ_مصري
```

---

## Posting

**Post the first one now, not on launch day.** An account with no back catalogue on the
28th converts nobody, and the algorithm needs a few posts before it knows who to show you
to. Two videos, two days apart, is enough to not be cold.

Order: the ta'meya one first. It is an argument rather than a tutorial, and arguments
travel further from a standing start.

**CTA: decided 2026-09-23. Link in bio, pointing at `molokheya-app.com`.**

The web app is live and working, 24 accounts already exist, so "follow along" would be
underselling a thing people can use tonight. Use the apex domain rather than
`molokheyaapp.web.app`: it is the canonical, it is branded, and the landing page it opens
carries the CTA into the app.

**The CTA lives in the caption, never in the on-screen text**, so a video does not go
stale when the Play listing lands and the bio link changes.

The caption line, for both videos:

```
ملوخية: خطة أكل أسبوعية بالتكلفة. ابدأ مجانًا، اللينك في البايو.
```

`ابدأ مجانًا` is "start free", not "it's free". Molokheya+ is paid and the copy has to
keep saying so. And there is no version of this line that says there is nothing to
install, however natural that sounds for a web app: the PWA installs to the home screen.
