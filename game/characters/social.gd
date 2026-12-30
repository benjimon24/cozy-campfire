extends RefCounted
## Only original actions publish cues. Replies use the additive animation layer.
const REPLY := {
	"fish":"applause", "shell":"delight", "apple":"delight",
	"Wave":"wave_back","Cheer":"applause","Giggle":"chuckle","Stretch":"copy_stretch",
	"Wonder":"curious","Gasp":"curious","Blush":"wave_back","Resolve":"applause",
	"Pout":"encourage","Worry":"encourage","Sigh":"encourage","Doze":"sleepy_nod",
	"castle":"applause","pearl":"delight","sway":"dance_along","groom":"chuckle",
	"sniff":"curious","listen":"curious","flake":"delight","warm":"sleepy_nod",
	"Happy":"wave_back","Love":"delight","Proud":"applause","Delight":"delight","Cozy":"sleepy_nod","Sing":"dance_along",
	"Cry":"encourage","Gloom":"encourage","Sorry":"encourage","Idea":"delight","Think":"curious","Dizzy":"encourage","Fluster":"chuckle","Scared":"curious",
	"Fume":"encourage","Mischief":"curious","Refuse":"curious","Bow":"wave_back","Clap":"wave_back","Agree":"sleepy_nod","Hug":"delight","Yawn":"copy_stretch","Sneeze":"encourage",
	"Sway":"dance_along","Bop":"dance_along","Twirl":"dance_along","Jig":"dance_along","Wiggle":"dance_along",
	"peek_up":"curious","admire":"curious","catch":"delight","drops":"chuckle"
}
var wait := 0.
var quiet := 0.
var pending := ""
var pip_responds := false
var rng := RandomNumberGenerator.new()

func sees(observer, source, rig) -> bool:
	if not observer.is_visible_in_tree() or not source.is_visible_in_tree():return false
	var local: Vector3=rig.to_local(source.global_position)
	if local.length()>5. or absf(local.y)>1.2 or local.z>.32*local.length():return false
	var eye := Vector3.UP*1.28
	var ray := PhysicsRayQueryParameters3D.create(observer.global_position+eye,source.global_position+eye)
	ray.exclude=[observer.get_rid(),source.get_rid()]
	return observer.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tick(world,dt:float):
	var pip=world.get_node_or_null("Panda")
	var player=world.get_node("Player")
	var model=player.get_node("Model")
	var a=model.rig
	var cue: String=a.habits.take_cue()
	if not is_instance_valid(pip) or not pip.rig:return
	var b=pip.rig
	var other: String=b.habits.take_cue()
	quiet=maxf(0.,quiet-dt)
	if world.talking or world.entering or world.get_node("Builder").opened or world.get_node("WorldSettings").opened:
		pending=""
		pip.social_stop=0.
		a.habits.end_reply()
		b.habits.end_reply()
		return
	if pending=="" or cue in ["fish","shell","apple"] or a.REACTIONS.has(cue):
		if cue=="" and other=="":return
		pip_responds=cue!=""
		var event := cue if pip_responds else other
		if not REPLY.has(event):return
		var casual := event[0]==event[0].to_lower() and event not in ["fish","shell","castle","pearl","apple"]
		if quiet>0. and (casual or quiet>7.):return
		pending=REPLY[event]
		wait=rng.randf_range(.28,.52) if pip_responds else rng.randf_range(.44,.71)
	var rig=b if pip_responds else a
	var observer=pip if pip_responds else player
	var source=player if pip_responds else pip
	var busy: bool=rig.in_chat or rig.action_time>0. or rig.expression!="neutral" or rig.habits.replying
	if pip_responds:
		busy=busy or is_instance_valid(pip.seat) or pip.hello>0.
	else:
		busy=busy or model.busy() or model.weight>.02 or player.seated or not player.is_on_floor() or player.swimming or player.climbing
	if busy or not sees(observer,source,rig):
		pending=""
		return
	rig.glance=1.9
	wait-=dt
	if wait>0.:return
	rig.habits.respond(pending)
	if pip_responds:pip.social_stop=1.78
	pending=""
	quiet=10.

