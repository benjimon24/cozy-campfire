extends RefCounted
## Decides what a villager does next. Every object in the village offers something.
##   score = need urgency x trait match x weather or friendship - distance
## The daily round is one more option, so villagers keep their habits and leave
## them when something matters more. Only a positive score is acted on.
const Offers:=preload("res://riverbend/offers.gd")
const Moods:=preload("res://riverbend/moods.gd")
## Points lost in a second. A real minute is an hour of village time, so a full
## stomach lasts a day and three quarters. Supper once a day is plenty.
const WEAR:={"energy":.045,"hunger":.04,"comfort":.075,"fun":.085,"social":.085,"solitude":0.}
const TRAVEL:=.3
const REACH:=30.
const NAMES:={"habit":"daily round","nap_across":"nap","watch_river":"watch the river","rest_in_shade":"rest in the shade","play_music":"play music","warm_hands":"warm paws"}
var body
var traits:=[]
var pace:={}
var rng:=RandomNumberGenerator.new()
## What is being done, or walked to. Empty while resting.
var plan:={}
var using:=false
var spent:=0.
var rounds:=0
var weary:={}
## The last decision, best first, for the developer card.
var why:=[]
var clock:=0.

func _init(villager)->void:
	body=villager
	traits=Offers.TRAITS[villager.profile.id]
	rng.seed=hash(villager.profile.id)+31
	body.needs={"energy":rng.randf_range(66.,92.),"hunger":rng.randf_range(62.,84.),"comfort":rng.randf_range(50.,85.),"fun":rng.randf_range(45.,80.),"social":rng.randf_range(45.,80.),"solitude":rng.randf_range(50.,85.)}
	for need in body.needs:
		pace[need]=1.
		for trait_name in traits:pace[need]*=Offers.PACE.get(trait_name,{}).get(need,1.)

func world():
	return body.get_parent()

func tick(dt:float)->void:
	clock+=dt
	var asleep:bool=body.activity=="Resting"
	for need in WEAR:
		var loss:float=WEAR[need]*pace[need]
		if asleep:loss=-.22 if need=="energy" else (0. if need!="hunger" else loss*.4)
		add(need,-loss*dt)
	# Company wears on some and quiet restores everyone.
	var near:=0
	for other in body.get_tree().get_nodes_in_group("villagers"):
		if other!=body and other.position.distance_squared_to(body.position)<16.:near+=1
	add("solitude",dt*(.07 if near==0 else -.055*mini(near,4)*pace.solitude))
	var sky:int=world().get_node("WorldSettings").weather
	if sky in [2,4] and not asleep:add("comfort",-.05*dt)
	if using and plan.has("offer"):
		var share:float=minf(dt,plan.offer.seconds-spent)/plan.offer.seconds
		spent+=dt
		if share>0.:
			for need in plan.offer.pays:add(need,plan.offer.pays[need]*share)

func add(need:String,points:float)->void:
	body.needs[need]=clampf(body.needs[need]+points,0.,100.)

func liking(offer:Dictionary)->float:
	var score:=1.
	for id in offer.traits:
		if id in traits:score+=.5
	for id in offer.get("shy",[]):
		if id in traits:score-=.4
	return score

func urgency(pays:Dictionary)->float:
	var sum:=0.
	for need in pays:sum+=(100.-body.needs[need])*pays[need]/100.
	return sum

# A plan that comes from the village rather than from a need.
func settle(label:String)->void:
	let_go()
	why=[{"label":label,"at":"","score":99.}]

func habit()->float:
	var hour:float=body.hour()
	# Work first in the day. Two errands in a row leave room for something else.
	return (21. if hour<17. else 13.)-6.*rounds

