extends SceneTree
## Villagers weigh needs, traits, friends and distance, keep their rounds, share
## objects fairly and cope when an object is moved or taken away.
const Folk:=preload("res://riverbend/townsfolk.gd")
const Offers:=preload("res://riverbend/offers.gd")
var world
var player
var cast:=[]
var failed:=false

func _initialize():run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func content(npc,except:={}):
	for need in npc.needs:npc.needs[need]=except.get(need,100.)
	npc.brain.weary.clear()
	npc.brain.rounds=0
	npc.social_cooldown=99.

func prop(kind:String):
	for p in get_nodes_in_group("props"):
		if p.get_meta("kind")==kind and p.position.x>83.:return p
	return null

func score(npc,label:String,kind:String)->float:
	for row in npc.brain.options():
		if row.label==label and row.get("at","")==kind:return row.score
	return -INF

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	player=world.get_node("Player")
	var settings=world.get_node("WorldSettings")
	check(settings.day_length_seconds==1440.,"a real minute is an hour")
	settings.choose("time",0)
	settings.choose("weather",0)
	player.position=Vector3(110,.05,9.)
	await frames(30)
	for person in Folk.PEOPLE:cast.append(world.get_node(person.name))
	world.get_node("Panda").scan(world.get_node("Panda").fields.bend)
	for id in Offers.OFFERS:check(world.KIT.has(id),"offers name a real object: "+id)
	for id in Offers.SAME:check(world.KIT.has(id) and Offers.OFFERS.has(Offers.SAME[id]),"shared offers: "+id)
	var tilly=world.get_node("Tilly")
	var marigold=world.get_node("Marigold")
	var pebble=world.get_node("Pebble")
	var atlas=world.get_node("Atlas")
	for npc in cast:
		check(npc.brain.traits.size()>=3,npc.name+" has traits")
		npc.set_physics_process(false)
		# A full stomach lasts well over a day.
		check(100./(npc.brain.WEAR.hunger*npc.brain.pace.hunger)>settings.day_length_seconds*1.4,npc.name+" gets hungry too fast")
	# Content villagers keep to the round. Tired ones look for a seat.
	content(marigold)
	marigold.brain.decide()
	check(marigold.brain.plan.has("id") and marigold.brain.plan.id=="habit" and marigold.activity=="Rounds","a content villager works")
	marigold.position=Vector3(101.2,.04,-5.6)
	content(marigold,{"energy":20.,"comfort":15.})
	marigold.brain.decide()
	check(marigold.brain.plan.label in ["sit","nap_across"],"a tired villager rests, not %s"%marigold.brain.plan.label)
	# Traits and distance change the score.
	for npc in [pebble,tilly]:
		npc.position=Vector3(94.,.04,8.5)
		content(npc,{"solitude":30.,"comfort":60.})
	check(score(pebble,"watch_river","boulder")>score(tilly,"watch_river","boulder"),"a timid villager likes a quiet bank more")
	content(atlas,{"fun":40.})
	atlas.position=Vector3(92,.04,-4.)
	var close:=score(atlas,"inspect","notice_board")
	atlas.position=Vector3(112,.04,0.)
	check(close>score(atlas,"inspect","notice_board")+5.,"distance costs")
	# Friends are better company than strangers.
	tilly.position=Vector3(100,.04,0.)
	marigold.position=Vector3(103,.04,0.)
	marigold.pause=9.
	marigold.activity="Rounds"
	content(tilly,{"social":30.})
	tilly.social_cooldown=0.
	tilly.last_partner=null
	tilly.affinity.clear()
	var stranger:=score(tilly,"visit","Marigold")
	tilly.affinity[marigold.actor_id]=80
	check(score(tilly,"visit","Marigold")>stranger+4.,"friends draw each other")
	# Snacks are only for the really hungry.
	tilly.needs.hunger=45.
	check(score(tilly,"eat","peach_stall")==-INF,"no snack at an ordinary appetite")
	tilly.needs.hunger=12.
	check(score(tilly,"eat","peach_stall")>0.,"a starving villager snacks")
	# A bench seats two, and a nap needs all of it.
	var bench=prop("bench")
	var seats=bench.get_node("AffordanceComponent")
	for i in 3:
		var npc=cast[i]
		content(npc,{"energy":30.,"comfort":30.})
		npc.position=bench.position+Vector3(-1.+i,.04,1.6)
		npc.brain.let_go()
	check(tilly.take_seat(bench,5.,true) and seats.users.size()==2,"a nap takes both places")
	check(not marigold.take_seat(bench,5.) and score(marigold,"sit","bench")==-INF,"nobody sits on a napper")
	check(not world.editable(bench),"a used bench stays put")
	tilly.rise()
	check(seats.users.is_empty() and world.editable(bench),"both places come free")
	check(tilly.take_seat(bench,5.) and marigold.take_seat(bench,5.) and not cast[2].take_seat(bench,5.),"two share, a third does not")
	tilly.rise()
	marigold.rise()
	# The object goes while someone is walking to it.
	content(marigold,{"energy":20.,"comfort":15.})
	marigold.brain.decide()
	var goal=marigold.brain.plan.get("prop")
	check(goal!=null,"on the way to a seat")
	if goal:
		check(world.remove_prop(goal) and marigold.brain.plan.is_empty(),"a removed bench is forgotten")
		world.undo()
		await frames(3)
		bench=prop("bench")
		marigold.set_physics_process(true)
		await frames(120)
	# Island loads free every seat.
	var snaps=world.get_node("Builder").snapshots
	snaps.directory="user://decisions_test"
	bench=prop("bench")
	marigold.rise()
	tilly.position=bench.position+Vector3(0,.04,1.6)
	tilly.take_seat(bench,50.)
	var count:=get_nodes_in_group("props").size()
	check(snaps.restore(world,snaps.save(world)),"restored")
	await frames(3)
	check(get_nodes_in_group("props").size()==count and prop("bench").get_node("AffordanceComponent").users.is_empty(),"nothing doubled after a load")
	# The developer card explains the choice.
	var card=world.get_node_or_null("InspectCard")
	check(card!=null and not card.visible and card.describe(tilly).contains("Last choice"),"developer card")
	print("FAILED decisions" if failed else "PASS decisions")
	quit(int(failed))
