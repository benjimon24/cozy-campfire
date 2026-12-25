shader_type spatial;
render_mode unshaded, cull_disabled;
instance uniform float phase;
varying float h;
#include "res://models/bend.gdshaderinc"
void vertex(){
	h=clamp(VERTEX.y+.5,0.,1.);
	float t=TIME*4.+phase;
	float sway=sin(6.*h-t)+.45*sin(10.*h-t*1.6);
	VERTEX.xz*=1.23*(1.-.87*h)+.065*sin(t*2.+h*7.);
	VERTEX.x+=h*h*(.21*sway+.12);
	VERTEX.z+=h*h*.17*cos(h*5.-t*1.3);
	VERTEX.y=h*(.93+.14*sin(t)+.094*cos(t*1.64))-.5;
 VERTEX=roll_ground(VERTEX,MODEL_MATRIX);
}
void fragment(){
	float edge=1.-abs(dot(NORMAL,VIEW));
	float heat=smoothstep(.06,.97,h+.29*edge);
	ALBEDO=mix(vec3(1.,.63,.11),vec3(1.,.095,.003),heat);
	ALBEDO+=mix(vec3(3.65,1.5,.13),vec3(1.13,.025,.001),heat);
}