func options()->Array:
	var list:=[{"id":"habit","label":"habit","score":habit(),"habit":true}]
	var sky:int=world().get_node("WorldSettings").weather
	var from:Vector3=body.position
	for prop in body.get_tree().get_nodes_in_group("props"):
		if prop.position.x<83. or prop.is_queued_for_deletion():continue
		var far:float=from.distance_to(prop.position)
		if far>REACH:continue
		for offer in Offers.at(prop.get_meta("kind","")):
			var allowed:=true
			for need in offer.get("below",{}):allowed=allowed and body.needs[need]<offer.below[need]
			if not allowed or (offer.get("whole",false) and prop.has_meta("table")) or not room(prop,offer):continue
			var id:="%d:%s"%[prop.get_instance_id(),offer.name]
			var worth:=urgency(offer.pays)*liking(offer)
			if sky in [2,4]:worth*=.65
			# The same thing twice running is dull.
			worth*=1.-.75*clampf((weary.get(offer.name,-99.)+70.-clock)/70.,0.,1.)-.2*float(weary.has(id) and clock-weary[id]<200.)
			list.append({"id":id,"label":offer.name,"at":prop.get_meta("kind"),"score":worth-far*TRAVEL,"prop":prop,"offer":offer})
	for other in body.get_tree().get_nodes_in_group("villagers"):
		if other==body or other.position.x<83. or other.get("activity") in ["Resting","Supper"]:continue
		var far:float=from.distance_to(other.position)
		if far>REACH:continue
		var playing:bool=other.get("strum")!=null and other.strum>7.
		if not playing and (other.pause<2.5 or other==body.last_partner or body.social_cooldown>0. or is_instance_valid(other.seat)):continue
		var offer:Dictionary=Offers.PEOPLE["listen" if playing else "visit"]
		var warmth:float=1.+body.affinity.get(other.actor_id,0)/100.
		var tired:=1.-.75*clampf((weary.get(offer.name,-99.)+60.-clock)/60.,0.,1.)
		list.append({"id":"%s:%s"%[other.actor_id,offer.name],"label":offer.name,"at":other.villager_name,"score":urgency(offer.pays)*liking(offer)*warmth*tired-far*TRAVEL,"friend":other,"offer":offer})
	return list

func decide()->void:
	let_go()
	var list:=options()
	for row in list:row.score+=rng.randf_range(-1.8,1.8)
	list.sort_custom(func(a,b):return a.score>b.score)
	why=list.slice(0,5).map(func(row):return {"label":row.label,"at":row.get("at",""),"score":row.score})
	for row in list.slice(0,6):
		if row.score<=0.:break
		if row.has("habit"):break
		var spot:=approach(row)
		if spot==Vector3.INF:continue
		plan=row
		plan.spot=spot
		rounds=0
		body.activity="Choice"
		body.destination=spot
		body.look=(row.prop.position if row.has("prop") else row.friend.position)
		return
	rounds=mini(rounds+1,3)
	plan={"id":"habit","label":"habit"}
	body.activity="Rounds"
	body.next_stop()

# Everyone else who has chosen this object already.
func others(prop:Node3D)->Array:
	return body.get_tree().get_nodes_in_group("villagers").filter(func(n):return n!=body and n.get("brain")!=null and n.brain.plan.get("prop")==prop)

func room(prop:Node3D,offer:Dictionary)->bool:
	var taken:=others(prop)
	if offer.get("seat",false):
		var seats=prop.get_node_or_null("AffordanceComponent")
		if seats==null:return false
		var used:int=seats.users.size()+taken.filter(func(n):return not n.brain.using).size()
		if offer.get("whole",false):return used==0
		return used<seats.capacity and not taken.any(func(n):return n.brain.plan.offer.get("whole",false))
	return taken.size()<offer.slots

