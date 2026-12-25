extends Node

@export var archetype: StringName = &"seating"
@export var tags: Array[StringName] = [&"cozy", &"rustic"]
@export var action: StringName = &"sit"
@export var capacity := 2
var users: Array[StringName] = []

var positions := {}

func slot(actor: StringName) -> int:
	return positions.get(actor,0)

func claim(actor: StringName) -> bool:
	if actor == &"" or actor in users or users.size() >= capacity:
		return false
	for i in capacity:
		if not positions.values().has(i):
			positions[actor]=i
			break
	users.append(actor)
	return true

func release(actor: StringName) -> void:
	users.erase(actor)
	positions.erase(actor)


