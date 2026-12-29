extends CanvasLayer

const BOOK := preload("res://notebook.gd")
var entry := LineEdit.new()
var hint := Button.new()
var spec := {}
var recent: Array[String] = []
var opened := false
var world
var camera: Camera3D
var panel := PanelContainer.new()
var column := VBoxContainer.new()
var tiles := {}
var key := "orchard"
var yaw := 0.
var snap := true
var step := .5
var center := Vector3.ZERO
var distance := 14.
var ghost: Node3D
var outline := MeshInstance3D.new()
var grid := MeshInstance3D.new()
var status := Label.new()
var rotation_text: Label
var snap_button := Button.new()
var ground_menu:=OptionButton.new()
var stroke:Dictionary={}
var last_brush:=Vector3.INF

func finish_stroke(cancel:=false):
	if not stroke.is_empty():
		if cancel:
			for id in stroke:world.get_node("River").garden.set_tile(id,stroke[id])
		else:
			world.history.append({"op":"paint","before":stroke.duplicate()})
			if world.history.size()>128:world.history.pop_front()
	stroke.clear()
	last_brush=Vector3.INF

func paint_at(p:Vector3):
	var patch=world.get_node("River").garden
	var index:=ground_menu.selected-1
	var n:=1 if last_brush==Vector3.INF else maxi(1,ceili(last_brush.distance_to(p)*5.))
	for j in n:
		var at:=p if n==1 else last_brush.lerp(p,float(j+1)/n)
		var id:String=patch.cell(at)
		if id=="" or patch.tiles.get(id,0)==index:continue
		if not stroke.has(id):stroke[id]=patch.tiles.get(id,0)
		patch.set_tile(id,index)
	last_brush=p

func ground_tool(index:int):
	ground_menu.select(index)
	finish_stroke(true)
	cancel_edit()
	if index==0:
		select(key,spec)
		return
	ghost.visible=false
	outline.mesh.size=Vector2(.5,.5)
	outline.material_override.set_shader_parameter("extent",outline.mesh.size)
	edit_button.button_pressed=false
	for tile in tiles.values():tile.button_pressed=false

var step_button := Button.new()
var pointer_override := Vector2.INF
var pending := false
var clicked := Vector2.ZERO
var ready_to_drop := false
var preview_material := StandardMaterial3D.new()


var selected: PhysicsBody3D
var dragging := false
var holding := false
var released := false
var release_at := Vector2.ZERO
var drag_offset := Vector3.ZERO
var pending_turn := false
var prior_lod := 1.
var zoom_goal := 14.
var actions := HBoxContainer.new()
var message := ""
var message_until := 0
var edit_only := false
var edit_button := Button.new()
var leaves_button := Button.new()
var hide_leaves := false

func show_crowns(hidden: bool) -> void:
	hide_leaves=hidden
	leaves_button.text="Show leaves" if hidden else "Hide leaves"
	for item in camera.get("obstacles"):
		if item.tree:
			for part in item.parts:
				if not String(part.name).begins_with("Bark"):part.visible=not hidden

func toggle_crowns() -> void:
	show_crowns(not hide_leaves)


func notice(value: String) -> void:
	message=value
	message_until=Time.get_ticks_msec()+1200

func cancel_edit() -> void:
	if is_instance_valid(selected):
		selected.visible=true
		yaw=selected.rotation.y
	selected=null
	message_until=0
	dragging=false
	pending=false
	pending_turn=false
	holding=false
	released=false
	actions.hide()
	if ghost:ghost.hide()
	if rotation_text:update_angle()

func edit_mode() -> void:
	if ground_menu.selected>0:ground_tool(0)
	cancel_edit()
	edit_only=true
	edit_button.button_pressed=true
	for tile in tiles.values():tile.button_pressed=false
	entry.release_focus()

func clone_selected() -> void:
	if selected==world.cottage:return
	if not is_instance_valid(selected):return
	var angle := selected.rotation.y
	select(key,spec.duplicate(true))
	yaw=angle
	update_angle()

