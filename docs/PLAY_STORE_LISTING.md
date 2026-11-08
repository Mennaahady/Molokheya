# Play Store Listing Copy — Molokheya

Ready to paste directly into Play Console's store listing fields.

## Short description (80 characters max)

```
Real Egyptian recipes, weekly plans, shopping lists, and what each meal costs.
```

(77 characters. Leads on cost: no competing Egyptian recipe app publishes it,
and this line is the one people actually read.)

## Full description (4000 characters max)

> **Corrected 2026-09-20.** The previous draft listed "See basic nutrition info
> for every recipe" under the free tier. Per-recipe nutrition is behind
> `PremiumGuard` (meal_detail_screen.dart), so that was advertising a paid
> feature as free. It also never mentioned cost per serving, which IS free, is
> the only thing no competing Egyptian recipe app publishes, and is now the most
> prominent figure on a recipe.
>
> Behind Molokheya+: per-recipe nutrition, the nutrition hub, the nutrition
> profile. Everything else, including all cost and budget features, is free.


```
Molokheya is a meal-planning app built around real, home-style Egyptian cooking: no AI-generated recipes, just the dishes you actually grew up eating.

FREE TO START
• A real catalog of Egyptian recipes, organized by category, not by algorithm
• See what each recipe costs to make, per serving, in Egyptian pounds
• Search for meals that fit exactly what you have to spend
• Build your own weekly meal plan
• A shopping list generated from your plan, with quantities scaled to your servings
• See what your whole week costs before you shop
• Save your favourites, and keep a log of what you have cooked

MOLOKHEYA+
An optional subscription that turns Molokheya from a recipe box into a nutrition plan built around you:
• Personalized calorie and macro targets, calculated from your age, weight, activity level and goal
• Full nutrition on every recipe
• An automatically generated weekly plan that adapts as your targets change
• Allergy and dietary filtering: set it once, and every suggestion respects it
• A weekly nutrition dashboard with macro tracking
• Ingredient substitutions when a recipe does not fit what is in your kitchen
• Progress tracking with weight logging over time
• Not happy with a suggested meal? Swap it with one tap

Molokheya is bilingual, Arabic and English, from the ground up rather than translated as an afterthought.

Nutrition estimates are for general information only and are not medical advice. Cost figures are estimates. See the in-app disclaimer and our Privacy Policy.
```


## Graphics

- **App icon (512x512):** upload `app/web/icons/Icon-512.png`.

  Not `app/assets/icon/icon.png`, which is **1254x1254**: that one is the
  master that `flutter_launcher_icons` resizes from, not an upload.

  And not `app/web/icons/Icon-maskable-512.png`, which is the right size but
  has **fully transparent corners**. It is the PWA maskable variant, meant to
  be cropped by the browser. Play applies its own rounding and masking, so a
  pre-masked icon gets masked twice and lands looking shrunken with odd edges.

  The file named above is fully opaque with square corners, alpha 255
  throughout, which is exactly what Play wants. `landing/assets/icon.png` is
  byte-identical if you need a second copy.
- **Feature graphic (1024x500):** generate with
  `python tools/store_assets/feature_graphic.py`. Output is gitignored.
- **Phone screenshots:** 2 to 8, **16:9 or 9:16**, each side 320 to 3840 px.
  Note that `tools/ios_screenshots/capture.py` produces 1290x2796 for Apple,
  which is 9:19.5 and MORE elongated than Play's limit, so those files cannot
  be reused here. Play needs its own run at something like 1080x1920.

## Category

Food & Drink

## Contact email (for the Play Console listing)

**Not decided yet, and it blocks submission.**

`support@molokheya-app.com` is dead: the domain is suspended on a
registrant-contact hold, so it has no MX record and receives nothing.

**Do not put a personal address here.** Google Play displays the developer
contact email publicly on the store listing, so whatever goes in this field is
visible to everyone who views the app. The site and the in-app legal documents
temporarily point at a personal inbox so that deletion requests reach someone,
but that is a stopgap for a page almost nobody reads yet, not a decision about
a public store listing.

What this needs: one address that belongs to the app rather than to a person,
forwarding wherever Menna actually reads mail.

## Privacy Policy URL (for the Data Safety section)

https://molokheya-landing.web.app/privacy.html

Verified serving 200 on 2026-09-20. Use this one.

`molokheya.app` is **lost** and is not coming back, so the old note pointing
there was wrong. The domain that exists is `molokheya-app.com`, and it is
suspended on a registrant-contact hold, so it resolves to nothing. Whenever
that clears, this URL and the Play Console field both need updating together.

## Data safety: the optional assistant (add before any build with ASSISTANT_URL ships)

Declare **Other user-generated content** (the questions typed to the assistant) as collected and shared with a service provider (Cloudflare runs the relay, Anthropic writes the replies), purpose **App functionality**, not used for advertising, **optional** (the user must tick the one-time consent first). For Molokheya+ users the plan and daily targets travel with each message; they fall under the Health and fitness answers already given. Keep this in step with `app/ios/Runner/PrivacyInfo.xcprivacy` and `docs/ASSISTANT_PRIVACY_DRAFT.md`. Also read Google Play's AI-generated content policy before release: the assistant needs an in-app way to report offensive output.
