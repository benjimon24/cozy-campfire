extends RefCounted
## Additive performance only. Never reserve a prop, stop navigation or own an emote.
var rng := RandomNumberGenerator.new()
var still := 0.
var cooldown := 0.
var last := ""
var act := ""
var age := 0.
var amount := 0.
var yaw := 0.
var weather_seen := -1
var prop: Node3D
var side := 1.
var bunny := false

var cue := ""
var replying := false

func take_cue() -> String:
	var result := cue
	cue=""
	return result

func end_reply():
	if replying:
		replying=false
		act=""
		amount=0.

func respond(response: String):
	act=response
	replying=true
	prop=null
	age=0.
	amount=0.
	yaw=0.
	cooldown=5.

func choose(rig) -> void:
	var settings = rig.get_node_or_null("../../../../WorldSettings") if rig.species=="rabbit" else rig.get_node_or_null("../../../WorldSettings")
	var weather: int = settings.weather if settings and settings.visible else 0
	var forecast := {2:"drops" if bunny else "huddle",3:"listen" if bunny else "brace",4:"flake" if bunny else "catch"}
	var candidate := ""
	var closest := 2.65
	yaw=0.
	prop=null
	for item in rig.get_tree().get_nodes_in_group("props"):
		var kind: String=item.get_meta("kind","")
		if kind not in ["flowers","campfire","picnic"] or not item.is_visible_in_tree():continue
		var local: Vector3=rig.to_local(item.global_position)
		if local.z>-.15 or absf(local.y)>1. or local.length()>=closest:continue
		if kind=="campfire" and (not item.has_meta("effect") or not item.get_meta("effect").lit):continue
		prop=item
		closest=local.length()
		yaw=clampf(atan2(-local.x,-local.z),-.66,.66)
		match kind:
			"campfire":candidate="embers" if bunny else "warm"
			"flowers":candidate="sniff" if bunny else "admire"
			"picnic":candidate="peek" if bunny else "savour"
	if forecast.has(weather) and (weather!=weather_seen or (candidate=="" and rng.randf()<.55)):
		candidate=forecast[weather]
	weather_seen=weather
	if candidate==last or candidate=="":
		var options := ["listen","peek_up"] if bunny else ["sway","groom"]
		options.erase(last)
		candidate=options[rng.randi_range(0,options.size()-1)]
	if candidate not in ["warm","sniff","embers","admire","peek","savour"]:
		prop=null
		yaw=0.
	act=candidate
	cue=act
	last=act
	side=1. if rng.randf()>.5 else -1.
	age=0.
	cooldown=rng.randf_range(6.,10.) if bunny else rng.randf_range(5.,8.)

func tick(rig, dt: float, free: bool) -> void:
	bunny=rig.species=="rabbit"
	cooldown=maxf(0.,cooldown-dt)
	if not free or rig.in_chat or rig.action_time>0. or rig.expression!="neutral":
		still=0.
		replying=false
		act=""
		amount=0.
		return
	still+=dt
	if act=="" and cooldown<=0. and still>(1.65 if bunny else .48):
		choose(rig)
	if act=="":return
	age+=dt
	var span := 1.85 if bunny else 1.72
	if act in ["warm","sniff","embers","admire","peek","savour"]:
		if not is_instance_valid(prop) or not prop.is_visible_in_tree() or rig.global_position.distance_to(prop.global_position)>2.8 or (act in ["warm","embers"] and not prop.get_meta("effect").lit):
			age=maxf(age,span-.31)
	amount=smoothstep(0.,.32,age)*smoothstep(0.,.32,span-age)
	if age>=span:
		act=""
		replying=false

