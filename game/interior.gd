extends Node3D
# One furnished room at a time, isolated above the paused island.
const ART=preload("res://models/furnishings.glb")
const SMALL=["ReadingLamp","Teacup","Journal","Daisies","Candles"]
const SURFACE={"TeaTable":.88,"Stove":2.73,"Bookcase":2.48,"Window":-1.14,"WallShelf":-.28}
const COLORS=["ffffff","a9d7ac","93cdeb","ffb4b0","d2aadf","e6bf85"]
const FINISHES=["Original","Sage","Sky","Rose","Lilac","Honey"]
var edit_yaw=0.
var stain=0

func recolor():
	stain=(stain+1)%COLORS.size()
	if selected>=0:
		remember()
		var a=room.pieces[selected]
		if a.size()==4:a.append(stain)
		else:a[4]=stain
	rebuild()

func wall_basis(i):
	return Basis(Vector3.UP,int(i)*PI*.5)

func wall_center(i,t):
	var normal=wall_basis(i).z
	var reach=width*.5 if int(i)%2 else depth*.5
	if t>0 and int(i)==1 and room.shape>=1:reach+=2.
	if t<0 and int(i)==3 and room.shape>=2:reach+=2.
	return -normal*(reach-.35)

func pose(a):
	var rot=wall_basis(a[3])
	if a[0] in WALL:return Transform3D(rot,wall_center(a[3],a[1])+rot*Vector3(a[1],a[2],0))
	if a.size()==6:
		var parent=room.pieces[int(a[5])]
		return pose(parent)*Transform3D(rot,Vector3(a[1],SURFACE[parent[0]],a[2]))
	return Transform3D(rot,Vector3(a[1],4.34 if a[0] in HANG else .01,a[2]))

func surface_drop(start,ray):
	var best=INF
	var result=null
	for j in room.pieces.size():
		var base=room.pieces[j]
		if item_layer(base)!=layer_name:continue
		if not base[0] in SURFACE or not meshes[j].visible:continue
		var frame=pose(base)
		var local=frame.affine_inverse()*start
		var hit=Plane(Vector3.UP,SURFACE[base[0]]).intersects_ray(local,frame.basis.inverse()*ray)
		if hit==null or local.distance_to(hit)>=best:continue
		var limit={"TeaTable":Vector2(1.04,.65),"Stove":Vector2(1.7,.45),"Bookcase":Vector2(.87,.29),"Window":Vector2(1.38,.59),"WallShelf":Vector2(.84,.38)}[base[0]]
		if absf(hit.x)>limit.x or absf(hit.z)>limit.y:continue
		best=local.distance_to(hit)
		result=[choice,snappedf(hit.x,.05),snappedf(hit.z,.05),posmod(angle-int(base[3]),4),stain,j]
	return result

func wall_drop(start,ray):
	var best=INF
	var result=null
	for i in 4:
		var rot=wall_basis(i)
		if rot.z.dot(ray)>=-.01:continue
		var t=0.
		var hit
		for step in 2:
			hit=Plane(rot.z,rot.z.dot(wall_center(i,t))).intersects_ray(start,ray)
			if hit!=null:t=hit.dot(rot.x)
		if hit==null or hit.distance_to(start)>=best or hit.y<0 or hit.y>4.8:continue
		if absf(t)>(depth if i%2 else width)*.5:continue
		best=hit.distance_to(start)
		result=[choice,snappedf(t,.25),snappedf(hit.y,.25),i,stain]
	return result

const WALL=["Window","Clock","Painting","WallShelf"]
const HANG=["Pendant","Vines"]
const FLAT=["SunRug","FernRug"]
const SIZES={"Sofa":[3.64,1.86],"Armchair":[1.52,1.31],"TeaTable":[2.54,1.79],"Bed":[2.52,3.25],"Bookcase":[2.12,.7],"Cupboard":[2.27,1.08],"Dining":[2.51,1.6],"Stove":[3.85,1.95],"Bench":[3.45,1.35],"Planter":[.81,.81],"LogBasket":[1.32,1.12],"FireTools":[.76,.54]}
const SHAPES=["Rectangle","L plan","T plan"]
var outside
var player
var home: Dictionary
var room: Dictionary
var width:=12.
var depth:=9.
var stage: Node3D
var camera:=Camera3D.new()
var library:={}
var portals:=[]
var opened:=false
var ui:=CanvasLayer.new()
var title:=Label.new()
var hint:=Label.new()
var panel:=PanelContainer.new()
var col:=VBoxContainer.new()
var theme_helper
var selected:=-1
var choice:=""
var angle:=0
var history:=[]
var cooldown:=.4
var exit_point: Vector3
var meshes:=[]
var button_edit: Button
var materials:={}
var return_mode:int

