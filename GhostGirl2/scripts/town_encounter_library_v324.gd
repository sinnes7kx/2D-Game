extends RefCounted
## Room-local ambient events, deliberately separate from quests and inventory.
## Each line is [speaker (0 or 1), text, duration]. Empty pair = any residents.
## Add entries here to expand the pool without changing the director.
const EVENTS: Array[Dictionary] = [
	{"id":"old_friends", "kind":"friendship", "weight":3.0, "minimum_bond":2, "pair":[], "lines":[[0,"I set a place for you by the fire.",2.6],[1,"Good. I have a story worth staying for.",2.8]]},
	{"id":"same_old_quarrel", "kind":"rivalry", "weight":2.0, "maximum_bond":-2, "pair":[], "lines":[[0,"Are we still keeping score?",2.2],[1,"Only because I am ahead.",2.6]]},
	{"id":"first_lantern", "kind":"celebration", "weight":0.0, "pair":["Mirelle","Edrin"], "lines":[[0,"Tonight marks the lighting of our first lantern.",3.7],[1,"To everyone who found their way home.",3.6],[0,"And to those still on the road.",3.0]]},
	{"id":"passing_hello", "kind":"greeting", "weight":5.0, "pair":[], "lines":[[0,"Evening, friend.",1.8],[1,"May the lanterns keep you.",2.2]]},
	{"id":"quiet_nod", "kind":"greeting", "weight":3.0, "pair":[], "lines":[[0,"Good to see you.",1.8],[1,"And you.",1.5]]},
	{"id":"weather", "kind":"smalltalk", "weight":3.0, "pair":[], "lines":[[0,"The air feels colder tonight.",2.6],[1,"At least the ember is still warm.",2.8],[0,"A small mercy.",1.7]]},
	{"id":"cat_sighting", "kind":"smalltalk", "weight":2.0, "pair":[], "lines":[[0,"Have you seen Ash lately?",2.4],[1,"Probably asleep by the hearth.",2.6],[0,"Of course.",1.6]]},
	{"id":"lantern_dispute", "kind":"argument", "weight":0.65, "pair":[], "lines":[[0,"Someone forgot the courtyard lanterns again.",2.8],[1,"I have been busy all evening!",2.5],[0,"So have we all.",2.0],[1,"Fine. I will check them.",2.3]]},
	{"id":"hearth_story", "kind":"smalltalk", "weight":4.0, "pair":["Mirelle","Edrin"], "lines":[[0,"You should rest those hands, Edrin.",2.8],[1,"A stubborn blade kept me at the forge.",2.8],[0,"Then sit a moment.",2.0],[1,"Just a moment, then.",2.0]]},
	{"id":"forge_dispute", "kind":"argument", "weight":1.0, "pair":["Edrin","Yselle"], "lines":[[0,"You left my file at the bow bench again!",2.8],[1,"It was dull before I borrowed it.",2.7],[0,"That is hardly the point.",2.3],[1,"I will bring it back.",2.1]]},
	{"id":"relic_price", "kind":"argument", "weight":0.9, "pair":["Mirelle","Vesper"], "lines":[[0,"That relic is not worth what you ask.",2.7],[1,"You cannot put a price on history.",2.7],[0,"Apparently you can.",2.0],[1,"We shall agree to disagree.",2.6]]},
	{"id":"bow_work", "kind":"smalltalk", "weight":3.0, "pair":["Yselle","Edrin"], "lines":[[0,"The new bowstrings are holding well.",2.8],[1,"Good. I will finish the fittings.",2.6]]},
	{"id":"market_news", "kind":"smalltalk", "weight":3.0, "pair":["Vesper","Yselle"], "lines":[[0,"A traveler mentioned the old woods.",2.8],[1,"Then I hope they carried a good bow.",2.8]]},
	{"id":"tea_for_friend","kind":"gift","weight":1.6,"pair":["Mirelle","Edrin"],"prop":"tea","prop_line":1,"lines":[[0,"I saved a little tea for you.",2.5],[1,"You always remember.",2.4],[0,"Drink it before it goes cold.",2.7]]},
	{"id":"spare_bowstring","kind":"help","weight":1.8,"pair":["Yselle","Edrin"],"prop":"parcel","prop_line":1,"lines":[[1,"I found that spare bowstring.",2.5],[0,"Perfect. That saves me a long evening.",2.9],[1,"Keep it.",1.8]]},
	{"id":"little_keepsake","kind":"gift","weight":1.1,"pair":["Vesper","Mirelle"],"prop":"parcel","prop_line":1,"lines":[[0,"This belonged to an old friend. Keep it safe.",3.1],[1,"I will find a place for it.",2.7]]},
	{"id":"helping_hands","kind":"help","weight":1.4,"pair":[],"lines":[[0,"Need a hand with anything?",2.4],[1,"Not tonight, but thank you.",2.6],[0,"You know where to find me.",2.3]]},
	{"id":"quiet_apology","kind":"reconciliation","weight":1.5,"maximum_bond":-1,"pair":[],"lines":[[0,"I was a little short with you earlier.",2.8],[1,"We all have difficult evenings.",2.8],[0,"Thank you for understanding.",2.5]]},
	{"id":"mended_buckle","kind":"help","weight":2.1,"pair":["Edrin","Mirelle"],"prop":"parcel","prop_line":1,"lines":[[0,"I fixed the broken clasp on your ledger.",2.7],[1,"You noticed? Thank you, Edrin.",2.5]]},
	{"id":"feather_for_ledger","kind":"gift","weight":1.7,"pair":["Yselle","Mirelle"],"prop":"parcel","prop_line":1,"lines":[[0,"A feather for your quill. Found it in the woods.",3],[1,"Then I shall write something worth keeping.",2.8]]},
	{"id":"old_map","kind":"smalltalk","weight":2.7,"pair":["Vesper","Mirelle"],"lines":[[0,"This map has streets that no longer exist.",2.8],[1,"Perhaps someone still remembers them.",2.7]]},
	{"id":"tempered_steel","kind":"smalltalk","weight":2.7,"pair":["Edrin","Vesper"],"lines":[[0,"That old blade was forged in a hurry.",2.6],[1,"Some relics survive despite their makers.",2.8],[0,"Fair enough.",1.8]]},
	{"id":"rain_on_bowstrings","kind":"help","weight":2,"pair":["Yselle","Vesper"],"lines":[[0,"Keep your leather wraps away from the damp.",2.8],[1,"A good reminder. I will move the crates.",2.9]]},
	{"id":"shared_silence","kind":"friendship","weight":2.2,"minimum_bond":2,"pair":[],"lines":[[0,"No need to fill every quiet moment.",2.7],[1,"I was thinking much the same.",2.5]]},
	{"id":"returned_file","kind":"reconciliation","weight":2.2,"maximum_bond":-1,"pair":["Yselle","Edrin"],"prop":"parcel","prop_line":1,"lines":[[0,"Here is your file. I sharpened it, too.",2.7],[1,"That was decent of you. Thank you.",2.6]]},
	{"id":"truce_at_market","kind":"reconciliation","weight":1.8,"maximum_bond":-1,"pair":["Mirelle","Vesper"],"lines":[[0,"We need not agree on the price of everything.",3],[1,"No. But we can agree on a little kindness.",3]]}
]

