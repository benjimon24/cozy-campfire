shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
uniform bool valid;
uniform bool grid;
uniform vec2 extent;
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	if(grid){
		vec2 d=abs(fract(UV*10.+.5)-.5);
		ALBEDO=vec3(1.,.96,.71);
		ALPHA=(1.-smoothstep(.006,.022,min(d.x,d.y)))*.63*(1.-smoothstep(.53,1.,max(p.x,p.y)));
	}else{
		vec2 d=(1.-p)*extent;
		ALBEDO=valid?vec3(.23,1.,.54):vec3(1.,.075,.036);
		ALPHA=.31+.63*(1.-smoothstep(.076,.116,min(d.x,d.y)));
	}
}