func delete_selected() -> void:
	if selected==world.cottage:
		notice("The cottage stays on the island")
		return
	if not is_instance_valid(selected):return
	var prop := selected
	cancel_edit()
	if world.remove_prop(prop):
		edit_mode()
		notice("Deleted   /   Z to undo")
	else:notice("Seat in use")

func ground(at: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(at)
	var origin:=camera.project_ray_origin(at)
	var patch=world.get_node("River").garden
	var upper=Plane(Vector3.UP,patch.RISE).intersects_ray(origin,ray)
	if upper!=null and patch.inside(upper) and upper.z<=patch.ORIGIN.z:return upper
	var incline=Plane(Vector3(0,1,.375).normalized(),patch.ORIGIN+Vector3.UP*patch.RISE).intersects_ray(origin,ray)
	if incline!=null and patch.connector(incline-patch.ORIGIN):return incline
	var intersection=Plane(Vector3.UP,0.).intersects_ray(origin,ray)
	if intersection!=null and patch.inside(intersection) and intersection.z<patch.ORIGIN.z:return Vector3(intersection.x,patch.RISE,patch.ORIGIN.z)
	return intersection if intersection!=null else center

func pick(at: Vector2) -> PhysicsBody3D:
	var origin := camera.project_ray_origin(at)
	var ray := camera.project_ray_normal(at)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+ray*100.,3)
	var hit: Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
	var direct: PhysicsBody3D=hit.collider if hit and hit.collider.get_parent()==world.get_node("Objects") and hit.collider.has_meta("kind") else null
	# Trunks are deliberately narrow. Pick a visible crown above the ground
	# hit as well, without adding solid collision to the leafy branches.
	var nearest := origin.distance_to(hit.position) if hit else 100.
	var tree: PhysicsBody3D
	for item in camera.get("obstacles"):
		if hide_leaves or not item.tree or item.anchor.get_parent().get_parent()!=world.get_node("Objects"):continue
		var center: Vector3=item.anchor.global_transform*(item.bounds.get_center()+Vector3.UP*item.bounds.size.y*.14)
		var radius: float=minf(item.bounds.size.x*.42,item.bounds.size.y*.35)*item.anchor.scale.x
		var depth := (center-origin).dot(ray)
		var d := radius*radius-center.distance_squared_to(origin+ray*depth)
		if d>0. and depth>0. and depth-sqrt(d)<nearest:
			nearest=depth-sqrt(d)
			tree=item.anchor.get_parent()
	if tree:return tree
	if direct:return direct
	query.collision_mask=16
	var garden: Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
	return garden.get("collider")

func prop_label(kind: String, options: Dictionary) -> String:
	var id: String=options.get("tree_form","")
	if id=="SandFort":return "Sandcastle"
	if id=="Cottage":return "Cottage"
	if id=="Firewood":return "Firewood"
	if id.begins_with("Shrubs"):return "Shrubs"
	return options.get("phrase",world.KIT[kind][0])

func begin_edit(prop: PhysicsBody3D) -> void:
	if not world.editable(prop):
		cancel_edit()
		notice("Seat in use")
		return
	select(prop.get_meta("kind"),prop.get_meta("spec",{}))
	selected=prop
	edit_only=true
	edit_button.button_pressed=true
	for tile in tiles.values():tile.button_pressed=false
	yaw=prop.rotation.y
	update_angle()
	drag_offset=world.ground_point(prop)-ground(clicked)
	for i in 2:actions.get_child(i).visible=prop!=world.cottage
	actions.show()

func commit(p: Vector3) -> void:
	if not world.move_prop(selected,p,yaw):
		notice("Blocked   /   Kept original position")
		yaw=selected.rotation.y
		update_angle()
	dragging=false
	selected.visible=true
	pending_turn=false

func update_angle() -> void:
	rotation_text.text=str(posmod(roundi(-rad_to_deg(yaw)),360))+" deg"

func box(color: String,radius: int,border := "") -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(radius)
	if border!="":
		style.border_color = Color(border)
		style.set_border_width_all(2)
	return style

