extends CanvasLayer
## For development only: why the nearest villager did what they did. F3 shows it.
## Never added to a release build, so players only see behaviour.
const UI:=preload("res://bag.gd")
const Brain:=preload("res://riverbend/brain.gd")
var card:=Panel.new()
var words:=Label.new()

func _ready()->void:
	layer=50
	hide()
	UI.place(self,card,Rect2(16,96,330,392))
	card.add_theme_stylebox_override("panel",UI.paper("fff5dfee",18,"ecce9d"))
	UI.place(card,words,Rect2(16,12,300,370),15)

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:visible=not visible

func _process(_dt:float)->void:
	if visible:words.text=describe(nearest())

func nearest():
	var player:Node3D=get_parent().get_node("Player")
	var best=null
	for npc in get_tree().get_nodes_in_group("villagers"):
		if npc.get("brain") and (best==null or npc.position.distance_to(player.position)<best.position.distance_to(player.position)):best=npc
	return best

static func describe(npc)->String:
	if npc==null:return "Nobody near"
	var text:="%s   %s\n%s, spirits %d%%\n\n"%[npc.villager_name,", ".join(npc.brain.traits),npc.activity,roundi(npc.mood.spirits*100.)]
	for need in npc.needs:text+="%s   %s %d\n"%[need.capitalize(),"●".repeat(roundi(npc.needs[need]/10.)),roundi(npc.needs[need])]
	text+="\nLast choice, best first\n"
	for row in npc.brain.why:text+="%5.1f   %s%s\n"%[row.score,Brain.title(row.label),"" if row.at=="" else " · "+String(row.at).replace("_"," ")]
	return text
