extends Node

@export var archetype: StringName = &"seating"
@export var tags: Array[StringName] = [&"cozy", &"rustic"]
@export var action: StringName = &"sit"
@export var capacity := 2
var users: Array[StringName] = []

var positions := {}

func slot(actor: StringName) -> int:
	return positions.get(actor,0)

# A table names its places. Benches and logs use seat_axis on the object instead.
var places: Array[Vector3] = []

func claim(actor: StringName, wanted := -1) -> bool:
	if actor == &"" or actor in users or users.size() >= capacity:
		return false
	if wanted>=0 and positions.values().has(wanted):
		return false
	for i in capacity if wanted<0 else [wanted]:
		if not positions.values().has(i):
			positions[actor]=i
			break
	users.append(actor)
	return true

# The free place closest to a point in the object's own space, or -1.
func closest(spot: Vector3) -> int:
	var best := -1
	for i in places.size():
		if not positions.values().has(i) and (best<0 or places[i].distance_to(spot)<places[best].distance_to(spot)):best=i
	return best

func release(actor: StringName) -> void:
	users.erase(actor)
	positions.erase(actor)


