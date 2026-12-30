extends AudioStreamPlayer3D
## Plays one character's expression sounds from art/expression_sounds.py.
## Everyone shares the recordings. Pitch tells the species apart.
const Expressions:=preload("res://characters/expressions.gd")
const PITCH:={"rabbit":1.14,"pip":.98,"squirrel":1.22,"sheep":1.02,"dog":.90,"fox":.95,"raccoon":1.05,"cat":1.10,"bear":.74,"bird":1.36,"penguin":1.18,"owl":.82}
## Dance music belongs to one player at a time, so tunes never overlap.
static var music_until:=0
static var on:=true
var said:=""

static func hold_music(seconds:float)->void:
	music_until=maxi(music_until,Time.get_ticks_msec()+int(seconds*1000.))

static func recording(kind:String)->AudioStream:
	return load("res://sounds/expressions/%s.wav"%kind.to_lower())

func _init()->void:
	name="Voice"
	position=Vector3(0,.35,-.4)
	# The camera hangs well back from the square, so distance fades gently.
	unit_size=11.
	max_distance=30.
	attenuation_filter_cutoff_hz=20500.
	panning_strength=.5

func perform(kind:String,species:String)->bool:
	if not on:return false
	var dance:=Expressions.dances(kind)
	if dance and Time.get_ticks_msec()<music_until:return false
	said=kind
	if dance:hold_music(Expressions.SPAN[kind])
	# A tune keeps its key. Only voices change with the speaker.
	pitch_scale=1. if dance else PITCH.get(species,1.)*randf_range(.97,1.03)
	volume_db=-9. if species=="rabbit" else -13.
	if DisplayServer.get_name()=="headless" or not is_inside_tree():return true
	stream=recording(kind)
	play()
	return true

## Dance music stops with the dance. A word already begun is left to finish.
func settle()->void:
	if said=="" or not Expressions.dances(said):return
	said=""
	music_until=0
	stop()
