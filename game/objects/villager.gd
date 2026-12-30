extends "res://objects/panda.gd"

var profile := {}
var activity := "Exploring"
var needs := {"energy":80.,"fun":55.,"social":60.,"hunger":72.}
var affinity := {}
var conversations := 0
var last_partner: Node3D
var social_cooldown := 0.
var activity_clock := 0.
var playing := 0.
var home := Vector3.ZERO

func _ready() -> void:
	villager_name = profile.name
	actor_id = StringName(profile.id)
	home = position
	super._ready()
	set_meta("kind","villager")

func configure_navigation() -> void:
	nav.region = Rect2i(0,0,45,40)
	nav.cell_size = Vector2(.4,.4)
	nav.offset = Vector2(21.,-7.8)

func handles_pip_props() -> bool:
	return false

func greet() -> void:
	if is_instance_valid(seat):
		seat_timer=0.
	hello=2.7
	pause=3.
	affinity["player"]=mini(100,affinity.get("player",0)+3)
	needs.social=minf(100.,needs.social+15.)
	message.text=profile.greetings[conversations%profile.greetings.size()]
	conversations+=1

func listen(item: Node3D) -> void:
	if position.distance_to(item.position)<8.:
		interest=item
		pause=3.
		needs.fun=minf(100.,needs.fun+10.)
		message.text="Lovely music!" if profile.id=="fox" else profile.reply

func choose() -> void:
	if is_instance_valid(seat):
		return
	interest=null
	message.text=""
	bubble.position.y=1.86
	patience=0.
	route+=1
	var settings = get_parent().get_node("WorldSettings")
	var hour: float = settings.hour if settings.time_auto else [13.,18.6,0.][settings.time]
	var phase := 0 if hour>=6. and hour<11. else (1 if hour>=11. and hour<17. else (2 if hour>=17. and hour<22. else 3))
	activity=profile.schedule[phase][0]
	destination=profile.points[phase]
	if needs.energy<24.:
		activity="Resting"
	elif needs.hunger<27.:
		activity="Snack"
	var candidates: Array = {"Gardening":["flowers","orchard","cherry"],"Playing music":["guitar"],"Resting":["log","bench","stool"],"Snack":["apple","picnic"],"Campfire":["campfire"],"Reading":["bench","log"],"Exploring":[]}.get(activity,[])
	var best := INF
	for prop in get_tree().get_nodes_in_group("props"):
		var kind: String = prop.get_meta("kind","")
		if kind not in candidates or prop.position.x<23. or not is_instance_valid(prop):
			continue
		var distance := position.distance_to(prop.position)
		if distance>best:
			continue
		var direction: Vector3 = prop.position.direction_to(position).slide(Vector3.UP)
		if direction.length()<.1:
			direction=Vector3.FORWARD
		var approach: Vector3 = prop.position+direction*1.18
		if not get_parent().get_node("River").fits(approach,Vector2(.39,.39)):
			continue
		interest=prop
		destination=approach
		best=distance
	if social_cooldown<=0. and (activity=="Chatting" or (interest==null and (phase==1 or needs.social<55.))):
		for other in get_tree().get_nodes_in_group("villagers"):
			if other==self or other.position.x<23. or other.position.distance_to(position)>4.8:
				continue
			if other==last_partner or other.hello>0.:
				continue
			interest=other
			activity="Chatting"
			destination=other.position+other.position.direction_to(position)*1.15
			break
	refresh_route()

func arrived() -> void:
	# A partial route must finish near the target before an interaction occurs.
	if position.distance_to(destination)>.85:
		pause=.7
		return
	pause=3.4
	if is_instance_valid(interest) and interest.is_in_group("villagers"):
		if position.distance_to(interest.position)<2.1 and social_cooldown<=0.:
			chat(interest)
		return
	if is_instance_valid(interest) and interest.has_node("AffordanceComponent"):
		if activity in ["Resting","Reading"] and position.distance_to(interest.position)<2.:
			var slots = interest.get_node("AffordanceComponent")
			if slots.claim(actor_id):
				seat=interest
				seat_timer=9.
				var offset: Vector3 = seat.get_meta("seat_axis",Vector3.ZERO)*(1. if slots.slot(actor_id)==1 else -1.)
				seat_target=to_local(seat.global_position+offset+Vector3.UP*float(seat.get_meta("height",.4)))
				needs.energy=minf(100.,needs.energy+24.)
				message.text=profile.lines[activity]
				return
	if activity=="Playing music" and is_instance_valid(interest):
		get_parent().games.tune([293.66,440.,493.88,587.33,440.])
		playing=3.
		for other in get_tree().get_nodes_in_group("villagers"):
			if other!=self and other.position.distance_to(position)<5.:
				other.listen(interest)
	needs.energy=minf(100.,needs.energy+(20. if activity=="Resting" else 1.))
	needs.hunger=minf(100.,needs.hunger+(32. if activity=="Snack" else 0.))
	needs.fun=minf(100.,needs.fun+10.)
	message.text=profile.lines.get(activity,profile.reply)

func chat(other: Node3D) -> void:
	activity="Chatting"
	last_partner=other
	social_cooldown=14.
	hello=0.
	interest=other
	pause=3.
	needs.social=minf(100.,needs.social+22.)
	affinity[other.actor_id]=mini(100,affinity.get(other.actor_id,0)+4)
	message.text=profile.chat
	if other.has_method("receive_chat"):
		other.receive_chat(self)
	else:
		other.message.text="Hey, "+villager_name+"!"
		other.pause=3.

func receive_chat(other: Node3D) -> void:
	activity="Chatting"
	last_partner=other
	social_cooldown=14.
	pause=3.
	interest=other
	hello=0.
	message.text=profile.reply
	affinity[other.actor_id]=mini(100,affinity.get(other.actor_id,0)+4)
	needs.social=minf(100.,needs.social+16.)

# Points a need loses each second.
func wear(key: String) -> float:
	return .8 if key=="social" else .53

func _physics_process(delta: float) -> void:
	social_cooldown=maxf(0.,social_cooldown-delta)
	playing=maxf(0.,playing-delta)
	activity_clock+=delta
	if activity_clock>=1.:
		activity_clock-=1.
		for key in needs:
			needs[key]=maxf(0.,needs[key]-wear(key))
	super._physics_process(delta)
	# The shared rig takes its gestures from play_action instead.
	if rig:return
	if playing>0.:
		model.get_node("PawR").rotation.x=1.2+.3*sin(clock*13.)
		model.get_node("PawL").rotation.x=1.3
		model.get_node("Head").rotation.z=.16*sin(clock*5.)
	elif activity=="Gardening" and pause>0. and interest!=null:
		model.get_node("PawR").rotation.x=.9+.32*sin(clock*8.)
		model.get_node("Head").rotation.x=.19
	elif activity=="Chatting" and pause>0.:
		model.get_node("PawR").rotation.x=.55+.28*sin(clock*5.)
		model.get_node("Head").rotation.x=.07*sin(clock*4.)
	else:
		model.get_node("Head").rotation.x=0.







