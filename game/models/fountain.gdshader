shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_back;
// Fountain pool and jets. Ripples spread from the four places where jets land.
uniform bool jet=false;
global uniform vec4 weather_mix;
varying vec3 q;
#include "res://models/bend.gdshaderinc"
float hash(vec2 a){vec3 v=fract(a.xyx*vec3(.1031,.103,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float noise(vec2 a){
	vec2 i=floor(a),f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	q=VERTEX;
	if(jet){
		float along=length(q.xz)-q.y*.7;
		VERTEX+=NORMAL*.012*sin(along*24.-TIME*11.);
	}else VERTEX.y+=.004*sin(q.x*9.+TIME*2.1)+.004*sin(q.z*11.-TIME*1.7);
	VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	vec3 c;
	float shine=0.;
	float clear=.95;
	if(jet){
		float along=length(q.xz)*.7-q.y;
		float turn=atan(q.x,q.z)*7.;
		float streak=noise(vec2(turn*5.,along*5.-TIME*4.6));
		float bead=noise(vec2(turn*9.+4.,along*11.-TIME*6.5));
		c=mix(vec3(.035,.34,.66),vec3(.22,.66,.90),streak);
		float white=smoothstep(.62,.72,bead)+smoothstep(.74,.8,streak);
		white+=smoothstep(.72,.60,q.y)*.7;
		float rim=1.-abs(dot(NORMAL,VIEW));
		white+=.35*smoothstep(.6,.95,rim);
		c=mix(c,vec3(.93,.98,1.),clamp(white,0.,1.));
		clear=.93;
		shine=.16;
	}else{
		float r=length(q.xz);
		// Jets sit at 20 degrees and every quarter turn after it.
		vec2 turned=mat2(vec2(cos(.4363),-sin(.4363)),vec2(sin(.4363),cos(.4363)))*q.xz;
		vec2 d=abs(turned)-vec2(.842);
		float reach=length(d)+.018*(noise(q.xz*9.+TIME*.8)-.5);
		c=mix(vec3(.003,.085,.21),vec3(.012,.20,.36),noise(q.xz*3.2+vec2(TIME*.16,-TIME*.11)));
		c=mix(c,vec3(.02,.27,.42),smoothstep(1.05,1.46,r)*.6);
		float phase=fract(reach*4.6-TIME*.62);
		float wave=smoothstep(.0,.10,phase)*(1.-smoothstep(.17,.30,phase));
		float foam=wave*(1.-smoothstep(.26,.48,reach))*.95;
		foam=max(foam,1.-smoothstep(.075,.125,reach));
		foam=max(foam,(1.-smoothstep(.0,.035,abs(r-.655+.02*(noise(q.xz*8.-TIME*.5)-.5))))*.75);
		foam=max(foam,smoothstep(1.41,1.45,r)*.35);
		foam=max(foam,.4*smoothstep(.86,.90,noise(q.xz*vec2(5.,14.)+vec2(TIME*.35,0.))));
		c=mix(c,vec3(.86,.96,1.),foam);
		shine=.05;
	}
	c*=1.-.18*weather_mix.x;
	ALBEDO=c;
	EMISSION=c*shine;
	ALPHA=clear;
	ROUGHNESS=.22;
	SPECULAR=.5;
}
