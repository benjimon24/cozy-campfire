extends SceneTree
## Bubbles must hold every line anyone says, stay on screen and never cover each other.
const BUBBLE=preload("res://speech_bubble.gd")
var problems:=[]

func _initialize():run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		problems.append(what)
		print("PROBLEM ",what)

func settle(n:=40):
	for i in n:await process_frame

func picture(name:String):
	if DisplayServer.get_name()=="headless":return
	var folder:=ProjectSettings.globalize_path("res://../references/gameplay/speech/")
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder+name+".png")

func lines(value,out:Array):
	if value is String:
		if value.contains(" "):out.append(value)
	elif value is Array:
		for item in value:lines(item,out)
	elif value is Dictionary:
		for key in value:lines(value[key],out)

func run():
	var world=load("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1280,720)
	await settle(60)
	var player=world.get_node("Player")
	var camera=world.get_node("Camera")
	player.position=Vector3(101.6,.05,-2.2)
	var folk:=get_nodes_in_group("villagers")
	var said:=["Smell one before you choose. A good peach tells you it's ready.","Pat, pat, pat!","The square has a good echo by the fountain. Try clapping once.","Hi! I'm Pip.","Time for a rest."]
	for i in folk.size():
		var f=folk[i]
		f.set_physics_process(false)
		f.position=player.position+Vector3([-2.6,-1.,1.2,2.6,4.6][i%5],0,[-1.5,-2.8,-2.,-.5,-3.][i%5]-3.*(i/5))
		f.model.rotation.y=PI
		f.message.text=""
		f.bubble.hide()
	# Two people talking.
	for i in 2:
		folk[i+1].bubble.text=said[i+1]
		folk[i+1].bubble.show()
	await settle()
	await picture("Chat")
	for i in 5:
		folk[i].bubble.text=said[i]
		folk[i].bubble.show()
	for view in [["Crowd",.285,1.],["High",.7,1.45]]:
		camera.orbit.pitch=view[1]
		camera.orbit.distance=view[2]
		await settle()
		await picture(view[0])
		var frame:=root.get_visible_rect()
		for i in 5:
			var a=folk[i].bubble
			check(a.card.visible,view[0]+" shows bubble "+str(i))
			check(frame.encloses(a.rect()),view[0]+" keeps bubble %d on screen"%i)
			check(a.fitted>=roundi(BUBBLE.LETTER*.8),"lettering is large enough")
			for j in i:check(not a.rect().intersects(folk[j].bubble.rect()),view[0]+" bubbles %d and %d overlap"%[j,i])
	# Every line in the village fits, both over a head and in the conversation card.
	var talk=world.find_children("*","CanvasLayer",true,false).filter(func(x):return x.has_method("animate_line"))[0]
	var every:=[]
	for person in preload("res://riverbend/townsfolk.gd").PEOPLE:lines(person,every)
	check(every.size()>30,"found the villagers' lines")
	talk.begin(folk[1])
	await settle(20)
	for f in folk:check(not f.bubble.is_visible_in_tree() or not f.bubble.card.visible,"others stay quiet during a conversation")
	for line in every:
		talk.words.text=line
		check(talk.words.get_line_count()*talk.words.get_line_height()<=talk.words.size.y+1.,"card holds: "+line)
		folk[2].bubble.text=line
		folk[2].bubble.fit(23)
		var b=folk[2].bubble
		check(" ".join(b.rows)==line and b.widest(b.rows,23)<=b.card.size.x-23 and b.rows.size()*b.lettering().get_height(23)<=b.card.size.y-20,"bubble holds: "+line)
		check(b.rows.size()<5,"bubble stays within four lines: "+line)
	talk.words.text="I dyed this dress with flowers from the garden beds. Three tries to get the yellow right!"
	await settle(10)
	await picture("Conversation")
	talk.finish()
	# Far voices fade away.
	folk[0].bubble.text=said[0]
	folk[0].bubble.show()
	folk[0].position=player.position+Vector3(0,0,-14)
	await settle(5)
	check(not folk[0].bubble.card.visible,"distant speech is hidden")
	print("FAIL speech" if problems else "PASS speech")
	quit(1 if problems else 0)
