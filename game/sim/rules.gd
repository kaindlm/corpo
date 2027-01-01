class_name Rules
extends RefCounted
## Every number and rule table for the city. Money is in millions of dollars.

const COLUMNS := 3
const DISTRICTS := 9
const LAST_TURN := 24
const DISTRICTS_TO_WIN := 7

const PROTEST := 50
const STRIKE := 75
const REVOLT := 100
const PROTEST_INCOME := 0.75
const STRIKE_INCOME := 0.0
const ANGER_AFTER_REVOLT := 40
const GRUDGE_TURNS := 5

const START_CASH := 60
const START_ANGER := 20
const MAX_LEVEL := 4
const LEVEL_INCOME: Array[float] = [0.0, 1.0, 1.7, 2.5, 3.2]
const TIER_INCOME: Array[float] = [1.0, 1.35, 1.75, 2.3]
const TIER_ANGER: Array[int] = [-7, 1, 7, 14]
## The level a district needs for each tier.
const TIER_LEVEL: Array[int] = [1, 1, 2, 3]
const UPGRADE_COST: Array[int] = [0, 50, 100, 200]
## The next three start at level 1 too. Upgrades need one resource, by industry, besides cash.
const UPGRADE_MATERIALS: Array[int] = [0, 8, 16, 26]
const UPGRADE_UNITS: Array[int] = [0, 4, 8, 12]
const UPGRADE_TIME: Array[int] = [0, 2, 2, 3]
const UPGRADE_RESOURCE := {
	"power": "materials",
	"factory": "materials",
	"clinic": "science",
	"housing": "materials",
	"media": "influence",
	"security": "materials",
}
const BUILD_TIME := 2
## By the step of a project in its tree.
const RESEARCH_TIME: Array[int] = [2, 2, 3]
## What each missing point of science costs when a project starts.
const SCIENCE_PRICE := 8
const TRAIN_TIME := 2
const HIRE_TIME := 1
const LOT_COST := 40
const VALUE_PER_INCOME := 6
## Each district a corp already owns makes the next one this much dearer.
const EXPANSION_PREMIUM := 0.25

const CAMPAIGN_COST: Array[int] = [0, 10, 18, 28, 38]
const CAMPAIGN_CALM := 15

const STIR_COST := 20
const STIR_ANGER := 25
## Minus the security rating of the district, as a share.
const STIR_CHANCE := 0.9
const STEAL_COST := 25
const STEAL_CHANCE := 0.5
const BEST_ODDS := 0.95
const SCHEMES := 1
const CAUGHT_ANGER := 6
const TRUCE_COST := 30
const TRUCE_TURNS := 4
const FORCED_SALE_PRICE := 1.8

## Quarter: income per quarter the board expects by then.
const BOARD_TARGETS := {4: 30, 8: 45, 12: 65, 16: 90, 20: 115}
const BOARD_BONUS := 30
const BOARD_PATIENCE := 3

const SICKNESS_BONUS := 0.3
const WORKERS_BONUS := 0.08
const SMOG_ANGER := 2
const MEDIA_CALM := 1

const TEAM_COST := 25
const TEAM_MATERIALS := 3
const TEAM_UPKEEP := 4
const TRAIN_COST := 25
const TRAIN_MATERIALS := 5
const MAX_TEAM_LEVEL := 4
## Each plan beats the next one, and the last beats the first.
const PLANS: Array[String] = ["press", "raid", "guard"]
const PLAN_NAMES := {"press": "Press", "raid": "Raid", "guard": "Guard"}
const GUARD_SECURITY := 15
const PRESS_ANGER := 1
const RAID_CASH := 8

## What leaders and captains learn from each quarter. See Leader.
const CALM_EXPERIENCE := 1
const UPGRADE_EXPERIENCE := 2
const PEACE_EXPERIENCE := 1
const WAR_EXPERIENCE := 3
const TRAIN_EXPERIENCE := 2
const VICTORY_EXPERIENCE := 5

const WAR_AIMS: Array[String] = ["district", "money", "votes"]
const WAR_COST := 20
const FIRST_WAR_TURN := 5
const WAR_TURNS := 6
const PEACE_TURNS := 5
const WAR_ANGER := 2
## A war ends at once when the score reaches WAR_GOAL. After WAR_TURNS, anything within WAR_DRAW of
## zero is a draw.
const WAR_GOAL := 60
const WAR_DRAW := 12
const WAR_SWING := 9
const WAR_LUCK := 8
const REPARATIONS := 60
const OCCUPIED_ANGER := 45

const ELECTION_TURNS: Array[int] = [6, 12, 18]
const CITY_HALL_INCOME := 0.1
## In percent of the vote.
const VOTES_TO_WIN := 50
const LANDSLIDE_VOTES := 60
const WAR_VOTES := 10

const START_INFLUENCE := 4
const BASE_INFLUENCE := 2
const MEDIA_INFLUENCE := 1
const START_MATERIALS := 6
const START_SCIENCE := 10
const BASE_SCIENCE := 2
const BASE_MATERIALS := 3
const CLINIC_SCIENCE := 2
const FACTORY_MATERIALS := 2
const BUILD_MATERIALS := 4

## Every level of a district that isn't a power district uses 1 power.
const BASE_POWER := 5
const PLANT_POWER := 5

const BASE_SECURITY := 20
const OWN_SECURITY := 40
const NEXT_DOOR_SECURITY := 25
const MOST_SECURITY := 90

const INCOME_LEVELS: Array[String] = [
	"Slums", "Low income", "Low-middle income", "Middle income", "High-middle income", "High income"
]
const INCOME_LEVEL_PAY: Array[float] = [0.8, 0.87, 0.95, 1.0, 1.05, 1.1]
## Points a quarter for each tier. A district moves one income level at INCOME_LEVEL_STEP points.
const TIER_DRIFT: Array[int] = [1, 0, -1, -2]
const STRIKE_DRIFT := -1
const INCOME_LEVEL_STEP := 5

