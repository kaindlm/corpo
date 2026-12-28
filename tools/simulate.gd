extends SceneTree
## Plays many games with different player habits and prints how each one does.
## Run: godot --headless --path . -s res://tools/simulate.gd -- [corp]

const GAMES := 100


func _init() -> void:
	var chosen := OS.get_cmdline_user_args()
	for corp: String in Rules.CORPS if chosen.is_empty() else chosen:
		for habit: String in SimPlayer.HABITS:
			_report(corp, habit)
	quit()


func _report(corp: String, habit: String) -> void:
	var wins := 0
	var turns := 0
	var alerts := 0
	var endings := {}
	var missed := 0
	for i in GAMES:
		var game := SimPlayer.play_game(corp, habit, i + 1)
		var state: GameState = game.state
		wins += int(state.result.won)
		turns += state.turn
		missed += state.player().strikes
		alerts += game.alerts
		var key: String = ("won " if state.result.won else "lost ") + _ending(state)
		endings[key] = endings.get(key, 0) + 1
	print(
		(
			"%s %-9s wins %3d%%  length %.1f turns  %.1f alerts a turn  %.1f targets missed  %s"
			% [
				corp,
				habit,
				wins * 100 / GAMES,
				turns / float(GAMES),
				float(alerts) / turns,
				missed / float(GAMES),
				endings
			]
		)
	)


func _ending(state: GameState) -> String:
	if state.player().strikes >= Rules.BOARD_PATIENCE:
		return "fired"
	return "at the end" if state.turn >= Rules.LAST_TURN else "early"
