extends RefCounted
## What a villager feels, and what they do about it. One per townsfolk villager.
## Spirits rise and fall with company, music, weather and what others express.
## Temperament decides how the same event looks on different villagers.
const Expressions:=preload("res://characters/expressions.gd")
const BRIGHT:=["Happy","Cheer","Giggle","Love","Proud","Delight","Cozy","Sing","Wave","Clap","Hug","Idea","Sway","Bop","Twirl","Jig","Wiggle"]
const LOW:=["Sigh","Cry","Gloom","Worry","Pout","Fume","Refuse","Scared"]
## bright and low are idle moods. dance is their own step. The rest answer events.
const TEMPER:={
	"squirrel":{"bright":["Delight","Giggle","Happy"],"calm":["Wonder","Happy"],"low":["Worry","Fluster"],"rain":"Scared","snow":"Delight","sun":"Cheer","dance":"Bop","chat":"Giggle","reply":"Delight","late":"Yawn"},
	"sheep":{"bright":["Proud","Cozy","Love"],"calm":["Think","Cozy"],"low":["Sigh","Worry"],"rain":"Pout","snow":"Cozy","sun":"Stretch","dance":"Sway","chat":"Love","reply":"Agree","late":"Doze"},
	"dog":{"bright":["Cheer","Happy","Wave"],"calm":["Happy","Resolve"],"low":["Sigh","Sorry"],"rain":"Delight","snow":"Cheer","sun":"Cheer","dance":"Jig","chat":"Cheer","reply":"Happy","late":"Resolve"},
	"fox":{"bright":["Sing","Happy","Mischief"],"calm":["Think","Sing"],"low":["Sigh","Gloom"],"rain":"Think","snow":"Wonder","sun":"Sing","dance":"Sway","chat":"Mischief","reply":"Bow","late":"Sing"},
	"raccoon":{"bright":["Idea","Proud","Mischief"],"calm":["Think","Wonder"],"low":["Dizzy","Sigh"],"rain":"Think","snow":"Wonder","sun":"Resolve","dance":"Wiggle","chat":"Idea","reply":"Agree","late":"Think"},
	"cat":{"bright":["Cozy","Love","Mischief"],"calm":["Stretch","Cozy"],"low":["Pout","Yawn"],"rain":"Fume","snow":"Sneeze","sun":"Stretch","dance":"Twirl","chat":"Mischief","reply":"Blush","late":"Doze"},
	"bear":{"bright":["Cozy","Proud","Happy"],"calm":["Cozy","Yawn"],"low":["Sigh","Yawn"],"rain":"Cozy","snow":"Cozy","sun":"Happy","dance":"Bop","chat":"Hug","reply":"Happy","late":"Doze"},
	"bird":{"bright":["Sing","Delight","Twirl"],"calm":["Sing","Wonder"],"low":["Fluster","Worry"],"rain":"Fluster","snow":"Gasp","sun":"Sing","dance":"Twirl","chat":"Delight","reply":"Giggle","late":"Doze"},
	"penguin":{"bright":["Happy","Wiggle","Love"],"calm":["Happy","Think"],"low":["Sigh","Blush"],"rain":"Cheer","snow":"Wiggle","sun":"Happy","dance":"Wiggle","chat":"Blush","reply":"Happy","late":"Yawn"},
	"owl":{"bright":["Idea","Proud","Bow"],"calm":["Think","Agree"],"low":["Sigh","Doze"],"rain":"Think","snow":"Wonder","sun":"Yawn","dance":"Sway","chat":"Idea","reply":"Agree","late":"Resolve"},
}
## What seeing an expression brings out in someone else.
const ANSWER:={
	"Happy":"Happy","Cheer":"Clap","Giggle":"Giggle","Love":"Blush","Proud":"Clap","Delight":"Delight","Cozy":"Happy","Sing":"dance",
	"Sigh":"Hug","Cry":"Hug","Gloom":"Hug","Worry":"Agree","Sorry":"Agree","Gasp":"Gasp","Wonder":"Wonder","Idea":"Delight","Think":"Think","Dizzy":"Worry","Fluster":"Giggle","Scared":"Scared",
	"Pout":"Worry","Fume":"Scared","Resolve":"Cheer","Mischief":"Wonder","Refuse":"Sigh","Wave":"Wave","Blush":"Giggle","Bow":"Bow","Clap":"Proud","Agree":"Agree","Hug":"Love",
	"Doze":"Yawn","Stretch":"Stretch","Yawn":"Yawn","Sneeze":"Worry",
	"Sway":"join","Bop":"join","Twirl":"join","Jig":"join","Wiggle":"join","music":"dance",
}
## A few words for the nearest one who answers.
const WORDS:={
	"Cry":["Oh no! Come here.","It's all right. I'm here."],"Gloom":["Want some company?","Is it one of those days?"],"Sigh":["Long day?","Chin up!"],
	"Love":["Aww!","Oh, you!"],"Cheer":["Hooray!","That's the spirit!"],"Gasp":["What? Where?","Goodness!"],"Scared":["What was that?"],"Fume":["Oh dear…","Deep breaths!"],
	"Idea":["Ooh, tell me!"],"Sneeze":["Bless you!"],"Wave":["Hello!","Hi there!"],"Hug":["I needed that!"],"Sing":["Lovely voice!"],"Bow":["How polite!"],"Clap":["Thank you!"],
	"Sway":["Let's dance!"],"Bop":["Let's dance!"],"Twirl":["Whee!"],"Jig":["I know this one!"],"Wiggle":["Ha! Like this?"],
}
var body
var temper:={}
var spirits:=.62
var pending:=""
var wait:=0.
var words:=""
var toward:=Vector3.INF
var quiet:=0.
var sky:=-1
var rng:=RandomNumberGenerator.new()
var greeted:=0.
var recent:=[]

