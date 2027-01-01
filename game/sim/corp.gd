class_name Corp
extends RefCounted
## One corporation. The player and the rival have exactly the same fields.

const FIELDS: Array[String] = [
	"index",
	"id",
	"cash",
	"science",
	"materials",
	"influence",
	"pledge",
	"techs",
	"researching",
	"schemes",
	"strikes",
	"team_level",
	"plan"
]

var index := 0
## A key of Rules.CORPS.
var id := ""
var cash := Rules.START_CASH
var science := 0
var materials := Rules.START_MATERIALS
var influence := Rules.START_INFLUENCE
## Percent of its influence it will spend on the next election. It stays until it is changed.
var pledge := 50
var techs: Array[String] = []
var researching := ""
## How many schemes it has run this turn. See Economy.scheme_limit.
var schemes := 0
## Board targets missed so far.
var strikes := 0
## The merc team, or 0 without one.
var team_level := 0
## A key of Rules.PLAN_NAMES. It stays until it is changed.
var plan := "guard"


func title() -> String:
	return Rules.CORPS[id].name


func has_tech(tech: String) -> bool:
	return tech in techs


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	data.techs = techs.duplicate()
	return data


static func from_data(data: Dictionary) -> Corp:
	var corp := Corp.new()
	for field in FIELDS:
		if field != "techs":
			corp.set(field, data[field])
	corp.techs.assign(data.techs)
	return corp
