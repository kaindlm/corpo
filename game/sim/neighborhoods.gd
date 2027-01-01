class_name Neighborhoods
extends RefCounted
## Moves income levels and people at the end of a turn.


## Returns "changed", from district index to 1 or -1, and "left", how many people moved out of the
## player's districts.
static func end_turn(state: GameState) -> Dictionary:
	return {"changed": _shift_income_levels(state), "left": _move_people(state)}


static func _shift_income_levels(state: GameState) -> Dictionary:
	var changed := {}
	for district in state.districts:
		if district.owner == District.NOBODY:
			continue
		district.drift += Rules.TIER_DRIFT[district.tier]
		if district.anger >= Rules.STRIKE:
			district.drift += Rules.STRIKE_DRIFT
		if Economy.keeps_income_level(state, district):
			district.drift = maxi(district.drift, 0)
		if absi(district.drift) < Rules.INCOME_LEVEL_STEP:
			continue
		var before := district.income_level
		var highest := Rules.INCOME_LEVELS.size() - 1
		district.income_level = clampi(before + signi(district.drift), 0, highest)
		district.drift = 0
		if district.income_level != before:
			changed[district.index] = district.income_level - before
	return changed


## Angry people move to the calmest district with room for them. Calm districts fill up.
static func _move_people(state: GameState) -> int:
	var left := 0
	for district in state.districts:
		if district.anger < Rules.PROTEST:
			var empty := Economy.homes(district) - district.population
			district.population += roundi(empty * Rules.MOVING_IN)
			continue
		var share := Rules.PROTEST_LEAVING
		if district.anger >= Rules.STRIKE:
			share = Rules.STRIKE_LEAVING
		var leaving := roundi(district.population * share)
		var refuge := _calmest_with_room(state, leaving)
		if refuge == null:
			continue
		district.population -= leaving
		refuge.population += leaving
		if district.owner == GameState.PLAYER and refuge.owner != GameState.PLAYER:
			left += leaving
	return left


static func _calmest_with_room(state: GameState, people: int) -> District:
	var calmest: District = null
	for district in state.districts:
		if district.anger >= Rules.PROTEST:
			continue
		if Economy.homes(district) - district.population < people:
			continue
		if calmest == null or district.anger < calmest.anger:
			calmest = district
	return calmest