static func valid(data: Variant) -> bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("areas") is Dictionary or data.areas.size()>13:return false
	for k in ["rooms","floors"]:
		if not (data.get(k) is int or data.get(k) is float) or not is_finite(data[k]) or int(data[k])!=data[k] or float(data[k])<1 or float(data[k])>(4 if k=="rooms" else 3):return false
	for r in data.areas.values():
		if not r is Dictionary or not r.get("pieces") is Array or r.pieces.size()>80:return false
		for k in ["w","d","shape"]:
			if not (r.get(k) is float or r.get(k) is int) or not is_finite(r[k]):return false
		if r.shape!=int(r.shape) or r.w<10 or r.w>18 or r.d<8 or r.d>14 or r.shape<0 or r.shape>2:return false
		for piece in r.pieces:
			if not piece is Array or piece.size()<4 or piece.size()>6:return false
			if not piece[0] in SMALL+WALL+HANG+FLAT+SIZES.keys():return false
			for j in range(1,piece.size()):
				if not (piece[j] is float or piece[j] is int) or not is_finite(piece[j]) or absf(piece[j])>80:return false
			if piece.size()>4 and (piece[4]<0 or piece[4]>=COLORS.size()):return false
		for piece in r.pieces:
			if piece.size()==6 and (not piece[0] in SMALL or piece[5]<0 or piece[5]>=r.pieces.size() or not r.pieces[int(piece[5])][0] in SURFACE):return false
	return true

func defaults() -> Dictionary:
	return {"w":12,"d":9,"shape":0,"pieces":[
		["Window",-3.,2.55,0],["Painting",2.64,3.61,0],["Clock",-2.65,2.86,3],
		["Sofa",-4.38,-.34,1],["Stove",2.68,-3.33,0],["Bench",-3.35,-3.47,0],
		["Bookcase",-.44,-3.87,0],["SunRug",-.83,-.15,0],["TeaTable",-.81,-.24,0],
		["Planter",5.26,-2.91,0],["Vines",4.77,-3.41,0],["Vines",-4.91,-3.43,0],
		["Armchair",3.52,.58,3],["Planter",4.33,3.,0],["Pendant",3.75,-.24,0],
		["Window",.25,2.55,1],["Window",-.25,2.55,3],["WallShelf",3.,2.45,2],["WallShelf",-3.,2.45,2],
		["Teacup",-.64,.2,0,0,8],["Teacup",.3,.21,0,0,8],["Journal",.73,-.19,0,0,8],
		["Daisies",0,-.28,0,0,8],["Daisies",1.32,0,0,0,4],["Candles",-1.28,0,0,0,4],
		["Daisies",-.97,.32,0,0,0],["Daisies",-.97,.32,0,0,15],["LogBasket",4.81,-1.53,0],["FireTools",.37,-2.35,0],["ReadingLamp",-.48,.06,0,0,6],["Vines",.36,-3.48,0]]}

func enter(island) -> void:
	name="CottageInterior"
	position.y=60
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	outside=island
	theme_helper=island.get_node("WorldSettings")
	player=island.get_node("Player")
	exit_point=player.global_position
	if island.home.is_empty():island.home={"floors":1,"rooms":1,"areas":{}}
	home=island.home
	home.rooms=int(home.rooms)
	home.floors=int(home.floors)
	var input=Node.new()
	input.name="Builder"
	add_child(input)
	input.set_script(preload("res://indoor_input.gd"))
	player.reparent(self,false)
	player.position=Vector3(0,.035,2.66)
	player.velocity=Vector3.ZERO
	return_mode=island.process_mode
	island.process_mode=Node.PROCESS_MODE_DISABLED
	island.hide()
	island.get_node("WorldSettings").hide()
	island.get_node("Prompt").hide()
	var stock=ART.instantiate()
	aperture()
	cloth.shader=preload("res://models/lounge.gdshader")
	cloth.set_shader_parameter("view_outside",preload("res://models/window_view.png"))
	orbit.yaw=.42
	orbit.pitch=.273
	orbit.rest=Vector2(orbit.yaw,orbit.pitch)
	for piece in stock.get_children():
		library[piece.name]=piece.mesh
		piece.mesh.surface_set_material(0,cloth)
	stock.free()
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("473331")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffede1")
	env.ambient_light_energy=.48
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled=true
	env.ssao_radius=.61
	env.ssil_enabled=true
	env.ssil_radius=1.6
	env.ssil_intensity=.46
	env.ssao_light_affect=.64
	camera.environment=env
	var key=sunlight
	add_child(key)
	key.rotation_degrees=Vector3(-41,-125,0)
	key.light_angular_distance=2.5
	key.light_color=Color("fff1d7")
	key.light_energy=.73
	key.shadow_enabled=true
	env.ssao_intensity=3.45
	env.glow_enabled=true
	env.glow_intensity=.355
	env.glow_hdr_threshold=1.34
	env.tonemap_exposure=.955
	env.tonemap_white=4.
	add_child(ui)
	ui.layer=10
	for label in [title,hint]:
		label.add_theme_font_size_override("font_size",19)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("432e29"))
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.add_child(label)
	title.position=Vector2(22,18)
	button_edit=theme_helper.button("Decorate   Ctrl",toggle)
	ui.add_child(button_edit)
	ui.add_child(panel)
	panel.add_theme_stylebox_override("panel",theme_helper.paper("fff7e5",16))
	panel.add_child(col)
	panel.hide()
	rebuild()
	arrive()


