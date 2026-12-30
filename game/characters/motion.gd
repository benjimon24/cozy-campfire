extends RefCounted
const Expressions:=preload("res://characters/expressions.gd")
## Input is continuous. Locomotion and seat ownership stay with the caller.
## World translation (including Pip's approach to a log) belongs to gameplay.
static func step_angles(step: float, sprint: float, seat: float, bunny: bool) -> Vector2:
	var leg := lerpf(step*((.53 if bunny else .59)+.54*sprint),1.17,seat)
	var arm := lerpf(-step*(.61 if bunny else .55),.19 if bunny else .24,seat)
	return Vector2(leg,arm)

static func pose_character(rig, delta: float, elapsed: float, stride: float, weight: float, pose := 0., state := {}) -> void:
	var bunny: bool=rig.species=="rabbit"
	var rest: Dictionary=rig.origins
	var hop: float=state.get("hop",0.)
	var air_mix: float=state.get("air",0.)
	var sprint: float=state.get("sprint",0.)
	var paddle_mix: float=state.get("swim",0.)
	var stroke: float=state.get("stroke",0.)
	var landing: float=state.get("landing",0.)
	var vertical: float=state.get("vertical",0.)
	var shoot: float=state.get("shoot",0.)
	var duck:float=state.get("duck",0.)
	var ground := 1.-air_mix
	var swing := sin(stride)*weight*ground
	var gait_mix:=weight*ground*(1.-pose)*(1.-paddle_mix)
	var walking:=gait_mix*(1.-sprint)
	var bend:float=state.get("bend",0.)
	var grip:float=state.get("grip",0.)
	var skip:=walking if bunny else 0.
	# Shell pickup acting. All zero for every other motion.
	var deep:float=state.get("deep",0.)
	var look:float=state.get("look",0.)
	var twist:float=state.get("twist",0.)
	# Load each foot before the push-off. The ears settle after the head.
	var push:=cos(stride-.16)
	var bounce := walking*(.012+.071*push*push)+.154*sprint*absf(swing)
	var rise := bounce+.014*sin(elapsed*2.6)-.068*sin(landing*PI) if bunny else 0.
	# Pivot the torso around the hips. The face compensates to look ahead.
	var lean := -sprint*(.57+.062*cos(2.*stride)*ground)+air_mix*.16-.20*hop-.59*paddle_mix
	var kick := air_mix * (1.0 - .28 * clampf(absf(vertical)/6.6,0.,1.))
	var hips: Vector3=rig.joints.Hips
	var neck: Vector3=rest.Head
	var walk:float=swing*(1.-sprint)*(1.-pose)*(1.-paddle_mix)
	var reaction:float=rig.reaction_weight()
	var roll=.034*walk-.072*cos(stride-.24)*skip
	var nod=.032*cos(2.*stride-.85)*skip+.022*cos(stride*2.-.45)*walking-.28*bend+.50*deep-.50*look-.22*twist
	rise-=duck*.12+.217*bend+.015*deep
	lean-=duck*.28+.28*hop-.042*pose+.71*bend+.13*deep+.066*walking
	var beat:float=sin(PI*rig.action_time/maxf(.001,rig.duration))
	if rig.action=="sniff":lean-=.36*beat;nod-=.23*beat
	if rig.action=="sip":nod+=.16*beat
	if rig.action=="read":nod-=.29*beat
	if rig.action=="guitar":roll+=.09*beat*sin(elapsed*9.)
	if rig.action=="reach":lean-=.116*beat
	# The expression in play, faded in and out by its weight.
	var act:Dictionary=Expressions.pose(rig.action,rig.duration-rig.action_time,rig.duration) if reaction>0. else {}
	rig.act=act
	rig.acting=reaction
	var gaze:=0.
	var body_turn:=0.
	rig.stage=Transform3D.IDENTITY
	if reaction>0.:
		rise+=act.rise*reaction
		lean+=act.lean*reaction
		nod+=(act.nod-act.lean*.32)*reaction
		roll+=act.roll*reaction
		gaze=act.turn*reaction
		body_turn=act.twist*reaction
		var plump:float=act.squash*reaction
		rig.stage=Transform3D(Basis(Vector3.UP,act.spin*(1. if reaction>.5 else 0.)).scaled_local(Vector3(1.-plump*.5,1.+plump,1.-plump*.5)),Vector3(act.side,act.hop,0.)*reaction)
	var pitch := Basis(Vector3.UP,.092*walk-.34*twist+body_turn)*Basis(Vector3.BACK,roll*.51)*Basis(Vector3.RIGHT,lean)
	var head: Basis=Basis(Vector3.UP,-.42*twist+gaze)*rig.attention(delta,weight)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,nod+lean*.32+.06*air_mix+.26*paddle_mix)
	var shift:=Vector3(-cos(stride)*(.033*walking+.022*skip),rise,.13*deep)
	var neck_pos := hips+pitch*(neck-hips)+shift
	for part in rig.drivers.values():
		var origin: Vector3 = rest[part.name]
		part.rotation = Vector3.ZERO
		if part.name in [&"Head",&"Eyes",&"EarL",&"EarR"]:
			part.position = neck_pos+head*(origin-neck)
			part.basis = head
		else:
			part.position = hips+pitch*(origin-hips)+shift
			part.basis = pitch
	for sign_x in [-1,1]:
		var side := "L" if sign_x == -1 else "R"
		var step: float = sign_x*swing
		var gait := step_angles(step,sprint,pose,bunny)
		var foot := rig.drivers["Boot"+side] as Node3D
		foot.position = rest[foot.name]
		foot.position.x+=.035*sign_x*deep
		var passing:=maxf(0.,sign_x*cos(stride))
		var planted:=maxf(0.,-sign_x*cos(stride))
		# Roll over the forward heel, hold the sole low and release the toe.
		foot.position.y+=.054*passing*passing*skip+.123*passing*passing*walking+.192*passing*sprint*gait_mix+.078*air_mix
		foot.position.z-=.072*sign_x*walk+.055*sign_x*sin(stride)*skip
		foot.rotation.x=gait.x+.12*sign_x*sin(stride)*skip-.22*planted*sign_x*walk+.14*passing*walking
		foot.rotation.x+=.09*pose*sign_x*sin(elapsed*3.25)+(1.-pose)*kick*(1.26+sign_x*.26)+.12*hop
		foot.position.y+=kick*.104+.051*maxf(0.,-sign_x*walk)
		foot.rotation.x = lerpf(foot.rotation.x,-1.24+.33*sign_x*sin(stroke),paddle_mix)
		if sign_x==1:
			var kick_t=1.-shoot
			foot.rotation.x += 1.32*sin(PI*smoothstep(.06,1.,kick_t))-.31*sin(PI*smoothstep(0.,.22,kick_t))
		if reaction>0.:
			foot.position.y+=act["step_"+side.to_lower()]*reaction
			foot.rotation.x+=act["kick_"+side.to_lower()]*reaction
		var arm := rig.drivers[("Arm" if bunny else "Paw")+side] as Node3D
		var flap: float = sign_x*sin(stride-.7)*ground+.33*sin(elapsed*19.)
		var trail := -1.78+.42*flap
		var lift:float= gait.y+.12*sign_x*walk+(.155-.22*sign_x*sin(stride-.22))*skip+(1.-pose)*((trail+step*.61)*sprint-air_mix*.24)-.26*hop
		lift = lerpf(lift,1.28+.87*sin(stroke),paddle_mix)
		var spread: float = sign_x*(sprint*(.37+.19*sin(2.*stride+.43*sign_x))+air_mix*.23)
		spread += sign_x*(.24*hop-paddle_mix*(.82+.62*cos(stroke)))
		var reach := Basis(Vector3.FORWARD, -sign_x*2.03)*Basis(Vector3.RIGHT,.32)
		arm.basis = (Basis(Vector3.BACK,sign_x*.125*skip)*Basis(Vector3.UP,spread)*Basis(Vector3.RIGHT,lift)).slerp(reach,kick)
		arm.set_meta("stretch",1.)
		var shoulder:=arm.position
		rig.gesture(arm,sign_x==1)
		var free:=1.
		if sign_x==1:
			rig.hold_up(arm,shoulder)
			free-=rig.carry
		arm.scale = Vector3(1.,1.+(.24*sprint+.29*kick)*free,1.)*float(arm.get_meta("stretch"))
		var hold:float=state.get("grip_l" if sign_x==-1 else "grip_r",grip)
		var palm_target:Vector3=state.get("target",Vector3.ZERO)+Vector3(state.get("spread",.21)*sign_x,.016+.035*deep,.06)
		if bunny and rig.action=="guitar" and rig.action_time>0.:
			var played:float=rig.duration-rig.action_time
			hold=smoothstep(.07,.4,minf(played,rig.action_time))
			palm_target=Vector3(.267,.728+.096*sin(played*19.),-.52) if sign_x==1 else Vector3(-.27,.92,-.431)
		if hold>0.:
			var palm:=Vector3(.194*sign_x,-.267,-.098)
			var goal:Vector3=palm_target-arm.position
			var reach_dir:=Quaternion(palm.normalized(),goal.normalized())
			arm.basis=arm.basis.orthonormalized().slerp(Basis(reach_dir),hold)
			arm.scale=Vector3.ONE*lerpf(1.,clampf(goal.length()/palm.length(),.95,state.get("stretch",1.2)),hold)
		if bunny:
			var ear := rig.drivers["Ear"+side] as Node3D
			ear.rotation.x += duck*1.03+.24*bend+.08*walking+.98*sprint+.148*sin(2.*stride-1.26+.16*sign_x)*walking+.18*sin(stride-.58)*weight*sprint+.043*sin(elapsed*2.6+sign_x)+vertical*.044*air_mix+.24*hop+.19*paddle_mix+.30*rig.carry+state.get("ears",0.)
			ear.rotation.z = .071*sin(elapsed*2.1+sign_x)+.052*swing+.069*cos(stride-.62)*skip+.046*sign_x*skip
	if bunny:
		rig.drivers.Satchel.rotation.z = (.09+.086*sprint)*swing+.046*sin(stride-.42)*skip+.17*state.get("tuck",0.)
		var eyes := rig.drivers.Eyes as Node3D
		eyes.scale.y=rig.eyelids(elapsed)
		eyes.position+=head*Vector3.UP*(.16*(1.-eyes.scale.y))
	else:
		rig.drivers.Head.rotation.z+=.023*sin(elapsed*2.6)
		rig.drivers.Tail.rotation.y=.31*sin(elapsed*2.5)
		if reaction>0.:rig.drivers.Tail.rotation.y+=act.wag*.34*sin(elapsed*13.)*reaction
	rig.habits.tick(rig,delta,state.get("idle",false) and weight<.02 and pose<.01)
	rig.habits.perform(rig)
	rig.apply_pose(delta)






