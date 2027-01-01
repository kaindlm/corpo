class_name Works
extends RefCounted
## Work that takes several quarters: upgrades, new buildings, research and merc training. All of it
## is paid at the start, and a strike pauses it.


## Moves everything on by a quarter and returns a line of the recap for each thing that is done.
static func advance(state: GameState) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	for district in state.districts:
		if district.building == 0 or district.is_on_strike():
			continue
		district.building -= 1
		if district.building == 0:
			done.append(_finish(district))
	for corp in state.corps:
		if corp.researching:
			corp.research_left -= 1
			if corp.research_left <= 0:
				done.append(_finish_research(state, corp))
		if corp.training_left > 0:
			corp.training_left -= 1
			if corp.training_left == 0:
				done.append(_finish_training(corp))
	done = done.filter(func(line: Dictionary) -> bool: return not line.is_empty())
	return done


## A line for everything a corp is still working on.
static func under_way(state: GameState, corp: Corp) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for district in state.owned_by(corp):
		if district.building == 0:
			continue
		var what := "Level %d" % (district.level + 1)
		if district.opening:
			what = Rules.INDUSTRIES[district.industry].name
		var left := left_words(district.building)
		if district.is_on_strike():
			left = "Paused by a strike"
		lines.append(
			Recap.line(Recap.WORK, "build", district.title(), what + " · " + left, district.index)
		)
	if corp.researching:
		var project: String = Rules.TECHS[corp.researching].name
		lines.append(
			Recap.line(Recap.WORK, "science", project, left_words(corp.research_left), "research")
		)
	if corp.training_left > 0:
		var what := "Level %d · " % (corp.team_level + 1)
		lines.append(
			Recap.line(Recap.WORK, "train", "Mercs", what + left_words(corp.training_left), "mercs")
		)
	return lines


static func left_words(quarters: int) -> String:
	return "%d quarter%s" % [quarters, "" if quarters == 1 else "s"]


## Nothing is refunded. An unfinished new building becomes a lot again.
static func drop(district: District) -> void:
	if district.opening:
		district.industry = ""
	district.building = 0
	district.opening = false
	district.next_branch = ""


static func _finish(district: District) -> Dictionary:
	var result: String
	var icon: String = district.industry
	if district.opening:
		result = "%s open" % Rules.INDUSTRIES[district.industry].name
		district.opening = false
	else:
		district.upgrade()
		result = "Level %d" % district.level
		icon = "level"
		if district.leader:
			district.leader.experience += Rules.UPGRADE_EXPERIENCE
	return Recap.done(district.owner, icon, district.title(), result, district.index)


static func _finish_research(state: GameState, corp: Corp) -> Dictionary:
	var tech := corp.researching
	corp.researching = ""
	corp.research_left = 0
	# It may have been stolen in the meantime.
	if not corp.has_tech(tech):
		corp.techs.append(tech)
		for district in state.owned_by(corp):
			corp.cash += Trees.PATENT_PAY if district.has_top("labs") else 0
	return Recap.done(corp.index, "science", Rules.TECHS[tech].name, "Ready", "research")


static func _finish_training(corp: Corp) -> Dictionary:
	corp.team_level += 1
	if corp.captain == null:
		corp.captain = Leader.appoint("captain", corp.index)
	else:
		corp.captain.experience += Rules.TRAIN_EXPERIENCE
	return Recap.done(corp.index, "mercs", "Mercs", "Level %d" % corp.team_level, "mercs")
