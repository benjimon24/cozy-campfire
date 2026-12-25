extends RefCounted
var yaw:=0.
var pitch:=.285
var rest:=Vector2(0,.285)
var distance:=1.
func handle(event:InputEvent,allow_yaw:=true):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		if allow_yaw:yaw-=event.relative.x*.006
		pitch=clampf(pitch+event.relative.y*.005,.095,1.28)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(.6,distance-.08)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(1.45,distance+.08)
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			yaw=rest.x
			pitch=rest.y
			distance=1.
