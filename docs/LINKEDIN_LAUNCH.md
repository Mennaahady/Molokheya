# LinkedIn launch kit

Drafts for the Molokheya company page, the launch post, follow-up posts, and a one-week
launch plan across LinkedIn, Instagram and TikTok.

**LinkedIn is the small channel, not the main one.** Molokheya's users are Egyptian home
cooks, and they are on Facebook, TikTok, Instagram and WhatsApp. LinkedIn is for
credibility, the founder story, partners (grocers, food brands, nutritionists), hiring and
early supporters. Budget about 30 minutes a week for it and no ad spend.

House rules applied throughout (same as `docs/APP_STORE_LISTING.md`): no em dashes,
"free to start" rather than "free", never a claim that there is nothing to install, and
cost per serving in front.

**Before posting, check these:**

- [ ] The week figures (447 vs 1181 EGP, 734 difference) come from `social/TIKTOK_SCRIPTS.md`.
      The seed data has changed since (chicken, fish and duck portions were corrected), so
      re-derive them before quoting them anywhere.
- [ ] Replace anything in `[square brackets]`.
- [ ] Decide which launch post applies: **A** while the stores are pending and the waitlist
      is the call to action, **B** once the app is live on a store.

---

## 1. Company page

Create it from your personal profile: **Me > For Business > Create a Company Page > Company**.
The page needs a name, a LinkedIn URL slug, and the website.

| Field | Value |
|---|---|
| Name | Molokheya |
| URL slug | `linkedin.com/company/molokheya` (take it now, even if the page stays quiet) |
| Website | `https://molokheya-app.com/` |
| Industry | Software Development (or Mobile Computing Software Products) |
| Company size | 1 employee (or 2 to 10) |
| Type | Privately held, or Self-employed if LinkedIn offers it |
| Location | Cairo, Egypt |
| Logo | The app icon, `landing/assets/icon.png` |
| Cover banner | 1128 x 191. Primary green `#1E8449`, the plate and one dish from `social/art`, the tagline in cream. No gold type on white. |
| Button | Visit website (swap to Download once a store listing is live) |

### Tagline (120 character limit)

```
Plan a week of Egyptian meals and see what each dish costs per serving, before you shop.
```

Arabic alternative, if you want the page to lead in Arabic:

```
خطة أسبوع من الأكل المصري، وتكلفة كل طبق قبل ما تنزلي تشتري.
```

### About (2,000 character limit; the first 2 lines show before "see more")

```
Molokheya plans a week of real Egyptian home cooking and tells you what it costs, per serving, in Egyptian pounds, before you go shopping.

Koshari, mahshi, bamia, molokheya itself. The food we grew up eating, with no AI-generated recipes. Every dish carries its cost per serving, the week adds up for you, and your plan turns into one shopping list.

Free to start:
- Browse the full catalogue of Egyptian recipes
- Build a weekly plan, day by day
- Get one shopping list from the plan
- See the price per serving on every dish
- Keep a log of what you actually cooked

Molokheya+ is the optional upgrade: nutrition targets built from your age, weight and goal, a weekly plan generated for you, allergy and dietary filtering, ingredient substitutions, and weight logging.

Bilingual in Arabic and English, right to left included.

Join the waitlist at molokheya-app.com and get 90 days of Molokheya+ on your account when we open.
```

### Specialties / hashtags to add on the page

`#MealPlanning` `#EgyptianFood` `#FoodTech` `#Egypt` `#Flutter`

---

## 2. Launch post (post from your personal profile, not the page)

Personal posts reach far more people than a new company page. Post from your profile, then
share it to the company page.

Post in the morning on a Tuesday to Thursday. Put the link in the **first comment**, not in
the post body, because LinkedIn shows posts with outside links to fewer people.

### A. Waitlist version (stores still pending)

