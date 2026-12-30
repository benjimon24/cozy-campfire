extends Node3D
## Felt eyelids, blush, brows, tears and floating symbols for one rig.
## Shapes come from art/expressions.py. Pieces are made the first time they show.
const Expressions:=preload("res://characters/expressions.gd")
const FINISH:={"weave":1,"thread":1,"leather":3,"satin":5,"glint":6,"velvet":8,"fleece":0}
static var shapes:={}
static var faces:={}
var rig
var pieces:={}
var lids:=0.
var shut:=""
var rosy:=0.
var frowning:=0.
var symbol:=""
var began:=0.
var strength:=0.

static func shape(id:String)->ArrayMesh:
	if shapes.is_empty():
		var kit:Node3D=load("res://models/expressions.glb").instantiate()
		for part in kit.get_children():
			for i in part.mesh.get_surface_count():
				var cloth:=ShaderMaterial.new()
				cloth.shader=preload("res://objects/pip.gdshader")
				cloth.set_shader_parameter("finish",FINISH.get(part.mesh.surface_get_material(i).resource_name.get_slice(".",1),1))
				part.mesh.surface_set_material(i,cloth)
			shapes[String(part.name)]=part.mesh
		kit.free()
	return shapes[id]

func setup(owner_rig)->void:
	rig=owner_rig
	name="FeltMarks"
	rig.sockets.Head.add_child(self)

## Where the eyes sit and how the skull slopes there, measured once per species.
func layout()->Dictionary:
	if faces.has(rig.species):return faces[rig.species]
	var skin:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var eyes:={}
	for piece in rig.parts:
		if piece.get_meta("source")!=rig.species:continue
		var role:String=piece.get_meta("role")
		if role not in ["Head","Eyes"]:continue
		var at:Vector3=piece.position+Vector3(rig.joints["Eyes" if role=="Eyes" else "Head"])
		for i in piece.mesh.get_surface_count():
			var kind:String=piece.mesh.surface_get_material(i).resource_name.get_slice(".",1)
			if role=="Head" and kind!="mantle" or role=="Eyes" and kind!="eye":continue
			var data:Array=piece.mesh.surface_get_arrays(i)
			var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			if role=="Head":
				for p in points:skin.append(p+at)
				normals.append_array(data[Mesh.ARRAY_NORMAL])
			else:
				for side in [-1.,1.]:
					var total:=Vector3.ZERO
					var count:=0
					for p in points:
						if (p.x+at.x-.02)*side>0.:
							total+=p+at
							count+=1
					eyes[side]=total/maxf(1.,count)
	var found:={}
	for side in [-1.,1.]:
		var eye:Vector3=eyes[side]
		found["eye%d"%side]=settle(skin,normals,eye)
		found["cheek%d"%side]=settle(skin,normals,eye+Vector3(side*.115,-.118,0))
		found["brow%d"%side]=settle(skin,normals,eye+Vector3(-side*.005,.150,0))
	faces[rig.species]=found
	return found

# Nearest skin point seen from the front, as a frame that faces outward.
func settle(skin:PackedVector3Array,normals:PackedVector3Array,at:Vector3)->Transform3D:
	var total:=Vector3.ZERO
	var tilt:=Vector3.ZERO
	var weight:=0.
	for i in skin.size():
		var p:=skin[i]
		if p.z>0.:continue
		var w:=exp(-Vector2(p.x-at.x,p.y-at.y).length_squared()*1400.)
		total+=p*w
		tilt+=normals[i]*w
		weight+=w
	if weight<1e-5:return Transform3D(Basis.IDENTITY,at-Vector3(rig.joints.Head))
	var normal:=tilt.normalized()
	var point:=Vector3(at.x,at.y,total.z/weight)
	return Transform3D(Basis.looking_at(normal,Vector3.UP),point+normal*.012-Vector3(rig.joints.Head))

func piece(key:String,id:String,floating:=false)->MeshInstance3D:
	if not pieces.has(key):
		var item:=MeshInstance3D.new()
		item.name=key
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end=34.
		(rig if floating else self).add_child(item)
		pieces[key]=item
	var node:MeshInstance3D=pieces[key]
	if node.get_meta("shape","")!=id:
		node.mesh=shape(id)
		node.set_meta("shape",id)
	node.show()
	return node

func hush(prefix:String)->void:
	for key in pieces:
		if key.begins_with(prefix):pieces[key].hide()

