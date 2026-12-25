shader_type spatial;
render_mode cull_disabled;
uniform vec4 pigment : source_color;
global uniform vec4 season_mix;
global uniform vec4 weather_mix;
varying vec3 world_normal;
#include "res://models/bend.gdshaderinc"
void vertex(){
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float breeze=sin(TIME*(1.55+weather_mix.y*3.8)+p.z*1.2+p.x*.84);
	VERTEX.x+=(.028+.12*weather_mix.y)*breeze+.021*UV.y*sin(3.*TIME+p.z*3.4+p.x*2.1);
	VERTEX.y+=.012*UV.y*breeze;
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	float x=abs(2.*UV.x-1.);
	float y=UV.y;
	float aa=max(.015,fwidth(x));
	float mid=1.-smoothstep(.013,.045+aa,x);
	float d=abs(fract((y-.14*x)*4.3+.2)-.5);
	float rib=1.-smoothstep(.022,.051+fwidth(d),d);
	float clarity=1.-smoothstep(.08,.31,aa);
	float vein=clarity*max(mid,rib*(1.-x)*.75);
	float edge=smoothstep(.82,1.,x);
	float shade=.71+.41*smoothstep(.1,.86,y)+.078*edge-.29*vein;
	vec3 c=pigment.rgb;
	float pink=step(c.g,c.r)*step(c.g,c.b);
	vec3 autumn=mix(vec3(.55,.13,.022),vec3(.91,.53,.09),clamp((c.g-.11)*2.2,0.,1.));
	c=mix(c,c*vec3(.88,1.22,.82),season_mix.x*(1.-pink));
	c=mix(c,c*vec3(1.13,.87,.96),season_mix.x*pink);
	c=mix(c,autumn,season_mix.z);
	c=mix(c,c*vec3(.60,.73,.80),season_mix.w);
	float snow=season_mix.w*smoothstep(.08,.72,abs(normalize(world_normal).y)+.15*sin(UV.y*4.));
	ALBEDO=mix(c*shade*(1.-.21*weather_mix.x),vec3(.87,.94,1.)*(.89+.1*shade),snow);
	EMISSION=ALBEDO*.066;
	ROUGHNESS=mix(.86,.45,weather_mix.x*(1.-snow));
	SPECULAR=.21;
}





