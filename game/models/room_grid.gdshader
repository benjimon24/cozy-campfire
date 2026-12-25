shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
varying vec2 coord;
void vertex(){ coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
float grid(vec2 p){
 vec2 edge=abs(fract(p+.5)-.5)/max(fwidth(p),vec2(.00001));
 return 1.-smoothstep(.18,.98,min(edge.x,edge.y));
}
void fragment(){
 ALBEDO=vec3(1.,.91,.59);
 ALPHA=.31*grid(coord*4.)+.48*grid(coord);
}