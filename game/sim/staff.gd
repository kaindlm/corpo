class_name Staff
extends RefCounted
## Everyone who can learn skills for a corp.


## Spends a point of a district's leader or of the merc captain.
static func learn(state: GameState, corp: Corp, leader: Leader, skill: String) -> bool:
	return leader in of(state, corp) and leader.learn(skill)


## Everyone who can learn skills for a corp: the leaders of its districts and its merc captain.
static func of(state: GameState, corp: Corp) -> Array[Leader]:
	var found: Array[Leader] = []
	for district in state.owned_by(corp):
		if district.leader:
			found.append(district.leader)
	if corp.captain:
		found.append(corp.captain)
	return found