func label(parent: Node,caption: String,size: int,color := "44372b") -> Label:
	var line := Label.new()
	line.text = caption
	line.add_theme_font_size_override("font_size",size)
	line.add_theme_color_override("font_color",Color(color))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line

func button(parent: Node,caption: String,action: Callable,control := Button.new()) -> Button:
	var b: Button = control
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0,38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal","hover","pressed","hover_pressed"]:
		var fill: String = {"normal":"f5e6ca","hover":"f8cf83","pressed":"c7e2b6","hover_pressed":"c7e2b6"}[state]
		b.add_theme_stylebox_override(state,box(fill,10,"517947" if "pressed" in state else ""))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,Color("483121"))
	b.add_theme_font_size_override("font_size",14)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func row() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",7)
	column.add_child(line)
	return line

func setup(island) -> void:
	world = island
	camera = world.get_node("Camera")
	add_child(panel)
	panel.position = Vector2(18,18)
	var paper := box("fff7e5",20,"a4764d")
	paper.set_content_margin_all(16)
	paper.shadow_color = Color(0,0,0,.27)
	paper.shadow_size = 8
	panel.add_theme_stylebox_override("panel",paper)
	panel.add_child(column)
	column.add_theme_constant_override("separation",9)
	var header := row()
	var title := label(header,"Magical Notebook",23)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := button(header,"Close",toggle)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size.x = 63
	var search := row()
	entry.placeholder_text = "Try giant pink ball"
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.custom_minimum_size = Vector2(236,36)
	entry.add_theme_color_override("font_color",Color("45341f"))
	entry.add_theme_color_override("caret_color",Color("4b4530"))
	entry.add_theme_color_override("font_placeholder_color",Color("8d7861"))
	entry.add_theme_stylebox_override("normal",box("f5e6ca",8))
	entry.add_theme_stylebox_override("focus",box("fffdf5",8,"769652"))
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.max_length = 50
	entry.text_changed.connect(suggest)
	entry.text_submitted.connect(write)
	search.add_child(entry)
	button(search,"Create",func(): write(entry.text))
	button(column,"",complete,hint)
	hint.custom_minimum_size.y = 26
	hint.clip_text = true
	suggest("")
	var shelf := GridContainer.new()
	shelf.columns = 4
	shelf.add_theme_constant_override("h_separation",7)
	shelf.add_theme_constant_override("v_separation",7)
	column.add_child(shelf)
	for id in world.KIT.keys()+["SandFort"]:
		var b := button(shelf,"",select.bind(id))
		b.custom_minimum_size = Vector2(83,79)
		b.toggle_mode = true
		tiles[id] = b
		var caption := label(b,"Sandcastle" if id=="SandFort" else world.KIT[id][0],13)
		caption.position = Vector2(0,56)
		caption.size.x = 83
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rotate := row()
	button(rotate,"Q   Left",turn.bind(-1))
	rotation_text = label(rotate,"0 deg",15)
	rotation_text.custom_minimum_size.x = 74
	rotation_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(rotate,"Right   E",turn.bind(1))
	var snapping := row()
	button(snapping,"Grid snap",flip_grid,snap_button)
	snap_button.toggle_mode = true
	snap_button.button_pressed = true
	button(snapping,"0.5 m",cycle_step,step_button)
	button(snapping,"Hide leaves",toggle_crowns,leaves_button)
	ground_menu.add_item("Props")
	for finish in world.get_node("River").garden.FINISH:ground_menu.add_item("Ground  ·  "+finish)
	ground_menu.focus_mode=Control.FOCUS_NONE
	ground_menu.item_selected.connect(ground_tool)
	var surface_row:=row()
	ground_menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	surface_row.add_child(ground_menu)
	button(surface_row,"Terrace",func():center=Vector3(29.,1.,-18.);zoom_goal=19.)
	var footer := row()
	button(footer,"Undo   Z",world.undo)
	button(footer,"Center",recenter)
	button(footer,"Edit props",edit_mode,edit_button)
	edit_button.toggle_mode=true
	var files := row()
	button(files,"Save island",save_island)
	button(files,"Load latest",load_island)
	column.add_child(actions)
	button(actions,"Duplicate",clone_selected)
	button(actions,"Delete",delete_selected)
	button(actions,"Done",cancel_edit)
	actions.hide()
	add_child(status)
	status.add_theme_font_size_override("font_size",17)
	status.add_theme_constant_override("outline_size",6)
	status.add_theme_color_override("font_outline_color",Color("31271e"))
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for plane in [grid,outline]:
		plane.mesh = PlaneMesh.new()
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shader := ShaderMaterial.new()
		shader.shader = preload("res://models/footprint.gdshader")
		shader.set_shader_parameter("grid",plane==grid)
		plane.material_override = shader
		world.add_child(plane)
		plane.visible = false
	preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview_material.albedo_color = Color(.9,.22,.13)
	preview_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	hide()

