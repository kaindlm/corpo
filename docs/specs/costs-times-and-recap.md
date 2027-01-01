# Costs, build times and the turn recap

Goal: growing the city takes planning and time. Each upgrade needs a resource that fits it as well as cash, work takes several quarters, and each quarter opens with a recap of what happened. Matt asked for this on 2026-12-29 and told us to build it on 2027-01-01. The details and numbers are Claude's, to be judged by playing.

## Costs

There are no new resources. Cash pays for everything, and each thing also needs the one resource it is made of.

| What | Cash | Also needs | Quarters |
| --- | --- | --- | --- |
| Build on a lot | $40M | 4 materials | 2 |
| Upgrade to level 2 | $50M | 8 materials, or 4 science or influence | 2 |
| Upgrade to level 3 | $90M | 16 materials, or 8 science or influence | 2 |
| Upgrade to level 4 | $160M | 26 materials, or 12 science or influence | 3 |
| Apology at level 1, 2, 3, 4 | $10M, $18M, $28M, $38M | 1 influence per level | Instant |
| Hire mercs | $25M | 3 materials | 1 |
| Train mercs one level | $25M | 5 materials | 2 |
| Research, first step | | 10 science | 2 |
| Research, second step | | 18 science | 2 |
| Research, last step | | 30 science, or 40 for the Happiness controller | 3 |

- Power, factory, housing and security upgrades need materials. Clinics need science and media needs influence.
- Power is never spent. An upgrade or a new building needs 1 spare power, counting work already under way. Power districts don't need it. A running district can always be bought, so a shortage is still possible and still cuts income.
- Buying a running district, schemes, truces and war cost what they do now and happen at once.
- Research projects that belong to one corp cost what the trees say, and take the time of their step.
- Missing science can be bought for $8M a point when a project starts. It doesn't shorten the project.
- Corp discounts and research that change a price still apply to the cash.

## Time

- Everything is paid at the start, and the countdown never changes with what the corp produces. Work of 2 quarters started in Q3 is ready when Q5 opens.
- Each district has one job at a time, and any number of districts can work at once. A corp has one research project and one merc job at a time.
- A district being upgraded keeps its old level, income and services until the work is done. A new building earns and makes nothing until it opens.
- Work pauses while the district is on strike.
- If a district revolts or changes hands, its upgrade is lost. An unfinished new building becomes a lot again. Nothing is refunded.
- A bonus can shorten a job, but never below one quarter.
- A mercs' new level counts once its training is done, including in a war.
- A district shows its work and the quarters left on the map. The buttons for upgrades, research and mercs show the time beside the cost.
- The rival follows the same rules.

## Recap

One panel opens with each quarter from Q2 and closes with one tap. It replaces the separate news alerts, so only decisions come after it. It can be opened again during the quarter by tapping the quarter in the top row.

| Part, in this order | What it lists |
| --- | --- |
| Finished | Upgrades, new buildings, research and merc training |
| Mercs and war | Who gained this quarter, money raided, how a war ended, a team that lost a level |
| Rival | What it started, finished and bought, and schemes against you, including failed ones |
| City | Election and board results, districts that began to protest or strike, revolted, or changed income level, and people leaving |
| Income | Cash, science, materials and influence that came in, and any cut from a power shortage |
| Under way | Each job with its quarters left, and any paused by a strike |

- A part with nothing in it is left out. Each line is an icon, a name and a result, without advice.
- Tapping a line goes to its district, or opens the screen it is about.
- If there are more lines than fit, the panel scrolls, and your own finished work stays on top.
- Mercs only act in wars today. If the merc upgrades add missions, their results go under "Mercs and war".

## Room to grow

- Cash, science, materials and influence belong to the corp. Power and security belong to a city, so a second city has its own.
- Times depend on the level or research step, never on the quarter or the length of a game. They sit in one table, so a longer game can change them together.
- A job belongs to its district, and the recap lists lines by city once there is more than one.
- Only the board's targets, elections and the last quarter are tied to 24 quarters. They stay in their own tables.

## Checked with simulated games

A throwaway version of the costs and times, with the two-branch trees, played 60 games for each corp and habit (`rules-trial/costs-and-times.patch` in the project files, on top of `upgrade-trees/rules-trial.patch`).

| Wins when prices are adjusted each quarter | Trees, all instant | With these costs and times |
| --- | --- | --- |
| Lagoon Network | 73% | 70% |
| Ninth Bridge Robotics | 40% | 60% |

- With 60 games, a difference under about 15 points may be chance.
- About two jobs run at any time, and something finishes in 55 to 66% of quarters.
- Cash at Q23 falls from about $740M to about $460M.
- Adjusting prices still beats always charging the least or the most.
- Level 4 now comes around Q19 to Q21, and a corp finishes four or five projects instead of eight. That is late for 24 quarters, and leaves room for a longer game.
- Two numbers moved to make this work. Base science goes from 1 to 2 a quarter, and the board expects $30M, $45M, $65M, $90M and $115M.
- Not tried: the third branches, leaders, merc skills and the recap.

Done when: both corps pay, wait and lose work under the same rules; no upgrade finishes the quarter it starts; the time shown matches the quarter it is ready; every event that had a news alert appears in the recap once; saved games keep jobs; and in simulated games adjusting prices beats both extremes.

How to test: play one game on a phone. Note any wait that felt too long, any quarter with nothing finishing or to decide, and anything the recap left out.
