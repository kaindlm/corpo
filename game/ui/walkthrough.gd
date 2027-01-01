class_name Walkthrough
extends RefCounted
## What the advisor shows the player in a first game, one step at a time. GameState.lessons has the
## steps that are left. A step waits until it fits, and is done once the player has found it.

## Named after the advisor's lines. The first one that fits comes up.
const STEPS: Array[String] = [
	"goal",
	"own",
	"price",
	"for_sale",
	"lab",
	"end",
	"war",
	"protest",
	"upgrade",
	"rival",
	"mercs",
	"election",
]
## These may never come up, so the walkthrough counts as finished without them.
const CHANCE: Array[String] = ["war", "protest"]
const FIRST_UPGRADE_TURN := 2
const RIVAL_TURN := 3
const MERCS_TURN := 4


static func begin(state: GameState) -> void:
	state.lessons.assign(STEPS)


## The step that fits now, or nothing. "open" is the district on the strip, or -1.
static func next(state: GameState, reading_alert: bool, open: int) -> String:
	if reading_alert:
		return "goal" if "goal" in state.lessons else ""
	if not state.alerts.is_empty():
		return ""
	for step: String in STEPS:
		if step in state.lessons and _fits(step, state, open):
			return step
	return ""


## Ends a step. Returns whether it was still to come.
static func finish(state: GameState, step: String) -> bool:
	if step not in state.lessons:
		return false
	state.lessons.erase(step)
	if state.lessons.is_empty():
		SaveFile.set_walkthrough_on(false)
	return true


## Ends the steps that the state of the game shows are done.
static func settle(state: GameState) -> bool:
	var player := state.player()
	var done := {
		"goal": state.turn > 1 or state.alerts.is_empty(),
		"end": state.turn > 1,
		"lab": player.researching != "" or not player.techs.is_empty(),
		"mercs": player.team_level > 0,
	}
	var changed := false
	for step: String in done:
		if done[step]:
			changed = finish(state, step) or changed
	return changed


## After most of a walkthrough, the next new game starts without one.
static func retire(state: GameState) -> void:
	if state.lessons and state.lessons.all(func(step: String) -> bool: return step in CHANCE):
		SaveFile.set_walkthrough_on(false)


## What a move can change that ends a step. Compare it before and after with "finish_moves".
static func snapshot(state: GameState) -> Dictionary:
	var mine := state.owned_by(state.player())
	return {
		"price": mine.map(func(d: District) -> int: return d.tier),
		"upgrade": mine.map(func(d: District) -> int: return d.building),
		"protest": mine.map(func(d: District) -> bool: return d.campaigned),
	}


static func finish_moves(state: GameState, before: Dictionary) -> void:
	var after := snapshot(state)
	for step: String in before:
		# Buying a district is none of these.
		if before[step].size() == after[step].size() and before[step] != after[step]:
			finish(state, step)


## The districts on the map that a step is about.
static func places(step: String, state: GameState, open: int) -> Array[int]:
	var found: Array[int] = []
	match step:
		"own":
			var first: int = Rules.PLAYER_START[0]
			if state.districts[first].owner != GameState.PLAYER:
				first = state.owned_by(state.player())[0].index
			found.append(first)
		"for_sale":
			for district in state.districts:
				if district.owner == District.NOBODY:
					found.append(district.index)
		"upgrade", "protest":
			var able := _able(step, state)
			if open in able:
				found.append(open)
			elif able:
				found.append(able[0])
	return found


static func _fits(step: String, state: GameState, open: int) -> bool:
	var turn := state.turn
	var fits := true
	match step:
		"own":
			fits = not state.owned_by(state.player()).is_empty()
		"price":
			fits = open >= 0 and state.districts[open].owner == GameState.PLAYER
		"upgrade":
			fits = turn >= FIRST_UPGRADE_TURN and not _able(step, state).is_empty()
		"for_sale", "protest":
			fits = not places(step, state, open).is_empty()
		"rival":
			fits = turn >= RIVAL_TURN
		"mercs":
			fits = turn >= MERCS_TURN and not state.is_at_war()
		"war":
			fits = state.is_at_war() and state.player().team_level > 0
		"election":
			fits = turn in Rules.ELECTION_TURNS or turn + 1 in Rules.ELECTION_TURNS
	return fits


## The player's districts that can be upgraded, or that protest and can get an apology.
static func _able(step: String, state: GameState) -> Array[int]:
	var player := state.player()
	var found: Array[int] = []
	for district in state.owned_by(player):
		var can := Actions.can_upgrade(state, player, district)
		if step == "protest":
			can = district.anger >= Rules.PROTEST and Actions.can_campaign(player, district)
		if can:
			found.append(district.index)
	return found
