extends RefCounted

const STARTER := "hearthblade"
const WARDEN := "watch_post/keeper"
const KING := "throne/king"
const LASTING := [WARDEN, KING]
const GEAR := {
	"hearthblade": {"name": "Hearthblade", "description": "Balanced steel. Standard reach and stamina cost.", "price": 0},
	"longblade": {"name": "Ash Longblade", "description": "+7 melee damage and +0.25 m reach. Costs 4 more stamina per swing.", "price": 18,
		"hit": 7, "reach": 0.25, "cost": 4},
	"vigil_spear": {"name": "Vigil Spear", "description": "Every attack is a thrust. +0.75 m reach, slightly quicker. 3 less damage and a narrow aim.", "price": 34,
		"hit": -3, "reach": 0.75, "cost": 0, "speed": 0.92, "thrust": true},
	"gallows_maul": {"name": "Gallows Maul", "description": "+20 damage and ignores armor. Slow. Costs 8 more stamina per swing.", "price": 52,
		"hit": 20, "reach": 0.05, "cost": 8, "speed": 1.26, "pierce": true},
	"kingsbrand": {"name": "The Kingsbrand", "description": "+16 damage and +0.2 m reach. Heavy strikes throw a burning arc.", "price": 0,
		"hit": 16, "reach": 0.2, "cost": 3, "wave": true},
}
# Lessons from Iven. Marks buy them once. They survive death and the turning of the Keep.
const PERKS := {
	"sword_ward": {"name": "Sword Ward", "price": 20, "description": "Struck in the middle of a swing, you catch the blow on your blade and take half damage."},
	"riposte": {"name": "Riposte", "price": 24, "description": "Your next melee strike within two seconds of a perfect guard deals double damage."},
	"long_breath": {"name": "Long Breath", "price": 22, "description": "Stamina returns 40% faster."},
	"opportunist": {"name": "Opportunist", "price": 28, "description": "Melee deals 35% more to a foe that is staggered or recovering."},
	"ember_thirst": {"name": "Ember Thirst", "price": 32, "description": "Each foe you defeat restores 8 health."},
	"third_draught": {"name": "Third Draught", "price": 38, "description": "Carry one more draught. Refill at Last Hearth."},
}
# Found in coffers. Wear one at a time.
const CHARMS := {
	"coal_heart": {"name": "Coal Heart", "description": "Take 15% less damage."},
	"hounds_tooth": {"name": "Hound’s Tooth", "description": "Attacks cost a quarter less stamina."},
	"glass_bell": {"name": "Glass Bell", "description": "The window for a perfect guard is half again as long."},
	"gravediggers_coin": {"name": "Gravedigger’s Coin", "description": "Fallen foes leave a third more marks."},
	"pilgrims_nail": {"name": "Pilgrim’s Nail", "description": "Walk and run 10% faster."},
	"black_wick": {"name": "Black Wick", "description": "Ember bolts deal 45% more damage."},
	"mourning_ring": {"name": "Mourning Ring", "description": "Below 40 health, melee deals 35% more damage."},
}
const DEATH_RULE := "Falling returns you to Last Hearth. You lose half your loose marks, rounded down. Banked marks, gear, discoveries and quest progress are kept."
const DIALOGUE := {
	"smith": "Mara the smith · Bring me marks and I’ll give your steel a better edge.",
	"scribe": "Iven the scribe · I can teach you to feed a hotter ember into your bolt.",
	"rescue": "Iven the scribe · I thought the Barracks had forgotten me. I’ll take the old passages to Last Hearth.",
}

static func smith_line(run: Dictionary) -> String:
	if int(run.progress.get("depth", 0)) > 0:
		return "Mara the smith · Same courtyard, different walls. The coals burn hotter down here. I can push your steel further."
	if run.items.has("unlit_crown"):
		return "Mara the smith · That’s his crown. I forged the rivets. Don’t set it down near my fire."
	if run.items.has("barracks_oath_token"):
		return "Mara the smith · You put the Warden down with that? Give it here. We can do better."
	return DIALOGUE.smith

static func scribe_line(run: Dictionary) -> String:
	if run.items.has("unlit_crown"):
		return "Iven the scribe · There was a king in the records once. Someone cut the page out. Now I know why."
	if run.items.has("last_page"):
		return "Iven the scribe · The name on that page is a door. Read it to the blank one in the Stacks."
	return "Iven the scribe · I can teach you to feed a hotter ember into your bolt. The other lessons cost marks."

static func tender_line(run: Dictionary) -> String:
	if run.items.has("unlit_crown"):
		return "So he’s out at last. Take the crown to the gateway and the Keep will turn. It always turns."
	if run.doors.has("mirror_gate"):
		return "There is another hearth down there. I have seen its light on our ceiling. Rest at it."
	if run.items.has("last_page"):
		return "A page with a name on it? One door in the Stacks has none."
	if run.items.has("barracks_oath_token"):
		return "You brought back the oath. The tide gate in Counterweight Hall will know it. Rest before you go."
	if run.defeated.has("gatehouse/guard"):
		return "Take the side path by the Four Arches for the Iron Key. Look in the corners. The old garrison hid its coffers."
	return "Raise the gate and take the side path by the Four Arches to find the Iron Key."

