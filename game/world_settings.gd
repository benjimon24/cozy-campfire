extends CanvasLayer

const SEASONS := ["Spring","Summer","Autumn","Winter"]
const WEATHER := ["Clear","Cloudy","Rain","Windy","Snow","Fog"]
const TIMES := ["Day","Dusk","Night","Dawn"]
const WEATHER_VALUES := [Vector4.ZERO,Vector4(0,0,0,.55),Vector4(1,.32,0,.84),Vector4(0,1,0,.24),Vector4(0,.22,1,.61),Vector4(0,0,0,1)]
var season := 1
var weather := 0
var time := 0
var time_auto := true
var weather_auto := true
@export var day_length_seconds := 1440.0
var hour := 9.0
var weather_remaining := 65.0
var rng := RandomNumberGenerator.new()
var time_label := Label.new()
var season_value := Vector4(0,1,0,0)
var weather_value := Vector4.ZERO
var dawn := 0.
var daylight := 0.
# Share of the usual clear-day mist. Fog weather keeps its full strength.
var haze := 1.
var opened := false
var panel := PanelContainer.new()
var content := VBoxContainer.new()
var column := VBoxContainer.new()
var wardrobe
var controls := VBoxContainer.new()
var pages: Button
var title := Label.new()
var toggle_button: Button
var groups := {}
var rain := CPUParticles3D.new()
var snow := CPUParticles3D.new()
@onready var world := get_parent()
@onready var camp = world.get_node("Campfire")
const VOICE := preload("res://characters/voice.gd")
@onready var environment: Environment = world.get_node("Day").environment
@onready var notebook = world.get_node("Builder")

