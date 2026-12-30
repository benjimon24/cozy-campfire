extends SceneTree
## Draws the pictures for the expression menu: Rabbit, head and paws, clear
## background. Writes game/ui/expressions.png, eight to a row in FACE order.
const Rig:=preload("res://characters/chibi_rig.gd")
const Motion:=preload("res://characters/motion.gd")
const E:=preload("res://characters/expressions.gd")
const CELL:=160
const MOMENT:={"Sigh":1.35,"Yawn":1.2,"Sneeze":1.12,"Doze":1.3,"Idea":1.,"Gasp":.3,"Cheer":.72,"Happy":.62,"Twirl":.32,"Jig":.72,"Bop":.6,"Hug":1.4,"Refuse":.52,"Love":1.3}

func _initialize():run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		print("SKIPPED expression icons need a window")
		quit()
		return
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	var room:=SubViewport.new()
	room.size=Vector2i(CELL*3,CELL*3)
	room.own_world_3d=true
	room.transparent_bg=true
	room.msaa_3d=Viewport.MSAA_4X
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(room)
	var air:=WorldEnvironment.new()
	air.environment=Environment.new()
	air.environment.background_mode=Environment.BG_COLOR
	air.environment.background_color=Color(0,0,0,0)
	air.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color=Color("ffe9d2")
	air.environment.ambient_light_energy=.55
	room.add_child(air)
	var sun:=DirectionalLight3D.new()
	sun.light_color=Color("fff0d8")
	sun.light_energy=1.05
	sun.rotation=Vector3(-.75,-.55,0)
	room.add_child(sun)
	var lens:=Camera3D.new()
	room.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=1.98
	lens.position=Vector3(.06,1.7,6)
	lens.look_at(Vector3(.06,1.46,0))
	var model:Node3D=Rig.SOURCE.rabbit.instantiate()
	var holder:=Node3D.new()
	holder.rotation.y=PI+.34
	room.add_child(holder)
	holder.add_child(model)
	var rig:=Rig.new()
	rig.install(model,"rabbit")
	var sheet:=Image.create_empty(CELL*8,CELL*5,false,Image.FORMAT_RGBA8)
	var n:=0
	for kind in E.FACE:
		for i in 24:Motion.pose_character(rig,1./30.,rig.time,0.,0.)
		rig.react(kind)
		for i in int(MOMENT.get(kind,1.05)*30.):Motion.pose_character(rig,1./30.,rig.time,0.,0.)
		for i in 3:await process_frame
		RenderingServer.force_draw(false)
		var shot:=room.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot.resize(CELL,CELL,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(shot,Rect2i(0,0,CELL,CELL),Vector2i(n%8,n/8)*CELL)
		n+=1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui"))
	sheet.save_png("res://ui/expressions.png")
	print("PASS expression icons")
	quit()
