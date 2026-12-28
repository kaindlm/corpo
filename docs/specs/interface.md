# Interface

Goal: the playable city gets the framed cyber-corp look from the "Corpo game screens" designs, and icons replace the explanatory text. It also shows the resources, whose rules are in `resources-and-population.md`. The interface changes no rules or numbers. Matt asked for landscape on 2026-12-28, so the game no longer runs in portrait.

## Layout

- The game is held sideways, either way around. One row at the top holds the figures that matter every turn.
- Buttons for the panels run down the left edge. The panel opens beside them, so the map stays visible and can be tapped on the right.
- The main button (next alert, end the quarter) always sits at the bottom right.
- A panel with a lot in it is wide and has two columns. On phones too short for that, it keeps one column and shows a scroll bar.
- Both sides keep clear of the camera hole.

## What changes

- Panels have thin outlines, one cut corner and a separate title bar. The interface takes the player's corp color, and the rival's color marks the rival. Amber and red mean only anger, a missed target or a drawback.
- A name, a figure or an icon stays on screen. Anything that explains moves behind the icon: tap it to open a short note, and tap anywhere to close it. With a mouse, hovering also works. An alert keeps one sentence saying what happened.
- An action that isn't available is dimmed, and its icon's note says why.
- On the map, a ring around each district's icon fills as anger rises. A dashed ring means the district is for sale. The rings and names replace today's labels and bars.

| Screen | Change |
| --- | --- |
| Top bar | Cash, quarter, science, materials, power used and available, population, and a bar for income against the board's target. Power turns amber in a shortage |
| Quarter results | Both corps' earnings, each district's income and anger, and the science and materials that came in, how many people left and any power shortage |
| Alerts and decisions | One sentence. Each choice shows its cost, its anger and where that leaves the district |
| Own district | Income and next quarter's anger in large figures, which update as you pick a service. The industry icon carries the level. One row of icons shows population, income level with an arrow for where it is heading, what the district makes, the power it uses and its security. Upgrades show their cost in cash and materials. The resident's thought is behind the speech bubble |
| Research | One row per project with its effect as an icon and a figure, paid for in science |
| Rival | Paired bars instead of a table, with population added, then steal research and buy a truce |
| Choose a corp | Home, starting districts, strength and weakness as icons |
| District for sale, empty lot, rival's district, menu, ending | The same panels and rows. The designs left these out, so Matt sees them as screenshots in the pull request |

"Stir up trouble" stays in the rival's district, where you pick the target, instead of on the Rival screen as drawn.

Wars, merc teams and elections have their own spec. The buttons on the left have room for theirs, and their events use the same alert panel.

Fonts: Chakra Petch for names and figures, IBM Plex Sans Condensed for sentences. Both are free under the Open Font License and replace Barlow. The icons are drawn for this project.

Influence stays hidden until elections are in the game.

Limits: no screens for wars, mercs or elections, no portrait, no glitch or scan line effects, no sound changes, and no change to the city itself.

Done when:

- Every screen in the playable city uses the new look, and no panel has a subheader or description outside an icon's note.
- Every icon on a panel or in the top bar opens a note, and no tap on an icon also spends money or picks a choice.
- The next quarter's anger shown for a service matches what the turn then does if nothing else changes.
- Text is at least 12 points high on the phone and touch areas are at least 44 points, checked at Matt's phone size.
- At Matt's phone size, no panel needs scrolling except quarter results with many districts.
- Names and figures read clearly over both the run-down and the high-income city.
- A whole game can be played as either corp, with the right colors throughout.

How to test: install the new `corpo-debug.apk` and play a few turns as each corp. Note any icon you had to tap twice to remember, and any tap that hit the wrong thing. Automated tests cover the notes, the dimmed actions, the anger preview, both corps' colors and the size of touch areas. New approved screenshots replace all the current ones.
