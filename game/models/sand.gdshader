shader_type spatial;
render_mode cull_disabled;
global uniform vec4 season_mix;
varying vec3 world;
#include "res://models/surf.gdshaderinc"
#include "res://models/bend.gdshaderinc"
float hash(vec2 a) {
	vec3 q = fract(a.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float dab(vec2 a){
	vec2 i=floor(a), f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	vec2 p=world.xz;
	float drift=dab(p*.73);
	float wave=13.*p.y+drift*10.+sin(p.x*2.)+dab(p*3.);
	float ridges=sin(wave)*.5+.5;
	float grain=dab(p*86.);
	vec3 c=mix(vec3(.81,.472,.205),vec3(1.,.81,.465),drift*.55+grain*.23+.32*ridges);
	c*=1.-.44*smoothstep(.79,.95,dab(p*17.));
	float d=tide_distance(p);
	float edge=wash_edge(p,TIME);
	float wet=smoothstep(-1.65,-.75,d+.13*drift);
	c=mix(c,vec3(.52,.272,.125)*(.86+.23*grain),wet);
	c=mix(c,vec3(.92,.94,.97),season_mix.w*(1.-wet));
	c=mix(c,vec3(.13,.78,.69),smoothstep(-.04,.8,edge)*.66);
	c+=wet*.23*smoothstep(.75,.99,grain);
	c=mix(c,vec3(.94,1.,.96),lace(p,TIME,edge));
	ALBEDO=c;
	ROUGHNESS=mix(.96,.34,wet);
	NORMAL=normalize(NORMAL+vec3(.036*(grain-.5),.052*cos(wave),0.));
}