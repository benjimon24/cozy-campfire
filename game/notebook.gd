extends RefCounted

# Archetype, canonical name and aliases. Longest noun phrase wins.
const VILLAGE := preload("res://riverbend/kit.gd")
static var NOUNS := with_village({
	"orchard":["plant","orchard tree","tree","apple tree","orange tree","orchard"],
	"cherry":["plant","cherry tree","blossom tree","cherry","sakura"],
	"flowers":["plant","flowers","flower","daisies","flower patch"],
	"log":["seating","log seat","log","logs"],
	"campfire":["light_source","campfire","fire pit","fire"],
	"lantern":["light_source","lantern","lamp"],
	"bench":["seating","wooden bench","bench","park bench"],
	"stool":["seating","stool","chair"],
	"picnic":["decor","picnic blanket","picnic","blanket"],
	"crate":["container","crate","box","wooden crate"],
	"fence":["building_prop","fence","picket fence"],
	"mushrooms":["plant","mushrooms","mushroom","toadstool"],
	"ball":["ball","soccer ball","ball","football","kickball"],
	"goal":["goal_target","soccer net","net","goalpost","goal","soccer goal"],
	"apple":["food","apple","fruit"],
	"guitar":["instrument","guitar","instrument","acoustic guitar"]})
const WORDS := {
	"giant":["huge","big","colossal","massive","enormous"],
	"tiny":["mini","little","small"],
	"fiery":["flaming","hot","blazing","burning"],
	"frozen":["icy","cold","frosty"],
	"spooky":["eerie","creepy","haunted","scary"],
	"bouncy":["springy","rubber"],
	"heavy":["weighty","dense"],
	"pink":["rose","rosy"],
	"golden":["gold","gilded"],
	"blue":["azure","sky"]}
const TINT := {"fiery":"ff7633","frozen":"80e9ff","spooky":"ad7ef8","pink":"ff91bd","golden":"ffd34c","blue":"53acfa","steam":"deded8"}

static func with_village(base: Dictionary) -> Dictionary:
	for key in VILLAGE.ITEMS:base[key]=VILLAGE.ITEMS[key].words
	return base

static func parse(text: String) -> Dictionary:
	var phrase := " ".join(text.to_lower().strip_edges().replace("_"," ").split(" ",false))
	var noun := ""
	var key := ""
	for id in NOUNS:
		for alias in NOUNS[id].slice(1):
			if alias.length()>noun.length() and (" "+phrase).ends_with(" "+alias):
				key=id
				noun=alias
	if key=="":
		return {"error":"Choose an object from the catalog."}
	var words := phrase.trim_suffix(noun).strip_edges().split(" ",false)
	if words.size()>2:
		return {"error":"Use at most two adjectives."}
	var mods: Array[String] = []
	for word in words:
		var match_id := ""
		for id in WORDS:
			if word==id or word in WORDS[id]:
				match_id=id
				break
		if match_id=="":
			return {"error":"Unknown adjective: "+word}
		if match_id in mods:
			return {"error":"Choose two different adjectives."}
		mods.append(match_id)
	if "fiery" in mods and "frozen" in mods:
		mods.assign(["steam"])
	elif "tiny" in mods and "giant" in mods:
		mods.clear()
	var size := 2.5 if "giant" in mods else (.55 if "tiny" in mods else 1.)
	var mass := (4. if "giant" in mods else 1.)*(2. if "heavy" in mods else 1.)
	var bounce := 1.48 if "bouncy" in mods else 1.
	var tint := ""
	for mod in mods:
		if TINT.has(mod):
			tint = TINT[mod]
	return {"key":key,"noun":noun,"archetype":NOUNS[key][0],"mods":mods,"size":size,"mass":mass,"bounce":bounce,"tint":tint,"phrase":phrase}

static func decorate(root: Node3D,spec: Dictionary) -> void:
	var tint: String = spec.get("tint","")
	if tint=="":
		return
	var color := Color(tint)
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var source = mesh.get_active_material(i)
			if source is ShaderMaterial and source.get_shader_parameter("pigment") is Color:
				var mat := source.duplicate() as ShaderMaterial
				var original: Color = source.get_shader_parameter("pigment")
				mat.set_shader_parameter("pigment",original.lerp(color,.69))
				mesh.set_surface_override_material(i,mat)

static func effects(root: Node3D,spec: Dictionary) -> void:
	var mods: Array = spec.get("mods",[])
	if not ("fiery" in mods or "spooky" in mods or "steam" in mods):
		return
	var spark := CPUParticles3D.new()
	spark.amount = 19
	spark.lifetime = 1.14
	spark.direction = Vector3.UP
	spark.gravity = Vector3.UP*.42
	spark.initial_velocity_min = .34
	spark.initial_velocity_max = .72
	spark.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spark.emission_sphere_radius = .29*spec.size
	var mesh := SphereMesh.new()
	mesh.radius = .045
	mesh.height = .09
	mesh.radial_segments = 6
	mesh.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(TINT[mods[0]] if TINT.has(mods[0]) else spec.tint)*2.
	mesh.material = glow
	spark.mesh = mesh
	root.add_child(spark)
	if "steam" not in mods:
		var light := OmniLight3D.new()
		light.light_color = Color(spec.tint)
		light.light_energy = 1.6
		light.omni_range = 2.5
		root.add_child(light)

