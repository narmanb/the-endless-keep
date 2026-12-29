extends RefCounted

const STARTER := "hearthblade"
const WARDEN := "watch_post/keeper"
const GEAR := {
	"hearthblade": {"name": "Hearthblade", "description": "Balanced steel. Standard reach and stamina cost.", "price": 0},
	"longblade": {"name": "Ash Longblade", "description": "+7 melee damage and +0.25 m reach. Costs 4 more stamina per swing.", "price": 18},
}
const DEATH_RULE := "Falling returns you to Last Hearth. You lose half your loose marks, rounded down. Banked marks, gear, discoveries and quest progress are kept."
const DIALOGUE := {
	"smith": "Mara the smith · Bring me marks and I’ll give your steel a better edge.",
	"scribe": "Iven the scribe · I can teach you to feed a hotter ember into your bolt.",
	"rescue": "Iven the scribe · I thought the Barracks had forgotten me. I’ll take the old passages to Last Hearth.",
}

static func fresh() -> Dictionary:
	return {
		"marks": 0, "bank": 0, "gear": [STARTER], "chest": [], "equipped": STARTER,
		"ranks": {}, "rescued": [], "abilities": [], "quests": [], "unlocks": [],
		"claims": [], "musters": 0,
	}

static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not _whole(data.get("tolls", 0), 0, 3):
		return false
	for field in ["marks", "bank", "musters"]:
		if not _whole(data.get(field), 0, 1000000000):
			return false
	for field in ["gear", "chest", "rescued", "abilities", "quests", "unlocks", "claims"]:
		if not data.get(field) is Array:
			return false
		for id: Variant in data[field]:
			if not id is String:
				return false
	var seen := {}
	for item: String in data.gear + data.chest:
		if not GEAR.has(item) or seen.has(item):
			return false
		seen[item] = true
	if not data.get("equipped") is String or (not data.equipped.is_empty() and not data.gear.has(data.equipped)):
		return false
	if not data.get("ranks") is Dictionary:
		return false
	for item: Variant in data.ranks:
		if not seen.has(item) or not _whole(data.ranks[item], 1, 3):
			return false
	return seen.has(STARTER)

static func _whole(value: Variant, lower: int, upper: int) -> bool:
	return (value is int or value is float) and value >= lower and value <= upper and value == floorf(value)

static func price(record: Dictionary, item: String) -> int:
	return 12 * (int(record.ranks.get(item, 0)) + 1)

static func reward(seed: int, actor: String) -> int:
	var type := actor.get_slice("/", 1)
	var base: int = {"guard": 9, "scavenger": 6, "watcher": 12, "keeper": 30, "censor": 19, "chorister": 17}.get(type, 0)
	return base + posmod(seed ^ actor.hash(), 4) if base > 0 else 0

# Callers apply mutations to a copy and publish the copy after saving.
static func change(record: Dictionary, action: String, item: String, at_hearth: bool) -> String:
	if action == "equip" and record.gear.has(item):
		record.equipped = item
		return ""
	if action == "unequip":
		record.equipped = ""
		return ""
	if not at_hearth:
		return "Use this service at Last Hearth."
	match action:
		"bank":
			record.bank += record.marks
			record.marks = 0
		"withdraw":
			record.marks += record.bank
			record.bank = 0
		"store":
			if not record.gear.has(item):
				return "That weapon is not in your pack."
			record.gear.erase(item)
			record.chest.append(item)
			if record.equipped == item:
				record.equipped = ""
		"take":
			if not record.chest.has(item):
				return "That weapon is not in storage."
			record.chest.erase(item)
			record.gear.append(item)
		"buy":
			if not GEAR.has(item) or record.gear.has(item) or record.chest.has(item):
				return "You already own that weapon."
			var cost: int = GEAR[item].price
			if record.marks < cost:
				return "You need more loose marks."
			record.marks -= cost
			record.gear.append(item)
		"temper":
			if not record.gear.has(item) or record.ranks.get(item, 0) >= 3:
				return "That weapon cannot be tempered again."
			var cost := price(record, item)
			if record.marks < cost:
				return "You need more loose marks."
			record.marks -= cost
			record.ranks[item] = int(record.ranks.get(item, 0)) + 1
		"learn":
			if not record.rescued.has("iven") or record.abilities.has("kindled_bolt"):
				return "The lesson is unavailable."
			record.abilities.append("kindled_bolt")
		_:
			return "That action is unavailable."
	return ""

static func attack(record: Dictionary, move: String, base: Dictionary) -> Dictionary:
	var result := base.duplicate()
	if move == "spell":
		if record.abilities.has("kindled_bolt"):
			result.hit += 14
	elif record.equipped.is_empty():
		result.hit *= 0.36
		result.reach = 1.35
		result.cost *= 0.65
	else:
		result.hit += int(record.ranks.get(record.equipped, 0)) * 6
		if record.equipped == "longblade":
			result.hit += 7
			result.reach += 0.25
			result.cost += 4
	return result