var leaving=false
func leave() -> void:
	if leaving:return
	leaving=true
	hint.hide()
	player.set_physics_process(false)
	player.velocity=Vector3.ZERO
	player.face(Vector3.LEFT)
	player.door_walk=true
	var fade=outside.curtain()
	var t=create_tween()
	t.tween_property(player,"position",portals[0][0]+Vector3.RIGHT*.18,.3)
	t.tween_callback(func():player.door_walk=false;player.get_node("Model").gesture("reach"))
	t.tween_interval(.26)
	t.tween_callback(func():player.door_walk=true)
	t.tween_property(player,"position",portals[0][0]-Vector3.RIGHT*.36,.34)
	t.parallel().tween_property(player,"duck",1.,.3)
	t.parallel().tween_property(fade,"color:a",1.,.34)
	await t.finished
	if not is_instance_valid(outside):return
	player.reparent(outside,false)
	player.position=exit_point
	player.velocity=Vector3.ZERO
	player.face(outside.cottage.basis.z)
	outside.show()
	outside.get_node("WorldSettings").show()
	outside.get_node("Camera").current=true
	outside.process_mode=return_mode
	outside.emerge(fade)
	queue_free()

func box(x,y,z,w,h,d,color,solid:=false):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=Vector3(w,h,d)
	if not materials.has(color):
		var paint=ShaderMaterial.new()
		paint.shader=cloth.shader
		paint.set_shader_parameter("plank",true)
		paint.set_shader_parameter("tint",Color(color))
		materials[color]=paint
	m.material_override=materials[color]
	m.position=Vector3(x,y,z)
	if y<0.:m.layers|=UNDERLAY
	stage.add_child(m)
	if solid:barrier(m.position,m.mesh.size)
	return m

func barrier(at: Vector3,size: Vector3):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.position=at
	body.add_child(shape)
	stage.add_child(body)
	return body

func light(at: Vector3,power: float,reach: float):
	var bulb=OmniLight3D.new()
	bulb.light_color=Color("ffb965")
	bulb.light_energy=power
	bulb.omni_range=reach
	bulb.position=at
	stage.add_child(bulb)
	lamps.append([bulb,power])

# Project only onto boards and woven rugs. The projector inherits the
# furnishing's transform, including during the uncommitted drag preview.
const UNDERLAY=1<<7
var contact_maps={}
func contact_shadow(item,kind):
	var soft=kind in ["TeaTable","Planter","LogBasket","FireTools"]
	if not contact_maps.has(soft):
		var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var uv=(Vector2(x,y)-Vector2(63.5,63.5))/63.5
				var r=uv.length() if soft else pow(pow(uv.x,4.)+pow(uv.y,4.),.25)
				var density=(1.-smoothstep(.19,.97,r))*(.61 if soft else .55)
				image.set_pixel(x,y,Color(.175,.069,.035,density))
		image.generate_mipmaps()
		contact_maps[soft]=ImageTexture.create_from_image(image)
	var decal=Decal.new()
	decal.texture_albedo=contact_maps[soft]
	decal.cull_mask=UNDERLAY
	decal.size=Vector3(SIZES[kind][0]*1.38,.68,SIZES[kind][1]*1.44)
	decal.position=Vector3(0,.063,0)
	decal.upper_fade=.25
	decal.lower_fade=.25
	item.add_child(decal)

func floorboards(x,z,w,d):
	box(x,-.27,z,w,.44,d,"724130",true)
	if opened:
		var grid=MeshInstance3D.new()
		grid.name="PlacementGrid"
		grid.mesh=PlaneMesh.new()
		grid.mesh.size=Vector2(w,d)
		grid.position=Vector3(x,4.34 if layer_name=="Ceiling" else .16,z)
		grid.visible=layer_name!="Wall"
		grid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grid.material_override=ShaderMaterial.new()
		grid.material_override.shader=preload("res://models/room_grid.gdshader")
		stage.add_child(grid)
	var rows=ceili(d/.56)
	for j in rows:
		var left: float=x-w*.5
		var length:=1.3+fmod(j*1.25,3.)
		while left<x+w*.5-.01:
			length=minf(length,x+w*.5-left)
			box(left+length*.5,-.035,z-d*.5+(j+.5)*d/rows,maxf(.005,length-.018),.07,d/rows-.014,["b97a55","bc7e58","ce906c","c38960"][(j+int(abs(left)*5))%4])
			left+=length
			length=3.65

var orbit=preload("res://player/orbit.gd").new()
var cloth=ShaderMaterial.new()
var sunlight=DirectionalLight3D.new()
var walls=[]
var eaves=[]
var lamps=[]
var projector:ImageTexture
var elapsed:=0.

func aperture():
	var image=Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var u=absf((x-127.5)/112.)
			var v=(y-127.5)/86.
			var edge=maxf(u,absf(v))
			if v<-.15:edge=maxf(edge,Vector2(u,(v+.15)/.85).length())
			var a=(1.-smoothstep(.93,1.,edge))*smoothstep(.04,.103,minf(u,absf(v+.12)))
			image.set_pixel(x,y,Color(a,a,a))
	image.generate_mipmaps()
	projector=ImageTexture.create_from_image(image)