func perform(rig) -> void:
	if amount<=0.:return
	var pulse := sin(age*8.)
	var tilt := .0
	var nod := .0
	var reach := .0
	var turn := yaw
	var spread := .0
	match act:
		"applause":
			reach=1.47+.09*pulse
			nod=.09*sin(age*13.)
		"copy_stretch":
			spread=2.69
			nod=.29
			tilt=.12*sin(age*4.)
		"wave_back":
			tilt=-.16
			nod=.08
		"chuckle","delight":
			nod=.14*sin(age*16.)
			reach=1.74 if act=="chuckle" else .67
			spread=.58 if act=="delight" else 0.
		"encourage","sleepy_nod":
			nod=-.15+.15*cos(age*7.)
			tilt=.14
			reach=1.17 if act=="encourage" else .31
		"curious":
			tilt=.27
			nod=-.12
			reach=.52
		"dance_along":
			tilt=.24*sin(age*4.6)
			spread=.82+.23*pulse
		"listen":
			tilt=.23*side
			turn=.45*side*sin(age*2.65)
		"peek_up","flake","embers":
			nod=.38
			turn+=.32*side*sin(age*2.8)
			reach=.62 if act=="flake" else .18
		"drops":
			nod=.24
			reach=1.37
			tilt=.17*side
		"sniff","peek","admire":
			nod=-.4+.064*sin(age*17.) if act=="sniff" else -.32
			tilt=.18*side
			reach=.38
		"warm","catch":
			reach=1.39+.12*pulse
			nod=-.19 if act=="warm" else .31
			spread=.23
		"huddle","brace":
			nod=-.27
			reach=1.83 if act=="huddle" else 1.04
			spread=.04
		"sway":
			tilt=.21*sin(age*4.6)
			spread=.44+.19*pulse
			nod=.14
		"groom","savour":
			nod=-.16+.07*pulse
			reach=1.88+.19*pulse
			tilt=.14*side
	var head: Basis=Basis.from_euler(Vector3(nod,turn,tilt)*amount)
	for key in ["Head","EarL","EarR","Eyes"]:
		if not rig.drivers.has(key):continue
		var node: Node3D=rig.drivers[key]
		node.position=rig.drivers.Head.position+head*(node.position-rig.drivers.Head.position)
		node.basis=head*node.basis
	for sign_x in [-1,1]:
		var suffix := "L" if sign_x<0 else "R"
		var arm: Node3D=rig.drivers[("Arm" if bunny else "Paw")+suffix]
		var lift := reach*.12 if act in ["groom","drops","catch"] and sign_x!=side else reach
		var inward := .0
		if act in ["warm","savour","groom","huddle"]:inward=.77
		if act=="applause" and not (sign_x==1 and rig.carry>.5):
			# Bring both short paws forward of the vest before closing the gap.
			var contact := smoothstep(-.8,.7,-cos(age*13.))
			var palm := Vector3(.162*sign_x,-.265,-.102)
			var target := Vector3(sign_x*lerpf(.34,.099,contact),.748+.035*pulse,-.397)
			var shoulder := arm.position+Vector3(-.075*sign_x*contact,0.,-.134)
			arm.position=arm.position.lerp(shoulder,amount)
			var aim := Quaternion(palm.normalized(),(target-shoulder).normalized())
			arm.basis=arm.basis.orthonormalized().slerp(Basis(aim),amount)
			continue
		if act=="chuckle":inward=.85
		if sign_x==1 and rig.carry>.5:continue
		if act=="wave_back" and (sign_x==1 or rig.carry>.5):spread=2.05+.4*sin(age*14.)
		arm.rotation+=Vector3(lift,sign_x*inward,sign_x*spread)*amount
		if bunny:
			var ear: Node3D=rig.drivers["Ear"+suffix]
			ear.rotation.z+=amount*sign_x*(.39+.12*pulse if sign_x==side else .07)
			ear.rotation.x+=amount*(.26 if act=="drops" else .09*pulse)
	if not bunny:
		rig.drivers.Tail.rotation.y+=amount*.49*sin(age*4.6-.6)

func facial(index: int, base: float) -> float:
	if amount<=0.:return base
	if index==0:
		var relaxed := act in ["chuckle","sleepy_nod","copy_stretch","warm","savour","sniff","groom","sway","brace"]
		return lerpf(base,.12 if relaxed else 1.13,amount)
	if index==1:return base+.024*amount
	if index==3 and act in ["applause","delight","wave_back","chuckle","dance_along","flake","catch","peek","embers"]:return base-.72*amount
	return base