# Somewhere to stand beside it that is open, level with it and not promised to someone else.
func approach(row:Dictionary)->Vector3:
	var river=world().get_node("River")
	var points:=[]
	if row.has("friend"):
		for i in 8:points.append(row.friend.position+Vector3(1.25,0,0).rotated(Vector3.UP,i*PI/4.))
	else:
		var prop:Node3D=row.prop
		var kind:String=prop.get_meta("kind")
		var spec:Dictionary=prop.get_meta("spec",{})
		var half:Vector3=world().footprint(kind,spec)*.5+Vector3.ONE*.5
		var core:Vector3=world().middle(prop.position,kind,prop.rotation.y,spec)
		# Shops and stalls are used from the front. Everything else from any side.
		var sides:=[Vector3(0,0,1),Vector3(-.5,0,1),Vector3(.5,0,1)]
		if world().KIT[kind][1].y<2.6 or kind in ["fountain","maple","cherry","orchard","little_pine"]:sides+=[Vector3(-1,0,0),Vector3(1,0,0),Vector3(0,0,-1),Vector3(-1,0,.6),Vector3(1,0,.6)]
		for side in sides:points.append(core+prop.basis.orthonormalized()*(side*half))
	var best:=Vector3.INF
	var least:=INF
	for p in points:
		if not open(p):continue
		var q:Vector3=river.ground(p)
		var level:float=row.prop.position.y if row.has("prop") else row.friend.position.y
		if absf(q.y-level)>.5:continue
		var crowded:=false
		for other in body.get_tree().get_nodes_in_group("villagers"):
			if other==body:continue
			if other.destination.distance_to(q)<.8 or (other.pause>0. and other.position.distance_to(q)<.8):crowded=true
		if crowded:continue
		var far:float=body.position.distance_to(q)
		if far<least:
			least=far
			best=q
	return best

func open(p:Vector3)->bool:
	var grid:AStarGrid2D=body.fields.bend.nav
	var id:=Vector2i(((Vector2(p.x,p.z)-grid.offset)/grid.cell_size).round())
	return grid.is_in_boundsv(id) and not grid.is_point_solid(id)

# Called when the villager reaches the spot. False means the choice fell through.
func begin()->bool:
	if not plan.has("offer"):return false
	var offer:Dictionary=plan.offer
	weary[offer.name]=clock
	weary[plan.id]=clock
	if plan.has("friend"):
		var friend=plan.friend
		if not is_instance_valid(friend) or friend.position.distance_to(body.position)>2.3:return false
		if offer.name=="visit":
			if friend.hello>0. or is_instance_valid(friend.seat) or friend.get("activity")=="Resting":return false
			body.approach_friend(friend)
		else:
			body.regard=friend.position
			body.message.text=line(offer)
			body.rig.react(body.mood.temper.dance)
	else:
		var prop:Node3D=plan.prop
		if not is_instance_valid(prop) or prop.is_queued_for_deletion():return false
		if offer.get("seat",false):
			if not body.take_seat(prop,offer.seconds,offer.get("whole",false)):return false
			if offer.get("whole",false):frown()
		body.message.text=line(offer)
		body.regard=prop.position
		var act:String=offer.get("act","")
		if offer.name=="kick":
			if prop.position.distance_to(body.position)>1.9:return false
			world().games.kick(prop,prop.position-body.position,body.villager_name)
		elif body.rig.REACTIONS.has(act):body.rig.react(act)
		elif act!="":body.rig.play_action(act,1.9)
	# A seat keeps its own time and the next choice follows standing up.
	body.pause=0. if is_instance_valid(body.seat) else maxf(body.pause,offer.seconds)
	if offer.name=="nap_across":body.rig.set_expression("sleepy",offer.seconds)
	using=true
	spent=0.
	return true

func line(offer:Dictionary)->String:
	var lines:Array=offer.get("lines",[""])
	return lines[rng.randi_range(0,lines.size()-1)]

# Someone stretched out along a whole bench bothers the tidy ones.
func frown()->void:
	for other in body.get_tree().get_nodes_in_group("villagers"):
		if other!=body and other.get("brain") and "Proper" in other.brain.traits and other.position.distance_to(body.position)<6. and other.mood.unoccupied():
			other.mood.plan("Pout",1.1,body.position)

func let_go()->void:
	plan={}
	using=false
	spent=0.

## An object was moved or removed while someone was on the way.
func forget(prop:Node3D)->void:
	if plan.get("prop")!=prop:return
	let_go()
	body.pause=maxf(body.pause,.4)
	body.path.clear()

static func title(label:String)->String:
	return NAMES.get(label,label.replace("_"," "))