func thumbnail(id: String,b: Button) -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(188,120)
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var model: Node3D = world.visual("crate",{"tree_form":"SandFort"}) if id=="SandFort" else world.visual(id)
	view.add_child(model)
	var bounds := AABB()
	for m in model.find_children("*","MeshInstance3D",true,false):
		bounds = bounds.merge(m.global_transform*m.get_aabb())
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(bounds.size.y+.33*bounds.size.z,maxf(bounds.size.x,bounds.size.z)*.94)*1.08
	view.add_child(cam)
	cam.position = bounds.get_center()+Vector3(5,5,10)
	cam.look_at(bounds.get_center())
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47,-34,0)
	sun.light_energy = 1.85
	view.add_child(sun)
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = .68
	var icon := TextureRect.new()
	icon.texture = view.get_texture()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(2,3)
	icon.size = Vector2(79,53)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)

func typing() -> bool:
	return opened and entry.has_focus()

func suggest(value: String) -> void:
	var words := value.to_lower().strip_edges()
	hint.set_meta("word","")
	if words=="":
		var sample := "bouncy football" if recent.is_empty() else recent.front() as String
		hint.text = ("Try: " if recent.is_empty() else "Recent: ")+sample
		hint.set_meta("word",sample)
		return
	if "sandcastle".begins_with(words.replace(" ","")):
		hint.text="Sandcastle"
		hint.set_meta("word","sandcastle")
		return
	var parsed := BOOK.parse(words)
	if not parsed.has("error"):
		hint.text = "Ready: "+parsed.phrase
		hint.set_meta("word",parsed.phrase)
		return
	var last := words.get_slice(" ",words.count(" "))
	for id in BOOK.NOUNS:
		for alias in BOOK.NOUNS[id].slice(1):
			if alias.begins_with(last):
				var result := words.trim_suffix(last)+str(alias)
				if not BOOK.parse(result).has("error"):
					hint.text = "Complete: "+result
					hint.set_meta("word",result)
					return
	hint.text = parsed.error

func complete() -> void:
	var value: String = hint.get_meta("word","")
	if value!="":
		write(value)

func write(value: String) -> void:
	if value.to_lower().replace(" ","")=="sandcastle":
		select("SandFort")
		return
	var parsed := BOOK.parse(value)
	if parsed.has("error"):
		hint.text = parsed.error
		hint.set_meta("word","")
		return
	entry.release_focus()
	select(parsed.key,parsed)

func select(id: String,options := {}) -> void:
	finish_stroke(true)
	ground_menu.select(0)
	cancel_edit()
	edit_only=false
	edit_button.button_pressed=false
	if id=="SandFort":
		id="crate"
		options={"tree_form":"SandFort"}
	spec = options
	entry.release_focus()
	entry.text = spec.get("phrase","")
	suggest(entry.text)
	key = id
	for k in tiles:
		tiles[k].button_pressed = k==("SandFort" if spec.get("tree_form","")=="SandFort" else key)
	if ghost:
		ghost.queue_free()
	ghost = world.visual(key,spec)
	world.add_child(ghost)
	for m in ghost.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.visible = false
	var bounds: Vector3 = world.footprint(key,spec)
	if key=="ball":
		ghost.position.y = bounds.y*.5
	outline.mesh.size = Vector2(bounds.x,bounds.z)
	outline.material_override.set_shader_parameter("extent",outline.mesh.size)