func _init(villager)->void:
	body=villager
	temper=TEMPER[villager.profile.id]
	rng.seed=hash(villager.profile.id)+7

## Tell everyone near a source what just happened there. The nearest speak first.
static func share(world,kind:String,source:Node3D,most:=3)->int:
	var near:=[]
	for other in world.get_tree().get_nodes_in_group("villagers"):
		if other==source or not other.get("mood"):continue
		var gap:Vector3=other.global_position-source.global_position
		if gap.length()<6. and absf(gap.y)<1.3:near.append([gap.length(),other])
	near.sort_custom(func(a,b):return a[0]<b[0])
	var told:=0
	for entry in near:
		if told>=(5 if kind=="music" or Expressions.dances(kind) else most):break
		if entry[1].mood.witness(kind,source,.30+.38*told,told==0):told+=1
	return told

func answer(kind:String)->String:
	var reply:String=ANSWER.get(kind,"")
	if reply=="dance":return temper.dance
	if reply=="join":return kind if rng.randf()<.7 else temper.dance
	return reply

func witness(kind:String,source:Node3D,delay:float,speaks:bool)->bool:
	if not unoccupied() or (quiet>0. and kind=="music"):return false
	var reply:=answer(kind)
	if reply=="":return false
	feel(.06 if kind in BRIGHT or kind=="music" else (-.03 if kind in LOW else 0.))
	plan(reply,delay,source.global_position)
	if speaks and WORDS.has(kind):words=WORDS[kind][rng.randi_range(0,WORDS[kind].size()-1)]
	return true

func feel(change:float)->void:
	spirits=clampf(spirits+change,0.,1.)

func plan(kind:String,delay:float,at:=Vector3.INF)->void:
	pending=kind
	wait=delay
	toward=at
	words=""

func unoccupied()->bool:
	return body.activity!="Resting" and body.strum<=0. and body.hello<=0. and not body.get_parent().talking and not is_instance_valid(body.seat)

## Something to do while standing about, picked by spirits, weather and the hour.
func idle()->String:
	var hour:float=body.hour()
	if hour>=20. and rng.randf()<.5:return temper.late
	if sky==2 and rng.randf()<.4:return temper.rain
	if sky==4 and rng.randf()<.4:return temper.snow
	var pool:Array=temper.bright if spirits>.68 else (temper.low if spirits<.34 else temper.calm)
	var pick:=""
	for i in 4:
		pick=pool[rng.randi_range(0,pool.size()-1)]
		if pick not in recent:break
	recent.append(pick)
	if recent.size()>2:recent.pop_front()
	return pick

## How they say hello depends on how well, and how often, they have met Rabbit.
func hello()->String:
	greeted+=1.
	feel(.10)
	if greeted>3.4:return "Fluster" if greeted>5. else "Giggle"
	var known:int=body.affinity.get("player",0)
	if known>=24 and spirits>.6:return "Hug"
	if known>=12:return "Happy"
	return "Wave"

func tick(dt:float)->void:
	quiet=maxf(0.,quiet-dt)
	greeted=maxf(0.,greeted-dt/14.)
	# Feelings settle back toward an ordinary day.
	spirits=move_toward(spirits,.58,dt*.004)
	var settings=body.get_parent().get_node("WorldSettings")
	if settings.weather!=sky:
		var before:=sky
		sky=settings.weather
		if before>=0 and pending=="":
			var kind:String=temper.rain if sky==2 else (temper.snow if sky==4 else (temper.sun if before in [2,4] else ""))
			if kind!="" and unoccupied():
				feel(-.14 if kind in LOW else .08)
				plan(kind,rng.randf_range(.4,2.6))
	if pending=="":return
	if not unoccupied():
		pending=""
		return
	wait-=dt
	if wait>0. or body.rig.action_time>0.:return
	var kind:=pending
	pending=""
	perform(kind)

func perform(kind:String)->void:
	body.rig.react(kind)
	quiet=5.
	# Stop to act, then carry on with the round.
	body.pause=maxf(body.pause,Expressions.SPAN[kind]+.35)
	body.interest=null
	body.regard=toward
	if words!="":body.message.text=words
	words=""
