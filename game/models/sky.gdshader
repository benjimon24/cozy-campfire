shader_type sky;
uniform vec3 high:source_color;
uniform vec3 low:source_color;
uniform float dark;
uniform float rise;
uniform float storm;
float h(vec2 a){
 vec3 q=fract(a.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float mist(vec2 p){
 vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p)),i=floor(p);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void sky(){
 float y=EYEDIR.y;
 vec3 c=mix(low,high,smoothstep(-.24,.23,y));
 vec2 cloud=EYEDIR.xz*3.6/(max(.015,y+.32));
 float vapor=mist(cloud)+.34*mist(cloud*2.6)+.12*mist(cloud*7.);
 float alpha=smoothstep(.75,1.03,vapor)*smoothstep(-.22,-.05,y);
 c=mix(c,mix(vec3(1.,.945,.89),low,.25+.6*dark),alpha*(.81-.34*storm));
 c+=vec3(.87,.85,1.)*smoothstep(.995,1.,h(floor(EYEDIR.xy*185.)))*smoothstep(.69,.99,dark)*smoothstep(-.2,.05,y);
 // A clear upper sky and a narrow sunlit band at the rolled horizon.
 vec3 sunrise=mix(low,high,smoothstep(-.115,.174,y));
 float radius=distance(EYEDIR,normalize(vec3(.36,.046,-1.)));
 float visibility=rise*(1.-storm*.91);
 sunrise=mix(sunrise,mix(vec3(.27,.26,.42),vec3(.96,.76,.65),smoothstep(.86,1.17,vapor)),alpha*.64);
 c=mix(c,sunrise,visibility);
 c+=visibility*vec3(1.,.68,.26)*(.43*exp(-radius*4.)+2.1*exp(-radius*15.));
 c+=visibility*vec3(4.1,3.46,1.84)*(1.-smoothstep(.021,.024,radius));
 COLOR=c;
}