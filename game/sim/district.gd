class_name District
extends RefCounted
## One district of the city.

const NOBODY := -1
const FIELDS: Array[String] = [
	"index",
	"industry",
	"owner",
	"level",
	"branch",
	"next_branch",
	"tier",
	"anger",
	"campaigned",
	"wellness",
	"building",
	"opening",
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
## A key of Trees.BRANCHES for its industry, or empty at level 1.
var branch := ""
## The branch that the next upgrade gives it, while it has none.
var next_branch := ""
var tier := 0
var anger := Rules.START_ANGER
var campaigned := false
## Quarters that a wellness program still runs. See Relations.
var wellness := 0
## Quarters until an upgrade or a new building is done, or 0. See Works.
var building := 0
## Whether that is a new building, which earns and makes nothing yet.
var opening := false
## An index into Rules.INCOME_LEVELS, from slums to high.
var income_level := 0
## Points toward the next income level, up or down.
var drift := 0
var population := Rules.START_POPULATION
## The corp this district threw out, and the turn when it will talk to them again.
var grudge_against := NOBODY
var grudge_until := 0
## Who runs it for its owner, or null while it is independent.
var leader: Leader


## What the leader's skills give of one thing. See Skills.
func skill(what: String) -> float:
	return leader.sum(what) if leader else 0.0


func title() -> String:
	return Rules.DISTRICT_NAMES[index]


func is_vacant() -> bool:
	return industry.is_empty()


## Whether it has this industry and is open for business.
func runs(kind: String) -> bool:
	return industry == kind and not opening


func tier_name(which := tier) -> String:
	return Rules.INDUSTRIES[industry].tiers[which]


func income_level_name() -> String:
	return Rules.INCOME_LEVELS[income_level]


func refuses(corp: int, turn: int) -> bool:
	return grudge_against == corp and turn < grudge_until


## How many of the first two buildings of this branch it has. Each one adds the same again.
func steps(which: String) -> int:
	return clampi(level - 1, 0, Rules.MAX_LEVEL - Trees.FORK_LEVEL) if branch == which else 0


## Whether it has the last building of this branch.
func has_top(which: String) -> bool:
	return branch == which and level >= Rules.MAX_LEVEL


## Some districts never strike. See Trees.
func is_on_strike() -> bool:
	return anger >= Rules.STRIKE and not has_top("robots")


## The harshest tier its level allows.
func harshest_tier() -> int:
	var best := 0
	for which in Rules.TIER_LEVEL.size():
		if level >= Rules.TIER_LEVEL[which]:
			best = which
	return best


func upgrade() -> void:
	level += 1
	if branch.is_empty():
		branch = next_branch
	next_branch = ""
	income_level = mini(income_level + 1, Rules.INCOME_LEVELS.size() - 1)


func appoint_leader() -> void:
	leader = Leader.appoint("leader", index * 2 + owner)


func add_anger(amount: int) -> void:
	anger = clampi(anger + amount, 0, Rules.REVOLT)


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	data.leader = leader.to_data() if leader else {}
	return data


static func from_data(data: Dictionary) -> District:
	var district := District.new()
	for field in FIELDS:
		# Games saved before the wellness program go on without one.
		district.set(field, data.get(field, district.get(field)))
	district.leader = Leader.from_data(data.leader)
	return district