func window_light(pos:Vector3,inward:Vector3):
	# Soft skylight at the reveal complements the direct pane projection.
	var fill=OmniLight3D.new()
	stage.add_child(fill)
	fill.omni_range=5.8
	fill.omni_attenuation=1.26
	fill.light_size=.62
	var spot=SpotLight3D.new()
	spot.set_meta("fill",fill)
	stage.add_child(spot)
	spot.position=pos+inward*.46+Vector3.UP*.32
	spot.spot_angle=8.85
	spot.spot_range=26.
	spot.spot_attenuation=0.
	spot.spot_angle_attenuation=.035
	spot.light_projector=projector
	spot.shadow_enabled=true
	lamps.append([spot,inward,pos])

func illuminate(delta):
	elapsed+=delta
	theme_helper.update_light(delta)
	var night:float=theme_helper.daylight
	var dawn:float=theme_helper.dawn
	var cloud:float=theme_helper.weather_value.w
	var day=1.-night
	var sun=Color("ffdfbe").lerp(Color("ff9854"),smoothstep(.09,.56,night)).lerp(Color("adc6ff"),smoothstep(.56,1.,night)).lerp(Color("ffca8e"),dawn)
	for k in ["night","morning","cloud"]:
		cloth.set_shader_parameter(k,{"night":night,"morning":dawn,"cloud":cloud}[k])
	var env=camera.environment
	env.ambient_light_color=Color("ffe7cc").lerp(Color("93a1de"),night).lerp(Color("ffdfc5"),dawn)
	env.ambient_light_energy=.217+day*.122
	sunlight.light_color=sun
	sunlight.light_energy=.062+day*(.49-.326*cloud)
	for lamp in lamps:
		if lamp[0] is SpotLight3D:
			var dir:Vector3=lamp[1]
			var hour=theme_helper.hour if theme_helper.time_auto else [13.,18.,0.,6.5][theme_helper.time]
			# The rear window throws a longer diagonal across the floor.
			var slope=.37+.24*day
			var lateral=.19*sin(hour*.34)
			if dir.z>.5:
				lateral=.64*sin(hour*.34)
				slope*=.79
			var ray=(dir+dir.cross(Vector3.UP)*lateral+Vector3.DOWN*slope).normalized()
			var opening=lamp[2]-Vector3.UP*.385
			lamp[0].position=opening-ray*10.
			lamp[0].look_at(to_global(opening))
			lamp[0].light_color=sun.lerp(Color("ffcd8a"),.29*day)
			var weight=1. if dir.x>.5 else (.56 if dir.z>.5 else .115)
			var fill=lamp[0].get_meta("fill")
			fill.visible=lamp[0].visible
			fill.position=opening+dir*.84+Vector3.UP*.49
			fill.light_color=Color("ffdbac").lerp(Color("a3b6ff"),night)
			fill.light_energy=(.125+day*1.37)*weight*(1.-.52*cloud)
			var beam=5.3 if dir.z>.5 else 3.6
			lamp[0].light_energy=weight*(.075+day*beam)*(1.-.91*cloud)
		else:
			lamp[0].light_energy=lamp[1]*(1.+.1*sin(elapsed*6.7)+.042*sin(elapsed*11.))

func art_piece(kind,at,yaw=0.):
	var m=MeshInstance3D.new()
	m.mesh=library[kind]
	m.position=at
	m.rotation.y=yaw
	stage.add_child(m)
	return m

# Leave a continuous timber bay around each opening, including after resizing.
func frame_cuts(center,inward,w):
	var cuts=[-w*.5]
	var count=maxi(1,roundi(w/6.))
	var axis=Vector3(inward.z,0,-inward.x)
	for i in range(1,count):
		var cut=w*(float(i)/count-.5)
		var blocked=false
		for a in room.pieces:
			if a[0]!="Window" or wall_basis(a[3]).z.dot(inward)<.99:continue
			var delta=pose(a).origin-center
			if absf(delta.dot(inward))<.5 and absf(delta.dot(axis)-cut)<2.16:
				blocked=true
				break
		if not blocked:cuts.append(cut)
	cuts.append(w*.5)
	return cuts

func wall(x,z,w,side:=false):
	var inward=Vector3(-signf(x),0,0) if side else Vector3(0,0,-signf(z))
	var yaw=atan2(inward.x,inward.z)
	var center=Vector3(x,0,z)
	var parts=[box(x,2.36,z,.19 if side else w,4.72,w if side else .19,"efceaa")]
	barrier(center+Vector3.UP*2.5,Vector3(.18 if side else w,5.,w if side else .18))
	# A vaulted edge fills the sightline at low angles. Cut away only
	# the near half so the room remains accessible from above.
	var vault=[]
	var slope=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.47)
	var roof=box(0,0,0,w,.19,4.4,"dec29e")
	roof.basis=slope
	roof.position=center+Vector3.UP*4.68+slope.z*2.15
	vault.append(roof)
	var bays=maxi(1,roundi(w/3.))
	for i in range(bays+1):
		var joist=box(0,0,0,.33,.34,4.36,"90502a")
		joist.basis=slope
		joist.position=roof.position+slope.x*(float(i)/bays-.5)*w-slope.y*.222
		vault.append(joist)
	for part in vault:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eaves.append([center,inward,vault])
	var cuts=frame_cuts(center,inward,w)
	for j in range(cuts.size()-1):
		var offset=Vector3.RIGHT.rotated(Vector3.UP,yaw)*((cuts[j]+cuts[j+1])*.5)
		var frame=art_piece("Frame",center+offset+inward*.16,yaw)
		frame.scale.x=(cuts[j+1]-cuts[j])/6.
		frame.set_instance_shader_parameter("moulding",3)
		parts.append(frame)
	for m in parts:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walls.append([center,inward,parts])

