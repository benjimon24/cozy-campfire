extends VBoxContainer
## Created on first open. A private viewport lets the player inspect distant Pip.
const Rig = preload("res://characters/chibi_rig.gd")
const OPTIONS = {
	"Look":["Explorer","Waistcoat"],
	"Shirt":["Cream","Espresso"],
	"Legs":["Overalls","Trousers"],
	"Vest":["Mustard","None"],
	"Scarf":["Orange","Teal","None"],
	"Feet":["Boots","Paws"],
	"Back":["Pack","None"]
}
var menu
var target: Rig
var preview: Rig
var mannequin: Node3D
var viewport := SubViewport.new()
var rows := {}
var who := "rabbit"
var mood := 0
var mood_button: Button
var action_button: Button
var motion := 0
const ACTIONS = ["wave","reach","eat","guitar"]
const CHOICES = {"Shirt":"shirt","Vest":"vest","Scarf":"neck","Feet":"shoes","Back":"back"}

func build(settings) -> void:
	menu=settings
	add_theme_constant_override("separation",5)
	row("Fit",["Bunny","Pip","Turn"])
	var view := TextureRect.new()
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size=Vector2(300,184)
	add_child(view)
	viewport.size=Vector2i(640,480)
	viewport.transparent_bg=false
	viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_4X
	add_child(viewport)
	view.texture=viewport.get_texture()
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position=Vector3(0,1.37,4.)
	camera.look_at(Vector3(0,1.16,0))
	camera.fov=36
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('dbe5d5')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff4eb")
	env.ambient_light_energy=.34
	camera.environment=env
	for s in [-1,1]:
		var light := DirectionalLight3D.new()
		viewport.add_child(light)
		light.rotation_degrees=Vector3(-35,32*s,0)
		light.light_energy=.76 if s<0 else .28
	for key in OPTIONS:row(key,OPTIONS[key])
	var footer := HBoxContainer.new()
	add_child(footer)
	mood_button=menu.button("Face",cycle_face)
	footer.add_child(mood_button)
	action_button=menu.button("Wave",cycle_action)
	footer.add_child(action_button)
	visibility_changed.connect(update_view)
	update_view()

func row(key: String, labels: Array) -> void:
	var line := HBoxContainer.new()
	add_child(line)
	var title := Label.new()
	title.text=key
	title.custom_minimum_size.x=58
	title.add_theme_color_override("font_color",Color("644832"))
	line.add_child(title)
	rows[key]=[]
	for i in labels.size():
		var b: Button=menu.button(labels[i],pick.bind(key,i))
		b.custom_minimum_size=Vector2(76,30)
		b.add_theme_font_size_override("font_size",14)
		b.toggle_mode=labels[i]!="Turn"
		line.add_child(b)
		rows[key].append(b)

func update_view() -> void:
	set_process(is_visible_in_tree())
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if is_visible_in_tree():select_actor(who)

func select_actor(id: String) -> void:
	who=id
	target=menu.world.get_node("Player/Model" if id=="rabbit" else "Panda").rig
	if mannequin:mannequin.free()
	mannequin=Rig.SOURCE[id].instantiate()
	viewport.add_child(mannequin)
	mannequin.rotation.y=PI+.32
	preview=Rig.new()
	preview.install(mannequin,id)
	mood=0
	motion=0
	mood_button.text="Face · Happy"
	action_button.text="Wave"
	refresh()

func pick(key: String, i: int) -> void:
	match key:
		"Fit":
			if i==2:mannequin.rotation.y+=PI*.5
			else:select_actor("rabbit" if i==0 else "pip")
		"Look":target.dress("rabbit" if i==0 else "pip")
		"Legs":target.equip("suit","rabbit" if i==0 else "")
		_:
			var slot: String=CHOICES[key]
			target.equip(slot,Rig.ITEMS[slot][i])
	refresh()

func refresh() -> void:
	preview.worn=target.worn.duplicate()
	preview.refresh()
	var selected := {"Fit":0 if who=="rabbit" else 1,"Legs":0 if target.worn.suit!="" else 1,"Look":-1}
	for key in CHOICES:
		var slot: String=CHOICES[key]
		selected[key]=Rig.ITEMS[slot].find(target.worn[slot])
	for i in 2:
		if target.worn==Rig.outfit("rabbit" if i==0 else "pip"):selected.Look=i
	for key in rows:
		for i in rows[key].size():
			if rows[key][i].toggle_mode:rows[key][i].set_pressed_no_signal(i==selected[key])

func cycle_face() -> void:
	mood=(mood+1)%Rig.FACES.size()
	var value: String=Rig.FACES.keys()[mood]
	preview.set_expression(value)
	target.set_expression(value,3.)
	mood_button.text="Face · "+value.capitalize()

func cycle_action() -> void:
	preview.play_action(ACTIONS[motion])
	target.play_action(ACTIONS[motion])
	motion=(motion+1)%ACTIONS.size()
	action_button.text=ACTIONS[motion].capitalize()

func _process(delta: float) -> void:
	preload("res://characters/motion.gd").pose_character(preview,delta,preview.time,0.,0.)
	if preview.remaining<0. and preview.expression!=Rig.FACES.keys()[mood]:
		preview.set_expression(Rig.FACES.keys()[mood])
