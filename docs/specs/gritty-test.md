# Gritty look phone test

Goal: a test app that shows the realistic city block on a phone and measures what each effect costs, so the look can be planned from real numbers.
Limits: the measured blocks are the five looks of the Low level, which switch to simpler versions once more than one block shows, and nothing in it can be played. It is a separate app and is not part of the game.
Done when: the app adds blocks until the phone drops below 45 frames a second or reaches nine, then turns off shadows, reflections, steam and glow, rain and color, and street life one at a time, and lists every result. After that, buttons switch each effect, the number of blocks, and which of the six income levels, five looks per level or 16 company buildings is shown, and which street event is happening. Street life is people walking round every block plus one police stop, ambulance or building fire. It never affects the score.
How to test: install `corpo-gritty-test.apk`, close other apps, leave it for about 30 seconds until the buttons appear, and take a screenshot. Then drag, pinch and try the buttons. The automated tests cover the order of the steps with made-up frame rates.