func entry_door():
	var at=Vector3(-width*.5+.22,0,depth*.5-1.57)
	var door=art_piece("CottageDoor",at,PI*.5)
	door.name="ExitDoor"
	door.set_instance_shader_parameter("moulding",2)
	walls.append([at,Vector3.RIGHT,[door]])
	portals.append([at+Vector3.RIGHT*.96,"Leave cottage"])

func rebuild() -> void:
	if stage:stage.free()
	stage=Node3D.new()
	add_child(stage)
	walls.clear()
	eaves.clear()
	lamps.clear()
	portals.clear()
	meshes.clear()
	var id="lounge" # Leave older multi-room snapshots intact.
	if not home.areas.has(id):home.areas[id]=defaults()
	room=home.areas[id]
	width=room.w
	depth=room.d
	var w=width*.5
	var d=depth*.5
	var left=2. if room.shape>=1 else 0.
	var right=2. if room.shape>=2 else 0.
	floorboards(0,0,width,depth)
	wall((right-left)*.5,-d,width+left+right)
	for sign_x in [-1,1]:
		var wing=left if sign_x<0 else right
		if wing>0:
			floorboards(sign_x*(w+1.),-d*.5,2.,d)
			wall(sign_x*(w+2.),-d*.5,d,true)
			wall(sign_x*w,d*.5,d,true)
			barrier(Vector3(sign_x*(w+1.),2.5,0),Vector3(2.,5.,.13))
			box(sign_x*(w+1.),.12,0,2.,.24,.19,"895036")
		else:wall(sign_x*w,0,depth,true)
	wall(0,d,width)
	entry_door()
	for j in room.pieces.size():
		var a=room.pieces[j]
		var kind: String=a[0]
		var m=MeshInstance3D.new()
		m.mesh=library[kind]
		m.transform=pose(a)
		stage.add_child(m)
		if a.size()>4:m.set_instance_shader_parameter("stain",Color(COLORS[int(a[4])]))
		meshes.append(m)
		if kind in FLAT:m.layers|=UNDERLAY
		if kind in SIZES:
			contact_shadow(m,kind)
			var size=extent(a)
			var body=barrier(Vector3(a[1],.42,a[2]),Vector3(size.x*.91,.84,size.y*.91))
			if kind in ["Sofa","Armchair","Bench"]:
				var slots=preload("res://objects/affordance.gd").new()
				slots.name="AffordanceComponent"
				slots.capacity=1
				body.add_child(slots)
				body.set_meta("height",{"Sofa":.18,"Armchair":.12,"Bench":.04}[kind])
				m.set_meta("seat",body)
		if kind=="Pendant":light(m.position+Vector3.DOWN*1.2,.67,5.1)
		if kind=="Stove":
			light(m.position+m.basis.z*1.18+Vector3.UP,1.19,4.56)
			light(m.position+m.basis.z*.82+Vector3.UP*1.12,2.18,1.72)
			lamps.back()[0].light_color=Color("ff9b38")
		if kind=="Window":
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.set_instance_shader_parameter("moulding",1)
			window_light(m.position,m.basis.z)
			lamps.back().append(m)
		if kind=="Sofa":m.set_instance_shader_parameter("gingham",true)
		if kind=="Stove":m.set_instance_shader_parameter("firebox",true)
		if kind in WALL:walls.append([m.position,m.basis.z,[m]])
		if a.size()==6 and room.pieces[int(a[5])][0] in WALL:walls.append([m.position,m.basis.z.rotated(Vector3.UP,-a[3]*PI*.5),[m]])
		if kind=="ReadingLamp":light(m.position+Vector3.UP*.43+Vector3.BACK*.29,1.35,2.87)
		if kind=="Candles":light(m.position+Vector3.UP*.96,.69,2.17)
		if j==selected:
			var mark=StandardMaterial3D.new()
			mark.albedo_color=Color(1.,.86,.25,.33)
			mark.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.material_overlay=mark
	title.text="Honey Cottage    /    Living room"
	if opened:
		hint.text=layer_name+" decorations" if choice=="" else "%s    %d°"%[choice.capitalize(),angle*90]
		menu()

func extent(a: Array) -> Vector2:
	var dim=SIZES.get(a[0],[.5,.5])
	return Vector2(dim[1],dim[0]) if int(a[3])%2 else Vector2(dim[0],dim[1])