## Share of the way the beads have closed behind an arc.
func tick(dt:float)->void:
	var style:String=Expressions.LIDS.get(rig.expression,"")
	if rig.expression in ["laughing","singing","content","loving"] and rig.speech>.3 and rig.expression=="singing":style="EyeSmile"
	if style!="":shut=style
	lids=move_toward(lids,float(style!=""),dt*9.)
	rosy=move_toward(rosy,Expressions.BLUSH.get(rig.expression,0.),dt*3.5)
	var bare:bool=rig.species in rig.BROWLESS
	var want:=0.
	if bare and absf(rig.FACES[rig.expression][2])>.3:want=1.
	frowning=move_toward(frowning,want,dt*7.)
	if lids>.45 or rosy>0. or frowning>0. or symbol!="":
		var at:=layout()
		for side:float in [-1.,1.]:
			var suffix:="L" if side<0. else "R"
			if lids>.45:
				var lid:=piece("Lid"+suffix,shut)
				var frame:Transform3D=at["eye%d"%side]
				var spin:=Basis.IDENTITY
				if shut=="EyeTight":spin=Basis(Vector3.BACK,PI if side>0. else 0.)
				if shut=="EyeSwirl":spin=Basis(Vector3.BACK,rig.time*5.*side)
				var open:=smoothstep(.45,1.,lids)
				# Dark thread vanishes on a dark mask.
				if rig.species=="raccoon" and lid.material_override==null:
					lid.material_override=lid.mesh.surface_get_material(0).duplicate()
					lid.material_override.set_shader_parameter("redye",Color("f6e6d2"))
				lid.transform=Transform3D(frame.basis*spin*Basis.from_scale(Vector3(1.,lerpf(.3,1.,open),1.)*rig.EYE_SIZE.get(rig.species,1.)),frame.origin)
			if rosy>0.:
				var pink:=piece("Cheek"+suffix,"Cheek")
				var frame:Transform3D=at["cheek%d"%side]
				pink.transform=Transform3D(frame.basis.scaled_local(Vector3.ONE*smoothstep(0.,1.,rosy)*.88+Vector3.ONE*.001),frame.origin-frame.basis.z*-.004)
			if frowning>0.:
				var brow:=piece("Frown"+suffix,"Brow")
				var frame:Transform3D=at["brow%d"%side]
				brow.transform=Transform3D(frame.basis*Basis(Vector3.BACK,rig.face[2]*side)*Basis.from_scale(Vector3.ONE*(smoothstep(0.,1.,frowning)+.001)),frame.origin+Vector3.UP*(rig.face[1]*.6-.02*absf(rig.face[2])))
	if lids<=.45:hush("Lid")
	if rosy<=0.:hush("Cheek")
	if frowning<=0.:hush("Frown")
	symbols(dt)

