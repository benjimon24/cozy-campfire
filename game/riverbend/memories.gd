extends Node
## Remembers how well Rabbit and the villagers know each other, and how everyone
## felt. Saves by itself, apart from the island snapshots, so loading an older
## island never costs a friendship.
const PATH:="user://riverbend_friends.json"
const VERSION:=1
const EVERY:=8.
var path:=PATH
## Tests build the village themselves. Only the running game writes by itself.
var automatic:=false
var clock:=0.
var written:=""

func _ready()->void:
	automatic=get_tree().current_scene==get_parent()
	if automatic:recall()

func folk()->Array:
	return get_parent().get_children().filter(func(n):return n.get("mood")!=null)

func capture()->Dictionary:
	var people:={}
	for npc in folk():
		var known:={}
		for id in npc.affinity:known[String(id)]=int(npc.affinity[id])
		people[npc.profile.id]={"spirits":snappedf(npc.mood.spirits,.01),"met":npc.conversations,"known":known,"needs":npc.needs.duplicate() if npc.get("brain") else {}}
		for need in people[npc.profile.id].needs:people[npc.profile.id].needs[need]=roundi(npc.needs[need])
	var out:={"version":VERSION,"people":people}
	var food=get_parent().get_node_or_null("Food")
	if food:out.larder=food.larder.duplicate()
	return out

static func number(value:Variant,low:float,high:float)->bool:
	return (value is float or value is int) and is_finite(value) and value>=low and value<=high

static func valid(data:Variant)->bool:
	if not data is Dictionary or data.get("version")!=VERSION or not data.get("people") is Dictionary:return false
	for id in data.people:
		var row:Variant=data.people[id]
		if not row is Dictionary or not number(row.get("spirits"),0.,1.) or not number(row.get("met"),0.,1e9) or not row.get("known") is Dictionary:return false
		for other in row.known:
			if not number(row.known[other],0.,100.):return false
		# Files from before villagers had needs carry none.
		if not row.get("needs",{}) is Dictionary:return false
		for need in row.get("needs",{}):
			if not number(row.needs[need],0.,100.):return false
	if not data.get("larder",{}) is Dictionary:return false
	for id in data.get("larder",{}):
		if not number(data.larder[id],0.,99.):return false
	return true

func recall()->bool:
	if not FileAccess.file_exists(path):return false
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>200000:return false
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK or not valid(parser.data):
		# Keep an unreadable file for a closer look instead of writing over it.
		file.close()
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".unreadable"))
		return false
	for npc in folk():
		var row:Dictionary=parser.data.people.get(npc.profile.id,{})
		if row.is_empty():continue
		npc.mood.spirits=float(row.spirits)
		npc.conversations=int(row.met)
		npc.affinity.clear()
		for other in row.known:npc.affinity["player" if other=="player" else StringName(other)]=int(row.known[other])
		for need in row.get("needs",{}):
			if npc.needs.has(need):npc.needs[need]=float(row.needs[need])
	var food=get_parent().get_node_or_null("Food")
	if food:
		for id in parser.data.get("larder",{}):
			if food.larder.has(id):food.larder[id]=int(parser.data.larder[id])
	written=JSON.stringify(capture())
	return true

func keep()->bool:
	var text:=JSON.stringify(capture())
	if text==written:return true
	var file:=FileAccess.open(path+".pending",FileAccess.WRITE)
	if file==null:return false
	file.store_string(text)
	file.flush()
	var result:=file.get_error()
	file.close()
	if result!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".pending"),ProjectSettings.globalize_path(path))!=OK:return false
	written=text
	return true

func _process(delta:float)->void:
	if not automatic:return
	clock+=delta
	if clock<EVERY:return
	clock=0.
	keep()

func _notification(what:int)->void:
	if automatic and what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:keep()

func _exit_tree()->void:
	if automatic:keep()
