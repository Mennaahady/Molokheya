# Simpler Home implementation plan

**Approved design:** Compact greeting/search; one planned meal for today or a suggestion; two shortcuts (Surprise me and What can I cook?); one weekly summary; Explore meals for other discovery features. Search replaces the dashboard while typing. Retain EN/AR, brand styling and every existing feature.

**Scope:** Home, a discovery screen, recipe selection helper, routes and the relocation of detailed nutrition into the Nutrition tab. Keep the completed notification edits.

- [x] Add regression coverage for Home hierarchy, search replacement, navigation and EN/AR at narrow/large-text sizes. Observe the initial failure.
- [x] Implement profile-safe selection of today's planned meal, including world-kitchen meals; otherwise choose an eligible suggestion.
- [x] Implement compact Home and discovery routes, preserving notification Surprise me tokens and the existing roulette filters/reveal.
- [x] Keep detailed nutrition and reroll accessible from Nutrition. Preserve weekly pricing and all category/budget/kitchen/favourites/history entry points.
- [x] Run focused tests, full regression and analysis, review changes and record evidence.

## Verification

- Focused selection and widget tests: 20 passed, including delayed profile resolution, search replacement, every moved discovery destination, reminder links, and EN/AR at 320px with 2x text.
- Full Flutter regression: 705 passed. Evidence: simpler-home-full-tests.log in the session visualization directory.
- Flutter analysis: no issues. Evidence: simpler-home-analysis.log in the same directory.
- git diff --check: passed.
- Independent code review found a profile-loading race; fixed it and added delayed-stream tests. Follow-up review found no unresolved issues.
- Source changes only. No device build, store upload, deployment, account changes, or physical-device visual/delivery validation in this task.
