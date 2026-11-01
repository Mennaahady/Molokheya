# Matching the iOS app to the Android restyle

Written 2026-10-27 by the Android session. Nothing here is pushed; Menna decides.

## What is the same on both platforms

The whole redesign is shared Flutter code in `app/lib`, so iOS needs no code
change of its own. Branch `restyle-chrome` holds all of it, in a straight line
on top of `49d369b` (the commit `release-ios-19` was pushed at):

| Commit | What |
|---|---|
| 431da5b | build number 1.0.0+20 (Play already had 19; Codemagic sets iOS's own number) |
| f7ce1c3 | app bar leaves room for the status bar (found on an iPhone) |
| 3b1ed39 | language toggle and switches in the ink style |
| 7f04784 | new header (awning on top, cream row), cream footer, one badge logo |
| 72e681d | sign board and cream backdrop instead of the green gradient and dots; search anything |
| 46be464 | regenerated translations |

## To bring iOS up to date

1. Check the remote (`gh-personal:Mennaahady/Molokheya`) and the git user (Mennaahady).
2. Fast-forward `release-ios-19` to the head of `restyle-chrome` (a new branch name
   only, never main, no force). Menna must say go first.
3. Start the Codemagic workflow by hand; it takes TestFlight's latest build number + 1.

## Open question for Menna

iOS 1.0.0 (18) is Waiting for Review, so a new 1.0.0 binary cannot be attached.
Either wait for the review, or the version goes to 1.0.1 in `app/pubspec.yaml`
(`version: 1.0.1+N`). Nobody has changed the version name.

## iOS-only things to look at on a real iPhone

- The notch: the header spends the status-bar inset on a green strip, then the
  awning hangs from it. Check Home, Settings and a recipe page.
- The launch image (`app/ios/Runner/Assets.xcassets/LaunchImage.imageset`) is the
  same shadowed badge as the Android splash, on the brand green storyboard.
  The screens after it are now cream, so the launch screen could be changed to
  cream too if the jump from green to cream looks harsh.
- Sign in with Apple and Google both go through the same sign-in screen, now on
  cream; check the buttons are readable.