func paper(fill: String, radius:=12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.set_corner_radius_all(radius)
	style.border_color = Color("a78158")
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	return style

func button(text: String,action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(90,40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(state,paper("c9dfb5" if "pressed" in state else ("f9d9a0" if state=="hover" else "f5e6ca")))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,Color("483629"))
	b.pressed.connect(action)
	return b

func section(title: String,key: String,options: Array,columns: int) -> void:
	var heading := Label.new()
	heading.text = title
	heading.add_theme_color_override("font_color",Color("6b503a"))
	heading.add_theme_font_size_override("font_size",15)
	column.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	column.add_child(grid)
	var buttons := []
	for i in options.size():
		var control := button(options[i],choose.bind(key,i))
		control.toggle_mode = true
		grid.add_child(control)
		buttons.append(control)
	groups[key]=buttons

func _ready() -> void:
	environment.sky=Sky.new()
	environment.sky.sky_material=ShaderMaterial.new()
	environment.sky.sky_material.shader=preload("res://models/sky.gdshader")
	environment.background_mode=Environment.BG_SKY
	environment.fog_sky_affect=.055
	layer = 6
	toggle_button = button("World settings",toggle)
	add_child(toggle_button)
	toggle_button.size = Vector2(166,42)
	add_child(panel)
	panel.add_theme_stylebox_override("panel",paper("fff7e5",18))
	panel.add_child(content)
	column.add_theme_constant_override("separation",8)
	var header := HBoxContainer.new()
	content.add_child(header)
	title.text = "World settings"
	title.add_theme_font_size_override("font_size",20)
	title.add_theme_color_override("font_color",Color("483629"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	pages=button("Wardrobe",switch_page)
	header.add_child(pages)
	var close := button("Close",toggle)
	close.custom_minimum_size.x = 66
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(close)
	time_label.add_theme_color_override("font_color",Color("6b503a"))
	content.add_child(column)
	column.add_child(time_label)
	section("Time of day","time",TIMES+["Auto"],3)
	section("Season","season",SEASONS,2)
	section("Weather","weather",WEATHER+["Auto"],3)
	section("Expression sounds","sound",["On","Off"],2)
	column.add_child(button("Controls",show_controls))
	content.add_child(controls)
	controls.hide()
	for item in [
		["Explore",""],["Walk or swim","W A S D"],["Run","Hold Shift"],["Jump or hop","Space"],["Interact or stand","E"],["Reactions","R"],["My bag","B"],["Switch camera","C"],["Tilt / orbit indoors","Right-drag"],["Zoom / reset","Wheel / Middle click"],
		["Magical Notebook",""],["Open or close","Ctrl"],["Pan and zoom","W A S D / Wheel"],["Place new prop","Pick tile, click land"],["Move existing prop","Click and drag"],["Rotate left / right","Q / E"],["Grid snap","G"],["Delete selection","Delete"],["Undo edit","Z"],["Cancel or close","Right-click / Esc"]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",26)
		controls.add_child(line)
		for i in 2:
			var text := Label.new()
			text.text=item[i]
			text.add_theme_color_override("font_color",Color("38674a" if item[1]=="" else "644832"))
			text.add_theme_font_size_override("font_size",18 if item[1]=="" else 15)
			if i==0:text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			line.add_child(text)
	controls.add_child(button("Back to world settings",hide_controls))
	rng.randomize()
	panel.hide()
	setup_particles(rain,false)
	setup_particles(snow,true)
	refresh_buttons()

func setup_particles(particles: CPUParticles3D,flakes: bool) -> void:
	world.add_child.call_deferred(particles)
	particles.amount = 720 if flakes else 1500
	particles.lifetime = 4.3 if flakes else 1.3
	particles.local_coords = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(15,5,14)
	particles.direction = Vector3(.16,-1,.05)
	particles.spread = 24 if flakes else 4
	particles.gravity = Vector3(.22,-.4 if flakes else -7.,0)
	particles.initial_velocity_min = .65 if flakes else 9.
	particles.initial_velocity_max = 1.65 if flakes else 13.
	particles.scale_amount_min = .65
	particles.scale_amount_max = 1.3
	particles.emitting = false
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.105,.105) if flakes else Vector2(.025,.48)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(.95,.98,1,.87) if flakes else Color(.53,.75,1,.28)
	if flakes:
		var texture := GradientTexture2D.new()
		texture.width = 32
		texture.height = 32
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(.5,.5)
		texture.fill_to = Vector2(1,.5)
		texture.gradient = Gradient.new()
		texture.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		texture.gradient.offsets = PackedFloat32Array([.26,1.])
		material.albedo_texture = texture
	mesh.material = material
	particles.mesh = mesh

func show_controls() -> void:
	column.hide()
	pages.hide()
	controls.show()
	title.text="Controls"
	panel.reset_size()

func hide_controls() -> void:
	controls.hide()
	pages.show()
	column.show()
	title.text="World settings"
	panel.reset_size()

func switch_page() -> void:
	if wardrobe==null:
		wardrobe=preload("res://characters/wardrobe.gd").new()
		wardrobe.hide()
		content.add_child(wardrobe)
		wardrobe.build(self)
	column.visible=!column.visible
	wardrobe.visible=!column.visible
	pages.text="Wardrobe" if column.visible else "World"
	title.text="World settings" if column.visible else "Wardrobe"
	panel.reset_size()

func toggle() -> void:
	if controls.visible:hide_controls()
	if not opened and not column.visible:switch_page()
	if notebook.opened:
		notebook.toggle()
	opened = !opened
	panel.visible = opened
	refresh_buttons()

func choose(key: String,index: int) -> void:
	match key:
		"time":
			time_auto = index==TIMES.size()
			if not time_auto:
				time = index
				camp.dusk = time!=0
		"season": season = index
		"sound": VOICE.on = index==0
		"weather":
			weather_auto = index==WEATHER.size()
			if not weather_auto:
				weather = index
			else:
				weather_remaining = 0.
	refresh_buttons()

func refresh_buttons() -> void:
	for key in groups:
		var active := (TIMES.size() if time_auto else time) if key=="time" else (season if key=="season" else (int(not VOICE.on) if key=="sound" else (WEATHER.size() if weather_auto else weather)))
		for i in groups[key].size():
			groups[key][i].set_pressed_no_signal(i==active)

func _process(delta: float) -> void:
	var size := get_viewport().get_visible_rect().size
	toggle_button.position = Vector2(size.x-182,44)
	panel.position = Vector2(maxf(12,size.x-panel.size.x-16),maxf(6,minf(94,size.y-panel.size.y-8)))
	if opened and notebook.opened:
		opened = false
		panel.hide()
	update_light(delta)
	if not world.has_node("Player"):return
	rain.emitting = weather==2
	snow.emitting = weather==4
	var target_pos: Vector3 = notebook.center if notebook.opened else world.get_node("Player").position
	for particles in [rain,snow]:
		particles.position = Vector3(target_pos.x,7.6,target_pos.z)





func update_light(delta: float):
	advance_clock(delta)
	var target := Vector4.ZERO
	target[season] = 1.
	var blend := 1.-exp(-delta*3.7)
	season_value = season_value.lerp(target,blend)
	weather_value = weather_value.lerp(WEATHER_VALUES[weather],blend)
	var darkness: float = [0.,.56,1.,.41][time]
	if time_auto:
		darkness = 1.-smoothstep(-.2,.37,sin((hour-6.)*TAU/24.))
	camp.dusk = darkness>.5
	daylight = lerpf(daylight,darkness,blend)
	RenderingServer.global_shader_parameter_set("season_mix",season_value)
	RenderingServer.global_shader_parameter_set("weather_mix",weather_value)
	var gloom := weather_value.w
	camp.set_sky(daylight)
	var dusk:=smoothstep(.06,.34,maxf(daylight,gloom*.4))
	for lamp in get_tree().get_nodes_in_group("street_lamps"):
		lamp.visible=dusk>.01
		lamp.light_energy=lamp.get_meta("energy")*dusk
	var sun: DirectionalLight3D = world.get_node("Sun")
	var rim: DirectionalLight3D = world.get_node("Rim")
	sun.light_energy *= 1.-.67*gloom
	var solar_hour := hour if time_auto else [13.,18.6,0.,6.5][time] as float
	# Sunrise has a cool sky fill and a separate amber key. Keep aqua out of the surface lighting.
	dawn=lerpf(dawn,1.-smoothstep(.22,1.72,absf(solar_hour-6.55)),blend)
	var altitude := maxf(9.,sin((solar_hour-6.)*TAU/24.)*59.)
	var sun_rotation := Vector3(-altitude,lerpf(-105.,38.,clampf((solar_hour-6.)/12.,0.,1.)),0.)
	sun_rotation.y=lerpf(sun_rotation.y,-200.,dawn)
	# Dawn crosses the -180 / +180 angle boundary.
	sun.rotation=Vector3(lerp_angle(sun.rotation.x,deg_to_rad(sun_rotation.x),blend),
		lerp_angle(sun.rotation.y,deg_to_rad(sun_rotation.y),blend),0.)
	sun.light_color = Color(1,.78,.506).lerp(Color(.84,.91,1.),gloom*.79+season_value.w*.12)
	rim.light_energy = .38*(1.-gloom*.64)
	environment.ambient_light_energy *= 1.-.22*gloom
	environment.fog_density = .0021*haze+.018*gloom+(.029 if weather==5 else 0.)
	environment.fog_light_color = environment.fog_light_color.lerp(Color(.62,.73,.81),gloom*.82)
	environment.background_color = environment.background_color.lerp(Color(.51,.59,.69),gloom*.82)
	environment.ambient_light_sky_contribution=1.-dawn
	environment.ambient_light_color=environment.ambient_light_color.lerp(Color("b1b6fb"),dawn)
	environment.ambient_light_energy+=.19*dawn
	environment.fog_light_color=environment.fog_light_color.lerp(Color("ffe0be"),dawn)
	environment.fog_density-=.00185*haze*dawn*(1.-gloom)
	environment.glow_intensity-=.19*dawn
	environment.background_color=environment.background_color.lerp(Color("56cedd"),dawn)
	sun.light_color=sun.light_color.lerp(Color("ffcc83"),dawn)
	rim.light_color=rim.light_color.lerp(Color("aeb5ff"),dawn)
	rim.light_energy+=.09*dawn*(1.-gloom)
	sun.light_energy*=1.+.47*dawn
	var sky_material=environment.sky.sky_material as ShaderMaterial
	sky_material.set_shader_parameter("high",environment.background_color)
	var low=Color("c3efff").lerp(Color("ec937f"),smoothstep(.12,.54,daylight)).lerp(Color("575380"),smoothstep(.56,1.,daylight)).lerp(Color("ffdb8d"),dawn).lerp(Color("98a6ad"),gloom*.68)
	sky_material.set_shader_parameter("low",low)
	sky_material.set_shader_parameter("dark",daylight)
	sky_material.set_shader_parameter("rise",dawn)
	var water=world.get_node("River/Water").mesh.material
	water.set_shader_parameter("rise",dawn*(1.-gloom))
	sky_material.set_shader_parameter("storm",gloom)

func advance_clock(delta: float) -> void:
	hour = fposmod(hour + delta * 24. / day_length_seconds,24.)
	var minutes := int(hour*60.)
	var shown := "%02d:%02d" % [minutes/60,minutes%60]
	if not time_auto:
		shown = TIMES[time] + " (manual)"
	if weather_auto:
		weather_remaining -= delta
	if weather_auto and weather_remaining<=0.:
		var choices: Array = [0,0,0,1,1,2,3,5] if season!=3 else [0,0,1,3,4,4,4,5]
		choices = choices.filter(func(value): return value!=weather)
		weather = choices[rng.randi_range(0,choices.size()-1)]
		weather_remaining = rng.randf_range(75.,150.)
	time_label.text = shown+"   |   "+WEATHER[weather]+(" (auto)" if weather_auto else " (manual)")