func recenter() -> void:
	center = world.get_node("Player").position
	center.y = world.get_node("River").garden.height(center)
	center.x -= 2.55
	distance = 14.
	zoom_goal=distance

func toggle() -> void:
	finish_stroke(true)
	opened = !opened
	visible = opened
	cancel_edit()
	pending = false
	camera.clear_fades()
	if hide_leaves:show_crowns(false)
	if opened:prior_lod=get_viewport().mesh_lod_threshold
	get_viewport().mesh_lod_threshold=0. if opened else prior_lod
	if opened:
		if not ghost:
			for id in tiles:
				thumbnail(id,tiles[id])
		recenter()
		select(key,spec)
	else:
		entry.release_focus()
		camera.attributes = camera.get("lens")
		grid.visible = false
		outline.visible = false
		ghost.visible = false

var snapshots=preload("res://town_save.gd").new()

func save_island():
	if world.entering or dragging or not stroke.is_empty():return
	notice("Island and cottage saved" if snapshots.save(world)!="" else "Could not save island")

func load_island():
	if world.entering or dragging or not stroke.is_empty():return
	for file in snapshots.files():
		if "_backup" in file:continue
		if snapshots.restore(world,file):
			recenter()
			notice("Island and cottage restored")
		else:notice("Could not load snapshot")
		return
	notice("Save an island first")

func turn(amount: int) -> void:
	if ground_menu.selected>0:return
	yaw = fposmod(yaw-amount*PI/(2. if selected and selected==world.cottage else 4.),TAU)
	update_angle()
	if selected:pending_turn=true

func flip_grid() -> void:
	snap = not snap
	snap_button.button_pressed = snap

func cycle_step() -> void:
	step = 1. if step==.5 else (.25 if step==1. else .5)
	step_button.text = str(step)+" m"
	snap = true
	snap_button.button_pressed = true

func _input(event: InputEvent) -> void:
	# Capture releases over the notebook too. Never drop through a UI control.
	if opened and holding and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		released=true
		release_at=event.position
		holding=false

func _unhandled_input(event: InputEvent) -> void:
	if not opened:return
	if typing() and event is InputEventKey:return
	if event is InputEventMouseButton and event.pressed:entry.release_focus()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: turn(-1)
			KEY_E: turn(1)
			KEY_G: flip_grid()
			KEY_DELETE: delete_selected()
			KEY_ESCAPE:
				if ground_menu.selected>0:ground_tool(0)
				elif selected:cancel_edit()
				else:toggle()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				clicked=event.position
				pending=true
				holding=true
				released=false
			MOUSE_BUTTON_RIGHT:
				if ground_menu.selected>0:ground_tool(0)
				elif selected:cancel_edit()
				else:toggle()
			MOUSE_BUTTON_WHEEL_UP:zoom_goal=maxf(7.,zoom_goal-1.)
			MOUSE_BUTTON_WHEEL_DOWN:zoom_goal=minf(26.,zoom_goal+1.)

func _process(delta: float) -> void:
	if world.talking or world.entering or world.get_node("Player/Model").busy():return
	if Input.is_action_just_pressed("catalog"):
		toggle()
	if not opened:
		return
	var size := get_viewport().get_visible_rect().size
	panel.scale = Vector2.ONE*minf(1.,(size.y-36.)/maxf(640.,panel.size.y))
	var dir := Vector2.ZERO if typing() else Input.get_vector("west","east","north","south")
	center += Vector3(dir.x,0,dir.y)*delta*distance*.7
	center.x = clampf(center.x,-13.,80.)
	center.z = clampf(center.z,-29.,11.)
	distance=lerpf(distance,zoom_goal,1.-exp(-14.*delta))
	camera.position = center+Vector3(0,.85,.53)*distance
	camera.look_at(center)
	camera.attributes = null
	camera.fov = 48.
	status.position = Vector2(size.x*.5-30.,size.y-57.)