static func fresh() -> Dictionary:
	return {
		"marks": 0, "bank": 0, "gear": [STARTER], "chest": [], "equipped": STARTER,
		"ranks": {}, "rescued": [], "abilities": [], "quests": [], "unlocks": [],
		"claims": [], "musters": 0,
	}

static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not _whole(data.get("tolls", 0), 0, 3) or not _whole(data.get("depth", 0), 0, 999):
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
	if not data.get("charms", []) is Array:
		return false
	for charm: Variant in data.get("charms", []):
		if not charm is String or not CHARMS.has(charm) or data.charms.count(charm) != 1:
			return false
	var worn: Variant = data.get("charm", "")
	if not worn is String or (not worn.is_empty() and worn not in data.get("charms", [])):
		return false
	if not data.get("equipped") is String or (not data.equipped.is_empty() and not data.gear.has(data.equipped)):
		return false
	if not data.get("ranks") is Dictionary:
		return false
	for item: Variant in data.ranks:
		if not seen.has(item) or not _whole(data.ranks[item], 1, max_rank(data)):
			return false
	return seen.has(STARTER)

static func _whole(value: Variant, lower: int, upper: int) -> bool:
	return (value is int or value is float) and value >= lower and value <= upper and value == floorf(value)

# The King's crown turns the Keep. Expeditions from before the Inverted Keep
# was mapped turn once both relics are home.
static func can_turn(run: Dictionary) -> bool:
	if run.layout.version >= 6:
		return run.items.has("unlit_crown")
	return run.items.has("last_page") and run.items.has("tide_pearl")

static func price(record: Dictionary, item: String) -> int:
	return 12 * (int(record.ranks.get(item, 0)) + 1)

# Deeper forges burn hotter. Each turn of the Keep allows two more ranks.
static func max_rank(record: Dictionary) -> int:
	return 3 + 2 * int(record.get("depth", 0))

static func reward(seed: int, actor: String, depth := 0) -> int:
	var type := actor.get_slice("/", 1)
	var base: int = {"guard": 9, "scavenger": 6, "watcher": 12, "keeper": 30, "censor": 19, "chorister": 17,
		"acolyte": 11, "hound": 7, "brute": 22, "king": 90}.get(type, 0)
	return roundi((base + posmod(seed ^ actor.hash(), 4)) * (1.0 + 0.35 * depth)) if base > 0 else 0

# Callers apply mutations to a copy and publish the copy after saving.
static func change(record: Dictionary, action: String, item: String, at_hearth: bool) -> String:
	if action == "equip" and record.gear.has(item):
		record.equipped = item
		return ""
	if action == "charm" and item in record.get("charms", []):
		record.charm = "" if record.get("charm", "") == item else item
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
			if not GEAR.has(item) or GEAR[item].price == 0:
				return "Mara cannot forge that."
			if record.gear.has(item) or record.chest.has(item):
				return "You already own that weapon."
			var cost: int = GEAR[item].price
			if record.marks < cost:
				return "You need more loose marks."
			record.marks -= cost
			record.gear.append(item)
		"temper":
			if not record.gear.has(item) or record.ranks.get(item, 0) >= max_rank(record):
				return "That weapon cannot be tempered again."
			var cost := price(record, item)
			if record.marks < cost:
				return "You need more loose marks."
			record.marks -= cost
			record.ranks[item] = int(record.ranks.get(item, 0)) + 1
		"learn" when PERKS.has(item):
			if not record.rescued.has("iven") or record.abilities.has(item):
				return "The lesson is unavailable."
			if record.marks < PERKS[item].price:
				return "You need more loose marks."
			record.marks -= PERKS[item].price
			record.abilities.append(item)
		"learn":
			if not record.rescued.has("iven") or record.abilities.has("kindled_bolt"):
				return "The lesson is unavailable."
			record.abilities.append("kindled_bolt")
		_:
			return "That action is unavailable."
	return ""

static func attack(record: Dictionary, move: String, base: Dictionary) -> Dictionary:
	var result := base.duplicate()
	var worn: String = record.get("charm", "")
	if move == "spell":
		if record.abilities.has("kindled_bolt"):
			result.hit += 14
		if worn == "black_wick":
			result.hit *= 1.45
	elif record.equipped.is_empty():
		result.hit *= 0.36
		result.reach = 1.35
		result.cost *= 0.65
	else:
		result.hit += int(record.ranks.get(record.equipped, 0)) * 6
		var weapon: Dictionary = GEAR[record.equipped]
		result.hit += weapon.get("hit", 0)
		result.reach += weapon.get("reach", 0.0)
		result.cost += weapon.get("cost", 0)
		result.windup *= weapon.get("speed", 1.0)
		result.recovery *= weapon.get("speed", 1.0)
		for trait_name: String in ["thrust", "pierce", "wave"]:
			if weapon.get(trait_name, false):
				result[trait_name] = true
	if worn == "hounds_tooth":
		result.cost *= 0.75
	return result