func fits(a: Array,skip: int) -> bool:
	var pos=Vector2(a[1],a[2])
	var w=width/2.
	var d=depth/2.
	if a[0] in WALL:
		if int(a[3])==1 and pos.x<-(d-3.06):return false
		var limit=d if int(a[3])%2 else w
		if a[0]=="Window":
			var side=int(a[3])
			var split=(side==1 and room.shape>=1) or (side==3 and room.shape>=2)
			if split and absf(pos.x)<1.96:return false
			var crown=library["Window"].get_aabb().end.y
			return absf(pos.x)<=limit-1.95 and pos.y>=1.56 and pos.y<=minf(2.6,4.08-crown)
		return absf(pos.x)<limit-1. and pos.y>=1.18 and pos.y<=3.76
	if a.size()==6:return true
	if a[0] in FLAT:return absf(pos.x)<=w-2.74 and absf(pos.y)<=d-2.14
	var half=extent(a)*.5
	var wing=2. if pos.y+half.y<-.12 and ((pos.x<0 and room.shape>=1) or room.shape>=2) else 0.
	if absf(pos.x)+half.x>w+wing-.1 or absf(pos.y)+half.y>d-.1:return false
	if a[0] not in SIZES:return true
	if pos.x-half.x< -w+2.17 and pos.y+half.y>d-2.84:return false
	if pos.y+half.y>d-1.44 and absf(pos.x)<3.1+half.x:return false
	
	if absf(pos.x)<.92+half.x and pos.y+half.y>d-2.34:return false
	for j in room.pieces.size():
		var other=room.pieces[j]
		if j==skip or not other[0] in SIZES:continue
		var delta=(pos-Vector2(other[1],other[2])).abs()-(extent(other)*.5+half)
		if delta.x<0 and delta.y<0:return false
	return true

func row() -> HBoxContainer:
	var line=HBoxContainer.new()
	col.add_child(line)
	return line

func btn(line,caption,fn):
	var b=theme_helper.button(caption,fn)
	b.custom_minimum_size=Vector2(45,31)
	b.add_theme_font_size_override("font_size",14)
	line.add_child(b)
	return b

func heading(caption):
	var label=Label.new()
	label.text=caption
	label.add_theme_color_override("font_color",Color("654636"))
	col.add_child(label)

var layer_name="Floor"
func item_layer(a):
	if a[0] in HANG:return "Ceiling"
	if a[0] in WALL or (a.size()==6 and room.pieces[int(a[5])][0] in WALL):return "Wall"
	return "Floor"

func set_layer(value):
	layer_name=value
	choose("")

func menu():
	for child in col.get_children():
		col.remove_child(child)
		child.queue_free()
	var line=row()
	btn(line,"Undo",undo)
	btn(line,"Done",toggle)
	heading("Living room")
	for k in ["w","d"]:
		line=row()
		var value=room[k]
		btn(line,"−",change.bind(k,-1))
		btn(line,{"w":"Width","d":"Depth"}[k]+"   "+str(int(value)),func():pass)
		btn(line,"+",change.bind(k,1))
	line=row()
	for i in 3:btn(line,SHAPES[i],change.bind("shape",i)).disabled=i==room.shape
	line=row()
	for tab in ["Floor","Wall","Ceiling"]:
		var button=btn(line,tab,set_layer.bind(tab))
		button.toggle_mode=true
		button.button_pressed=layer_name==tab
	heading(layer_name+" decorations")
	var groups={"Floor":[SIZES.keys().filter(func(k):return k not in ["Bed","Dining"]),FLAT,SMALL],"Wall":[WALL,SMALL],"Ceiling":[HANG]}
	for group in groups[layer_name]:
		var grid=GridContainer.new()
		grid.columns=3
		col.add_child(grid)
		for kind in group:
			var b=btn(grid,"Hearth" if kind=="Stove" else kind.capitalize(),choose.bind(kind))
			b.toggle_mode=true
			b.button_pressed=choice==kind
	line=row()
	btn(line,"Q   Left",turn.bind(-1))
	btn(line,"Right   E",turn.bind(1))
	btn(line,"Remove",erase).disabled=selected<0
	btn(row(),"Finish    /    "+FINISHES[stain],recolor).disabled=choice==""
	panel.reset_size()

func choose(kind):
	pressed_at=Vector2.INF
	dragging=false
	proposed=null
	choice=kind
	stain=0
	selected=-1
	angle=0
	rebuild()

func remember():
	history.append(home.duplicate(true))
	if history.size()>25:history.pop_front()

func undo():
	if history.is_empty():return
	home=history.pop_back()
	outside.home=home
	selected=-1
	choice=""
	rebuild()

func change(k,amount):
	remember()
	if k in ["w","d","shape"]:
		if k=="shape":room.shape=amount
		else:room[k]=clampi(room[k]+amount,10 if k=="w" else 8,18 if k=="w" else 14)
		width=room.w
		depth=room.d
		for j in room.pieces.size():
			var piece=room.pieces[j]
			if fits(piece,j):continue
			var trial=piece.duplicate()
			var found=false
			for radius in range(1,26):
				for q in range(16):
					trial[1]=snappedf(piece[1]+cos(q*PI/8.)*radius*.5,.25)
					trial[2]=snappedf(piece[2]+sin(q*PI/8.)*radius*.5,.25)
					if fits(trial,j):
						room.pieces[j]=trial
						found=true
						break
				if found:break
			if not found:
				undo()
				hint.text="Move furniture to make space first"
				return
	rebuild()

