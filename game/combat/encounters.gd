extends RefCounted

const KEEPER_ID := "watch_post/keeper"
const KING_ID := "throne/king"
const TYPES := {
	"chorister": {
		"name": "Blind Chorister", "health": 98, "damage": 27, "speed": 2.48, "reach": 2.11,
		"windup": 0.68, "recovery": 1.04, "hearing": 16.0, "vision": 14.0, "size": 1.14,
		"armor": 0.9, "cost": 3,
	},
	"censor": {
		"name": "The Censor", "health": 126, "damage": 32, "speed": 1.63, "reach": 2.68,
		"windup": 0.83, "recovery": 1.12, "hearing": 9.0, "vision": 12.0, "size": 1.21,
		"armor": 0.41, "cost": 3,
	},
	"guard": {
		"name": "Ash Guard", "health": 78, "damage": 24, "speed": 1.42, "reach": 2.04,
		"windup": 0.82, "recovery": 0.97, "hearing": 6.5, "vision": 8.0, "size": 1.0,
		"armor": 0.72, "cost": 2,
	},
	"scavenger": {
		"name": "Rag Scuttler", "health": 42, "damage": 16, "speed": 2.88, "reach": 1.52,
		"windup": 0.4, "recovery": 0.69, "hearing": 9.0, "vision": 6.4, "size": 0.72,
		"armor": 1.0, "cost": 1,
	},
	"watcher": {
		"name": "Bell Watcher", "health": 60, "damage": 20, "speed": 1.29, "reach": 3.4,
		"windup": 0.9, "recovery": 1.23, "hearing": 4.8, "vision": 11.0, "size": 1.08,
		"armor": 1.0, "cost": 2, "ring": true,
	},
	"keeper": {
		"name": "The Cinder Warden", "health": 168, "damage": 38, "speed": 1.75, "reach": 2.84,
		"windup": 1.05, "recovery": 1.22, "hearing": 14.0, "vision": 13.0, "size": 1.32,
		"armor": 0.83, "cost": 3, "boss": true, "poise": true, "ring": true,
	},
	"acolyte": {
		"name": "Cinder Acolyte", "health": 52, "damage": 18, "speed": 1.95, "reach": 9.5,
		"windup": 0.95, "recovery": 1.1, "hearing": 8.0, "vision": 12.0, "size": 1.0,
		"armor": 1.0, "cost": 2,
	},
	"hound": {
		"name": "Ember Hound", "health": 46, "damage": 17, "speed": 3.25, "reach": 1.5,
		"windup": 0.58, "recovery": 1.05, "hearing": 11.0, "vision": 10.0, "size": 0.92,
		"armor": 1.0, "cost": 1,
	},
	"brute": {
		"name": "Gallows Brute", "health": 150, "damage": 40, "speed": 1.2, "reach": 2.85,
		"windup": 1.25, "recovery": 1.5, "hearing": 7.0, "vision": 9.0, "size": 1.34,
		"armor": 0.85, "cost": 3, "poise": true, "ring": true,
	},
	"king": {
		"name": "The Unlit King", "health": 340, "damage": 34, "speed": 1.95, "reach": 2.9,
		"windup": 0.92, "recovery": 1.05, "hearing": 16.0, "vision": 17.0, "size": 1.42,
		"armor": 0.85, "cost": 3, "boss": true, "poise": true,
	},
}
# Later attacks reuse the body's own damage. Multipliers keep them in proportion.
const POWER := {"keeper": {"leap": 0.8}, "king": {"volley": 0.46, "slam": 1.2, "leap": 0.95}}

const ROOMS := {
	"nave": ["chorister", "hound"],
	"stacks": ["censor", "acolyte"],
	"descent": ["hound", "acolyte"],
	"court": ["brute", "acolyte"],
	"throne": ["king"],
	"gatehouse": ["guard", "acolyte"],
	"armory": ["guard"],
	"cells": ["scavenger"],
	"gallery": ["acolyte"],
	"stores": ["scavenger"],
	"crossing": ["guard"],
	"cistern": ["watcher", "scavenger"],
	"hoist": ["hound"],
	"watch_post": ["keeper"],
	"ward": ["guard"],
}

# After a rally, or deeper in the Keep, these rooms draw a different garrison.
const REMIX := ["armory", "cells", "gallery", "stores", "crossing", "cistern", "hoist", "descent"]
const PACKS := [
	["guard", "scavenger", "hound"], ["acolyte", "hound", "scavenger"], ["brute", "acolyte"],
	["hound", "scavenger", "acolyte"], ["watcher", "acolyte", "hound"], ["guard", "acolyte", "hound"],
	["scavenger", "hound", "guard"],
]

# `surge` counts rallies plus two for each turn of the Keep.
static func roster(room: Dictionary, progressed: bool, surge := 0, salt := 0) -> Array[String]:
	var picks: Array[String] = []
	var pack: Array = ROOMS.get(room.id, [])
	if surge > 0 and room.id in REMIX:
		pack = PACKS[posmod((str(room.id) + "/%d/%d" % [salt, surge]).hash(), PACKS.size())]
	var budget := int(room.difficulty) + 1 + mini(surge, 3)
	# Keep the Cistern's first approach readable. Its second creature is
	# reserved for players who return here after opening the objective route.
	for type: String in pack:
		if picks.size() == 1 and not progressed and surge == 0:
			break
		if picks.size() == 2 and surge < 4:
			break
		var cost: int = TYPES[type].cost
		if budget >= cost or picks.is_empty():
			picks.append(type)
			budget -= cost
	return picks

# Rallied and deeper garrisons include a few marked foes.
const ELITES := {
	"gilded": {"name": "Gilded", "health": 1.5, "marks": 2.5, "tint": Color("ffc65c")},
	"furious": {"name": "Furious", "health": 1.1, "speed": 1.3, "windup": 0.82, "recovery": 0.8, "marks": 1.8, "tint": Color("ff6a4a")},
	"ashen": {"name": "Ashen", "health": 1.25, "damage": 1.3, "armor": 0.8, "marks": 1.8, "tint": Color("b6c4e8")},
}

static func elite(id: String, state: Dictionary) -> String:
	var surge := int(state.progress.musters) + 2 * int(state.progress.get("depth", 0))
	if surge == 0 or TYPES.get(id.get_slice("/", 1), {}).get("boss", false):
		return ""
	var roll := posmod(("%s|%d|%d" % [id, int(state.seed), surge]).hash(), 100)
	return "" if roll >= mini(18 + surge * 4, 45) else str(ELITES.keys()[roll % ELITES.size()])

# Each turn of the Keep hardens its garrison.
static func strength(type: String, depth: int, mark := "") -> Dictionary:
	var stats: Dictionary = TYPES[type].duplicate()
	stats.health = roundi(stats.health * (1.0 + 0.24 * depth))
	stats.damage = roundi(stats.damage * (1.0 + 0.12 * depth))
	if ELITES.has(mark):
		var gift: Dictionary = ELITES[mark]
		for field in ["health", "damage", "speed", "windup", "recovery", "armor"]:
			stats[field] *= gift.get(field, 1.0)
		stats.name = gift.name + " " + stats.name.trim_prefix("The ")
	return stats
