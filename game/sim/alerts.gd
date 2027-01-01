class_name Alerts
extends RefCounted
## Writes the alerts that drive a turn. An alert has a "title" and a "text", which can be empty,
## and may have:
## "facts", a list of [icon, figure, name, explanation], shown as icons,
## "recap" and "earned", what happened last quarter, see Recap,
## "goto", the index of a district, and
## "options", which makes it a decision. See Events.


static func welcome(state: GameState) -> Dictionary:
	var due := Economy.next_board_turn(1)
	var target: int = Rules.BOARD_TARGETS[due]
	return {
		"title": "Your first quarter",
		"text": "%s has made you regional director of Port Clause." % state.player().title(),
		"facts":
		[
			[
				"target",
				"$%dM by Q%d" % [target, due],
				"Board target",
				(
					"What the board wants you to earn a quarter. Miss %d targets and you are fired."
					% Rules.BOARD_PATIENCE
				)
			],
			[
				"land",
				"%d of %d" % [Rules.DISTRICTS_TO_WIN, Rules.DISTRICTS],
				"Districts to win",
				"Own this many before %s does." % state.rival().title()
			],
		],
	}