```
Every evening, the same question in my house: what are we cooking tonight?

And a quieter one right behind it: what is this going to cost?

I could not find an app that answered both for Egyptian food. So I built one.

It's called Molokheya.

Here is what it does:
→ Plans a week of real Egyptian home cooking: koshari, mahshi, bamia, molokheya itself
→ Shows the cost per serving, in Egyptian pounds, on every dish
→ Adds up the week before you spend anything
→ Turns the plan into one shopping list

No AI-generated recipes. It's bilingual in Arabic and English, right to left included, and free to start.

One number surprised me while building it. For a household of 4, seven dinners can cost 447 EGP or 1,181 EGP. Same seven nights. A 734 EGP difference, decided by what you pick.

We're opening soon. Join the waitlist and your account starts with 90 days of Molokheya+ already on it. Link in the first comment.

If you cook, or you live with someone who does, I'd love to know: how do you decide what's for dinner?

[One personal line here: why you actually built it. Keep it to a sentence and keep it true.]

#Egypt #MealPlanning #FoodTech #BuildInPublic #EgyptianFood
```

First comment:

```
Join the waitlist here: https://molokheya-app.com/
(90 days of Molokheya+ added to your account when you sign up with the same email.)
```

### B. Store-live version (use once a listing is up)

```
Molokheya is live.

It plans a week of Egyptian home cooking and shows you what each dish costs per serving, before you go shopping.

I built it because every evening has the same two questions: what are we cooking, and what will it cost? Nothing I tried answered both for Egyptian food.

What's inside:
→ Koshari, mahshi, bamia, molokheya itself, with no AI-generated recipes
→ Cost per serving in EGP on every dish
→ A weekly plan that adds up before you shop
→ One shopping list, built from the plan
→ Arabic and English, right to left included

Free to start. Molokheya+ adds nutrition targets, a generated weekly plan, allergy filtering and ingredient swaps.

Download link in the first comment. If you try it, tell me the one thing that annoyed you most. That is the most useful message I can get this week.

#Egypt #MealPlanning #FoodTech #BuildInPublic #EgyptianFood
```

First comment:

```
Download: [App Store / Google Play link]
Web: https://molokheya-app.com/
```

### Attach to the post

One image, not a carousel for the first post. Use the cover card from
`python social/render_cards.py --meal koshari --lang en` (dish name, cost per serving), or
a 15 second screen recording of building a week and watching the total change. Video of
the product working beats a polished graphic.

---

## 3. Follow-up LinkedIn posts

Post one of these roughly every 5 to 7 days after the launch post. Each is a story with one
lesson, not an advertisement.

### Post 2: the number

```
We priced a week of dinners for a household of 4.

447 EGP, or 1,181 EGP.

Same 7 nights. Same 4 people. A 734 EGP gap, and the only thing that changed was which dishes got picked.

Nobody tells you that before you shop, so we made Molokheya show it first. Every dish has a cost per serving, and the week adds up as you plan.

Still surprising to me every time I look at it.

What do you think your dinner week costs? Guess in the comments, then I'll tell you what the app says.

#Egypt #MealPlanning #Budget #FoodTech
```

### Post 3: what building it taught me

```
Three things I got wrong building a meal planning app for Egyptian food:

1. I counted the whole chicken, not the part people eat. Cost per serving was wrong until I fixed it for chicken, fish, duck and pigeon.
2. I used five shades of green to tell categories apart. On a phone they read as five different greens. Now there are three.
3. I assumed translation was enough. It isn't. The Arabic copy had to be written in Egyptian dialect, and the layout had to work right to left from the start.

[One more honest lesson of your own, or delete this line and keep it at three.]

The common thread: the details a user would never name are the ones that make them trust the number on the screen.

#BuildInPublic #FoodTech #Egypt #ProductDesign
```

### Post 4: ask for help

