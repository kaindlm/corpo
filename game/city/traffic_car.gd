class_name TrafficCar
extends RefCounted
## One vehicle in TrafficSim: where it is, where it wants to go and how fast it drives.

enum { ROAD, CROSSING, GONE }

const LENGTHS := {
	"sedan": 4.5,
	"taxi": 4.5,
	"wedge": 4.6,
	"van": 5.1,
	"truck": 11.4,
	"police": 4.5,
	"ambulance": 5.1
}

var kind: String
var color: Color
var long: float
var top: float
## Lights and siren on. The others let it through.
var is_urgent := false
## Which district it belongs to, or -1.
var home := -1
## Which of the trucks it is, or -1.
var order := -1
var place := ROAD
var road: int
var lane := 0
## Still partly in this lane while it changes to the other.
var old_lane := 0
var shift := 1.0
## Metres along the road, or along the path of the turn.
var far := 0.0
var speed := 0.0
## The road where it wants to be, and whether it parks there or leaves the map by it.
var goal: int
var parks := false
var turn := RoadNetwork.STRAIGHT
var granted := false
## The turn that brought it onto this road, and the road before.
var last_turn := -1
var last_road := -1
## On its way into a garage, or out of one.
var entering := false
var leaving := false
var braking := false
## Seconds until it may think about overtaking again.
var rest := 0.0


func _init(the_kind: String, the_color: Color, the_top: float) -> void:
	kind = the_kind
	color = the_color
	top = the_top
	long = LENGTHS[the_kind]


func is_in(which: int) -> bool:
	return lane == which or (shift < 1.0 and old_lane == which)
