class_name Rules
extends RefCounted
## Every number and rule table for the city. Money is in millions of dollars.

const COLUMNS := 3
const DISTRICTS := 9
const LAST_TURN := 24
const DISTRICTS_TO_WIN := 6

const PROTEST := 50
const STRIKE := 75
const REVOLT := 100
const PROTEST_INCOME := 0.75
const STRIKE_INCOME := 0.0
const ANGER_AFTER_REVOLT := 40
const GRUDGE_TURNS := 5

const START_CASH := 60
const START_ANGER := 20
const MAX_LEVEL := 3
const LEVEL_INCOME: Array[float] = [0.0, 1.0, 1.7, 2.5]
const TIER_INCOME: Array[float] = [1.0, 1.35, 1.75, 2.3]
const TIER_ANGER: Array[int] = [-7, 1, 7, 14]
const UPGRADE_COST: Array[int] = [0, 50, 90]
const LOT_COST := 40
const VALUE_PER_INCOME := 6
## Each district a corp already owns makes the next one this much dearer.
const EXPANSION_PREMIUM := 0.25

const CAMPAIGN_COST: Array[int] = [0, 15, 26, 40]
const CAMPAIGN_CALM := 15
const RESEARCH_TURNS := 3

const STIR_COST := 20
const STIR_ANGER := 25
const STIR_CHANCE := 0.7
const STEAL_COST := 25
const STEAL_CHANCE := 0.5
const CAUGHT_ANGER := 6
const TRUCE_COST := 30
const TRUCE_TURNS := 4
const FORCED_SALE_PRICE := 1.8

## Quarter: income per quarter the board expects by then.
const BOARD_TARGETS := {4: 45, 8: 85, 12: 125, 16: 165, 20: 200}
const BOARD_BONUS := 30
const BOARD_PATIENCE := 3

const POWER_BONUS := 0.2
const SICKNESS_BONUS := 0.3
const WORKERS_BONUS := 0.12
const SMOG_ANGER := 2
const MEDIA_CALM := 2

const INDUSTRIES := {
	"power":
	{
		"name": "Power",
		"income": 10,
		"effect": "Districts next door earn 20% more.",
		"tiers": ["Flat rate", "Peak pricing", "Lights by subscription", "Pay per lumen"],
	},
	"factory":
	{
		"name": "Factory",
		"income": 14,
		"effect": "Smog adds 2 anger a quarter next door.",
		"tiers": ["Paid breaks", "Unpaid breaks", "Break subscriptions", "Indentured contracts"],
	},
	"clinic":
	{
		"name": "Clinic",
		"income": 10,
		"effect": "Earns 30% more for each factory next door.",
		"tiers": ["Care for everyone", "Members first", "Ads during surgery", "Care by auction"],
	},
	"housing":
	{
		"name": "Housing",
		"income": 9,
		"effect": "Earns 12% more for each working district next door.",
		"tiers": ["Yearly leases", "Weekly leases", "Rent by the hour", "Doors charge per use"],
	},
	"media":
	{
		"name": "Media",
		"income": 9,
		"effect": "Calms your districts next door by 2 anger a quarter.",
		"tiers": ["Free feed", "Ads every minute", "Mute costs extra", "Ads in dreams"],
	},
	"security":
	{
		"name": "Security",
		"income": 8,
		"effect": "Rivals can't stir up trouble here or in your districts next door.",
		"tiers":
		["Answers every call", "Answers paid calls", "Protection plans", "Crime sold separately"],
	},
}

const TECHS := {
	"billing":
	{
		"name": "Predictive billing",
		"cost": 45,
		"effect": "All your districts earn 15% more. Customers are charged before they decide.",
	},
	"sedatives":
	{
		"name": "Ad-funded sedatives",
		"cost": 45,
		"effect": "Anger falls by 2 more each quarter in all your districts.",
	},
	"concrete":
	{
		"name": "Optimistic concrete",
		"cost": 30,
		"effect": "Upgrades cost 25% less. The safety margin was mostly margin.",
	},
	"apologies":
	{
		"name": "Automated apologies",
		"cost": 30,
		"effect": "Apology campaigns calm 10 more anger. Nobody has to mean it.",
	},
	"scabs":
	{
		"name": "Android strikebreakers",
		"cost": 40,
		"effect": "Districts on strike still earn half.",
	},
}
const BILLING_BONUS := 0.15
const SEDATIVES_CALM := 2
const CONCRETE_DISCOUNT := 0.75
const APOLOGY_EXTRA := 10
const SCABS_INCOME := 0.5

const CORPS := {
	"lagoon":
	{
		"name": "Lagoon Network",
		"home": "Lagos",
		"start": ["media", "housing"],
		"strength": "Apology campaigns cost a third less.",
		"weakness": "Upgrades cost 20% more.",
		"campaign_price": 0.67,
		"upgrade_price": 1.2,
	},
	"bridge":
	{
		"name": "Ninth Bridge Robotics",
		"home": "Seoul",
		"start": ["factory", "power"],
		"strength": "Upgrades cost 10% less.",
		"weakness": "Apology campaigns cost a third more.",
		"campaign_price": 1.33,
		"upgrade_price": 0.9,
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
