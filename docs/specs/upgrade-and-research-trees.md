# Upgrade and research trees

Goal: a district starts small and becomes something particular, and research is a set of paths with choices instead of a list. Screens and every building and project: https://claude.ai/artifact/617j4sx4mqJGUzTrgjMZfw. Not approved yet.

## Districts

- Districts have four levels instead of three. Level 1 offers the two gentlest services, level 2 adds the third and level 3 the harshest.
- The upgrade to level 2 picks one of two branches, and the other closes for good. Levels 2 and 3 strengthen the branch and level 4 adds its special building. A district that changes hands keeps its level and branch.
- Level 4 needs one research project, named in the tree, as well as cash and materials.
- Each level still raises income, output and power use as it does now.

| Level | Income | Cost | Materials | Apology |
| --- | --- | --- | --- | --- |
| 1 | 1.0 | | | $15M |
| 2 | 1.7 | $50M | 5 | $26M |
| 3 | 2.5 | $90M | 10 | $40M |
| 4 | 3.2 | $160M | 14 | $54M |

## Research

- Three trees that both corps share, and one of its own for each corp. A project needs one finished project of the step before it.
- The two projects in the middle of each shared tree open level 4 for one branch of two industries.
- A corp's own projects can only be had by the other corp by stealing them. Stealing skips the steps before a project.
- One project runs at a time, as now. The missing science can be bought for $8M a point, and the project then finishes at the end of the quarter.
- The five projects in the game today stay. Predictive billing and Ad-funded sedatives go from 16 to 18 science and Android strikebreakers from 14 to 18.

## Other changes

- The board expects $30M, $50M and $75M by Q4, Q8 and Q12 instead of $35M, $55M and $80M, because the harsher services open later.
- The event that adds a floor to a level 1 district lets the player pick the branch.
- The rival picks branches and research under the same rules.

## Checked with simulated games

A throwaway version of these rules (`upgrade-trees/rules-trial.patch` in the project files, on pull request 12) played 100 games for each corp and habit.

| Wins when prices are adjusted each quarter | Now | With trees |
| --- | --- | --- |
| Lagoon Network | 72% | 74% |
| Ninth Bridge Robotics | 60% | 50% |

- Adjusting prices still beats always charging the least or the most.
- A corp finishes about eight or nine of its 14 projects in a game.
- Both start at level 1. Ninth Bridge reaches level 2 around Q2 and level 4 around Q15. Lagoon reaches them around Q9 and Q16, because the computer player buys districts first. It does that today too.
- Not tested: the Barracks branch, which the trial left out, and whether the media and security branches are worth choosing, because the computer player hardly values what they do.
- Cash still piles up in the last third of the game.

Limits: no separate look for each branch, no hidden projects, no fusion, and no changing a branch once it is picked. Saved games from before this change can't be continued.

Done when: a locked service says which level opens it; both trees fit on one screen without scrolling; both corps upgrade, specialize, research and steal under the same rules; saved games keep branches; every branch works as described in a test; and in simulated games adjusting prices beats both extremes and no branch wins much more often than its twin.

How to test: play one game as each corp on a phone. Take a district to level 4, and note any branch you would never pick and any project whose use wasn't clear.
