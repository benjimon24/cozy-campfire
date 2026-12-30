shader_type spatial;
render_mode cull_disabled;
#include "res://models/bend.gdshaderinc"
global uniform vec4 season_mix;
global uniform vec4 weather_mix;
uniform sampler2D paint : filter_nearest,repeat_disable;
uniform vec3 tint=vec3(1.);
uniform int mode=0;
varying vec3 p;
float hash(vec2 a){return fract(sin(dot(mod(a,100.),vec2(41.3,289.1)))*4375.17);}
// The same random lattice, baked by tests/noise_bake.gd. One filtered read
// replaces four sines per call, and the ground calls this many times a pixel.
global uniform sampler2D ground_noise : filter_linear,repeat_enable;
float noise(vec2 v){
 vec2 i=floor(v), f=smoothstep(vec2(0.),vec2(1.),fract(v));
 return textureLod(ground_noise,(mod(i,100.)+f+.5)*.01,0.).r;
}
#include "res://terrain/stitch.gdshaderinc"
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
 vec2 v=p.xz-vec2(32.,-19.);
 vec2 q=v+p.y*vec2(.37,1.);
 float grain=noise(q*85.)-.5;
 float patch=noise(q*3.)-.5;
 vec3 c=tint;
 bool turf=false;
 float snow=season_mix.w;
 if(mode==0 || mode==3){
  float ink=texture(paint,(v+vec2(10,8))/vec2(20,16)).r;
  int k=(mode==3 && UV.x>.5)?int(round(UV.x)):int(round(ink*255.));
  float dist=abs(v.x-clamp((v.y-4.6)*.79-5.,-5.,-2.));
  if(v.y<0.)dist=length(v-vec2(-5.,0.))*.65;
  float spur=abs(v.y-(5.84-.054*(v.x-1.)*(v.x-1.)));
  if(v.x> -3.4 && v.x<6.2 && v.y>3.94)dist=min(dist,spur*1.24);
  if(k==0)k=(dist+patch*.24<1.36)?3:1;
  if(k==26){
   vec2 stone=p.xz;
   c=mix(vec3(.31,.209,.153),vec3(.65,.485,.304),UV.y);
   c=mix(c,vec3(.34,.287,.263),smoothstep(.56,.89,noise(stone*3.2))*.8);
   c*=.83+.32*noise(stone*17.)+.19*(noise(stone*63.)-.5);
  }else if(k==24){
   float ring=length(UV2+vec2(.018,-.013))*426.+noise(UV2*34.)*3.;
   c=vec3(.70,.387,.155)*(.87+.25*sin(ring)+.12*sin(.47*ring));
  }else if(k==28){
   // Pavers. Dye picks peach, cream, mauve or pink. Fixed tones sit above 1.
   float t=UV.y;
   c=t<.33?vec3(.71,.29,.215):t<.46?vec3(.76,.42,.32):t<.76?vec3(.40,.235,.30):vec3(.63,.285,.275);
   c*=.90+.2*fract(t*37.);
   if(t>1.35)c=vec3(.235,.125,.105);
   else if(t>1.25)c=vec3(.31,.215,.10);
   else if(t>1.15)c=vec3(.59,.25,.19);
   else if(t>1.)c=vec3(.80,.53,.365);
   c*=.78+.34*noise(p.xz*7.)+.1*smoothstep(.72,.86,noise(p.xz*26.))-.13*smoothstep(.74,.86,noise(p.xz*41.+3.))+.16*(noise(p.xz*vec2(31.,47.))-.5)+.1*(noise(p.xz*90.)-.5);
  }else if(k==25){
   c=vec3(.43,.40,.35);
  }else if(k==22 || k==23 || k==27){
   vec2 wood=UV2;
   if(k==27)wood=vec2(p.x+p.z,p.y);
   if(k==23)wood.y=p.x*.74+p.z;
   float knot=length((wood-vec2(.66-UV.y*1.3,.08+.105*UV.y))*vec2(.41,1.));
   float lines=wood.y*134.+noise(wood*vec2(3.,9.))*5.+sin(wood.x*7.+UV.y*11.)*.78+4.*exp(-knot*14.);
   c=mix(vec3(.225,.068,.016),vec3(.57,.235,.064),UV.y);
   if(k==23)c*=.75;
   c*=.91+.143*sin(lines)+.084*sin(2.3*lines)+.38*(noise(wood*vec2(4.,77.))-.5);
   // A few long dark checks along the grain.
   c*=1.-.5*smoothstep(.70,.86,noise(wood*vec2(2.3,31.)+UV.y*40.));
   if(k==22)c*=(.48+.52*smoothstep(.008,.049,knot))*(.96+.14*sin(knot*244.)*exp(-knot*17.));
   if(k==27){
    float row=fract(p.y*5.);
    c=vec3(.40,.155,.045)*(.82+.18*sin(lines)+.28*hash(vec2(floor(p.y*5.),0.))+.42*(noise(wood*vec2(3.,58.))-.5));
    c*=.47+.53*smoothstep(.0,.065,min(row,1.-row));
    // Warm light bounced from the lawn keeps shaded timber from turning grey.
    EMISSION=c*vec3(.34,.17,.06);
   }
  }else if(k>=17){
   // Soft pile and petals scatter light through their thin backs.
   vec3 skyward=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
   NORMAL=normalize(NORMAL+skyward*(k==17?1.44:.46));
   float tip=UV2.x;
   vec3 leaf=mix(vec3(.04,.126,.012),vec3(.238,.422,.043),UV.y);
   if(k==17)leaf=mix(vec3(.165,.288,.019),vec3(.41,.563,.088),UV.y);
   c=mix(leaf,vec3(.64,.32,.038),season_mix.z*.7)*(.72+.59*tip);
   if(k>=19){
    if(snow>.72)discard;
    vec3 petal=k==19?vec3(1.18,1.11,.84):k==20?vec3(1.15,.53,.014):vec3(.98,.335,.008);
    c=mix(petal*(.68+.45*tip),leaf,season_mix.w);
   }
  }else if(k==9){
   float edge=fract((p.y+.01)/1.5);
   vec3 moss=mix(vec3(.095,.183,.023),vec3(.28,.41,.047),noise(q*6.));
   moss=mix(moss,vec3(.48,.27,.05),season_mix.z*.72);
   c=mix(vec3(.127,.099,.058),moss,smoothstep(.794,.867,edge+.068*patch));
  }else if(k==10){
   c=mix(vec3(.235,.165,.122),vec3(.58,.419,.267),UV.y);
   c=mix(c,vec3(.32,.275,.257),.58*smoothstep(.38,.73,noise(q*1.8)));
   vec2 rock=vec2(p.x-p.z*.71,p.y+.23*p.z);
   c*=.79+.27*noise(rock*17.)+.23*patch+.16*(noise(rock*56.)-.5);
   float lichen=smoothstep(.69,.84,noise(rock*3.6)+.22*grain+.16*(noise(rock*28.)-.5));
   c=mix(c,vec3(.16,.204,.042),lichen*.76);
  }else if(k==16){
   c=mix(vec3(.137,.275,.035),vec3(.36,.465,.061),noise(q*4.));
   c=mix(c,vec3(.58,.31,.057),season_mix.z*.72);
   c*=.86+.29*noise(q*33.);
  }else if(k>=11){
   c=mix(vec3(.058,.148,.015),vec3(.28,.425,.036),UV.y);
   if(k==11)c*=.85+.52*grain;
   c=mix(c,vec3(.43,.21,.034),season_mix.z*.55);
   if(k>=13)c=mix(k==13?vec3(1.,.91,.70):vec3(1.,.46,.018),c,season_mix.w);
  }else if(k==7){
   // Offset each stone course, with uneven shoulders and moss below the sod.
   vec2 wall=vec2(p.x+p.z,p.y);
   vec2 stone=wall*vec2(1.39,2.);
   stone+=vec2(.36,.29)*(vec2(noise(p.xz*2.7+p.y),noise(p.xz*1.8-p.y))-.5);
   stone.x+=.47*mod(floor(stone.y),2.);
   vec2 d=fract(stone)-.5;
   float edge=length(max(abs(d)-vec2(.21,.18),vec2(0.))*vec2(1.1,1.));
   float stone_id=hash(floor(stone));
   c=mix(vec3(.21,.158,.126),vec3(.54,.40,.292),stone_id);
   c*=1.+.32*d.y-.13*d.x+.34*(noise(wall*8.)-.5);
   float bevel=smoothstep(.18,.34,edge);
   c*=1.+bevel*(d.y-.42);
   c=mix(c,vec3(.089,.061,.038),smoothstep(.29,.34,edge));
   float cap=p.y-floor((p.y+.01)/1.5)*1.5;
   float moss=smoothstep(1.14,1.4,cap+.18*(noise(p.xz*4.)-.5));
   vec3 sod=mix(vec3(.12,.247,.029),vec3(.32,.46,.055),noise(p.xz*3.));
   sod=mix(sod,vec3(.48,.27,.05),season_mix.z*.72);
   c=mix(c,sod*(.57+.45*smoothstep(1.29,1.49,cap)),moss);
  }else if(k==8){c=vec3(.31,.15,.045)+.045*sin(p.y*125.+4.*noise(q*3.));}
  else if(k==1){
   turf=true;
   c=mix(vec3(.133,.294,.015),vec3(.387,.516,.061),noise(q*1.5));
   c=mix(c,vec3(.66,.36,.075),season_mix.z*.72);
   // Clumps of brushed pile with shorter fibres running across them.
   vec2 pile=vec2(v.x+.58*v.y,v.y-.58*v.x);
   float nap=noise(pile*vec2(12.,22.)+patch);
   float fibre=noise(pile*vec2(47.,24.)+nap);
   float velvet=noise(pile*vec2(26.,13.)+nap*.63);
   c*=.69+.42*nap+.32*(fibre-.5)+.22*(velvet-.38);
   c+=vec3(.13,.117,.04)*smoothstep(.67,.92,velvet);
   c+=vec3(.10,.098,.036)*smoothstep(.65,.98,fibre);
  }else if(k==3){c=mix(vec3(.128,.099,.046),vec3(.20,.274,.037),smoothstep(.31,.64,noise(p.xz*5.)+.24*grain));}
  else if(k==2){c=vec3(.57,.315,.139);}
  else if(k==6){c=vec3(.88,.68,.37)+.025*sin(v.y*40.+noise(q*3.)*5.);}
  else{
   vec2 b=v*(k==5?vec2(.52,3.):vec2(2.12,2.84));

   b.x+=.5*mod(floor(b.y),2.);
   float h=hash(floor(b));
   vec2 d=abs(fract(b)-.5);
   float edge=max(d.x,d.y)-.31;
   c=k==4?vec3(.57,.206,.096)*(.82+.33*h):vec3(.49,.237,.093)*(.81+.36*h);
   if(k==5)c+=.038*sin(120.*v.y+noise(v*3.)*8.);
   c+=.09*smoothstep(.125,.16,edge);
   c=mix(c,vec3(.24,.148,.094),smoothstep(.155,.196,edge));
  }
 }else if(mode==2){c+=.042*sin(q.y*95.+noise(q*4.)*9.);}
 c*=1.+.23*patch+.35*grain;
 float aa=clamp(.50*max(length(dFdx(p)),length(dFdy(p))),.002,.09);
 float bare=0.;
 if(turf){
  int mask=int(round(UV.y));
  vec2 seam=vec2(10.,0.);
  if(mode==0){
   if(v.y>0. && v.y<4. && abs(v.x-5.)<1.5)
    seam=vec2(1.5-abs(v.x-5.),v.y*1.068);
   else if(v.y<=0. && abs(abs(v.x)-5.)>1.5) seam=vec2(-v.y,v.x);
   if(10.-abs(v.x)<seam.x) seam=vec2(10.-abs(v.x),v.y);
   if(8.-abs(v.y)<seam.x && (v.y<0. || abs(v.x+2.)>1.24)) seam=vec2(8.-abs(v.y),v.x);
  }else if(mask==16) seam=vec2(min(UV2.x,2.-UV2.x),UV2.y);
  else{
   if((mask&1)!=0) seam=vec2(UV2.y,p.x);
   if((mask&2)!=0 && 1.-UV2.x<seam.x) seam=vec2(1.-UV2.x,p.z);
   if((mask&4)!=0 && 1.-UV2.y<seam.x) seam=vec2(1.-UV2.y,p.x);
   if((mask&8)!=0 && UV2.x<seam.x) seam=vec2(UV2.x,p.z);
  }
  if(seam.x<.22)c=stitch(c,seam.x,seam.y,aa);
  // Snow settles thinly on an exposed lip, so tiers stay legible in winter.
  bare=.74*(1.-smoothstep(.085,.21,seam.x));
 }
 if(mode==0 && abs(abs(v.x)-5.)>1.46 && v.y>0.) c*=.66+.34*smoothstep(.0,.84,v.y);
 c=mix(c,vec3(.9,.94,1.),snow*.88*(1.-bare)*max(0.,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y));
 ALBEDO=c*(1.-weather_mix.x*.21);
 ROUGHNESS=.88-.41*weather_mix.x;
}
