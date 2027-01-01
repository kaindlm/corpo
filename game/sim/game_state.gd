class_name GameState
extends RefCounted
## Everything that changes during a game. Economy reads it, Actions and TurnRunner change it.

const PLAYER := 0
const RIVAL := 1
const SAVE_VERSION := 5
const FIELDS: Array[String] = [
	"turn",
	"truce_until",
	"war",
	"peace_until",
	"city_hall",
	"landslides",
	"vote_shift",
	"used_events",
	"recap",
	"result"
]

var turn := 1
var corps: Array[Corp] = []
var districts: Array[District] = []
## What the player has to go through this turn. See Alerts for the fields.
var alerts: Array[Dictionary] = []
## Schemes are off until this turn.
var truce_until := 0
## Empty in peacetime, then {"attacker": corp, "aim": a Rules.WAR_AIMS, "target": district
## or -1, "score": float, "turns": int}. A positive score favors the attacker.
var war := {}
## No war can start before this turn.
var peace_until := Rules.FIRST_WAR_TURN
## The corp that won the last election, or District.NOBODY before the first one.
var city_hall := District.NOBODY
## Elections each corp has won by a landslide.
var landslides: Array = [0, 0]
## Percent of the vote a won war moves to the player in the next election, or away from them.
var vote_shift := 0
var used_events: Array = []
## What happened last quarter, or empty in the first one. See Recap.
var recap := {}
## Empty while the game is on, then {"won": bool, "reason": String}.
var result := {}
## Steps of the walkthrough that are left. See Walkthrough.
var lessons: Array[String] = []
var rng := RandomNumberGenerator.new()


static func start(player_corp: String, game_seed: int) -> GameState:
	var state := GameState.new()
	state.rng.seed = game_seed
	var ids: Array[String] = [player_corp]
	for id: String in Rules.CORPS:
		if id != player_corp:
			ids.append(id)
	for i in ids.size():
		var corp := Corp.new()
		corp.index = i
		corp.id = ids[i]
		state.corps.append(corp)
	for i in Rules.DISTRICTS:
		var district := District.new()
		district.index = i
		district.industry = Rules.DISTRICT_START[i]
		district.income_level = Rules.START_INCOME_LEVELS[i]
		if district.is_vacant():
			district.population = Rules.LOT_POPULATION
		state.districts.append(district)
	state._settle(PLAYER, Rules.PLAYER_START)
	state._settle(RIVAL, Rules.RIVAL_START)
	state.alerts.append(Alerts.welcome(state))
	return state


func player() -> Corp:
	return corps[PLAYER]


func rival() -> Corp:
	return corps[RIVAL]


func opponent(corp: Corp) -> Corp:
	return corps[1 - corp.index]


func owned_by(corp: Corp) -> Array[District]:
	return districts.filter(func(d: District) -> bool: return d.owner == corp.index)


func neighbors(district: District) -> Array[District]:
	var found: Array[District] = []
	for i in Rules.neighbors(district.index):
		found.append(districts[i])
	return found


func is_over() -> bool:
	return not result.is_empty()


func has_truce() -> bool:
	return turn < truce_until


func is_at_war() -> bool:
	return not war.is_empty()


func to_data() -> Dictionary:
	var data := {"version": SAVE_VERSION, "seed": rng.seed, "rng": rng.state}
	for field in FIELDS:
		data[field] = get(field)
	data.corps = corps.map(func(c: Corp) -> Dictionary: return c.to_data())
	data.districts = districts.map(func(d: District) -> Dictionary: return d.to_data())
	data.alerts = alerts.duplicate(true)
	data.lessons = lessons
	return data.duplicate(true)


## Returns null if the data comes from an older version of the game.
static func from_data(data: Dictionary) -> GameState:
	if data.get("version") != SAVE_VERSION:
		return null
	var state := GameState.new()
	for field in FIELDS:
		state.set(field, data[field])
	for corp: Dictionary in data.corps:
		state.corps.append(Corp.from_data(corp))
	for district: Dictionary in data.districts:
		state.districts.append(District.from_data(district))
	state.alerts.assign(data.alerts)
	# Games saved before there was a walkthrough go on without one.
	state.lessons.assign(data.get("lessons", []))
	state.rng.seed = data.seed
	state.rng.state = data.rng
	return state


func _settle(corp: int, places: Array[int]) -> void:
	for i in places.size():
		var district := districts[places[i]]
		district.owner = corp
		district.industry = Rules.CORPS[corps[corp].id].start[i]
		district.population = Rules.START_POPULATION
		district.appoint_leader()
