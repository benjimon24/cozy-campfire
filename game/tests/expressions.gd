extends SceneTree
## Every expression on every figure: data, pose limits and release.
## Render to capture contact sheets. Names after -- pick the figures drawn.
const Rig:=preload("res://characters/chibi_rig.gd")
const Motion:=preload("res://characters/motion.gd")
const E:=preload("res://characters/expressions.gd")
const HIGH:=Vector3(100,60,-8)
var world
var camera
var failed:=false

func _initialize():run.call_deferred()

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func figure(id:String)->Rig:
	var holder:=Node3D.new()
	root.add_child(holder)
	var model:Node3D=(Rig.SOURCE[id] if Rig.SOURCE.has(id) else load("res://models/folk/%s.glb"%id)).instantiate()
	holder.add_child(model)
	var rig:=Rig.new()
	rig.install(model,id)
	return rig

func play(rig,seconds:float,step:=1./30.):
	var t:=0.
	while t<seconds-.0001:
		Motion.pose_character(rig,step,rig.time,0.,0.,0.,{"idle":true})
		t+=step

func run():
	var names:=E.FACE.keys()
	var grouped:=[]
	for group in E.ORDER:grouped.append_array(E.GROUPS[group])
	check(names.size()==40 and grouped.size()==40,"forty expressions, found %d and %d"%[names.size(),grouped.size()])
	for kind in names:
		check(kind in grouped,kind+" has no group")
		check(E.SPAN.has(kind),kind+" has no length")
		check(Rig.FACES.has(E.FACE[kind]),kind+" has no face")
	if DisplayServer.get_name()=="headless":logic(names)
	else:await sheets(names)
	print("FAILED expressions" if failed else "PASS expressions")
	quit(int(failed))

func logic(names:Array):
	var lens:=Camera3D.new()
	root.add_child(lens)
	lens.position=Vector3(0,2,6)
	lens.current=true
	for id in Rig.SOURCE.keys()+Rig.FOLK:
		var rig:=figure(id)
		play(rig,.5)
		var hand:int=rig.find_bone("HandR")
		var calm:=rig.get_bone_global_pose(hand)
		for kind in names:
			rig.react(kind)
			check(rig.action==kind,"%s would not start %s"%[id,kind])
			var span:float=rig.duration
			var moved:=0.
			for i in int(span*15.):
				play(rig,1./15.,1./15.)
				for bone in rig.get_bone_count():
					var at:=rig.get_bone_global_pose(bone)
					if not at.is_finite() or at.origin.length()>3.4:
						check(false,"%s %s bone %s at %s"%[id,kind,rig.get_bone_name(bone),at.origin])
						break
				moved=maxf(moved,rig.get_bone_global_pose(hand).origin.distance_to(calm.origin)+rig.head_pose.basis.get_euler().length())
			check(moved>.08,"%s barely moves in %s"%[id,kind])
			play(rig,.6)
			check(rig.expression=="neutral" and rig.acting==0.,"%s stays in %s"%[id,kind])
			check(rig.stage.is_equal_approx(Transform3D.IDENTITY),"%s keeps the stance of %s"%[id,kind])
		play(rig,1.)
		for key in rig.marks.pieces:check(not rig.marks.pieces[key].visible,"%s still shows %s"%[id,key])
		# Walking off ends a dance at once.
		rig.react("Sway")
		play(rig,1.)
		rig.settle_down()
		play(rig,.5)
		check(rig.action_time==0. and rig.expression=="neutral",id+" keeps dancing")
		rig.get_parent().get_parent().free()

func sheets(names:Array):
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	for i in 20:await process_frame
	camera.set_process(false)
	camera.attributes=null
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(60,60)
	var paper:=StandardMaterial3D.new()
	paper.albedo_color=Color("e9dcc4")
	floor_mesh.material_override=paper
	world.add_child(floor_mesh)
	floor_mesh.position=HIGH
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.near=.1
	camera.size=2.95
	camera.position=HIGH+Vector3(0,2.3,8)
	camera.look_at(HIGH+Vector3(0,1.22,0))
	var ids:=OS.get_cmdline_user_args()
	if ids.is_empty():ids=PackedStringArray(["rabbit"])
	var folder:=ProjectSettings.globalize_path("res://../references/gameplay/expressions/")
	DirAccess.make_dir_recursive_absolute(folder)
	for id in ids:
		var rig:=figure(id)
		var holder:Node3D=rig.get_parent().get_parent()
		holder.position=HIGH
		holder.rotation.y=PI+.42
		var sheet:=Image.create(8*300,5*300,false,Image.FORMAT_RGB8)
		var n:=0
		for group in E.ORDER:
			for kind in E.GROUPS[group]:
				play(rig,.6)
				rig.react(kind)
				# Each is caught at its strongest moment.
				play(rig,{"Sigh":1.35,"Yawn":1.2,"Sneeze":1.12,"Doze":1.3,"Idea":1.0,"Gasp":.24,"Cheer":.72,"Happy":.62,"Twirl":.62,"Jig":.72,"Bop":.6,"Hug":1.4,"Refuse":.52}.get(kind,1.05))
				for i in 2:await process_frame
				RenderingServer.force_draw(false)
				var shot:=root.get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(300,300,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(shot,Rect2i(0,0,300,300),Vector2i(n%8*300,n/8*300))
				n+=1
		sheet.save_png(folder+id.capitalize()+".png")
		holder.queue_free()
