// Signed distance in metres to the irregular high-water mark.
float tide_distance(vec2 p){
	vec2 q=(p-vec2(59.,0.))/vec2(17.,9.35);
	float a=atan(-q.y,q.x);
	return (length(q)-1.-.036*sin(5.*a+59.)-.028*cos(8.*a)-.012*sin(13.*a))*mix(17.,9.35,abs(sin(a)));
}
float wash_edge(vec2 p,float t){
	return tide_distance(p)+.59+.49*sin(t*1.64+.48*p.x+.72*p.y)+.083*sin(p.x*4.7+p.y*3.4+t)+.045*sin(11.*p.y-9.*p.x+t);
}
float lace(vec2 p,float t,float edge){
	float cells=sin(23.*p.x+3.*sin(p.y*7.+t))+cos(27.*p.y+2.*sin(p.x*9.-t));
	return max(1.-smoothstep(.026,.104,abs(edge)),smoothstep(.43,1.59,cells)*(1.-smoothstep(.09,.46,edge))*smoothstep(-.06,.04,edge));
}