```
Looking for feedback from a few people who cook for a family in Egypt.

I'm after 10 to 15 minutes of your honest opinion on Molokheya, a meal planner that shows cost per serving for Egyptian dishes. I want to hear where it's confusing, what's missing, and what you'd cut.

If that's you, or you know someone who cooks for a household, message me or comment "plan" and I'll send the link.

I'm also keen to talk to grocers, food brands and nutritionists in Egypt who'd like to work together.

#Egypt #FoodTech #MealPlanning
```

### Other post ideas when you need them

- Milestone: "First 100 people on the waitlist" or "first 100 plans built", with one thing you learned from them.
- A dish of the week: the dish art, the cost per serving, and one fact about it.
- A user message (with permission) or a screenshot of a built week.
- Ramadan or back to school: a week plan priced for that season.

---

## 4. Message to send people (WhatsApp or LinkedIn DM)

The first few hours of a post decide how far it travels, so ask a short list of people to
react or comment early. Personalise the first line for each person. Don't ask for a fake
review or a bulk share.

```
Hi [name], I'm launching an app I've been building: Molokheya, a meal planner for Egyptian food that shows what each dish costs per serving. I posted about it on LinkedIn this morning.

If you have a minute, a comment on the post, even just your honest reaction, helps it reach more people. And if you cook for a household, I'd love your feedback on the app itself. Thank you!

[link to the post]
```

---

## 5. One-week launch plan

Day 1 is the day the launch post goes out. Everything drives to the waitlist while the
stores are pending (see `social/TIKTOK_SCRIPTS.md`), and to the store listing once live.

| Day | LinkedIn (personal profile) | Instagram | TikTok | Notes |
|---|---|---|---|---|
| **Mon** (prep) | Create the company page: logo, banner, About, tagline. Connect with 20 to 30 relevant people. | Check bio and link in bio point at the waitlist or store. Line up 3 cards from `social/`. | Check bio link. Pick the week-promo reel to post. | Re-derive the week prices from the seed. Message your supporter list so they are expecting the post. |
| **Tue** (launch) | **Launch post (A or B), morning.** Link in the first comment. Reply to every comment within the first 2 hours. Share to the company page. | Post the week promo as a reel. | Post the week promo reel ("447 or 1181?"). | The one day to ask people to react early. |
| **Wed** | Reply to remaining comments. Send 5 personal messages to people who reacted, thanking them and asking for feedback. | Story: poll "what's for dinner tonight?", then show the app answer. | Post a cost per serving video for one popular dish (koshari or ful). | Replying matters more than posting this day. |
| **Thu** | Post 2 (the number), or a short comment-driven post. | Carousel: koshari cards from `render_cards.py` (cover, ingredients, nutrition, cta). | Post a second cost reel. | Check which post got the most saves or comments. |
| **Fri** | Skip. Low engagement on LinkedIn. | Dish-of-the-week post with the dish art. | Post a funny cost hook ("is falafel really cheap?"). | Friday is a big social day in Egypt, so the food channels matter most here. |
| **Sat** | Skip, or reply to comments. | Story: a screenshot of a built week with total cost. | Post a "guess the price" video. | Send the feedback ask (post 4 message) to 5 people who cook for a family. |
| **Sun** | Post 3 (lessons) or post 4 (ask for feedback). | Reshare the best-performing post of the week as a story. | Repost the best-performing video format. | Look at numbers: waitlist signups, profile visits, which channel sent them. |

### What to track

| Number | Where | Why |
|---|---|---|
| Waitlist signups, split by source | Landing page analytics (gtag) | The only number that tells you which channel is worth the time. Add `?utm_source=linkedin`, `?utm_source=instagram` and `?utm_source=tiktok` to the links. |
| Post impressions and comments | LinkedIn / Instagram / TikTok analytics | Shows what to repeat. |
| Replies to your feedback ask | DMs | These are worth more than any impression count. |

### After week one

- Keep LinkedIn at one post a week, alternating a story and a number.
- Put the saved time into whichever of Instagram or TikTok sent the most signups.
- Decide at week four whether the company page earns more attention. If it has fewer than
  50 followers, keep it as a credibility page and keep posting from your own profile.
