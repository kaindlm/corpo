# Workflow

1. An agent writes a short spec in `docs/specs/` using the template below. Small fixes skip to step 3.
2. Matt approves the spec. For art and music, Matt approves one finished sample, which becomes the reference for the rest of the set.
3. An agent builds it on its own branch, with tests.
4. GitHub runs the checks and builds an APK. The reviewer and tester agents check the change against the spec. Failures go back to step 3.
5. Matt installs the APK, plays it, and merges or asks for changes.
6. For a release, the tester works through the release checklist, then Matt approves it.

## Spec template

```markdown
# Title

Goal: what the player gets, in one or two sentences.
Limits: what this leaves out.
Done when: a list of results someone can check.
How to test: steps on a phone, and what the automated tests cover.
```

## Approved screens

GitHub compares every screen with the approved image in `tests/screens/` and fails when one changes. The failed run links a before and after image. If the change is intended, run `tools/screenshot.sh` and `tools/compare_screens.sh --accept`, then commit the new images. Merging them is Matt's approval of the new look.

## Release checklist

- All checks pass on the exact commit being released.
- Installed as an update over the previous version, with saved games intact.
- Played for 30 minutes on a real phone without a crash, stutter or overheating.
- Text is readable and buttons are easy to hit on a small screen.
- `docs/asset-licenses.csv` is complete, and CC BY authors appear in the credits.
- Store rules rechecked: target Android version, content rating, privacy details, AI image declaration.
