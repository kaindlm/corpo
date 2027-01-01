# Upgrade and research trees

Goal: a district starts small and becomes something particular, and research is a set of paths with choices instead of a list. Matt asked for this on 2026-12-29, chose three branches per district, and told us to build it on 2027-01-01. The branches, projects and numbers are Claude's, to be judged by playing. They all live in `game/sim/trees.gd`.

## Districts

- Districts have four levels instead of three. Level 1 offers the two gentlest services, level 2 adds the third and level 3 the harshest. A locked service says which level opens it.
- The upgrade to level 2 picks one of three branches, and the others close for good. Levels 2 and 3 strengthen the branch and level 4 adds its special building. A district that changes hands keeps its level and branch.
- Level 4 needs one research project as well as its cost.
- Each level still raises income, output and power use.
- Costs and building times are in `costs-times-and-recap.md`. A branch may change a price, but never has its own.

| District | Branches, by their special building | Needs |
| --- | --- | --- |
| Power | Surplus desk, Everyone's bill, Master switch | Android strikebreakers, Volunteer overtime, Central control |
| Factory | Nobody to strike, Lifetime contracts, City in a box | Android strikebreakers, Volunteer overtime, Central control |
| Clinic | Patent office, Penthouse hospital, Breathing licence | Pharmacy genes, Predictive billing, Household bundles |
| Housing | Company voters, Private city, Live-in staff | Pharmacy genes, Predictive billing, Household bundles |
| Media | The only channel, Attack ads, Ads in the sky | Ad-funded sedatives, Combat genes, Listening walls |
| Security | Riot division, War academy, Black site | Ad-funded sedatives, Combat genes, Listening walls |

## Research

- Three trees that every corp shares, and one of its own for each corp. A project needs any one finished project of the step before it.
- The three projects in the middle of a shared tree each open level 4 for one branch of two kinds of district.
- A corp's own projects can only be had by another corp by stealing them. Stealing skips the steps before a project.
- One project runs at a time.

## Screens

- The Upgrade button of a district opens its tree on a full screen. Tapping a building shows what it does, and the button to build it. Nothing is picked beforehand, because the pick is for good.
- A level 4 building that waits for research links to that project.
- Research shows one tree at a time, with a tab for each.
- Both use `game/ui/tree_view.gd`, which draws any tree from a list of nodes. New trees should use it too.

## Room to grow

- Nothing here depends on the number of quarters, districts or cities. Effects reach the districts next door, or all of a corp's districts.
- "Master switch" works in its own city, so a second city needs its own.
- New branches, projects and corp trees are rows in `trees.gd`. A fourth branch would need a smaller row on the district screen.

## Checked with simulated games

A trial of these trees with the old costs and instant upgrades played 100 games for each corp and habit.

| Wins | Lagoon Network | Ninth Bridge Robotics |
| --- | --- | --- |
| Adjusting prices each quarter | 60% | 58% |
| Always the second service | 51% | 42% |
| Always the gentlest | 4% | 24% |
| Always the harshest allowed | 32% | 7% |

- With the kind of district fixed, the three branches of each kind won within about 12 points of each other.
- Not tested together with the new costs, building times, leaders and merc skills. Balance has to be checked again once they are in one build.
- The computer player hardly values what the media and security branches do, so only play can tell whether they are worth picking.

Limits: no separate look for each branch, no hidden projects, no fusion, and no changing a branch once it is picked. Saved games from before this change can't be continued.

Done when: a locked service says which level opens it; both trees fit on one screen without scrolling; both corps upgrade, specialize, research and steal under the same rules; saved games keep branches; every branch works as described in a test; and in simulated games adjusting prices beats both extremes and no branch wins much more often than the others of its kind.

How to test: play one game as each corp on a phone. Take a district to level 4, and note any branch you would never pick and any project whose use wasn't clear.
