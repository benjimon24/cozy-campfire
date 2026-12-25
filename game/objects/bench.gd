extends StaticBody3D

func _ready() -> void:
	var art := preload("res://art.gd").new()
	for x in [-0.8,0.8]:
		art.part($Visual, Vector3(x,0.24,0), Vector3(0.2,0.48,0.62), "79442e", false)
		art.part($Visual, Vector3(x,0.7,-0.3), Vector3(0.14,0.58,0.14), "79442e", false)
	art.part($Visual, Vector3(0,0.48,0), Vector3(2,0.15,0.8), "c48046", false)
	art.part($Visual, Vector3(0,0.88,-0.28), Vector3(2,0.26,0.15), "dea35e", false)
