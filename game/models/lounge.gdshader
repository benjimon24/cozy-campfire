shader_type spatial;
uniform sampler2D view_outside:source_color,filter_linear_mipmap;
instance uniform vec4 stain:source_color=vec4(1.);
uniform float night;
uniform float morning;
uniform float cloud;
instance uniform bool gingham=false;
instance uniform bool firebox=false;
instance uniform int moulding=0;
uniform bool plank=false;
uniform vec4 tint:source_color=vec4(1.);
varying vec3 p;
varying vec3 normal_local;
varying vec3 eye_local;
float hash(vec2 v){
 vec3 a=fract(v.xyx*vec3(.1031,.103,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p0){
 vec2 i=floor(p0),s=smoothstep(vec2(0.),vec2(1.),fract(p0));
 return mix(mix(hash(i),hash(i+vec2(1,0)),s.x),mix(hash(i+vec2(0,1)),hash(i+1.),s.x),s.y);
}
void vertex(){
 p=VERTEX;
 eye_local=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
 normal_local=NORMAL;
 if(plank)p+=MODEL_MATRIX[3].xyz;
 if(COLOR.a<.085){
  float height=smoothstep(.63,1.55,p.y);
  VERTEX.x+=height*(.139*sin(6.*TIME-p.y*7.+p.x*9.)+.086*cos(3.*TIME+p.y*8.));
  VERTEX.y+=height*(.112*sin(5.*TIME+p.x*8.)+.055*cos(7.*TIME+p.z*14.));
 }
}
void fragment(){
 vec2 uv=abs(normal_local.y)>.57?p.xz:vec2(p.x+p.z,p.y);
 vec3 c=COLOR.rgb*tint.rgb*stain.rgb;
 float grain=hash(floor(uv*171.))-.5;
 float wash=noise2(uv*3.)-.5;
 float finish=COLOR.a;
 ROUGHNESS=.79;
 SPECULAR=.24;
 float pores=noise2(uv*68.)-.5;
 ALBEDO=c*(1.+grain*.28+wash*.21+pores*.22);
 float relief=.001*pores;
 if(gingham && p.x<-.21 && p.x>-1.28 && p.y>1.025 && p.z>.015 && p.z<.49 && c.r>c.g*1.6){
  vec2 check=step(vec2(.5),fract((p.xy+vec2(-p.y,p.x)*.29)*3.4));
  ALBEDO=mix(ALBEDO,vec3(.96,.64,.46),.34*(check.x+check.y));
 }
 if(finish<.085){
  float heat=smoothstep(.83,1.74,p.y+.077*sin(6.*TIME+8.*p.x));
  vec3 ember=mix(c*vec3(5.15,3.8,1.68),vec3(2.15,.29,.014),heat);
  EMISSION=ember*(1.+.22*sin(5.*TIME+p.y*11.+p.x*7.));
  ALBEDO=vec3(0.);
  SPECULAR=0.;
 }else if(finish<.21){
  EMISSION=c*(2.7+.52*sin(TIME*8.+p.x*8.));
  EMISSION+=vec3(1.2,.47,.09)*(1.-smoothstep(.54,1.3,p.y));
 }else if(finish<.5){
  vec2 thread=uv*vec2(51.,67.);
  float pile=sin(thread.x*3.14+sin(thread.y*3.14))*sin(thread.y*3.14);
  float fuzz=hash(floor(uv*95.+noise2(uv*13.)));
  ALBEDO*=.89+.22*fuzz;
  float closeup=1.-smoothstep(.003,.016,length(fwidth(uv)));
  ALBEDO*=.89+.22*grain+.13*pile*closeup+.21*pores;
  relief=(.00076+.00145*closeup)*(pile+grain+pores);
  RIM=.17;RIM_TINT=.85;
  float nap=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
  ALBEDO+=.098*nap*vec3(1.,.79,.48);
  BACKLIGHT=c*.34;
  ROUGHNESS=.96;
 }else if(finish<.60){
  float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
  ALBEDO*=.82+.26*edge+.16*wash;
  SPECULAR=.085;
  ROUGHNESS=.88;
  BACKLIGHT=.27*c;
 }else if(finish<.74){
  ROUGHNESS=.22+.08*pores;SPECULAR=.49;
 }else if(finish<.79){
  METALLIC=.68;
  ROUGHNESS=.325+.11*wash+.08*pores;
  float reflection=pow(1.-min(1.,abs(dot(VIEW,NORMAL))),2.);
  ALBEDO=c*(1.28+.22*wash)+reflection*vec3(.14,.075,.028);
  SPECULAR=.52;
 }else if(finish<.91){
  vec3 sky=mix(vec3(1.46,1.13,.84),vec3(1.7,.53,.16),smoothstep(.06,.55,night));
  sky=mix(sky,vec3(1.24,.89,.62),morning);
  sky=mix(sky,vec3(.06,.12,.38),smoothstep(.56,1.,night));
  vec3 sight=normalize(eye_local-p);
  float pane_y=(p.y+1.14)/.76-1.14;
  vec2 window_uv=vec2(.5+p.x*.182,.55-pane_y*.239)+vec2(-.179,.107)*sight.xy;
  window_uv=clamp(window_uv,vec2(.005),vec2(.995));
  vec3 valley=textureLod(view_outside,window_uv,1.77).rgb;
  valley=mix(valley,vec3(1.,.76,.51),.072+.39*smoothstep(.92,2.,pane_y));
  EMISSION=valley*sky*(1.245-.78*cloud)*stain.rgb;
  ALBEDO*=.018;
 }else if(finish<.965){
  float mineral=noise2(uv*8.+wash*1.1)-.5;
  ALBEDO*=.93+.51*mineral+.31*pores;
  ROUGHNESS=.94;
  relief=.008*mineral+.003*pores;
 }else if(c.r>c.g*1.58 && c.b<c.g*.76){
  if(!plank && abs(normal_local.y)<.5 && (abs(p.x)>2.69 || abs(abs(p.x)-1.34)<.135))uv=uv.yx;
  if(moulding>0){
   vec2 center=moulding==1?vec2(0.,.2432):(moulding==2?vec2(0.,2.096):vec2(sign(p.x)*1.59,3.34));
   vec2 v=p.xy-center;
   if(moulding==1)v.y/=.76;
   if(v.y>0.)uv=vec2(atan(v.y,v.x)*1.36,length(v)+.45*p.z);
   else uv=p.yx;
  }
  float drift=noise2(uv*vec2(.66,2.35))-.5;
  float bend=uv.y*58.+1.3*sin(uv.x*1.9+uv.y)+3.*drift+1.9*wash;
  float ring=sin(bend)+.4*sin(2.11*bend);
  ALBEDO*=1.+.083*ring+.21*(noise2(uv*vec2(3.8,68.))-.5);
  ALBEDO*=.89+.052*sin(bend*.51)+.055*sin(bend*2.6);
  relief=.00165*ring+.0014*pores;
  ROUGHNESS=.72;
 }
 if(firebox && finish>.91 && p.y<2. && p.z<.79){
  float pool=1.-smoothstep(.32,1.3,length(vec2(p.x,p.y-1.03)));
  EMISSION+=vec3(.195,.039,.004)*pool*(.88+.14*sin(7.*TIME))*(.72+.36*wash);
 }
 vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
 vec3 r=cross(b,NORMAL),s=cross(NORMAL,a);
 float det=dot(a,r);
 NORMAL=normalize(NORMAL-sign(det)*(dFdx(relief)*r+dFdy(relief)*s)/max(abs(det),.000001));
}


