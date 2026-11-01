# Molokheya app guide

Molokheya plans a week of classic Egyptian meals, builds the shopping list, and
(with Molokheya+) works out calories and nutrition for the plan.

Spell every tab and button exactly as in the LABEL lines, in the user's language.

LABEL tabHome = Meals | الوجبات
LABEL tabPlanner = Planner | الخطة
LABEL tabShoppingList = Shopping | قائمة التسوق
LABEL tabNutrition = Profile | بياناتي
LABEL tabMolokheyaPlus = Molokheya+ | ملوخية+
LABEL settingsTitle = Settings | الإعدادات
LABEL favoritesTitle = My Favorites | المفضلة
LABEL historyTitle = History | سجل الطبخ
LABEL addToPlanButton = Add to weekly plan | ضيف لخطة الأسبوع

## The bottom bar

- ROUTE /home
  The Meals tab: a greeting and search box, the "Can't decide?" roulette that
  picks a dish, the budget meal finder card, the "what can I cook" card (pick the
  ingredients you have), browsing by category, and a preview of this week's plan.
- ROUTE /planner
  The Planner tab: the seven days of the week. Add or remove meals for each day.
- ROUTE /shopping-list
  The Shopping tab: the ingredients for the planned meals, combined into one list.
- ROUTE /nutrition
  The Profile tab. It only appears for Molokheya+ members: nutrition targets, the
  plan's calories and macros, and the nutrition profile.
- ROUTE /subscription
  The Molokheya+ tab: what Molokheya+ adds, prices, and how to subscribe or
  restore a purchase. The privacy policy and terms are linked from here.

## Other screens

- ROUTE /settings
  Opened with the gear icon in the header. Language (Arabic or English), the
  signed-in account and sign out, reminders, and deleting the account.
- ROUTE /favorites
  The heart icon in the header of the Meals tab: the dishes you saved.
- ROUTE /history
  The history icon in the header of the Meals tab: dishes you cooked.
- ROUTE /what-can-i-cook
  The "what can I cook" card on the Meals tab: choose the ingredients you have to
  see matching dishes.
- ROUTE /budget-meal-finder
  The budget card on the Meals tab: find dishes within a budget.
- ROUTE /nutrition-profile
  Where a Molokheya+ member sets age, goal and preferences so targets can be
  calculated.
- ROUTE /privacy
  The privacy policy, linked from the Molokheya+ tab.
- ROUTE /terms
  The terms of service, linked from the Molokheya+ tab.

## Common questions

- To add a dish to a day: open the Planner tab, pick the day and add a meal; or
  open any dish and use the "Add to weekly plan" button.
- To see what to buy: open the Shopping tab.
- To change the language: Settings (the gear icon in the header).
- To get an idea without thinking: the "Can't decide?" roulette on the Meals tab.
- To save a dish: tap the heart on it; find saved dishes with the heart icon in
  the header of the Meals tab.
- To see calories and nutrition: that is part of Molokheya+ (the Profile tab).
- Molokheya can be installed to the home screen from the browser, and it also
  comes as an Android and an iPhone app.
- The assistant cannot change the plan. Tell the user which tab to use instead.
