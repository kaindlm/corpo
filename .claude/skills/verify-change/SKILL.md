---
name: verify-change
description: Run the full set of checks on a change and get an Android build ready for Matt to play.
---
1. Run `tools/check.sh`. If something fails, rerun only the failing part while you fix it.
2. For visual changes, run `tools/screenshot.sh`, look at the images in `build/screens/`, then run `tools/compare_screens.sh`. Accept a changed screen only if the change was asked for.
3. Push the branch and wait for the "Checks" run on GitHub, including the Android install test.
4. Have the reviewer and tester agents check the change against its spec if Matt has asked for agents to be used.
5. Give Matt the link to the run with `corpo-debug.apk`, two or three things to try, and anything that was not tested. Do not merge.