static func candidates(a: String, b: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for event in EVENTS:
		var pair: Array = event["pair"]
		if pair.is_empty() or (pair.size() == 2 and a in pair and b in pair and a != b):
			result.append(event)
	return result

# Explicit requests are checked against pair and bond, but ignore recency.
# Random encounters only sample positive-weight, eligible entries.
static func select(rng: RandomNumberGenerator, a: String, b: String, requested: String = "", bond: int = 0, recent: Array = []) -> Dictionary:
	var eligible: Array[Dictionary] = []
	var fresh: Array[Dictionary] = []
	for event in candidates(a, b):
		if bond < int(event.get("minimum_bond", -3)) or bond > int(event.get("maximum_bond", 3)):
			continue
		if not requested.is_empty():
			if str(event["id"]) == requested:
				return event
			continue
		if float(event["weight"]) <= 0.0:
			continue
		eligible.append(event)
		if not recent.has(str(event["id"])):
			fresh.append(event)
	if not requested.is_empty() or eligible.is_empty():
		return {}
	# If all eligible events were recently heard, recover gracefully rather than
	# selecting a locked/zero-weight event or suppressing the meeting.
	var pool: Array[Dictionary] = fresh if not fresh.is_empty() else eligible
	var total: float = 0.0
	for event in pool:
		total += float(event["weight"])
	var roll: float = rng.randf() * total
	for event in pool:
		roll -= float(event["weight"])
		if roll <= 0.0:
			return event
	return pool.back()

# A sincere apology can mend a strained relationship, but never farm friendship.
static func next_bond(prior: int, kind: String) -> int:
	match kind:
		"argument": return clampi(prior - 1, -3, 3)
		"gift", "help", "celebration": return clampi(prior + 1, -3, 3)
		"reconciliation": return mini(prior + 1, 0) if prior < 0 else prior
		_: return prior
