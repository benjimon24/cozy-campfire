shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// White line where a stone meets the water, with one broken ripple outside it.
// Red runs from 0 at the stone to 1 at the outer edge.
global uniform vec4 weather_mix;
varying vec3 p;
#include "res://models/bend.gdshaderinc"
float hash(vec2 a){vec3 v=fract(a.xyx*vec3(.1031,.103,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float noise(vec2 a){
	vec2 i=floor(a),f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	float e=COLOR.r;
	float wobble=noise(p.xz*5.+vec2(TIME*.35,-TIME*.22))-.5;
	float swell=.05*sin(TIME*1.3+p.x*1.7+p.z*1.1);
	float line=1.-smoothstep(.055,.11,e+.16*wobble-swell);
	float at=.56+.12*sin(TIME*.7+p.x*2.3-p.z*1.9)+.26*wobble;
	float ripple=(1.-smoothstep(.025,.065,abs(e-at)))*smoothstep(.54,.66,noise(p.xz*2.6+9.+TIME*.12));
	ripple*=1.-smoothstep(.8,.98,e);
	ALBEDO=vec3(.90,.98,.97)*(1.-.16*weather_mix.x);
	EMISSION=vec3(.05,.10,.13);
	ALPHA=max(line*.95,ripple*.8);
	ROUGHNESS=.7;
}
