extends Node3D

const AFFORDANCE := preload("res://objects/affordance.gd")
var logs: Array[StaticBody3D] = []
var clock := 0.0
var dusk := false
var amount := 0.0
var sparks := MultiMesh.new()
@onready var world := get_parent()
var portable := false
var lit := true
var effects: Node3D
@onready var glow: OmniLight3D = $Light

func _ready() -> void:
	if portable:
		make_fire()
	else:
		# The original lamps provide settings for the editable fixtures.
		$Light.hide()
		$Lantern.hide()
		set_process(false)

func make_fire() -> void:
	effects = Node3D.new()
	add_child(effects)
	var flame := SphereMesh.new()
	flame.height = 1
	flame.radius = .5
	flame.radial_segments = 16
	flame.rings = 16
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://objects/fire.gdshader")
	flame.material = shader
	for i in 11:
		var a := i*2.4
		var r := .42*sqrt(i/11.0)
		var h := 1.49-1.85*r+.14*sin(i*4.4)
		var tongue := MeshInstance3D.new()
		tongue.mesh = flame
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongue.position = Vector3(r*cos(a),.28+h*.5,r*sin(a))
		tongue.scale = Vector3(.44-r*.31,h,.43-r*.25)
		tongue.custom_aabb = AABB(Vector3(-1,-1,-1),Vector3(2,2.5,2))
		effects.add_child(tongue)
		tongue.set_instance_shader_parameter("phase",a)
	var coal := SphereMesh.new()
	coal.radial_segments = 6
	coal.rings = 3
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(4.7,1.53,.12)
	hot.emission_enabled = true
	hot.emission = Color(1,.51,.062)
	hot.emission_energy_multiplier = 3.6
	coal.material = hot
	sparks.transform_format = MultiMesh.TRANSFORM_3D
	sparks.mesh = coal
	sparks.instance_count = 49
	var node := MultiMeshInstance3D.new()
	node.multimesh = sparks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(node)

func _process(delta: float) -> void:
	clock += delta
	var pulse := .17*sin(clock*8.)+.09*sin(clock*13.1)+.058*cos(clock*23.7)
	glow.light_energy = 6.3*(1.+pulse)
	glow.position = Vector3(.093*sin(clock*4.),1.11+pulse*.31,.059*cos(clock*3.1))
	for i in sparks.instance_count:
		var age := fposmod(clock*(.34+.14*sin(i*34.1))+i*.618,1.)
		var a := i*12.17+age*3.6
		var r := .24+.13*sin(i*8.1)+age*.17
		var pos := Vector3(cos(a)*r+age*age*.83,.52+age*(2.12+.79*cos(i*15.)),sin(a)*r)
		var size := .003+.036*pow(sin(age*PI),.72)
		sparks.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size,1.7*size,size)),pos))
	if portable or world.has_node("WorldSettings"):
		return
	var next := move_toward(amount,float(dusk),delta*.78)
	if amount != next:
		amount = next
		set_sky(amount)

func set_sky(t: float) -> void:
	var env: Environment = world.get_node("Day").environment
	world.get_node("Sun").light_energy = lerpf(1.68,.14,t)
	world.get_node("Rim").light_color = Color(1,.733,.424).lerp(Color(.48,.59,1),t)
	env.ambient_light_color = Color(.78,.855,1).lerp(Color(.46,.52,.84),t)
	env.ambient_light_energy = lerpf(.43,.32,t)
	env.fog_light_color = Color(.99,.798,.68).lerp(Color(.42,.33,.57),t)
	env.background_color = Color(.52,.83,.94).lerp(Color(.22,.16,.42),t)
	env.glow_intensity = lerpf(.57,.84,t)

func toggle() -> void:
	lit = !lit
	effects.visible = lit
	glow.visible = lit











