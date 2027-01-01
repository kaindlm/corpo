class_name SkillSheet
extends RefCounted
## Fills a full screen with what a district's leader or the merc captain knows and can learn.

const PATH_NAMES := {
	"squeeze": "Charge more",
	"charm": "Keep calm",
	"foreman": "Build better",
	"assault": "Attack",
	"plunder": "Loot",
	"shield": "Defend",
}


## "place" is the district of a leader, or null for the captain.
static func fill(
	sheet: Sheet, state: GameState, leader: Leader, place: District, act: Callable
) -> void:
	var next := Leader.needed(leader.rank() + 1)
	var learns := "Grows each quarter the district stays below %d anger, and with upgrades."
	learns = learns % Rules.PROTEST
	if place == null:
		learns = "Grows each quarter, faster in a war, and most when you win one."
	var facts: Array[Fact] = []
	if place:
		facts.append(Fact.new(place.industry, place.title(), "District", "What they run."))
	(
		facts
		. append_array(
			[
				Fact.new("rank", str(leader.rank()), "Rank", "Each new rank gives a point."),
				Fact.new("xp", "%d/%d" % [leader.experience, next], "Experience", learns),
				points_fact(leader),
			]
		)
	)
	sheet.heading(leader.name, facts)
	var columns := Look.row(24)
	for path: String in Skills.PATHS[leader.kind]:
		columns.add_child(_path(state, leader, path, act))
	sheet.add(columns)


## A row that opens the skills of a leader or captain.
static func row(leader: Leader, about: String, open: Callable) -> ActionRow:
	var rank := Fact.new("rank", str(leader.rank()), "Rank", "Each new rank gives a point.")
	var face := Fact.new(leader.kind, "", leader.name, about)
	return ActionRow.listed(face, open, [rank, points_fact(leader)], "")


static func points_fact(leader: Leader) -> Fact:
	var points := leader.points()
	var color := Look.me if points else Look.quiet
	return Fact.new("points", str(points), "Points", "Each one buys a skill.", color)


static func _path(state: GameState, leader: Leader, path: String, act: Callable) -> Control:
	var column := Look.column(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Look.row(12)
	title.custom_minimum_size.y = Look.TOUCH
	title.add_child(Look.picture(path, Look.me, 44))
	title.add_child(Look.paragraph(PATH_NAMES[path], Look.TITLE, Look.text, Look.DISPLAY))
	column.add_child(title)
	for skill: Dictionary in Skills.PATHS[leader.kind][path]:
		if column.get_child_count() > 1:
			column.add_child(_link(skill.id in leader.skills))
		column.add_child(_skill(state, leader, skill, act))
	return column


static func _skill(state: GameState, leader: Leader, skill: Dictionary, act: Callable) -> ActionRow:
	var owned: bool = skill.id in leader.skills
	var can: bool = leader.can_learn(skill.id)
	var about: String = skill.effect
	if owned:
		about += " Learned."
	elif not leader.is_next(skill.id):
		about += " Needs the skill above it."
	elif not can:
		about += " Needs a point."
	var ink := Look.text if can or owned else Look.quiet
	var shows := Fact.new(skill.shows[0], skill.shows[1], skill.shows[2], skill.effect, ink)
	var move := Staff.learn.bind(state, state.player(), leader, skill.id)
	var mark := "check" if owned else "points" if can else "lock"
	var row := ActionRow.listed(
		Fact.new(mark, "", skill.name, about), act.bind(move, false), [shows], "", not can
	)
	if owned:
		row.keep_lit()
	return row


static func _link(lit: bool) -> Control:
	var made := CenterContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := ColorRect.new()
	line.color = Look.me if lit else Look.track
	line.custom_minimum_size = Vector2(4, 22)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(line)
	return made