const START_POPULATION := 60000
const LOT_POPULATION := 20000
const HOMES := 70000
const HOUSING_HOMES := 110000
const EMPTY_HOMES_INCOME := 0.5
const MOVING_IN := 0.2
const PROTEST_LEAVING := 0.06
const STRIKE_LEAVING := 0.12

const INDUSTRIES := {
	"power":
	{
		"name": "Power",
		"income": 10,
		"effect": "Powers 5 district levels for each of its own.",
		"tiers": ["Flat rate", "Smart peak pricing", "Light subscriptions", "Pay per lumen"],
	},
	"factory":
	{
		"name": "Factory",
		"income": 14,
		"effect": "Makes 2 materials a level each quarter. Smog adds 2 anger next door.",
		"tiers": ["Paid breaks", "Flexible breaks", "Break subscriptions", "Lifetime careers"],
	},
	"clinic":
	{
		"name": "Clinic",
		"income": 10,
		"effect":
		"Makes 2 science a level each quarter. Earns 30% more for each factory next door.",
		"tiers":
		["Care for everyone", "Members-first care", "Sponsored surgery", "Care by auction"],
	},
	"housing":
	{
		"name": "Housing",
		"income": 9,
		"effect": "Has the most homes. Earns 8% more for each working district next door.",
		"tiers": ["Yearly leases", "Flexible leases", "Homes by the hour", "Pay-per-use doors"],
	},
	"media":
	{
		"name": "Media",
		"income": 9,
		"effect":
		"Makes 1 influence a level each quarter. Calms your districts next door by 1 anger a quarter.",
		"tiers": ["Free feed", "Enriched feed", "Premium mute", "Sponsored dreams"],
	},
	"security":
	{
		"name": "Security",
		"income": 8,
		"effect": "Adds 40 security here and 25 in your districts next door.",
		"tiers": ["Answers every call", "Priority callers", "Protection plans", "Crime forecasts"],
	},
}

const TECHS := Trees.PROJECTS
const BILLING_BONUS := 0.15
const SEDATIVES_CALM := 2
const CONCRETE_DISCOUNT := 0.75
const APOLOGY_EXTRA := 10
const SCABS_INCOME := 0.5

## Ways to calm a district. "price" counts in campaign costs, and "units" is for each level.
const PROGRAMS := {
	"apology":
	{
		"name": "Apology pop-ups",
		"icon": "ads",
		"about": "An apology on every screen. Residents can close it after 30 seconds.",
		"price": 1.0,
		"resource": "influence",
		"units": 1,
		"calm": 15,
	},
	"donation":
	{
		"name": "Charitable donation",
		"icon": "bundles",
		"about": "Gives to the Better Neighborhoods Foundation, which we founded and own.",
		"price": 2.5,
		"resource": "influence",
		"units": 1,
		"calm": 25,
		"back": 0.3,
	},
	"wellness":
	{
		"name": "Wellness program",
		"icon": "air",
		"about": "Adds something calming to the air supply. Residents report feeling fine.",
		"price": 3.0,
		"resource": "science",
		"units": 3,
		"calm": 10,
		"quarters": 3,
	},
	"relocation":
	{
		"name": "Relocation program",
		"icon": "patrols",
		"about": "Finds our most vocal critics a quieter home. The van comes at 4 AM.",
		"price": 4.0,
		"resource": "influence",
		"units": 2,
		"calm": 50,
	},
}
## The wellness program takes this much off each quarter that it runs.
const WELLNESS_CALM := 6
const BACKFIRE := 0.35
## Every point of security above the base lowers the risk by this much.
const SECURITY_HELP := 0.005
const LEAST_BACKFIRE := 0.1
const BACKFIRE_ANGER := 20
const BACKFIRE_ELSEWHERE := 8
## The share of residents who leave.
const RELOCATED := 0.03

const CORPS := {
	"lagoon":
	{
		"name": "Lagoon Network",
		"home": "Lagos",
		"start": ["media", "housing"],
		"strength": "Community programs cost 10% less.",
		"weakness": "Upgrades cost 10% more.",
		"campaign_price": 0.9,
		"upgrade_price": 1.1,
	},
	"bridge":
	{
		"name": "Ninth Bridge Robotics",
		"home": "Seoul",
		"start": ["factory", "power"],
		"strength": "Upgrades cost 15% less.",
		"weakness": "Community programs cost 10% more.",
		"campaign_price": 1.1,
		"upgrade_price": 0.85,
	},
}

const DISTRICT_NAMES: Array[String] = [
	"Exit Nine",
	"Upper Terms",
	"The Overhang",
	"Saint Invoice",
	"Old Current",
	"Lower Terms",
	"Fine Print",
	"Causeway",
	"Harbor Clause",
]
## What stands in each district before the corps move in. Empty means a vacant lot.
const DISTRICT_START: Array[String] = ["", "", "", "clinic", "power", "housing", "", "", ""]
const START_INCOME_LEVELS: Array[int] = [1, 1, 3, 2, 1, 2, 3, 1, 1]
const PLAYER_START: Array[int] = [8, 7]
const RIVAL_START: Array[int] = [0, 1]


static func neighbors(index: int) -> Array[int]:
	var found: Array[int] = []
	var column := index % COLUMNS
	if index >= COLUMNS:
		found.append(index - COLUMNS)
	if column > 0:
		found.append(index - 1)
	if column < COLUMNS - 1:
		found.append(index + 1)
	if index + COLUMNS < DISTRICTS:
		found.append(index + COLUMNS)
	return found
