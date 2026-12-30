shader_type spatial;
render_mode cull_disabled;
// Loose felt fibres baked by art/pile.py. They share the light of the cloth
// below and vanish where a strand would be thinner than a pixel.
varying vec3 lie;
#include "res://models/bend.gdshaderinc"
void vertex(){
	lie=normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float away=length((VIEW_MATRIX*vec4(NODE_POSITION_WORLD,1.)).xyz);
	if(IN_SHADOW_PASS || away>10.5)VERTEX=vec3(0.);
	else VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	// Opposed corners can cancel to nothing. A zero length here would flash white.
	vec3 n=dot(lie,lie)>1e-8 ? normalize(lie) : VIEW;
	NORMAL=n;
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*vec3(1.,.88,.78)*(.05+.20*rim);
	ROUGHNESS=.92;
	SPECULAR=.12;
}
// The same soft felt response as pip_coat.gdshader, so a strand never reads
// as a dark crack against the fur it lies on.
void light(){
	float wrapped=max(0.,(dot(NORMAL,LIGHT)+.52)/1.52);
	float open=LIGHT_IS_DIRECTIONAL?mix(.30,1.,ATTENUATION):ATTENUATION;
	DIFFUSE_LIGHT+=LIGHT_COLOR*wrapped*open/PI;
}
