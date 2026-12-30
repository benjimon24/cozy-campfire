shader_type spatial;
uniform vec4 dye : source_color;
uniform bool wool;
uniform bool painted_coat = false;
uniform bool fur = false;
varying vec3 local;
#include "res://models/bend.gdshaderinc"
void vertex(){
	local=VERTEX;
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
float fiber(vec2 v){
	vec3 h=fract(v.xyx*vec3(.153,.137,.097));
	h+=dot(h,h.yxz+25.81);
	return fract((h.x+h.y)*h.z);
}
void fragment(){
	vec2 weave=(local.xy+vec2(.58,.75)*local.z)*124.;
	float attenuation=1.-smoothstep(.62,2.5,length(fwidth(weave)));
	vec2 q=floor(weave);
	float fleck=(fiber(q)-.5)*attenuation;
	float thread=sin(weave.y*2.8)*sin(weave.x*3.1)*attenuation;
	vec2 comb=local.xy+vec2(.51,.77)*local.z;
	comb.x+=.011*sin(comb.y*32.+comb.x*11.)+.002*sin(comb.y*96.);
	vec2 hair=comb*vec2(176.,61.);
	float strand=(fiber(floor(hair))-.5)*(1.-smoothstep(.4,2.8,length(fwidth(hair))));
	float fine=sin(hair.x*6.283+fiber(floor(hair.yx))*4.)*.045*attenuation;
	float fuzz=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 pigment=painted_coat ? COLOR.rgb : dye.rgb;
	ALBEDO=pigment*(1.+.225*fleck+.06*thread+(fur?.32*strand+fine:0.));
	EMISSION=pigment*fuzz*(fur?.30:(wool?.24:.11));
	ROUGHNESS=.93;
	SPECULAR=.19;
}