func symbols(dt:float)->void:
	var acting:bool=rig.action_time>0. and Expressions.FACE.has(rig.action)
	var want:String=Expressions.SYMBOL.get(rig.action,"") if acting else ""
	if want!=symbol and (want!="" or strength<=0.):
		hush("Sign")
		symbol=want
		began=rig.time
		strength=0.
	strength=move_toward(strength,float(want!="" and rig.action_time>.3),dt*5.)
	if symbol=="":return
	if strength<=0. and want=="":
		hush("Sign")
		symbol=""
		return
	var t:float=rig.time-began
	var eye:=get_viewport().get_camera_3d()
	if eye==null:return
	# Symbols stand beside the head as the camera sees it, and face the camera.
	var back:Basis=rig.global_basis.orthonormalized().inverse()
	var right:=(back*eye.global_basis.x).slide(Vector3.UP).normalized()
	var toward:=(back*eye.global_basis.z).normalized()
	var facing:=Basis.looking_at(toward,Vector3.UP if absf(toward.y)<.98 else Vector3.FORWARD)
	var head:Transform3D=rig.head_pose
	var crown:Vector3=head*Vector3(0,rig.CROWN.get(rig.species,1.86),0)
	var s:=strength
	# Keep clear of tall or wide ears.
	var clear:float={"owl":.40,"rabbit":.16,"cat":.16,"fox":.16}.get(rig.species,.04)
	var tufts:float=.26 if rig.species=="owl" else 0.
	match symbol:
		"Heart","Note","Zed":
			var count:=3
			var long:={"Heart":1.5,"Note":1.8,"Zed":2.2}[symbol] as float
			for i in count:
				var k:=fmod(t/long+float(i)/count,1.)
				if t/long+float(i)/count<1. and i>0 and t<(1.-float(i)/count)*long:
					# Later ones wait their turn, so the first rises alone.
					if pieces.has("Sign%d"%i):pieces["Sign%d"%i].hide()
					continue
				var side:=1. if symbol!="Heart" or i%2==0 else -1.
				var place:=crown+right*side*(.44+clear+.12*sin(k*5.+i*2.)+(.16*k if symbol=="Zed" else 0.))+Vector3.UP*(-.20+.62*k)+toward*.12
				var size:=smoothstep(0.,.16,k)*(1.-smoothstep(.80,1.,k))*(lerpf(.6,1.25,k) if symbol=="Zed" else 1.05)
				put(i,symbol,place,facing*Basis(Vector3.BACK,.26*sin(t*3.+i*1.7)),size*s)
		"Sparkle":
			for i in 4:
				var k:=fmod(t*.95+i*.25,1.)
				var spot:Vector2=[Vector2(.62,-.08),Vector2(-.60,.05),Vector2(.46,.28),Vector2(-.42,.30)][i]
				put(i,"Sparkle",crown+right*spot.x+Vector3.UP*spot.y+toward*.15,facing*Basis(Vector3.BACK,k*.9),sin(PI*k)*(1.05 if i<2 else .72)*s)
		"Bang","Query","Bulb","Flame","Dots":
			var wait:=.45 if symbol=="Bulb" else 0.
			var age:=maxf(0.,t-wait)
			# Springs past full size, then settles.
			var pop:=1.-exp(-9.*age)*cos(age*19.)
			var lift:=.03*sin(t*3.4)
			var place:=crown+right*(.52+clear)+Vector3.UP*(.10+lift)+toward*.12
			if symbol=="Bulb" and rig.species!="rabbit":place=crown+Vector3.UP*(.34+lift)+toward*.10
			var turn:=Basis(Vector3.BACK,(-.16 if symbol!="Dots" else 0.)+.07*sin(t*4.))
			if symbol=="Flame":pop*=1.+.09*sin(t*21.)
			put(0,symbol,place,facing*turn,1.35*pop*s if age>0. else 0.)
		"Sweat":
			for i in 2:
				var k:=fmod(t*.85+i*.5,1.)
				var side:=1. if i==0 else -1.
				put(i,"Sweat",crown+right*side*(.52+tufts+.10*k)+Vector3.UP*(.02+.12*sin(PI*k)-.34*k*k)+toward*.14,facing*Basis(Vector3.BACK,-side*.45),smoothstep(0.,.2,k)*(1.-smoothstep(.75,1.,k))*1.25*s)
		"Tears":
			var at:=layout()
			for i in 6:
				var side:float=-1. if i%2==0 else 1.
				var k:=fmod(t*1.05+i*.29,1.)
				var frame:Transform3D=at["eye%d"%side]
				var from:Vector3=head*(frame.origin+Vector3(rig.joints.Head)+Vector3(side*.05,-.03,-.03))
				var out:=(head.basis*Vector3(side*.8,0,-.62)).normalized()
				put(i,"Tear",from+out*(.40*k)+Vector3.UP*(.34*k-.98*k*k),facing*Basis(Vector3.BACK,side*(.9-1.5*k)*signf(right.x)),smoothstep(0.,.12,k)*(1.-smoothstep(.82,1.,k))*1.5*s)
		"Star":
			for i in 4:
				var a:=t*3.6+TAU*i/4.
				put(i,"Star",crown+Vector3(cos(a)*.50,.10+.05*sin(a*2.),sin(a)*.50),facing*Basis(Vector3.BACK,t*2.+i),.92*s)
		"Cloud":
			put(0,"Cloud",crown+Vector3.UP*(.42+.02*sin(t*2.))+toward*.04+right*.03*sin(t*1.3),facing,1.45*smoothstep(0.,.35,t)*s)
			for i in 6:
				var k:=fmod(t*1.25+i*.37,1.)
				put(i+1,"Tear",crown+right*(-.22+.088*i)+Vector3.UP*(.26-.42*k)+toward*(.10+.05*(i%2)),facing,(1.-smoothstep(.78,1.,k))*smoothstep(0.,.1,k)*1.0*s*float(t>.4))
		"Puff":
			for i in 4:
				var side:=1. if i%2==0 else -1.
				var k:=fmod(t*1.35+float(i/2)*.5,1.)
				put(i,"Puff",crown+right*side*(.44+tufts+.40*k)+Vector3.UP*(-.06+.20*k)+toward*.05,facing,(.9+1.3*k)*(1.-smoothstep(.6,1.,k))*smoothstep(0.,.08,k)*s)
		"Breath","Burst":
			var k:=clampf((t-(.65 if symbol=="Breath" else .94))/(.95 if symbol=="Breath" else .5),0.,1.)
			var mouth:Vector3=head*Vector3(0,1.24,-.66)
			var ahead:=(head.basis*Vector3(0,-.12,-1.)).normalized()
			for i in 1 if symbol=="Breath" else 3:
				put(i,"Puff",mouth+ahead*(.08+.34*k)+right*(i-1)*.20*k*float(symbol=="Burst")+Vector3.UP*(.05*k*(1+i%2)),facing,(.8+1.3*k)*sin(PI*sqrt(k))*s)

func put(index:int,id:String,at:Vector3,turn:Basis,size:float)->void:
	var item:=piece("Sign%d"%index,id,true)
	if size<.02:
		item.hide()
		return
	item.transform=Transform3D(turn.scaled_local(Vector3.ONE*size),at)
