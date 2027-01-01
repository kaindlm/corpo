# Interface

Goal: the playable city gets the framed cyber-corp look from the "Corpo game screens" designs, and icons replace the explanatory text. It also shows the resources, whose rules are in `resources-and-population.md`. The interface changes no rules or numbers. Matt asked for landscape on 2026-12-28, so the game no longer runs in portrait.

Matt played it on 2026-12-28 and asked for a thinner interface, because the map is the game, and for a clearer sign of anger. On 2026-12-29 Matt chose the map-first screens, with a raised fist for anger. After playing almost a full round the same day, Matt asked for icons that say what they are at a glance, with more detail and less bulk, and suggested a flame for anger.

## Layout

- The game is held sideways, either way around. Nothing on the map has a panel except one thin strip along the bottom.
- One row of figures lies over the top of the map: cash, science, materials, influence, power, population, income against the board's target, the quarter and the menu.
- Four buttons on the left open research, the rival, mercs and the election. Each has its name under its icon, and one framed panel holds all four. The main button (next alert, end the quarter) sits at the bottom right.
- The strip shows one district, one decision or one piece of news. The map slides so that the district it is about stays in view.
- Research, the rival, mercs, the election, the menu and a district's details fill the whole screen, with a close button.
- Both sides keep clear of the camera hole.

## The map

- Each district has a ring in its owner's color around the icon of its industry. A dashed ring means it is for sale. Its name and figures show once it is tapped.
- A flame in a small circle appears on the ring from 50 anger, where people protest: amber, then bigger and red from 75, where they strike.
- Quarter results show on the districts themselves: what each one earned and how its anger moves. The strip only has the totals. If one of the player's districts is out of view, the map zooms out until they all fit.

## The strip

| Showing | What is on it |
| --- | --- |
| Own district | Name, income, anger now and next quarter, the four services, upgrade and apologize |
| Rival's district | Name, income, anger, stir up trouble, force a sale, fight for it |
| District for sale | Name, what it would earn, population, income level, what it makes, buy |
| Empty lot | Name, price, and the six industries with what each would earn |
| Decision | What happened in a sentence, and each choice with its cost and the anger it leaves. The main button is away until one is picked |
| News | A sentence, its figures, and a button that opens what it is about |

Tapping the name opens the district's details: income level, power, security, the anger bar and a resident's thought.

A service changes with one tap, because it can be changed back. A move that costs something first brings up what it does, with a button to go ahead. If it isn't possible, that button is dimmed, the note says why, and tapping it brings up the advisor.

## Style

- Thin outlines and one cut corner. The interface takes the player's corp color, and the rival's color marks the rival. Amber and red figures mean only anger, a missed target, a shortage or a drawback.
- Icons are thin lines with sharp corners, a faint fill and one solid spot, like the panels around them. They take the corp's color, the rival's color on the rival's things, and amber or red for a warning. They turn grey when an action isn't possible. Matt asked for this on 2026-12-29, because the color pictures before them looked cheap. `art/icons/icons.py` draws them.
- Icons are 12 points at the smallest and 19 in the row of figures. The area that takes the tap stays 44 points.
- A name, a figure or an icon stays on screen. Anything that explains moves behind the icon: tap it to open a short note, and tap anywhere to close it. With a mouse, pointing also works.
- Fonts: Chakra Petch for names and figures, IBM Plex Sans Condensed for sentences. Both are free under the Open Font License. The icons are drawn for this project.

Limits: no portrait, no glitch or scan line effects, no sound changes, no change to the rules, and no change to the city itself. Trade routes and other gameplay on the map have their own plan.

Done when:

- With a district open, the strip and the main button cover less than a quarter of the screen at Matt's phone size.
- No panel has a subheader or description outside an icon's note, and no tap on an icon also spends money or picks a choice.
- Every button works with a real finger tap, and no tap on the interface also reaches the map.
- The next quarter's anger shown for a service matches what the turn then does if nothing else changes.
- Text is at least 12 points high on the phone and buttons are at least 44 points high.
- Every event fits on the strip and every menu fits without scrolling, also on a shorter 16:9 phone.
- A whole game can be played as either corp, with the right colors throughout.

How to test: install the new `corpo-debug.apk` and play a few turns as each corp. Note any icon you had to tap twice to remember, and any tap that hit the wrong thing. Automated tests cover the taps, the notes, the anger preview, both corps' colors, and that everything fits.
