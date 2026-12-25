shader_type spatial;

// Only Pip's head. The face is UV painted. The trim uses solid dyes with
// 3-D noise so neither the underside of the muzzle nor the ears stretch.
uniform sampler2D coat_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool mantle = false;
varying vec3 local;


#include "res://models/bend.gdshaderinc"
void vertex() {
	local = VERTEX;

 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
float loft(vec3 p) {
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 a=dot(i,vec3(1.,57.,113.))+vec4(0.,1.,57.,58.);
	vec4 b=fract(sin(a)*43758.5453);
	vec4 c=fract(sin(a+113.)*43758.5453);
	vec4 q=mix(b,c,f.z);
	return mix(mix(q.x,q.y,f.x),mix(q.z,q.w,f.x),f.y)-.5;
}

void fragment() {
	vec3 fur=COLOR.rgb;
	float scale=length(fwidth(local));
	float detail=1.-smoothstep(.003,.016,scale);
	float grazing=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	if (mantle) {
		fur=texture(coat_map,UV).rgb;
	} else {
		vec3 tuft=local*vec3(65.,103.,87.);
		tuft.y+=.62*sin(local.x*28.+local.y*14.);
		float fibre=loft(tuft*2.4)*.42+loft(tuft)*.29+loft(tuft*.4)*.15;
		fur*=1.+fibre*detail;
	}
	float sheen=.04+.24*grazing;
	ALBEDO=fur;
	EMISSION=fur*vec3(1.,.82,.69)*sheen;
	ROUGHNESS=.91;
	SPECULAR=.15;
}

void light() {
	// Broad diffuse response of a felt surface. Keep cast shadows, soften
	// their edge across the convex cheeks and let warm light reach the chin.
	float nl=dot(NORMAL,LIGHT);
	float wrapped=max(0.,(nl+.46)/1.46);
	float occlusion=mix(.22,1.,ATTENUATION);
	if (!LIGHT_IS_DIRECTIONAL) {occlusion=ATTENUATION;}
	DIFFUSE_LIGHT += LIGHT_COLOR*wrapped*occlusion/PI;
}

