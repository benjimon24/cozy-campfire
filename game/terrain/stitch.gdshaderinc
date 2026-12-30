// Inset running stitch. Round flax yarn, a pinched crease and pierced ends.
vec3 stitch(vec3 felt,float edge,float along,float aa){
 float lane=edge-.095-.006*sin(along*19.);
 float t=fract(along*5.+.025*sin(along*13.))-.5;
 float radius=length(vec2(max(abs(t)-.20,0.)*.2,lane));
 float thread=1.-smoothstep(.021-aa,.021+aa,radius);
 float hole=length(vec2((abs(t)-.3)*.2,lane));
 felt*=.78+.22*smoothstep(0.,.07,edge);
 felt*=1.-.29*exp(-490.*lane*lane)-.48*(1.-smoothstep(.018,.046,hole));
 vec3 flax=mix(vec3(.49,.28,.09),vec3(1.35,1.05,.54),1.-smoothstep(.0,.028,abs(lane+.006)));
 return mix(felt,flax,thread*(1.-smoothstep(.035,.085,aa)));
}