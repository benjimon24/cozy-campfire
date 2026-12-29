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
float noise(vec2 v){
 vec2 i=floor(v), f=smoothstep(vec2(0.),vec2(1.),fract(v));
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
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
 float snow=season_mix.w;
 if(mode==0){
  float ink=texture(paint,(v+vec2(10,8))/vec2(20,16)).r;
  int k=int(round(ink*255.));
  float dist=abs(v.x-clamp((v.y-4.)*.79-5.,-5.,-2.));
  if(v.y<0.)dist=length(v-vec2(-5.,0.))*.65;
  float spur=abs(v.y-(5.84-.054*(v.x-1.)*(v.x-1.)));
  if(v.x> -3.4 && v.x<6.2 && v.y>3.94)dist=min(dist,spur*1.24);
  if(k==0)k=(dist+patch*.24<1.36)?3:1;
  if(k==1){
   c=mix(vec3(.175,.36,.033),vec3(.405,.54,.067),noise(q*1.5));
   c=mix(c,vec3(.66,.36,.075),season_mix.z*.72);
   c+=.055*(noise(v*29.)-.5);
  }else if(k==2){c=vec3(.57,.315,.139);}
  else if(k==6){c=vec3(.88,.68,.37)+.025*sin(v.y*40.+noise(q*3.)*5.);}
  else{
   vec2 b=v*(k==5?vec2(.52,3.):vec2(2.12,2.84));
   if(k==3)b+=vec2(noise(v*3.),noise(v*4.+13.))*.106;
   b.x+=.5*mod(floor(b.y),2.);
   float h=hash(floor(b));
   vec2 d=abs(fract(b)-.5);
   float edge=k==3?length(max(d-.31,vec2(0.))):max(d.x,d.y)-.31;
   c=k==3?mix(vec3(.40,.225,.16),vec3(.73,.51,.365),h):k==4?vec3(.57,.206,.096)*(.82+.33*h):vec3(.49,.237,.093)*(.81+.36*h);
   if(k==5)c+=.038*sin(120.*v.y+noise(v*3.)*8.);
   c+=.09*smoothstep(.125,.16,edge);
   c=mix(c,vec3(.24,.148,.094),smoothstep(.155,.196,edge));
  }
 }else if(mode==2){c+=.042*sin(q.y*95.+noise(q*4.)*9.);}
 c*=1.+.23*patch+.35*grain;
 if(mode==0 && abs(abs(v.x)-5.)>1.46 && v.y>0.) c*=.66+.34*smoothstep(.0,.84,v.y);
 c=mix(c,vec3(.9,.94,1.),snow*.88*max(0.,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y));
 ALBEDO=c*(1.-weather_mix.x*.21);
 ROUGHNESS=.88-.41*weather_mix.x;
}