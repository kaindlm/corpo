class_name Elections
extends RefCounted
## Counts the votes. Every resident has one, so crowded districts matter more.


## The next quarter with an election, or 0 when there are none left.
static func next_turn(turn: int) -> int:
	for due in Rules.ELECTION_TURNS:
		if due >= turn:
			return due
	return 0


## Sets how much influence a corp will spend on the next election.
static func pledge(state: GameState, corp: Corp, amount: int) -> bool:
	if next_turn(state.turn) == 0 or amount < 0 or amount > corp.influence:
		return false
	corp.pledge = amount
	return true


## Percent of the residents who vote for each corp, by index, and "undecided". Calm districts vote
## for their owner. Independent and protesting ones are undecided.
static func poll(state: GameState) -> Dictionary:
	var votes := {GameState.PLAYER: 0.0, GameState.RIVAL: 0.0, "undecided": 0.0}
	var total := 0
	for district in state.districts:
		total += district.population
	for district in state.districts:
		var share := 100.0 * district.population / maxi(total, 1)
		if district.owner == District.NOBODY or district.anger >= Rules.PROTEST:
			votes.undecided += share
		else:
			votes[district.owner] += share
	return votes


## Holds the election if one is due. Returns {} or "votes", the player's percentage, "winner", and
## "spent" by corp index.
static func hold(state: GameState) -> Dictionary:
	if state.turn not in Rules.ELECTION_TURNS:
		return {}
	var spent: Array[int] = []
	for corp in state.corps:
		var amount := mini(corp.pledge, corp.influence)
		corp.influence -= amount
		corp.pledge = 0
		spent.append(amount)
	var swayed := 0.5
	if spent[0] + spent[1] > 0:
		swayed = float(spent[GameState.PLAYER]) / (spent[0] + spent[1])
	var before := poll(state)
	var votes := roundi(before[GameState.PLAYER] + before.undecided * swayed) + state.vote_shift
	votes = clampi(votes, 0, 100)
	state.vote_shift = 0
	var winner := GameState.PLAYER if votes >= Rules.VOTES_TO_WIN else GameState.RIVAL
	state.city_hall = winner
	if maxi(votes, 100 - votes) >= Rules.LANDSLIDE_VOTES:
		state.landslides[winner] += 1
	return {"votes": votes, "winner": winner, "spent": spent}


## The corp that won every election by a landslide, or District.NOBODY.
static func ruler(state: GameState) -> int:
	return state.landslides.find(Rules.ELECTION_TURNS.size())