func _physics_process(_delta: float) -> void:
	if not opened:return
	var mouse := release_at if released else get_viewport().get_mouse_position()
	if pointer_override!=Vector2.INF:mouse=pointer_override
	var click := clicked if holding or released or pointer_override==Vector2.INF else pointer_override
	if not is_instance_valid(selected) and actions.visible:cancel_edit()
	var drop := false
	var over := not get_viewport().get_visible_rect().has_point(mouse) or panel.get_global_rect().has_point(mouse)
	if ground_menu.selected>0:
		var patch=world.get_node("River").garden
		var point:=ground(mouse)
		var ok:bool=not over and patch.cell(point)!=""
		var cell:=Vector3(floorf(point.x*2.)*.5+.25,point.y,floorf(point.z*2.)*.5+.25)
		if grid.mesh.size.x!=5.:grid.mesh.size=Vector2.ONE*5.
		grid.position=cell+Vector3.UP*.045
		grid.visible=ok and snap
		outline.visible=ok
		outline.position=cell+Vector3.UP*.062
		outline.rotation.y=0.
		outline.material_override.set_shader_parameter("valid",ok)
		if ok and (holding or released or pending):paint_at(point)
		if not ok:last_brush=Vector3.INF
		if released:finish_stroke()
		pending=false
		released=false
		status.text=ground_menu.text if ok else "Paint on a flat terrace lawn"
		return
	if pending:
		pending=false
		if get_viewport().get_visible_rect().has_point(click) and not panel.get_global_rect().has_point(click):
			var hit := pick(click)
			if hit:
				var down := holding
				var up := released
				begin_edit(hit)
				holding=down
				released=up
			elif selected:cancel_edit()
			elif not edit_only:
				mouse=click
				over=false
				drop=true
	if selected and (holding or released) and mouse.distance_to(click)>5.:
		dragging=true
	var p := ground(mouse)
	if dragging:p+=drag_offset
	if snap:p=p.snapped(Vector3(step,0,step))
	p=world.get_node("River").ground(p)
	if selected:
		if dragging and released:
			if over or get_viewport().gui_get_hovered_control()!=null:
				dragging=false
				selected.visible=true
				yaw=selected.rotation.y
				pending_turn=false
				update_angle()
			else:commit(p)
		if not dragging:
			p=world.ground_point(selected)
			if pending_turn:commit(p)
		selected.visible=not dragging
	released=false
	var hover: PhysicsBody3D=pick(mouse) if not selected and not over and not drop else null
	var placing := not selected and not edit_only and not hover and not over
	var showing := placing or (dragging and not over)
	if grid.mesh.size.x!=step*10.:
		grid.mesh.size=Vector2.ONE*step*10.
	grid.position=p+Vector3.UP*.057
	grid.visible=snap and showing
	outline.position=p+Vector3.UP*.078
	outline.rotation.y=yaw
	outline.visible=showing or (selected!=null and not dragging)
	ghost.visible=showing
	ghost.position=p+(Vector3.UP*.33*float(spec.get("size",1.)) if key=="ball" else Vector3.ZERO)
	ghost.rotation.y=yaw
	ready_to_drop=showing and world.allowed(p,key,yaw,spec,selected)
	var placed=drop and ready_to_drop and world.try_place(p,key,yaw,spec)
	if placed and not spec.has("tree_form"):
		var phrase: String=spec.get("phrase",BOOK.NOUNS[key][1])
		recent.erase(phrase)
		recent.push_front(phrase)
		if recent.size()>6:recent.pop_back()
		suggest("")
	outline.material_override.set_shader_parameter("valid",ready_to_drop or (selected!=null and not dragging))
	if showing:
		for mesh in ghost.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=null if ready_to_drop else preview_material
	var caption: String=prop_label(key,spec)
	if selected:
		status.text=caption+"   /   "+(("Release to move" if ready_to_drop else "Release to cancel") if dragging else "Selected")
	elif hover:
		status.text=prop_label(hover.get_meta("kind"),hover.get_meta("spec"))
	elif edit_only:status.text="Select an object"
	else:status.text=caption+"   /   "+("Choose a spot" if over else ("Click to place" if ready_to_drop else "Blocked"))
	if Time.get_ticks_msec()<message_until:status.text=message