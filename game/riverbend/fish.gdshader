shader_type spatial;
render_mode blend_mix,depth_draw_never,unshaded,shadows_disabled,cull_disabled;
// Pale fish seen through the water. Each swims its own loop. The body bends in
// the vertex shader, so a whole shoal is one draw.
global uniform vec4 season_mix;
varying float tone;
varying vec2 body;
#include "res://models/bend.gdshaderinc"
void vertex(){
	// Per fish: loop radius, phase, speed, size.
	vec4 own=INSTANCE_CUSTOM;
	float speed=own.z;
	float turn=TIME*speed+own.y;
	body=VERTEX.xz;
	float size=own.w;
	vec2 q=VERTEX.xz*size;
	q.y+=size*.16*sin(TIME*7.*max(.5,abs(speed)*3.)+own.y*3.-VERTEX.x*3.4)*smoothstep(.5,-.9,VERTEX.x);
	// Ellipse, with the heading taken from its tangent.
	vec2 at=vec2(cos(turn)*own.x,sin(turn)*own.x*.55);
	vec2 along=normalize(vec2(-sin(turn),cos(turn)*.55)*sign(speed));
	vec2 side=vec2(-along.y,along.x);
	at+=along*q.x+side*q.y;
	VERTEX=vec3(at.x,VERTEX.y,at.y);
	tone=.5+.5*sin(own.y*5.);
	VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	float back=1.-smoothstep(.02,.16,abs(body.y));
	vec3 c=mix(vec3(.42,.72,.82),vec3(.66,.90,.94),tone);
	c=mix(c,c*vec3(.45,.62,.72),back*.75);
	// Dark eye, pale cheek and a soft gill line.
	c*=1.-.35*(1.-smoothstep(.0,.03,abs(body.x-.2+body.y*body.y*2.)));
	c=mix(c,vec3(.04,.10,.15),1.-smoothstep(.026,.04,length(vec2(body.x-.36,abs(body.y)-.075))));
	ALBEDO=mix(c,c*vec3(.7,.85,1.),season_mix.w*.6);
	ALPHA=.8;
}
