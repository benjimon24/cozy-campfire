shader_type spatial;
global uniform vec4 season_mix;
global uniform vec4 weather_mix;
uniform vec4 swimmer;
uniform vec2 paddle;
uniform float rise;
// Riverbend shoreline as centre and half size. Zero leaves it out.
uniform vec4 village=vec4(0.);
varying vec3 world;
#include "res://models/bend.gdshaderinc"
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
// Match the harmonic shoreline in art/build.py.
float bank(vec2 p, float x, vec2 radii){
	vec2 d=(p-vec2(x,0.))/radii;
	float a=atan(d.y,d.x);
	return (length(d)-1.-.036*sin(5.*a+x)-.028*cos(8.*a)-.012*sin(13.*a))*radii.x;
}
#include "res://models/surf.gdshaderinc"
void fragment(){
	vec2 p=world.xz;
	float t=TIME;
	vec2 flow=p*.83+vec2(.18,-.12)*t;
	float swell=sin(flow.y*2.+sin(flow.x*1.8))+cos(flow.x*2.6+flow.y*.87+t*.55);
	vec2 caustic_uv=p*5.+vec2(sin(flow.y*3.+t),cos(flow.x*2.-t*.5));
	float caustic=abs(sin(caustic_uv.x)+cos(caustic_uv.y)+.45*sin(dot(caustic_uv,vec2(1.6,.8))+t));
	float net=1.-smoothstep(.02,.24,caustic);
	float coast=min(bank(vec2(p.x,-p.y),-4.,vec2(6.6,7.3)),bank(vec2(p.x,-p.y),13.2,vec2(7.9,7.4)));
	coast=min(coast,bank(vec2(p.x,-p.y),29.4,vec2(8.6,7.6)));
	coast=min(coast,bank(vec2(p.x,-p.y),59.,vec2(17.,9.35))+.016*sin(1.7*TIME+p.x*.86));
	float a=sin(5.*p.y-1.8*t+sin(p.x*3.+t))+sin(p.x*4.2+p.y*8.-2.*t);
	float b=cos(17.*p.y-2.3*t+2.*sin(p.x*5.+t*.6));
	float d=coast+.043*a+.026*b;
	float ripple=.5+.5*sin(14.*d-2.*t+sin(p.x*6.));
	float fizz=(1.-smoothstep(.35,1.18,d))*smoothstep(.76,.98,ripple);
	float pool=length((p-vec2(3.88,-6.43))*vec2(.53,1.));
	float rings=(1.-smoothstep(.55,2.35,pool))*smoothstep(.6,1.,sin(14.*pool-5.*t+a));
	float glint=smoothstep(2.12,2.94,a+b);
	float shallow=1.-smoothstep(.16,3.5,d+.18*sin(p.y*2.+p.x+t*.41));
	vec3 sea=mix(vec3(.011,.265,.37),vec3(.04,.69,.61),shallow);
	sea+=.014*a+.005*b+.019*swell+.073*net*shallow;
	float froth=max(max(fizz*.74,rings),1.-smoothstep(.26,.54,d));
	if(p.x>37.){
		float shore=tide_distance(p);
		float crest=abs(fract((shore+.068*a+.043*b)*.44+t*.26)-.5);
		float breaker=(1.-smoothstep(.016,.087,crest))*(1.-smoothstep(1.2,5.,shore));
		float cove=smoothstep(37.,42.,p.x);
		froth=mix(froth,max(lace(p,t,wash_edge(p,t)),breaker*(.42+.14*b)),cove);
		vec3 lagoon=mix(vec3(.22,.79,.63),vec3(.022,.49,.54),smoothstep(.2,3.6,shore));
		lagoon=mix(lagoon,vec3(.012,.205,.36),smoothstep(3.,12.,shore));
		sea=mix(sea,lagoon+.018*a+.007*b+.024*swell+.064*breaker+.115*net*(1.-smoothstep(.7,5.,shore)),cove);
	}
	float lee=0.;
	if(village.z>0.){
		// Same outline as game/riverbend/district.gd.
		vec2 u=p-village.xy;
		float turn=atan(u.y,u.x);
		vec2 ray=abs(vec2(cos(turn),sin(turn)))/village.zw;
		float edge=pow(pow(ray.x,6.)+pow(ray.y,6.),-1./6.)*(1.+.011*sin(7.*turn+.4)+.008*cos(11.*turn));
		float away=length(u)-edge;
		lee=1.-smoothstep(2.2,7.,away+.2*a);
		// Clear green shallows, darker right under the bank, with slow ripples along it.
		sea=mix(sea,mix(vec3(.003,.10,.155),vec3(.004,.205,.30),smoothstep(.1,2.2,away))+.012*a+.016*swell+.012*net,lee*.96);
		float crest=abs(fract(away*1.15-t*.10+.07*a+.05*swell)-.5);
		float broken=smoothstep(1.0,1.6,sin(p.x*1.9+t*.3)+sin(p.y*2.3-t*.2)+.5*b);
		froth=max(froth*(1.-lee*.6),(1.-smoothstep(.02,.055,crest))*broken*smoothstep(.7,1.1,away)*(1.-smoothstep(1.8,3.2,away))*.6);
	}
	if(swimmer.z>0.0 || swimmer.w>0.0){
		vec2 offset=p-swimmer.xy;
		float radius=length(offset);
		float speed=length(paddle);
		float aft=-dot(offset,paddle/max(.01,speed));
		float wake=length(offset+paddle*.115)+.035*a;
		float wave=sin(18.*wake-t*6.);
		float crest=smoothstep(.72,.995,wave)*(1.-smoothstep(.47,1.35,wake));
		float trail=(1.-smoothstep(.024,.095,abs(radius-.49-.44*max(0.,aft)-.034*b)))*(1.-smoothstep(.18,1.4,radius));
		float splash=swimmer.w*(1.-smoothstep(.019,.092,abs(radius-1.48*(1.-swimmer.w)-.04*a)));
		froth=max(froth,max(splash,swimmer.z*(.63*crest+.91*trail)));
		sea+=.052*wave*(1.-smoothstep(.26,1.3,wake));
	}
	sea=mix(sea,sea*vec3(.68,.86,1.1),season_mix.w*.8);
	float rain_ripple=sin(length(fract(p*2.6)-.5)*62.-TIME*12.);
	froth=max(froth,weather_mix.x*.27*smoothstep(.88,1.,rain_ripple));
	ALBEDO=mix(sea,vec3(.73,1.,.97),froth)+glint*.51*(1.-.8*lee);
	vec3 sight=normalize(world-CAMERA_POSITION_WORLD);
	float shimmer=1.-smoothstep(.01,.135,abs(sight.x-.339+.034*b));
	EMISSION=rise*vec3(1.,.69,.32)*shimmer*(.042+.85*smoothstep(1.72,2.94,a+b));
	ROUGHNESS=mix(.28+.16*rise,.55,lee);
	SPECULAR=.5-.28*rise;
	NORMAL=normalize(NORMAL+vec3(.061*b+.027*swell,.048*a,0.));
}









