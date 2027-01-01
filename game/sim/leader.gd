class_name Leader
extends RefCounted
## Who runs a district, or the captain of a merc team. Both gain experience, and each new rank
## gives a point for a skill. Nothing here depends on how long a game is.

const FIELDS: Array[String] = ["kind", "name", "experience", "skills"]
const LEADER_NAMES: Array[String] = [
	"Ines Okafor",
	"Park Dae-ho",
	"Lola Vance",
	"Chidi Brandt",
	"Mara Quist",
	"Yusuf Adler",
	"Seo-yeon Lim",
	"Tunde Marsh",
	"Greta Solis",
	"Ikenna Roe",
	"Hye-jin Castell",
	"Bram Adeyemi",
	"Nadia Fell",
	"Min-jun Ortega",
	"Folake Stern",
	"Otto Balogun",
	"Salma Reyes",
	"Kwame Lindt"
]
const CAPTAIN_NAMES: Array[String] = ["Captain Ruiz", "Captain Osei", "Captain Han", "Captain Voss"]

## "leader" or "captain". See Skills.
var kind := "leader"
var name := ""
var experience := 0
var skills: Array[String] = []


static func appoint(new_kind: String, pick: int) -> Leader:
	var made := Leader.new()
	made.kind = new_kind
	var names := LEADER_NAMES if new_kind == "leader" else CAPTAIN_NAMES
	made.name = names[pick % names.size()]
	return made


## The experience that a rank takes. Ranks have no end: 0, 4, 10, 18, 28, 40 and so on.
static func needed(for_rank: int) -> int:
	return (for_rank - 1) * (for_rank + 2)


func rank() -> int:
	var reached := 1
	while experience >= needed(reached + 1):
		reached += 1
	return reached


func points() -> int:
	return rank() - 1 - skills.size()


func can_learn(id: String) -> bool:
	return points() > 0 and is_next(id)


## Whether it is the first skill on its path that is still missing.
func is_next(id: String) -> bool:
	for path: String in Skills.PATHS[kind]:
		for skill: Dictionary in Skills.PATHS[kind][path]:
			if skill.id not in skills:
				if skill.id == id:
					return true
				break
	return false


func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	skills.append(id)
	return true


## Everything that can be learned with the next point.
func open_skills() -> Array[String]:
	var found: Array[String] = []
	for path: String in Skills.PATHS[kind]:
		for skill: Dictionary in Skills.PATHS[kind][path]:
			if is_next(skill.id):
				found.append(skill.id)
	return found


## What all the skills give of one thing, such as "income".
func sum(what: String) -> float:
	var total := 0.0
	for id in skills:
		total += Skills.find(kind, id).gives.get(what, 0)
	return total


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	data.skills = skills.duplicate()
	return data


## Returns null for an empty dictionary, which is how nobody is saved.
static func from_data(data: Dictionary) -> Leader:
	if data.is_empty():
		return null
	var made := Leader.new()
	made.kind = data.kind
	made.name = data.name
	made.experience = data.experience
	made.skills.assign(data.skills)
	return made