func erase():
	if selected<0:return
	remember()
	var keep=[]
	var ids={}
	for i in room.pieces.size():
		var a=room.pieces[i]
		if i==selected or (a.size()==6 and a[5]==selected):continue
		ids[i]=keep.size()
		keep.append(a)
	for a in keep:
		if a.size()==6:a[5]=ids[int(a[5])]
	room.pieces=keep
	choose("")

func turn(dir):
	angle=posmod(angle+dir,4)
	if selected<0:
		rebuild()
		return
	var a=room.pieces[selected].duplicate()
	a[3]=angle
	if fits(a,selected):
		remember()
		room.pieces[selected]=a
		rebuild()

var pressed_at=Vector2.INF
var dragging=false
var grab_offset=Vector2.ZERO
var proposed=null

func pointer_down(at):
	if choice=="":
		click(at)
	elif selected<0:
		click(at)
		return
	else:
		var m=meshes[selected]
		var inv=m.global_transform.affine_inverse()
		if m.get_aabb().intersects_ray(inv*camera.project_ray_origin(at),inv.basis*camera.project_ray_normal(at))==null:
			click(at)
			return
	if selected<0:return
	pressed_at=at
	grab_offset=camera.unproject_position(meshes[selected].global_position)-at
	if choice in SMALL:grab_offset=Vector2.ZERO

func preview(at):
	if selected<0 or pressed_at==Vector2.INF:return
	if not dragging and at.distance_to(pressed_at)<5.:return
	dragging=true
	proposed=candidate(at+grab_offset)
	var valid=proposed!=null and fits(proposed,selected) and not panel.get_global_rect().has_point(at)
	var m=meshes[selected]
	m.material_overlay.albedo_color=Color(.44,1.,.61,.34) if valid else Color(1.,.08,.04,.55)
	hint.text=choice.capitalize() if valid else "Blocked"
	if proposed!=null:
		var original=room.pieces[selected]
		room.pieces[selected]=proposed
		m.transform=pose(proposed)
		if choice=="Window":
			for l in lamps:
				if l[0] is SpotLight3D and l[3]==m:
					l[1]=m.basis.z
					l[2]=m.position
		for j in room.pieces.size():
			var a=room.pieces[j]
			if a.size()==6 and a[5]==selected:meshes[j].transform=pose(a)
		room.pieces[selected]=original
	if not valid:proposed=null

func release_item(at):
	preview(at)
	pressed_at=Vector2.INF
	if not dragging:return
	dragging=false
	if proposed!=null:
		remember()
		room.pieces[selected]=proposed
	proposed=null
	choose("")

func _input(event):
	if not opened or pressed_at==Vector2.INF:return
	if event is InputEventMouseMotion:preview(event.position)
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:release_item(event.position)
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:choose("")

func candidate(at):
	var ray=camera.project_ray_normal(at)
	var start=to_local(camera.project_ray_origin(at))
	var on_wall=choice in WALL
	var plane=Plane(Vector3.BACK,-depth*.5+.35) if on_wall else Plane(Vector3.UP,4.34 if choice in HANG else 0.)
	var p=plane.intersects_ray(start,ray)
	if p==null:return null
	var a=[choice,snappedf(p.x,.25),snappedf(p.y if on_wall else p.z,.25),angle,stain]
	if choice in SMALL:
		var attached=surface_drop(start,ray)
		if attached!=null:a=attached
		elif layer_name=="Wall":return null
	if on_wall:a=wall_drop(start,ray)
	return a

func click(at: Vector2):
	if choice=="":
		var best=INF
		for j in meshes.size():
			var m=meshes[j]
			if not m.visible or item_layer(room.pieces[j])!=layer_name:continue
			var inv=m.global_transform.affine_inverse()
			var origin=inv*camera.project_ray_origin(at)
			var point=m.get_aabb().intersects_ray(origin,inv.basis*camera.project_ray_normal(at))
			var priority=1.6 if room.pieces[j][0] in SMALL else 0.
			if point!=null and origin.distance_to(point)-priority<best:
				best=origin.distance_to(point)-priority
				selected=j
		if selected>=0:
			choice=room.pieces[selected][0]
			angle=int(room.pieces[selected][3])
			stain=int(room.pieces[selected][4]) if room.pieces[selected].size()>4 else 0
			rebuild()
		return
	var a=candidate(at)
	if a==null:return
	if not fits(a,selected) or room.pieces.size()>=80 and selected<0:
		hint.text="No space here"
		return
	remember()
	if selected>=0:room.pieces[selected]=a
	else:room.pieces.append(a)
	choose("")

func toggle():
	if leaving or player.get_node("Model").busy():return
	if player.seated:
		player.stand()
		player.update_seat(2.)
	opened=not opened
	if opened:layer_name="Floor"
	panel.visible=opened
	button_edit.text="Done" if opened else "Decorate   Ctrl"
	player.visible=not opened
	player.process_mode=PROCESS_MODE_DISABLED if opened else PROCESS_MODE_INHERIT
	if not opened:arrive()
	else:edit_yaw=0.
	choose("")

func arrive():
	player.position=Vector3(0,.04,depth*.5-1.84)
	player.velocity=Vector3.ZERO
	cooldown=.38

