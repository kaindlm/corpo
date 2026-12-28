# Touch controls prototype

Goal: a test app with a blank grid that Matt can pan, pinch to zoom and tap to select, to judge how the map should feel.
Limits: no buildings, menus, rotation, or map that keeps gliding after a swipe. It is a separate app and is not part of the game.
Done when: the ground stays under the finger while panning and pinching, a tap selects the right square, a pan or pinch never selects, and the grid can't be lost off screen.
How to test: install `corpo-touch-test.apk`, zoom out and tap small squares, then pan and pinch quickly with one hand and with two. The automated tests cover each result above with simulated touches.
