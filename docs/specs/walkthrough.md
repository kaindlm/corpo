# Walkthrough

Goal: in a first game, the advisor brings up each part of the game when it starts to matter and lights up where to tap. After almost a full game on 2026-12-29, Matt hadn't followed the election or found where to hire mercs. Matt approved this the same day.

## Steps

| When | What the advisor says | What lights up |
| --- | --- | --- |
| Q1, first alert | Own seven districts and we win. | The board target and the districts to win |
| Q1 | This one is ours. Open it. | The first district |
| Q1, own district open | The more we charge, the angrier they get. | Its four services |
| Q1 | The dashed ones are for sale. | Every district for sale |
| Q1 | Give the lab a project. | Research |
| Q1 | That’s all for this quarter. | The main button |
| From Q2, once one can be paid for | We can afford an upgrade. | The district, then its upgrade |
| From Q3 | See what the other side is up to. | Rival |
| From Q4, in peacetime | Hire mercs here, before a war. | Mercs |
| The quarter before an election, and its own | An election is next. Buy some votes. | Election |
| First protest, once an apology can be paid for | They’re protesting. We could apologize. | The district, then its apology |
| First war, with a team | We’re at war. Give the mercs a plan. | Mercs |

## Behavior

- One step shows at a time. The advisor stays until the player does it, or taps the advisor to skip it.
- Nothing is locked. If the player does something else the step waits, and if it is already done it never comes up.
- The map moves so that the advisor doesn't cover what is lit. Full screens are free of the walkthrough.
- What the player is short of comes first, and the step returns after it. A power shortage lights up the power figure.
- Progress is saved with the game. A new game starts with the walkthrough until one game has got through every step but the protest and the war. A switch in the menu turns it off at once, or on for the next new game.
- It replaces the "How to squeeze" alert.

Limits: no rule or number changes, no voice, no strategy.

Done when:

- Every step comes up in its quarter for both corps, and can be done or skipped.
- A done step stays gone after the app is closed and opened again.
- The advisor never covers what is lit.

How to test: start a new game on the phone and play six quarters.
