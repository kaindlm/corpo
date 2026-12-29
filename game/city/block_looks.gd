class_name BlockLooks
extends RefCounted
## The looks of a city block. Each income level has five, and none is used for anything else.

const FOLDER := "res://assets/city/blocks/"
## wear is how dirty and broken things are, shine is how strongly the street reflects.
const LEVELS := {
	"high": {"wear": 0.12, "smog": 0.6, "shine": 0.5, "searchlight": false, "exposure": 5.0},
	"high_middle":
	{"wear": 0.25, "smog": 0.65, "shine": 0.6, "searchlight": false, "exposure": 5.0},
	"middle": {"wear": 0.42, "smog": 0.8, "shine": 0.7, "searchlight": false, "exposure": 5.0},
	"low_middle": {"wear": 0.8, "smog": 0.95, "shine": 0.9, "searchlight": false, "exposure": 5.8},
	"low": {"wear": 1.0, "smog": 1.0, "shine": 1.0, "searchlight": true, "exposure": 5.0},
	"slums": {"wear": 1.1, "smog": 1.25, "shine": 0.9, "searchlight": true, "exposure": 6.6},
}
## The looks of each level. The first one is the block Matt saw first, and shares the level's name.
const SKINS := {
	"high": ["high", "glass_spires", "deck_villas", "marina_club", "park_hotel"],
	"high_middle": ["high_middle", "courtyard_flats", "condo_towers", "design_offices", "school"],
	"middle": ["middle", "midrise_rows", "supermarket_tower", "tram_plaza", "townhouses"],
	"low_middle": ["low_middle", "panel_blocks", "walk_ups", "garage_flats", "bus_depot"],
	"low": ["low", "tenement_yard", "overpass_flats", "arcade_street", "capsule_hotel"],
	"slums": ["slums", "pipeline_shacks", "collapsed_tower", "billboard_camp", "scrap_yard"],
}
## In the order of Rules.INCOME_LEVELS.
const BY_INCOME: Array[String] = ["slums", "low", "low_middle", "middle", "high_middle", "high"]


## The blocks of a district and those next door look different, and an upgrade changes them.
static func look_for(district: District, part := 0) -> String:
	var looks: Array = SKINS[level_for(district)]
	return looks[(district.index + part + district.level - 1) % looks.size()]


static func level_for(district: District) -> String:
	return BY_INCOME[district.income_level]
