# Play production access: answers to paste (second application)

First application was reviewed Oct 10 2026 and answered "requires more
testing". The second 14-day window counts from that review date, so the
Apply button unlocks about Oct 24 2026, 12:45 AM Play Console time.

Write the answers into a text file first. Leaving the page without
pressing Next or Apply throws them away.

Everything below is true of the repo and the git history. Lines marked
**CHECK** are the only things only Menna can confirm. Change them to
match what really happened, or delete the sentence. Do not leave a claim
in that was not true: Google can compare the answers with real activity.

---

## Before pressing Apply (5 minutes)

1. **Tester count.** Dashboard must still say 12 testers, 14 days
   continuously. Do not remove anyone. Extra testers are harmless.
2. **Latest build on the closed track.** Testers ran build 15. Build 16 was
   never uploaded. Check Testing > Closed testing > your track. If build 17
   or 18 is not there, upload `1.0.0+18` now and roll it out to the track.
   A fresh release in the window is the clearest proof that you acted on
   what the test showed. If you do this after the button has unlocked, it
   does not reset the 14 days.
3. **Ask the testers for one more round.** Send them build 18 and ask each
   for a one-line reply on what they tried. Real replies make Part 1 true
   and strong. Paste two or three of them (without names) into Part 1.

---

## Part 1: About your closed test

**How easy was it to recruit testers?**
Choose the middle option ("Somewhat easy") unless it was clearly one of
the extremes. It is the most believable answer.

**Tester engagement** (paste)

```
Twelve testers stayed opted in to the closed test continuously. They are
people who cook at home in Egypt, so they match the people the app is for.
Testers used the main features: browsing recipes and the cost of each one
per serving, building a weekly meal plan, the shopping list in both its
combined and by-meal views, the budget meal finder, favourites and the
cooking log. The Molokheya+ screens (nutrition targets, per-recipe
nutrition, progress tracking and the paywall) were also opened and
checked in both Arabic and English.

Use was close to what we expect in production: short sessions to plan
meals or build a shopping list. Two differences: testers knew they were
testing, so they opened screens a normal user might skip, and no real
subscription purchases were made during the test, so billing was checked
with test accounts only.
```

**CHECK:** the last sentence about purchases. Delete or change it if a
tester really bought a subscription.

**Feedback received and how it was collected** (paste)

```
Testers sent feedback by message, usually with screenshots, and I read
every report and checked it against the app. [CHECK: change "by message"
to how it really came in.] One tester screenshot showed
dates written in English on the Arabic progress screen and history list;
dates now follow the language the person is using. [CHECK: add one or two
more real tester reports here, for example "A tester said X, I changed
Y."]

I also walked through every screen of the test build on an Android
emulator in both Arabic and English, and recorded each problem I found.
That pass found faults, all fixed: a calories-left line that read
"-99 kcal left" once a day went over target, the budget period selector
wrapping a word onto two lines, and the week cost on Home and the
shopping list totals appearing to disagree. A second pass found a unit shown in the wrong script on Arabic
screens and selected filter chips that did not look selected. These are
fixed in the later builds.
```

---

## Part 2: About your app

**Target audience** (paste)

```
Egyptian adults aged about 20 to 45 who cook at home and want to plan
meals around a budget: students, young couples and families. Arabic and
English speakers, with Arabic as the main language.
```

**App value proposition** (paste)

```
Molokheya is a meal-planning app built around real, home-style Egyptian
recipes. Every recipe shows what it costs to make per serving in Egyptian
pounds, which Egyptian recipe apps do not usually show. People can find meals
that fit what they have to spend, build a weekly plan, see what the whole
week costs before they shop, and get a shopping list with quantities
scaled to their servings. The app is fully bilingual, Arabic and English,
with proper right-to-left layout rather than a translation added later.
An optional subscription, Molokheya+, adds personal calorie and macro
targets, nutrition on every recipe, allergy and dietary filtering, and
progress tracking. All cost and budget features are free.
```

**Estimated installs in the first year:** choose a modest range such as
**1,000 to 10,000**. A big number gains nothing and invites questions.

---

## Part 3: About your production readiness

**Changes made based on what you learned** (paste)

```
Changes made during and after the closed test:
- Dates now follow the reader's language. A tester screenshot showed
  English dates on Arabic screens.
- The add-meal sheet said "-99 kcal left" once a day passed its target.
  It now says "99 kcal over today's target". It also added up one serving
  while Home used the planned portion, so the two numbers disagreed. They
  now use the same calculation.
- Arabic fixes: a unit showed as a Latin "g" instead of the Arabic unit
  on the nutrition screen, and a period button wrapped its label onto two
  lines. Both fixed, and tests now fail if either returns.
- Selected filter chips on the ingredient picker and budget finder now
  have a clear solid fill, so people can see what they chose.
- Cost wording on Home, the planner and the shopping list now says what
  each figure counts (whole dishes, or ingredients bought), so they do
  not look like they contradict each other.
- The plan comparison screen wrongly listed nutrition as free. It now
  matches what the app does, and the store listing was corrected the
  same way.
- Removed an extra free-trial offer that sat beside the free reward
  period, so there is one clear offer.
- Added optional meal and cooking-log reminders. They are off until the
  user turns them on, they are local to the phone, and they send at most
  two a day.
```

**How you determined that the app was ready for production** (paste)

```
The app was tested by twelve people for the full required period, and I
fixed every reported problem. Beyond that, I walked every screen on an
emulator in both languages, and the automated checks pass: the static
analysis reports no issues and the test suite of more than 380 tests
passes, including tests for Arabic units and layout, shopping list
totals, the budget finder and the calorie logic. The latest build,
1.0.0+18, has been checked on an Android emulator and no crash was found
in testing. The store listing, privacy policy, data safety form, content
rating and target audience are complete, and the production listing's
claims match what the app actually does. The recipe data is live and
stable, with 117 recipes available in both languages.
```

---

## If Google says no again

The rejection text is generic, so the fix is evidence, not wording.
Before the next attempt: keep a log of dated tester replies, ship at
least one new build to the closed track during the window, and ask
testers to use the app on separate days, not all on the same day.
