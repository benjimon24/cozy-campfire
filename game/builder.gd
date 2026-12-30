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

var page:=0
var tool:=0
var turn_index:=0
var brush:=1
var tile_index:=3
var land_start:Variant=null
var visited:Dictionary={}
var gauge:=0.
var tabs:Array[Button]=[]
var pages:Array[Control]=[]
var tool_buttons:Array[Button]=[]
var swatches:Array[Button]=[]
var sizes:Array[Button]=[]
var directions:HBoxContainer
var explanation:Label
var size_row:HBoxContainer
var arrow:Label
var diagonal_mode:=false
var path_modes:Array[Button]=[]
var diagonal_start:=Vector3.INF
var last_tip:=Vector2i.MAX
var high_end:=MeshInstance3D.new()

func path_mode(diagonal:bool):
	diagonal_mode=diagonal
	for i in path_modes.size():path_modes[i].button_pressed=i==int(diagonal)
	explanation.text="Drag to lay a straight 45° path. Release to keep it." if diagonal else "Paint half-metre tiles on flat ground. Restore reveals the original surface."

func draw_path(at:Vector3):
	var works=world.get_node("River").works
	if diagonal_start==Vector3.INF:diagonal_start=at
	var tip:Vector2i=works.cell(at*2.)
	if last_tip==tip:return
	last_tip=tip
	for id in stroke:works.paint(id,stroke[id])
	stroke.clear()
	var masks:Dictionary=works.diagonal(diagonal_start,at,brush)
	for id in masks:
		var before:int=works.tile(id)
		var after:int=works.combine(before,masks[id],tile_index)
		if before!=after:
			stroke[id]=before
			works.paint(id,after)
	works.flush(false,true)

var object_panel:VBoxContainer
var menu_root:VBoxContainer
const TOOLS=["Raise","Lower","Flatten","Stairs","Ramp","Remove"]
const HELP=["Lift each square one tier.","Lower each square to its original level.","Drag from a square to copy its height.","Fit timber steps against a one-tier ledge.","Fit a grass slope against a one-tier ledge.","Click placed stairs or a ramp to remove it."]

func section()->VBoxContainer:
	var box_node:=VBoxContainer.new()
	box_node.add_theme_constant_override("separation",9)
	menu_root.add_child(box_node)
	pages.append(box_node)
	return box_node

