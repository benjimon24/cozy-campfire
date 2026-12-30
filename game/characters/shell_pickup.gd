extends RefCounted
## Pose curves for Rabbit's shell pickup, from references/concepts/characters/motion-study.png.
## Pure functions of the clip phase 0..1. The player model owns time and the shell.

# Phase, value pairs. Each segment eases in and out.
const CROUCH := [0.,0., .08,.06, .31,1., .37,1.05, .43,.97, .62,-.08, .73,.03, .84,.12, 1.,0.]
# The eyes and head lead the body down, watch the shell, then look into the bag.
const LOOK := [0.,0., .14,.7, .31,1., .43,.9, .60,.55, .70,.55, .83,.9, .97,0., 1.,0.]
const LEFT := [0.,0., .10,.5, .30,1., .68,1., .82,0., 1.,0.]
const RIGHT := [0.,0., .10,.5, .30,1., .90,1., 1.,0.]
const TWIST := [0.,0., .66,0., .83,1., .90,1., 1.,0.]

static func curve(keys: Array, t: float) -> float:
	for i in range(2,keys.size(),2):
		if t<=keys[i]:
			return lerpf(keys[i-1],keys[i+1],smoothstep(keys[i-2],keys[i],t))
	return keys[-1]

static func pose(t: float) -> Dictionary:
	var crouch := curve(CROUCH,t)
	return {"bend":crouch,"deep":crouch,"look":curve(LOOK,t),"twist":curve(TWIST,t),
		"grip_l":curve(LEFT,t),"grip_r":curve(RIGHT,t),
		# Ears trail the dip and flop forward as she comes up.
		"ears":.45*(crouch-curve(CROUCH,maxf(0.,t-.09)))+.14*maxf(0.,crouch),
		# The satchel bumps as the shell drops in.
		"tuck":sin(PI*smoothstep(.84,1.,t)),
		# Both paws cup the shell. Only the right paw carries it to the bag.
		"spread":lerpf(.23,.17,smoothstep(.68,.84,t)),
		# A little extra arm length so the mittens rest on the shell, not beside it.
		"stretch":1.2+.14*maxf(0.,crouch)}

## How far she has moved toward the shell, and the height of the little hop there and back.
static func travel(t: float, distance: float) -> Vector2:
	var out := smoothstep(.02,.30,t)
	var back := smoothstep(.43,.66,t)
	var hop := (sin(PI*out)+sin(PI*back))*.09*minf(1.,absf(distance)*2.)
	return Vector2(out-back,hop)

## Model-space shell path: ground, both paws at the chest, then the satchel.
static func shell(t: float, ground: Vector3) -> Vector3:
	var rest := ground
	rest.y=lerpf(ground.y,.10,smoothstep(.29,.38,t))
	var lift := smoothstep(.39,.63,t)
	var held := rest.lerp(Vector3(0,.76,-.60),lift)
	held.z-=.08*sin(PI*lift)
	var stow := smoothstep(.68,.91,t)
	# Swing out around the arm instead of cutting through the body.
	var side:=Vector3(.60,.76,-.16)
	return held.lerp(side,stow).lerp(side.lerp(Vector3(.36,.66,.30),stow),stow)
