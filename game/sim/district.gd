class_name District
extends RefCounted
## One district of the city.

const NOBODY := -1
const FIELDS: Array[String] = [
	"index",
	"industry",
	"owner",
	"level",
	"tier",
	"anger",
	"campaigned",
	"income_level",
	"drift",
	"population",
	"grudge_against",
	"grudge_until"
]

var index := 0
## A key of Rules.INDUSTRIES, or empty for a vacant lot.
var industry := ""
var owner := NOBODY
var level := 1
var tier := 0
var anger := Rules.START_ANGER
var campaigned := false
## An index into Rules.INCOME_LEVELS, from slums to high.
var income_level := 0
## Points toward the next income level, up or down.
var drift := 0
var population := Rules.START_POPULATION
## The corp this district threw out, and the turn when it will talk to them again.
var grudge_against := NOBODY
var grudge_until := 0


func title() -> String:
	return Rules.DISTRICT_NAMES[index]


func is_vacant() -> bool:
	return industry.is_empty()


func tier_name(which := tier) -> String:
	return Rules.INDUSTRIES[industry].tiers[which]


func income_level_name() -> String:
	return Rules.INCOME_LEVELS[income_level]


func refuses(corp: int, turn: int) -> bool:
	return grudge_against == corp and turn < grudge_until


func upgrade() -> void:
	level += 1
	income_level = mini(income_level + 1, Rules.INCOME_LEVELS.size() - 1)


func add_anger(amount: int) -> void:
	anger = clampi(anger + amount, 0, Rules.REVOLT)


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	return data


static func from_data(data: Dictionary) -> District:
	var district := District.new()
	for field in FIELDS:
		district.set(field, data[field])
	return district
