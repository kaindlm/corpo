class_name Walkthrough
extends RefCounted
## What the advisor shows the player in a first game, one step at a time. GameState.lessons has the
## steps that are left. A step waits until it fits, and is done once the player has found it.

## Named after the advisor's lines. The first one that fits comes up.
const STEPS: Array[String] = [
	"goal",
	"target",
	"own",
	"anger",
	"price",
	"pick",
	"for_sale",
	"buy",
	"figures",
	"lab",
	"end",
	"recap",
	"war",
	"protest",
	"upgrade",
	"branch",
	"wait",
	"level",
	"leader",
	"captain",
	"rival",
	"mercs",
	"election",
]
## The first quarter can't end before these are done.
const FIRST: Array[String] = [
	"goal", "target", "own", "anger", "price", "pick", "for_sale", "buy", "figures", "lab"
]
## She says these over the first alert.
const ON_ALERT: Array[String] = ["goal", "target"]
## These only have to be read, or may be turned down. The others end when the player does them.
const READ: Array[String] = [
	"goal",
	"target",
	"anger",
	"price",
	"buy",
	"figures",
	"recap",
	"upgrade",
	"protest",
	"branch",
	"wait",
	"level",
	"leader",
	"captain"
]
## These need a district of this kind to be open. Until it is, she asks for it again.
const INSIDE := {"anger": "own", "price": "own", "pick": "own", "buy": "for_sale"}
## These may never come up, so the walkthrough counts as finished without them.
const CHANCE: Array[String] = [
	"war", "protest", "upgrade", "branch", "wait", "level", "leader", "captain"
]
const FIRST_UPGRADE_TURN := 2
const RIVAL_TURN := 3
const MERCS_TURN := 4


static func begin(state: GameState) -> void:
	state.lessons.assign(STEPS)


## The step that fits now, or nothing. "open" is the district on the strip, or -1.
static func next(state: GameState, reading_alert: bool, open: int) -> String:
	if reading_alert:
		if state.alerts and state.alerts[0].has("recap"):
			return "recap" if "recap" in state.lessons else ""
		for step in ON_ALERT:
			if step in state.lessons:
				return step
		return ""
	if not state.alerts.is_empty():
		return ""
	for step: String in STEPS:
		if step in state.lessons and _fits(step, state, open):
			var outside: String = INSIDE.get(step, "")
			return outside if outside and not _is_inside(outside, state, open) else step
	return ""


## Whether the first quarter has to wait for the walkthrough.
static func holds_turn(state: GameState) -> bool:
	var is_due := func(step: String) -> bool:
		return step in state.lessons and _fits(step, state, -1)
	return state.turn == 1 and FIRST.any(is_due)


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
		"target": state.turn > 1 or state.alerts.is_empty(),
		"end": state.turn > 1,
		"lab": player.researching != "" or not player.techs.is_empty(),
		"recap": state.turn > 2,
		"mercs": player.team_level > 0,
		"branch": state.owned_by(player).any(_is_building),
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
		"pick": mine.map(func(d: District) -> int: return d.tier),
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
		"wait", "level", "leader":
			for district in state.owned_by(state.player()):
				if _shows(step, district):
					found.append(district.index)
					break
		"branch":
			if open in _able("upgrade", state) and state.districts[open].level == 1:
				found.append(open)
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
		"own", "anger", "price", "pick":
			fits = not state.owned_by(state.player()).is_empty()
		"upgrade":
			fits = turn >= FIRST_UPGRADE_TURN and not _able(step, state).is_empty()
		"for_sale", "buy":
			fits = not places("for_sale", state, open).is_empty()
		"lab":
			fits = Rules.TECHS.keys().any(
				func(tech: String) -> bool: return Actions.can_research(state.player(), tech)
			)
		"captain":
			fits = state.player().captain != null and state.player().captain.points() > 0
		"branch":
			fits = "upgrade" not in state.lessons and not places(step, state, open).is_empty()
		"recap":
			fits = false
		"protest", "wait", "level", "leader":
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


static func _shows(step: String, district: District) -> bool:
	match step:
		"wait":
			return _is_building(district)
		"level":
			return district.level > 1
	return district.leader != null and district.leader.points() > 0


static func _is_building(district: District) -> bool:
	return district.building > 0


static func _is_inside(kind: String, state: GameState, open: int) -> bool:
	var owner := GameState.PLAYER if kind == "own" else District.NOBODY
	return open >= 0 and state.districts[open].owner == owner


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
