# Living map

Goal: the map shows what is happening in the game, so that the player can read the city without opening a panel. Matt asked for this on 2026-12-28 and chose the first set on 2026-12-29: no power lines, and blimps and drones as extra effects. It changes no rule and no number.

| On the map | What it means |
|---|---|
| Colored outline | Who owns the district |
| Main building on the front block | Its industry, and its level by the size of the building. Housing has none |
| Homes on the other blocks | The income level of the people |
| Cars around a district | How much it earns. They come from and go to garages and the edge of the map |
| Orange trucks | Materials going from a corp's factory to its other districts |
| Teal drones | Samples going from a corp's clinic to its other districts |
| Blue drones | The districts a security district protects |
| Brown smoke | A factory, and the districts next door that it angers |
| Tower crane | Something is being built here |
| Steam and a yellow glow | A power plant |
| Blimp | The district with an ad campaign, or else the corp's best earner |
| People with signs behind barriers, police at the end of the street | A protest. It closes the avenue on one side of the district, and traffic goes around |
| The same on two sides | A strike |
| Market stalls and balloons | Calm people, with 15 anger or less |
| Car chase or ambulance | Nothing. One crosses the city every minute or two |
| Dark windows, empty streets and no smoke | A strike |

Avenues between the districts are wide enough to see the traffic from the game's camera.

Matt asked on 2026-12-29 for clearer streets without the wash of puddles, and for cars with as much detail as the people. So the road has plain asphalt, painted lanes, arrows, stop lines and crosswalks, and medians with hedges and street lamps. Lines are never drawn thinner than a pixel. Puddles only gather along the curb. Cars come as sedans, taxis, vans and low sports cars, with a simpler version for the zoomed-out view.

Matt asked on 2026-12-29 for traffic that makes sense, like an ant farm: nobody drives through anybody, police only where something happens, now and then a chase, drones and blimps that wander smoothly, more varied ads, and protests that can be seen. So every car keeps its distance, waits at the lights, changes lanes when there is room and makes way for sirens. The traffic runs on the processor at 30 steps a second, with at most 190 cars, whatever the size of the city. Each income level has three images of ads and each corp two. A corp hangs its own ads on every other block of its districts.

On 2027-01-01 Matt asked for lights that turn red, yellow and green with cars that obey them, and for more believable light in the buildings than the round lamps of the capsule hotel. Every crossing now has a light for each lane, with one of its own for turning left. At yellow, cars that can still stop do so, and nobody passes the line on red except sirens. One lit flat in seven has the television on, the capsule hotel has real windows, and LED lanterns hang from balconies and fire escapes in the poorer areas.

Limits: moving vans, war convoys, scenes for events and playing a quarter on the map come in later steps. Trucks and drones show who supplies whom, and no rule depends on when they arrive. The signs and the traffic change nothing in the game.

Done when:

- Every row in the table follows the state of the game, with a test for each.
- The city keeps 40 frames a second or more on Matt's phone, zoomed out and zoomed in. Nobody has measured it there yet.

How to test: install `corpo-debug.apk`, buy a factory and a second district, and look for the trucks between them. Upgrade the factory and watch it grow. Then run an ad campaign and see where the blimp goes.