func _process(delta):
	if leaving:return
	if Input.is_action_just_pressed("catalog"):toggle()
	var view=get_viewport().get_visible_rect().size
	panel.position=Vector2(12,56)
	panel.scale=Vector2.ONE*minf(1.,(view.y-80.)/maxf(1.,panel.size.y))
	var pad=panel.size.x*panel.scale.x+24 if opened else 0.
	illuminate(delta)
	camera.rotation=Vector3(-.84 if opened else -orbit.pitch,edit_yaw if opened else orbit.yaw,0)
	if opened:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=maxf((width+room.shape*2+1.5)*view.y/maxf(view.x-pad,1.),depth*sin(.84)+6.4)
		camera.size+=absf(sin(edit_yaw))*(width+room.shape*2-depth)*.74
		camera.position=Vector3((-1. if room.shape==1 else 0.),1.58,0)-camera.basis.x*pad*.5*camera.size/view.y+camera.basis.z*22
	else:
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.fov=39.
		var focus=Vector3(player.position.x,1.36,player.position.z)
		focus.x-=clampf(focus.x*.33,-1.38,1.38)*orbit.distance
		focus.z-=clampf(focus.z*.65,-1.74,1.74)*orbit.distance
		focus-=camera.basis.z.slide(Vector3.UP)*1.6*orbit.distance
		camera.position=focus+camera.basis.z*9.85*orbit.distance
	for group in eaves:
		var visible_roof=not opened and orbit.pitch<.55 and camera.basis.z.dot(group[1])>.19
		for part in group[2]:part.visible=visible_roof
	for group in walls:
		var show_wall=(camera.position-group[0]).dot(group[1])>.7
		for mesh in group[2]:mesh.visible=show_wall
	if opened:
		for j in meshes.size():
			meshes[j].transparency=0. if item_layer(room.pieces[j])==layer_name else .69
	else:
		var head=player.position+Vector3.UP*1.28
		for j in meshes.size():
			var m=meshes[j]
			var inv=m.transform.affine_inverse()
			var blocked=m.get_aabb().intersects_segment(inv*head,inv*camera.position)!=null
			m.transparency=move_toward(m.transparency,.93 if blocked else 0.,delta*3.7)
	button_edit.position=Vector2(view.x-button_edit.size.x-20,14)
	hint.reset_size()
	hint.position=Vector2((view.x+pad-hint.size.x)*.5,view.y-42)
	if opened:return
	cooldown-=delta
	hint.text=""
	if player.seated:
		hint.text=""
		if Input.is_action_just_pressed("interact"):player.stand()
		return
	var near=null
	for door in portals:
		if player.position.distance_to(door[0])<1.2:near=door
	if near==null and furniture_action():return
	hint.text=""
	if near!=null and cooldown<=0 and Input.is_action_just_pressed("interact"):
		cooldown=1.
		leave.call_deferred()

func _unhandled_input(event):
	if not opened:
		orbit.handle(event)
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		edit_yaw-=event.relative.x*.006
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:pointer_down(event.position)
		if event.button_index==MOUSE_BUTTON_RIGHT:choose("")
	if dragging:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:choose("")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q:turn(-1)
			KEY_E:turn(1)
			KEY_DELETE:erase()
			KEY_Z:undo()
			KEY_ESCAPE:toggle()




const VERBS={"Sofa":"Sit","Armchair":"Sit","Bench":"Sit","Journal":"Read journal","Teacup":"Sip tea","Daisies":"Smell flowers"}
var thought=""
func furniture_action():
	if cooldown>0 and thought!="":
		hint.text=thought
		return true
	thought=""
	var closest=null
	var best=INF
	var kind=""
	for j in meshes.size():
		var key=room.pieces[j][0]
		if not VERBS.has(key):continue
		var item=meshes[j]
		var local=item.transform.affine_inverse()*player.position
		var dist=Vector2(local.x,local.z).length()
		if item.has_meta("seat"):
			var half=SIZES[key][0]*.5
			if local.z<0 or abs(local.x)>half+.18:continue
			dist=Vector2(maxf(0,abs(local.x)-half*.65),local.z-SIZES[key][1]*.39).length()+.43
		if dist<minf(best,1.56):
			best=dist
			closest=item
			kind=key
	if not closest:return false
	hint.text=""
	if cooldown>0 or not player.is_on_floor() or not Input.is_action_just_pressed("interact"):return true
	var model=player.get_node("Model")
	cooldown=.72
	if closest.has_meta("seat"):
		var seat=closest.get_meta("seat")
		var side=clampf((player.position-closest.position).dot(closest.basis.x),-.77,.77) if kind!="Armchair" else 0.
		seat.set_meta("seat_axis",-closest.basis.x*side)
		player.sit(seat,seat.global_position+closest.basis.z)
		return true
	player.face((closest.position-player.position).slide(Vector3.UP))
	cooldown=2.2
	if kind=="Daisies":
		model.rig.play_action("sniff",1.2)
		model.rig.set_expression("content",1.2)
		thought="They smell like honey."
		return true
	var tea=kind=="Teacup"
	thought="Still warm!" if tea else "Field notes   •   Follow the bridges east to Shell Cove."
	model.handle(closest,"sip" if tea else "read")
	return true