func choice(parent:Control,title:String,action:Callable)->Button:
	var b:=button(parent,title,action)
	b.toggle_mode=true
	b.custom_minimum_size.y=44
	b.add_theme_stylebox_override("pressed",box("496543",10))
	b.add_theme_stylebox_override("hover_pressed",box("58794d",10))
	b.add_theme_color_override("font_pressed_color",Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color",Color.WHITE)
	return b

func controls():
	column=section()
	var terrain_grid:=GridContainer.new()
	terrain_grid.columns=2
	terrain_grid.add_theme_constant_override("h_separation",8)
	terrain_grid.add_theme_constant_override("v_separation",8)
	column.add_child(terrain_grid)
	for i in TOOLS.size():
		tool_buttons.append(choice(terrain_grid,TOOLS[i],set_tool.bind(i)))
	directions=row()
	button(directions,"Q   Left",turn.bind(-1))
	arrow=label(directions,"North",16)
	arrow.custom_minimum_size.x=90
	arrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(directions,"Right   E",turn.bind(1))
	column=section()
	var path_bar:=row()
	path_modes.append(choice(path_bar,"Square",path_mode.bind(false)))
	path_modes.append(choice(path_bar,"Diagonal",path_mode.bind(true)))
	var palette:=GridContainer.new()
	palette.columns=2
	palette.add_theme_constant_override("h_separation",8)
	palette.add_theme_constant_override("v_separation",8)
	column.add_child(palette)
	var colors=["eee4cc","92b753","bd8853","cfab8a","b85b3d","996333","f2d689"]
	for i in colors.size():
		var b:=choice(palette,"Restore" if i==0 else world.get_node("River").garden.FINISH[i],set_tile.bind(i))
		var sample:=Image.create(22,22,false,Image.FORMAT_RGB8)
		sample.fill(Color(colors[i]))
		b.icon=ImageTexture.create_from_image(sample)
		swatches.append(b)
	column=menu_root
	size_row=row()
	label(size_row,"Brush size",15)
	for i in [1,2,3]:
		sizes.append(choice(size_row,str(i),set_brush.bind(i)))
	explanation=label(column,"",15)
	explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	explanation.custom_minimum_size=Vector2(335,52)
	set_page(0)

func set_brush(value:int):
	brush=value
	for i in sizes.size():sizes[i].button_pressed=brush==i+1

func set_tile(index:int):
	tile_index=index
	ground_menu.select(index+1)
	for i in swatches.size():swatches[i].button_pressed=i==index

func set_tool(index:int):
	tool=index
	for i in tool_buttons.size():tool_buttons[i].button_pressed=i==index
	directions.visible=index in [3,4]
	size_row.visible=page==2 or (page==1 and index<3)
	explanation.text=HELP[index]
	if directions.visible:explanation.text+=" Start low. Gold edge points uphill. Needs 2 × 3 m."

func set_page(index:int):
	finish_stroke(true)
	cancel_edit()
	page=index
	entry.release_focus()
	for i in pages.size():
		pages[i].visible=index==i
		tabs[i].button_pressed=index==i
	edit_button.visible=index==0
	explanation.visible=index!=0
	ground_menu.select(0)
	set_brush(brush)
	set_tool(tool)
	if index==2:
		set_tile(tile_index)
		path_mode(diagonal_mode)
	high_end.hide()
	if index==0 and ghost:select(key,spec)
	if index!=0 and ghost:ghost.hide()
	panel.reset_size()

func undo_land(cmd:Dictionary)->bool:
	var works=world.get_node("River").works
	for k in cmd.cells:
		if not works.clear(k):
			notice(works.reason)
			return false
	works.restore(cmd.before,true)
	return true

func earth(k:Vector2i,preview:bool)->bool:
	var works=world.get_node("River").works
	if tool==5:
		if not works.spans.has(k):
			works.reason="Choose a placed ramp or stairs"
			return false
		var a:Vector2i=works.spans[k]
		var turn_id:int=works.links[a]%4
		if not works.remove_link(k,preview):return false
		if not preview:
			for v in works.footprint(a,turn_id):visited[v]=true
		return true
	if tool>=3:
		if not works.connect_hill(k,turn_index,tool==3,preview):return false
		if not preview:
			for v in works.footprint(k,turn_index):visited[v]=true
		return true
	var next:=int(works.levels.get(k,0))+(1 if tool==0 else -1)
	if tool==2:next=roundi((gauge-works.native(k))/works.RISE)
	if not works.change(k,next,preview):return false
	if not preview:visited[k]=true
	return true

func terrain_input(mouse:Vector2,over:bool):
	var works=world.get_node("River").works
	var at:=ground(mouse)
	var k:Vector2i=works.cell(at)
	var is_link:=tool in [3,4]
	var active:=holding or pending or released
	if land_start!=null and tool<3:
		var plane_hit=Plane(Vector3.UP,gauge).intersects_ray(camera.project_ray_origin(mouse),camera.project_ray_normal(mouse))
		if plane_hit!=null:
			at=plane_hit
			k=works.cell(at)
	if land_start==null:gauge=works.base(k)
	var ok:=not over and earth(k,true)
	var point:Vector3=works.center(k)
	var n:=brush if tool<3 else 1
	var extent:=Vector2.ONE*n
	var offset:=Vector3(.5,0,.5) if n==2 else Vector3.ZERO
	high_end.visible=is_link and not over
	if is_link:
		var f:Vector2i=works.DIR[turn_index]
		var right:Vector2i=works.DIR[(turn_index+1)%4]
		offset=Vector3(f.x+.5*right.x,0,f.y+.5*right.y)
		extent=Vector2(2,3) if turn_index%2==0 else Vector2(3,2)
		high_end.position=point+offset+Vector3(f.x*1.29,works.height(point)+.14,f.y*1.29)
		high_end.rotation.y=-turn_index*PI*.5
	point.y=works.height(point)
	grid.visible=not over
	grid.position=point+Vector3.UP*.075
	if grid.mesh.size.x!=10.:grid.mesh.size=Vector2.ONE*10.
	outline.visible=not over
	outline.position=point+offset+Vector3.UP*.08
	outline.rotation.y=0.
	if outline.mesh.size!=extent:outline.mesh.size=extent
	outline.material_override.set_shader_parameter("extent",extent)
	outline.material_override.set_shader_parameter("valid",ok)
	if not over and active and (tool<3 or land_start==null):
		if land_start==null:land_start=works.copy_state()
		var steps:=1 if last_brush==Vector3.INF else maxi(1,ceili(last_brush.distance_to(at)*2.))
		for j in steps:
			var start:Vector2i=k if steps==1 else works.cell(last_brush.lerp(at,float(j+1)/steps))
			for z in n:
				for x in n:
					var key:=start+Vector2i(x,z)-Vector2i.ONE*int(n==3)
					if not visited.has(key):earth(key,false)
		last_brush=at
		works.flush(true,true)
	if over:last_brush=Vector3.INF
	status.text=TOOLS[tool]+"  ·  "+str(point.y).pad_decimals(1)+" m" if ok or over or visited.has(k) else works.reason
	if released:finish_stroke()
	if Time.get_ticks_msec()<message_until:status.text=message
	pending=false
	released=false

func finish_stroke(cancel:=false):
	diagonal_start=Vector3.INF
	last_tip=Vector2i.MAX
	var works=world.get_node("River").works
	if land_start!=null:
		if not visited.is_empty():
			if cancel:works.restore(land_start,true)
			else:
				world.history.append({"op":"land","before":land_start,"cells":visited.keys()})
				if world.history.size()>128:world.history.pop_front()
		visited.clear()
		land_start=null
	if not stroke.is_empty():
		if cancel:
			for id in stroke:works.paint(id,stroke[id])
			works.flush(false,true)
		else:
			world.history.append({"op":"paint","before":stroke.duplicate()})
			if world.history.size()>128:world.history.pop_front()
	stroke.clear()
	last_brush=Vector3.INF

func paint_at(p:Vector3):
	if diagonal_mode:
		draw_path(p)
		return
	var patch=world.get_node("River").works
	var index:=ground_menu.selected-1
	var n:=1 if last_brush==Vector3.INF else maxi(1,ceili(last_brush.distance_to(p)*5.))
	for j in n:
		var at:=p if n==1 else last_brush.lerp(p,float(j+1)/n)
		for z in brush:
			for x in brush:
				var id:String=patch.ink(at+Vector3(x,0,z)*.5-Vector3(.5,0,.5)*int(brush==3))
				if id=="" or patch.tile(id)==index:continue
				if not stroke.has(id):stroke[id]=patch.tile(id)
				patch.paint(id,index)
	patch.flush(false,true)
	last_brush=p

func ground_tool(index:int):
	if index>0:tile_index=index-1
	set_page(2 if index>0 else 0)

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
	if page!=0:ground_tool(0)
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
	var built=world.get_node("River").works.pick(origin,ray)
	if built!=null:return built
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
	var title := label(header,"World editor",23)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := button(header,"Close",toggle)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size.x = 63
	menu_root=column
	var tab_row:=row()
	for title_text in ["Objects","Terrain","Tiles"]:
		tabs.append(choice(tab_row,title_text,set_page.bind(tabs.size())))
	object_panel=section()
	column=object_panel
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
	var groups := row()
	for title_text in ["Props","Buildings","Village","Garden","Food"]:
		group_buttons.append(choice(groups,title_text,set_group.bind(group_buttons.size())))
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
	set_group(0)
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

	ground_menu.add_item("Props")
	for finish in world.get_node("River").garden.FINISH:ground_menu.add_item("Ground  ·  "+finish)
	ground_menu.focus_mode=Control.FOCUS_NONE
	add_child(ground_menu)
	ground_menu.hide()
	controls()
	var footer := row()
	button(footer,"Undo   Z",world.undo)
	button(footer,"Center",recenter)
	button(footer,"Terrace",func():center=Vector3(29.,1.,-18.);zoom_goal=19.)
	button(footer,"Edit props",edit_mode,edit_button)
	edit_button.toggle_mode=true
	var files := row()
	button(files,"Hide leaves",toggle_crowns,leaves_button)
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
	var stripe:=BoxMesh.new()
	stripe.size=Vector3(1.87,.058,.18)
	var band:=StandardMaterial3D.new()
	band.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	band.albedo_color=Color("ffd069")
	stripe.material=band
	high_end.mesh=stripe
	high_end.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(high_end)
	high_end.hide()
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

# The menu shows one shelf at a time. Pictures are drawn when a shelf first opens.
var group_buttons: Array[Button] = []
var group := 0
var pictured := {}

func group_of(id: String) -> int:
	return world.VILLAGE.ITEMS[id].group if world.VILLAGE.ITEMS.has(id) else 0

func set_group(index: int) -> void:
	group = index
	for i in group_buttons.size():group_buttons[i].button_pressed=i==index
	for id in tiles:tiles[id].visible=group_of(id)==index
	if opened:picture_shelf()
	panel.reset_size()

func picture_shelf() -> void:
	for id in tiles:
		if pictured.has(id) or group_of(id)!=group:continue
		pictured[id]=true
		thumbnail(id,tiles[id])
		# One village model per frame keeps the menu from stalling.
		if group!=0:await get_tree().process_frame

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
	if group_of(id)!=group:set_group(group_of(id))
	for k in tiles:
		tiles[k].button_pressed = k==("SandFort" if spec.get("tree_form","")=="SandFort" else key)
	if ghost:
		ghost.queue_free()
	ghost = world.visual(key,spec)
	world.add_child(ghost)
	for m in ghost.find_children("*","MeshInstance3D",true,false):
		if m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:m.hide()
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
	high_end.hide()
	opened = !opened
	visible = opened
	cancel_edit()
	pending = false
	camera.clear_fades()
	if hide_leaves:show_crowns(false)
	if opened:prior_lod=get_viewport().mesh_lod_threshold
	get_viewport().mesh_lod_threshold=0. if opened else prior_lod
	if opened:
		picture_shelf()
		recenter()
		set_page(0)
		select(key,spec)
	else:
		entry.release_focus()
		camera.attributes = camera.get("lens")
		grid.visible = false
		outline.visible = false
		ghost.visible = false

var snapshots=preload("res://town_save.gd").new()

func save_island():
	if world.entering or dragging or not stroke.is_empty() or land_start!=null:return
	notice("Island and cottage saved" if snapshots.save(world)!="" else "Could not save island")

func load_island():
	if world.entering or dragging or not stroke.is_empty() or land_start!=null:return
	for file in snapshots.files():
		if "_backup" in file:continue
		if snapshots.restore(world,file):
			recenter()
			notice("Island and cottage restored")
		else:notice("Could not load snapshot")
		return
	notice("Save an island first")

func turn(amount: int) -> void:
	if page==1 and tool in [3,4]:
		turn_index=posmod(turn_index+amount,4)
		arrow.text=["North","East","South","West"][turn_index]
	if page!=0:return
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
				if page!=0:ground_tool(0)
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
				if page!=0:ground_tool(0)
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
	panel.scale = Vector2.ONE*minf(1.,(size.y-36.)/maxf(440.,panel.size.y))
	var dir := Vector2.ZERO if typing() else Input.get_vector("west","east","north","south")
	center += Vector3(dir.x,0,dir.y)*delta*distance*.7
	center.x = clampf(center.x,-13.,134. if world.riverbend else 80.)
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
	if page==1:
		terrain_input(mouse,over)
		return
	if page==2:
		var patch=world.get_node("River").works
		var point:=ground(mouse)
		var ok:bool=not over and patch.ink(point)!=""
		var cell:=Vector3(floorf(point.x*2.)*.5+.25,point.y,floorf(point.z*2.)*.5+.25)
		if grid.mesh.size.x!=5.:grid.mesh.size=Vector2.ONE*5.
		grid.position=cell+Vector3.UP*.075
		grid.visible=ok and snap
		outline.visible=ok
		outline.position=cell+Vector3.UP*.095+Vector3(.25,0,.25)*int(brush==2)
		var extent:=Vector2.ONE*brush*.5
		if outline.mesh.size!=extent:outline.mesh.size=extent
		outline.material_override.set_shader_parameter("extent",extent)
		outline.rotation.y=0.
		outline.material_override.set_shader_parameter("valid",ok)
		if ok and (holding or released or pending):paint_at(point)
		if not ok:last_brush=Vector3.INF
		if released:finish_stroke()
		pending=false
		released=false
		status.text=("Diagonal  ·  " if diagonal_mode else "")+ground_menu.text if ok else "Choose flat land"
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
	outline.position=world.middle(p,key,yaw,spec)+Vector3.UP*.078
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