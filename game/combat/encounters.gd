extends RefCounted

const KEEPER_ID := "watch_post/keeper"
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
		"armor": 1.0, "cost": 2,
	},
	"keeper": {
		"name": "The Cinder Warden", "health": 168, "damage": 38, "speed": 1.75, "reach": 2.84,
		"windup": 1.05, "recovery": 1.22, "hearing": 14.0, "vision": 13.0, "size": 1.32,
		"armor": 0.83, "cost": 3,
	},
}

const ROOMS := {
	"nave": ["chorister"],
	"stacks": ["censor"],
	"gatehouse": ["guard"],
	"armory": ["guard"],
	"cells": ["scavenger"],
	"gallery": ["watcher"],
	"stores": ["scavenger"],
	"crossing": ["guard"],
	"cistern": ["watcher", "scavenger"],
	"hoist": ["scavenger"],
	"watch_post": ["keeper"],
	"ward": ["guard"],
}

static func roster(room: Dictionary, progressed: bool) -> Array[String]:
	var picks: Array[String] = []
	var budget := int(room.difficulty) + 1
	# Keep the Cistern's first approach readable. Its second creature is
	# reserved for players who return here after opening the objective route.
	for type: String in ROOMS.get(room.id, []):
		if picks.size() == 1 and not progressed:
			break
		var cost: int = TYPES[type].cost
		if budget >= cost:
			picks.append(type)
			budget -= cost
	return picks
