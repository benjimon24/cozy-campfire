extends SceneTree
## Two and a half hours of village time. Everyone mixes the daily round with
## things they chose, nobody gets stuck and nobody gets hungry early.
const Folk:=preload("res://riverbend/townsfolk.gd")
var failed:=false

func _initialize():run.call_deferred()

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func run():
	var world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("WorldSettings").choose("weather",0)
	world.get_node("Player").position=Vector3(110,.05,9.)
	for i in 30:await physics_frame
	var cast:=[]
	for person in Folk.PEOPLE:cast.append(world.get_node(person.name))
	# Let the village run. Everyone does a mix of work and choice.
	for npc in cast:
		npc.activity="Rounds"
		npc.social_cooldown=0.
		npc.brain.let_go()
		npc.position=world.get_node("River").ground(npc.profile.stops[0].at)+Vector3.UP*.04
		npc.path.clear()
		npc.pause=.5
		npc.brain.rounds=0
		for need in npc.needs:npc.needs[need]=62.
		npc.set_physics_process(true)
	var done:={}
	var before:={}
	var stuck:={}
	for i in 9000:
		await physics_frame
		for npc in cast:
			var label:=""
			if npc.brain.using:label=npc.brain.plan.label
			elif npc.activity=="Rounds" and npc.visited:label="habit"
			if label!="" and before.get(npc.name,"")!=label:
				if not done.has(npc.name):done[npc.name]={}
				done[npc.name][label]=done[npc.name].get(label,0)+1
			before[npc.name]=label
			if npc.pause<=0. and not is_instance_valid(npc.seat):stuck[npc.name]=stuck.get(npc.name,0)+int(npc.velocity.length()<1.1)
	var variety:={}
	for npc in cast:
		var acts:Dictionary=done.get(npc.name,{})
		print(npc.name," ",acts," NEEDS ",npc.needs.values().map(func(v):return roundi(v)))
		check(acts.get("habit",0)>=2,npc.name+" forgot the daily round")
		var chosen:=0
		for label in acts:
			if label!="habit":chosen+=acts[label]
			variety[label]=true
		check(chosen>=1,npc.name+" only did "+str(acts))
		check(npc.needs.hunger>35.,npc.name+" is hungry already")
		check(stuck.get(npc.name,0)<900,"%s stood still walking for %d frames"%[npc.name,stuck.get(npc.name,0)])
	check(variety.size()>=7,"little variety: "+str(variety.keys()))
	print("FAILED village day" if failed else "PASS village day")
	quit(int(failed))
