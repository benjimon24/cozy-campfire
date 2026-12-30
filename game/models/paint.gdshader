shader_type spatial;
uniform vec4 pigment : source_color;
uniform int finish = 0;
uniform bool foliage = false;
// Room inside a model that snow cannot reach: half width, height, front.
uniform vec3 shelter = vec3(0.);
global uniform vec4 season_mix;
global uniform vec4 weather_mix;
varying vec3 p;
varying vec3 n;
varying vec3 place;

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
#include "res://models/bend.gdshaderinc"
#include "res://terrain/stitch.gdshaderinc"
void vertex(){
	place=VERTEX;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	if(finish==4){
		VERTEX.x+=(.028+.095*weather_mix.y)*sin(TIME*(1.55+weather_mix.y*3.8)+p.z*1.2+p.x*.84)*smoothstep(.04,1.8,p.y);
	}
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
// Village timber: fine dark splits along the grain and a few knots.
float weathered(float value,vec2 cut){
	float split=dab(vec2(cut.x*2.6+dab(cut*3.)*1.5,cut.y*46.));
	float knot=dab(cut*vec2(3.1,7.)+21.);
	return value*(1.-.42*smoothstep(.70,.86,split))*(1.-.34*smoothstep(.86,.95,knot))*1.08;
}
void fragment(){
	vec2 uv=p.xz+vec2(.67,.91)*p.y;
	float grain=dab(uv*85.)-.5;
	float wash=dab(uv*2.4)-.5;
	float strokes=dab(uv*vec2(19.,38.)+wash*2.)-.5;
	vec3 c=pigment.rgb;
	float value=1.+.2*wash+.16*strokes+.16*grain;
	if(finish==6){
		vec2 sand_uv=p.xz+vec2(.41,1.)*p.y;
		value+=.39*(dab(sand_uv*94.)-.5)+.21*(dab(sand_uv*28.)-.5);
		value-=.18*smoothstep(.71,.94,dab(sand_uv*36.));
	}else if(finish==1 || finish==19 || finish==25){
		vec2 cut=abs(n.y)>.55?p.xz:vec2(p.x+p.z,p.y);
		// Bridge planks lie across the walk, so their grain runs along z.
		if(finish==25)cut=abs(n.y)>.4?p.zx:vec2(p.z,p.y+p.x);
		float ring=cut.y*65.+4.*dab(cut*vec2(1.9,4.3))+sin(cut.x*4.);
		value+=.11*sin(ring)+.085*sin(ring*2.3)+.24*(dab(cut*vec2(3.,44.))-.5);
		c*=vec3(1.,.94,.86);
		if(finish!=1)value=weathered(value,cut);
	}else if(finish==2){
		float moss=dab(uv*.88)+.36*wash+.19*strokes;
		c=mix(vec3(.16,.346,.06),vec3(.45,.611,.105),smoothstep(.04,.99,moss));
		value+=.14*strokes+.14*grain;
	}else if(finish==3){
		value+=.47*wash+.24*grain+.2*strokes;
		c*=vec3(.87,.92,1.)*mix(.59,1.,smoothstep(-.61,-.22,p.y));
	}else if(finish==4){
		value+=.27*wash+.20*strokes;
	}else if(finish==7){
		// Felt. Short fibres lie in two directions over a soft mottle.
		float lie=dab(uv*vec2(140.,26.)+wash*3.)-.5;
		float cross_lie=dab(uv*vec2(31.,125.)-wash*2.)-.5;
		value=1.+.22*wash+.2*lie+.2*cross_lie+.08*grain;
	}else if(finish==17){
		// Dressed stone: short curved chisel marks over a mineral mottle.
		vec2 face=abs(n.y)>.6?p.xz:vec2(p.x-p.z,p.y);
		vec2 swirl=face+.03*vec2(dab(face*17.),dab(face*15.+9.));
		float chisel=dab(swirl*vec2(24.,66.));
		float pit=dab(face*92.);
		float relief=chisel*.7+pit*.3;
		value=.88+.30*wash+.24*(relief-.5)+.16*(dab(face*6.)-.5);
		c*=mix(vec3(1.),vec3(.92,.94,1.07),dab(face*3.1+4.));
		vec3 sx=dFdx(VERTEX),sy=dFdy(VERTEX);
		vec3 r1=cross(sy,NORMAL),r2=cross(NORMAL,sx);
		float det=dot(sx,r1);
		float high=.005*(1.-smoothstep(.006,.02,length(sx)+length(sy)));
		NORMAL=normalize(max(abs(det),1e-12)*NORMAL-sign(det)*(dFdx(relief)*r1+dFdy(relief)*r2)*high);
	}else if(finish==18){
		// Pressed cork: pale and dark crumbs packed at two sizes.
		vec2 face=vec2(p.x+p.z,p.y);
		float crumb=dab(face*vec2(96.,108.)+dab(face*34.)*2.);
		float fleck=dab(face*vec2(170.,150.)+7.);
		value=.93+.5*(crumb-.5)+.12*wash;
		c=mix(c,c*vec3(.42,.33,.26),smoothstep(.62,.8,fleck)*.85);
		c=mix(c,vec3(.80,.52,.26),smoothstep(.66,.84,crumb)*.4);
	}else if(finish==21){
		// Glazed crust: golden on raised faces, deep brown in the folds.
		float lit=smoothstep(-.5,.9,normalize(n).y*.6+normalize(n).z*.6);
		c=mix(c*vec3(.62,.46,.36),c*vec3(1.22,1.25,1.2),lit);
		value=1.+.14*wash+.16*strokes+.06*grain;
	}else if(finish==23){
		// River boulder: grey violet and tan mottle with rust flecks, moss on top.
		vec3 facing=abs(normalize(n));
		vec2 face=facing.y>.7?p.xz:facing.x>facing.z?p.zy:p.xy;
		float broad=dab(vec2(p.x+.6*p.z,p.y+.7*p.z)*2.1+3.);
		c=mix(c*vec3(1.05,.97,.89),c*vec3(.93,.95,1.02),smoothstep(.25,.75,broad));
		float pit=dab(face*64.);
		value=.94+.42*(dab(face*6.5)-.5)+.26*(dab(face*19.)-.5)+.22*(pit-.5);
		// Pits and shallow chips catch the light. Fade them before they shimmer.
		float relief=dab(face*11.)*.55+dab(face*27.+5.)*.3+pit*.15;
		vec3 sx=dFdx(VERTEX),sy=dFdy(VERTEX);
		vec3 r1=cross(sy,NORMAL),r2=cross(NORMAL,sx);
		float det=dot(sx,r1);
		float high=.022*(1.-smoothstep(.008,.03,length(sx)+length(sy)));
		NORMAL=normalize(max(abs(det),1e-12)*NORMAL-sign(det)*(dFdx(relief)*r1+dFdy(relief)*r2)*high);
		c=mix(c,vec3(.36,.19,.10),.28*smoothstep(.74,.9,dab(face*17.+31.)));
		value*=mix(.42,1.08,COLOR.r)*mix(.86,1.22,smoothstep(.2,.9,normalize(n).y));
		float moss=smoothstep(.64,.92,normalize(n).y*.62+.55*dab(p.xz*3.3+17.)+.12*strokes)*smoothstep(-.30,-.02,p.y);
		c=mix(c,vec3(.24,.33,.045)*(.8+.5*dab(p.xz*31.)),moss*.8*smoothstep(.42,.72,dab(p.xz*1.7+5.)));
		// Splashed stone is darker just above the water.
		value*=mix(.72,1.,smoothstep(-.60,-.44,p.y+.07*(dab(vec2(p.x+p.z,TIME*.15)*3.)-.5)));
	}else if(finish==16){
		// Cast bronze: brushed strokes, darker underneath and rubbed bright on top.
		float brush=dab(uv*vec2(61.,88.))-.5;
		value=(.42+.78*smoothstep(-.6,1.0,n.y+.3*n.x))*(1.+.12*brush+.12*wash)*COLOR.r*1.15;
	}else if(finish==15){
		// Thick boiled wool: knotted lumps under short crossing fibres.
		float lumps=dab(uv*vec2(38.,30.)+wash*2.);
		float knots=dab(uv*vec2(83.,71.)-wash*3.);
		float lie=dab(uv*vec2(190.,42.)+lumps*2.)-.5;
		float cross_lie=dab(uv*vec2(47.,170.)-lumps*2.)-.5;
		float loft=lumps*.6+knots*.4;
		value=.80+.38*loft+.12*wash+.2*lie+.2*cross_lie;
		// Raise the knots so sunlight catches them. Fade before they shimmer.
		vec3 sx=dFdx(VERTEX),sy=dFdy(VERTEX);
		vec3 r1=cross(sy,NORMAL),r2=cross(NORMAL,sx);
		float det=dot(sx,r1);
		float high=.016*(1.-smoothstep(.006,.02,length(sx)+length(sy)));
		vec3 slope=sign(det)*(dFdx(loft)*r1+dFdy(loft)*r2)*high;
		NORMAL=normalize(max(abs(det),1e-12)*NORMAL-slope);
	}else if(finish==8){
		// Fruit. The blush is painted on the vertices.
		c=COLOR.rgb;
		value=1.+.08*wash+.07*grain;
	}else if(finish==9 || finish==20){
		// Upright timber.
		float across=p.x*.8+p.z;
		float ring=across*75.+3.*dab(vec2(across*4.,p.y*2.3));
		value=1.+.2*wash+.12*sin(ring)+.09*sin(ring*2.3)+.3*(dab(vec2(across*44.,p.y*3.))-.5);
		c*=vec3(1.,.94,.86);
		if(finish==20)value=weathered(value,vec2(p.y,across));
	}else if(finish==10){
		value=1.+.1*wash+.05*grain;
	}else if(finish==12){
		// Hand-laid plaster: broad warm mottling and shallow trowel marks.
		float trowel=dab(uv*vec2(5.,9.)+wash*2.)-.5;
		value=1.+.16*wash+.13*trowel+.1*strokes+.07*grain;
	}
	float green=smoothstep(.015,.13,c.g-max(c.r,c.b));
	float plant=max(float(foliage),green*float(finish==4));
	float roof=step(.13,pigment.r-pigment.g)*step(.05,pigment.g-pigment.b)*smoothstep(2.45,3.1,p.y);
	vec3 spring=c*vec3(.88,1.24,.86);
	vec3 autumn=mix(vec3(.45,.16,.032),vec3(.89,.52,.09),clamp(wash+.5,0.,1.));
	if(finish==2){autumn=mix(vec3(.36,.37,.09),vec3(.63,.48,.13),clamp(wash+.5,0.,1.));}
	vec3 winter=c*vec3(.63,.76,.81);
	c=mix(c,spring,plant*season_mix.x);
	c=mix(c,autumn,plant*season_mix.z);
	c=mix(c,winter,plant*season_mix.w);
	float aa=clamp(.5*max(length(dFdx(p)),length(dFdy(p))),.002,.09);
	if(finish==2 && UV.y>0.5){
		c=stitch(c,UV.y-1.,UV.x,aa);
	}
	float cover=smoothstep(.28,.79,normalize(n).y+.18*wash+.12*strokes)*smoothstep(-.57,-.17,p.y);
	cover=max(cover,roof*smoothstep(.02,.54,normalize(n).y));
	bool indoors=abs(place.x)<shelter.x && place.y<shelter.y && place.z<shelter.z;
	float snow=season_mix.w*cover*(1.-float(finish==5 || indoors));
	vec3 painted=c*value*(1.-.21*weather_mix.x);
	ALBEDO=mix(painted,vec3(.88,.94,1.)*(.95+.11*grain),snow); if(finish==5){EMISSION=vec3(1.96,.68,.095);}
	// Village windows glow amber without washing out their bars.
	if(finish==11){ALBEDO=vec3(.42,.17,.03);float lamp=dab(vec2(p.x+p.z,p.y)*vec2(3.4,2.9));EMISSION=mix(vec3(.48,.10,.0),vec3(1.15,.31,.012),lamp*lamp*1.2);}
	// Lantern Lane windows are brighter: yellow light with a paler heart.
	if(finish==22){ALBEDO=vec3(.5,.3,.06);float lamp=dab(vec2(p.x+p.z,p.y)*vec2(2.6,2.2));EMISSION=mix(vec3(1.1,.46,.03),vec3(1.6,.86,.17),lamp);}
	// Light bounced off the lawn and paving warms shaded plaster, cloth and goods.
	if(finish==12 || finish==7 || finish==8 || finish==15 || finish==17 || finish==18 || finish==19 || finish==20 || finish==21 || finish==25){EMISSION=painted*vec3(.17,.115,.06)*(1.-snow);}
	if(finish==10){EMISSION=painted*vec3(.3,.17,.05)*(1.-snow);}
	if(finish==23){EMISSION=painted*vec3(.17,.14,.12)*(1.-snow);}
	ROUGHNESS=mix(.87,.37,weather_mix.x*(1.-snow));
	SPECULAR=.23;
	if(finish==10){ROUGHNESS=.5;SPECULAR=.42;}
	if(finish==21){ROUGHNESS=.42;SPECULAR=.4;}
	if(finish==26){
		// Polished copper: a bright band of sky above, warm lawn below.
		vec3 bounce=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,normalize(NORMAL)),0.)).xyz;
		float sky=smoothstep(-.15,.55,bounce.y)*(1.-.55*smoothstep(.6,1.,bounce.y));
		float worn=(1.+.10*wash)*mix(.5,1.,COLOR.r);
		ALBEDO=mix(c,vec3(.78,.30,.17),.28)*(.50+.55*sky)*worn;
		EMISSION=vec3(.27,.052,.013)*(.12+1.1*sky)*worn*(1.-snow);
		// Metal tints what it reflects, so blue sky does not turn it pink.
		ROUGHNESS=.32;METALLIC=.85;
	}
	if(finish==16){ROUGHNESS=.44;SPECULAR=.6;METALLIC=.12;EMISSION=painted*vec3(.34,.17,.03)*(1.-snow);}
}