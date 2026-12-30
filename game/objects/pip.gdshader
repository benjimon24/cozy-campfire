shader_type spatial;
// GLB vertex dyes are linear. Microtexture is evaluated in each pivot's
// local space so it travels with the feet, sleeves, head and tail.
uniform int finish = 0;
// Replaces the vertex dye when its alpha is above zero.
uniform vec4 redye : source_color = vec4(0.);
varying vec3 local;
// Curled wool strokes from art/felt_curls.py. Zero leaves the cloth plain.
uniform float felt = 0.;
uniform sampler2D curls : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 across;
float wool(vec3 p){
	vec3 side=abs(across);
	side=pow(side,vec3(4.));
	side/=side.x+side.y+side.z+.0001;
	// Two layers at different scales, so the tile never shows.
	float a=texture(curls,p.zy*1.75).r*side.x+texture(curls,p.xy*1.75).r*side.z+texture(curls,p.xz*1.75).r*side.y;
	return (a-.5)*2.;
}
#include "res://models/bend.gdshaderinc"
void vertex() { local = VERTEX; across = NORMAL;  VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
float speck(vec2 x) {
	vec3 v = fract(x.xyx * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z) - .5;
}
void fragment() {
	vec3 dye = mix(COLOR.rgb,redye.rgb,redye.a);
	vec2 cloth = local.xy + vec2(.63,.81)*local.z;
	float detail = 1. - smoothstep(.003,.012,length(fwidth(cloth)));
	float rim = pow(1. - clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float grain = speck(floor(cloth*175.));
	float weave = sin(cloth.x*606.)*sin(cloth.y*639.);
	float pattern = grain*.16;
	ROUGHNESS = .86;
	SPECULAR = .20;
	if (finish == 0) {
		vec2 comb = cloth + .008*sin(cloth.yx*36.);
		float fibre = speck(floor(comb*vec2(211.,83.)));
		pattern += .39*fibre;
		EMISSION = dye*(.075+.26*rim);
	} else if (finish == 1) {
		pattern += .14*weave;
		EMISSION = dye*(.05+.13*rim);
	} else if (finish == 2) {
		float loop = sin(cloth.y*448. + 1.8*abs(sin(cloth.x*225.)));
		pattern += loop*.115 + .08*weave;
		EMISSION = dye*(.04+.15*rim);
	} else if (finish == 3) {
		ROUGHNESS = .59+grain*.15*detail;
		SPECULAR = .32;
	} else if (finish == 4 || finish == 5) {
		pattern = 0.;
		ROUGHNESS = finish==4 ? .26 : .36;
		SPECULAR = .37;
		if (finish==4 && dye.r<.3) {
			float sparkle = smoothstep(.944,.997,dot(NORMAL,normalize(vec3(-.36,.47,.8))));
			EMISSION = vec3(.95,.86,.72)*sparkle + vec3(.095,.042,.017)*smoothstep(.1,.78,-NORMAL.y);
		}
		if (dye.r>.5) { EMISSION = dye*.25; }
	} else if (finish == 6) {
		EMISSION = dye*.76;
	} else if (finish == 7) {
		METALLIC = .4;
		ROUGHNESS = .38;
	}
	if (felt > 0.) {
		float strand = wool(local)*felt;
		// Light strokes lean warm and dark ones deepen the dye, as wool does.
		dye *= mix(vec3(1.),strand>0. ? vec3(1.62,1.55,1.48) : vec3(.42,.40,.46),abs(strand));
		pattern *= .6;
	}
	ALBEDO = dye*(1.+pattern*detail);
}


