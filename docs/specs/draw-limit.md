# Phone drawing limit test

Goal: a test app that adds buildings until the frame rate drops and shows how many the phone can draw, so city size can be planned from real numbers.
Limits: every building is the same stand-in model, with one light and no shadows, people or traffic. It is a separate app and is not part of the game.
Done when: the app runs by itself, ignores a single slow moment, and ends with the number of buildings at 55 and at 30 frames a second.
How to test: install `corpo-draw-test.apk`, close other apps, leave it until the results appear, then run it again to see whether a warm phone does worse. The automated tests cover the counting with made-up frame rates.
