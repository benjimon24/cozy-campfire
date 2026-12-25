shader_type spatial;
render_mode cull_disabled;
uniform bool foam;
varying vec3 p;
#include "res://models/bend.gdshaderinc"
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(foam){
		VERTEX.y+=.067*sin(TIME*5.+p.x*13.+p.z*9.);
		VERTEX.z+=.053*cos(TIME*3.+p.x*9.);
	}else{
		VERTEX.z+=.031*sin(TIME*3.+p.x*11.+p.y*2.);
	}
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	float u=p.x+.032*sin(p.y*3.+TIME*3.+p.x*7.);
	float v=(p.z-p.y)-TIME*2.75;
	float streak=.5+.5*sin(21.*u+sin(12.*u)+.76*sin(4.*v+u*6.));
	float spray=smoothstep(.67,.99,streak)*(.55+.45*sin(7.*v+u*10.));
	float cap=smoothstep(1.26,1.7,p.y)+1.-smoothstep(-.52,.05,p.y);
	vec3 c=mix(vec3(.028,.46,.56),vec3(.48,.94,.93),streak*.73+.24*cap);
	ALBEDO=foam?vec3(.73,.99,1.):c+spray*.62;
	EMISSION=ALBEDO*.17;
	ROUGHNESS=.32;
}

