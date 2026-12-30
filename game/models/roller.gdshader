shader_type spatial;
render_mode cull_disabled;
#include "res://models/bend.gdshaderinc"
// Swells die away east of this line. The default leaves every coast open.
uniform float lee=100000.;
varying float fade;
varying float froth;
varying float slope;
void vertex(){
	// A moving band per swell. UV.x traces the coast and UV.y crosses the crest.
	float a=UV.x*6.2831853;
	float k=1.+.036*sin(5.*a+59.)+.028*cos(8.*a)+.012*sin(13.*a);
	vec2 radius=vec2(17.,9.35);
	vec2 u=vec2(cos(a),-sin(a));
	vec2 edge=radius*k*u+vec2(59.,0.);
	float cycle=fract(TIME*.225+VERTEX.y+.036*sin(a*11.+TIME*.6));
	float chop=sin(139.*a+TIME*2.)+.48*cos(252.*a-TIME);
	float z=UV.y;
	float patchiness=.5+.5*sin(23.*a+2.*sin(13.*a+TIME)+TIME*1.1);
	float height=(.29+.71*patchiness)*smoothstep(.0,.28,cycle)*(1.-smoothstep(.83,1.,cycle));
	fade=1.-smoothstep(lee-4.,lee,edge.x+u.x*3.);
	height*=fade;
	float run=5.4-4.86*cycle+.054*chop+.13*sin(32.*a+TIME);
	vec2 p=edge+u*(run+z*.48);
	float curl=pow(max(0.,sin(3.14159*z)),1.48);
	slope=cos(z*3.14159)*height;
	VERTEX=vec3(p.x,-.642+height*curl*(.176+.026*chop),p.y);
	froth=(1.-smoothstep(.29,.51,abs(z-.39)+.104*chop))*height;
	VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	float bubble=sin(UV.x*3450.+TIME+sin(UV.y*12.))*cos(UV.y*28.+2.*sin(UV.x*1260.));
	float foam=smoothstep(.28,.82,froth+.38*bubble);
	ALBEDO=mix(vec3(.054,.55,.55)+.084*slope,vec3(.94,1.,.97),foam);
	ALPHA=clamp(.24+.68*froth+.32*foam,.15,1.)*fade;
	NORMAL=normalize(NORMAL+vec3(.076*bubble,.26*slope,0.));
	ROUGHNESS=.38;
}