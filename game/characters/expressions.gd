extends RefCounted
## The full set of expressions every character can perform. See docs/EXPRESSIONS.md.
## Each entry has a face, a length, and a felt symbol. pose() supplies the body.
const GROUPS:={
	"Joy":["Happy","Cheer","Giggle","Love","Proud","Delight","Cozy","Sing"],
	"Blue":["Sigh","Cry","Gloom","Worry","Sorry"],
	"Thinking":["Gasp","Wonder","Idea","Think","Dizzy","Fluster","Scared"],
	"Bold":["Pout","Fume","Resolve","Mischief","Refuse"],
	"Friendly":["Wave","Blush","Bow","Clap","Agree","Hug"],
	"Sleepy":["Doze","Stretch","Yawn","Sneeze"],
	"Dance":["Sway","Bop","Twirl","Jig","Wiggle"],
}
const FACE:={
	"Happy":"laughing","Cheer":"laughing","Giggle":"laughing","Love":"loving","Proud":"proud","Delight":"delighted","Cozy":"content","Sing":"singing",
	"Sigh":"sad","Cry":"crying","Gloom":"gloomy","Worry":"worried","Sorry":"sorry",
	"Gasp":"surprised","Wonder":"curious","Idea":"excited","Think":"thinking","Dizzy":"dizzy","Fluster":"flustered","Scared":"scared",
	"Pout":"angry","Fume":"furious","Resolve":"determined","Mischief":"sly","Refuse":"stern",
	"Wave":"excited","Blush":"embarrassed","Bow":"content","Clap":"laughing","Agree":"content","Hug":"loving",
	"Doze":"asleep","Stretch":"sleepy","Yawn":"yawning","Sneeze":"sneezing",
	"Sway":"content","Bop":"happy","Twirl":"laughing","Jig":"happy","Wiggle":"laughing",
}
const SPAN:={
	"Happy":2.,"Cheer":2.2,"Giggle":2.1,"Love":3.,"Proud":2.4,"Delight":2.2,"Cozy":2.8,"Sing":4.2,
	"Sigh":2.5,"Cry":3.2,"Gloom":3.2,"Worry":2.5,"Sorry":2.5,
	"Gasp":1.9,"Wonder":2.3,"Idea":2.3,"Think":2.9,"Dizzy":3.,"Fluster":2.2,"Scared":2.4,
	"Pout":2.4,"Fume":2.5,"Resolve":2.,"Mischief":2.5,"Refuse":1.9,
	"Wave":2.,"Blush":2.5,"Bow":2.3,"Clap":2.4,"Agree":1.8,"Hug":2.4,
	"Doze":3.6,"Stretch":2.3,"Yawn":2.7,"Sneeze":2.1,
	"Sway":4.8,"Bop":4.8,"Twirl":4.2,"Jig":4.8,"Wiggle":4.2,
}
const SYMBOL:={
	"Love":"Heart","Hug":"Heart","Sing":"Note","Sway":"Note","Bop":"Note","Twirl":"Note","Jig":"Note","Wiggle":"Note","Delight":"Sparkle","Proud":"Sparkle",
	"Cry":"Tears","Gloom":"Cloud","Worry":"Sweat","Fluster":"Sweat","Scared":"Sweat","Gasp":"Bang","Wonder":"Query","Idea":"Bulb","Think":"Dots","Dizzy":"Star",
	"Fume":"Puff","Sigh":"Breath","Sneeze":"Burst","Resolve":"Flame","Doze":"Zed",
}
## Eyes drawn as felt arcs instead of beads.
const LIDS:={"laughing":"EyeSmile","loving":"EyeSmile","proud":"EyeSmile","content":"EyeSmile","singing":"EyeSmile",
	"crying":"EyeTight","sorry":"EyeRest","dizzy":"EyeSwirl","asleep":"EyeRest","yawning":"EyeTight","sneezing":"EyeTight","gloomy":"","flustered":"EyeTight"}
const BLUSH:={"loving":1.,"embarrassed":1.,"flustered":.7}
const ORDER:=["Joy","Friendly","Dance","Thinking","Blue","Bold","Sleepy"]

static func dances(kind:String)->bool:return kind in GROUPS.Dance

static func pulse(t:float,rate:float)->float:return absf(sin(PI*t*rate))

## Body offsets for one moment. Angles are radians, lengths are metres.
## lean and nod: positive looks up and back. roll: positive tips to the figure's
## left. turn: head only. spin: whole figure. arms: forward, inward, outward.
## reach: a paw target, x given for the right side and mirrored for the left.
static func pose(kind:String,t:float,span:float)->Dictionary:
	var o:={"rise":0.,"lean":0.,"nod":0.,"roll":0.,"turn":0.,"twist":0.,"hop":0.,"spin":0.,"side":0.,"squash":0.,"ears":0.,"wag":0.,
		"arm_l":Vector3.ZERO,"arm_r":Vector3.ZERO,"step_l":0.,"step_r":0.,"kick_l":0.,"kick_r":0.}
	match kind:
		"Happy":
			var b:=pulse(t,2.2)
			o.hop=.045*b;o.squash=.035*(b-.5);o.roll=.10*sin(TAU*1.1*t);o.nod=.12;o.wag=1.
			o.arm_l=Vector3(.30,0,.62+.16*b);o.arm_r=o.arm_l
		"Cheer":
			var b:=pulse(t,2.1)
			o.hop=.20*b;o.squash=.07*(b-.45);o.nod=.20;o.wag=1.;o.ears=-.10+.22*(1.-b)
			o.arm_l=Vector3(.42,0,1.36+.20*sin(t*12.));o.long=1.30;o.arm_r=o.arm_l;o.kick_l=-.35*b;o.kick_r=-.35*b
		"Giggle":
			o.reach_l=Vector3(.105,1.00,-.50);o.reach_r=o.reach_l
			o.nod=-.05+.07*sin(t*19.);o.rise=.018*sin(t*19.);o.roll=.11*sin(t*3.1);o.lean=-.05;o.wag=.6
		"Love":
			o.reach_l=Vector3(.075,.885,-.48);o.reach_r=o.reach_l
			o.roll=.17*sin(TAU*.62*t);o.side=.035*sin(TAU*.62*t);o.nod=.10;o.twist=.16*sin(TAU*.62*t);o.wag=.8
			o.kick_r=-.55*smoothstep(.5,.9,t)*(1.-smoothstep(span-.8,span-.4,t));o.step_r=.05*smoothstep(.5,.9,t)*(1.-smoothstep(span-.8,span-.4,t))
		"Proud":
			o.lean=.15;o.nod=.17;o.rise=.03+.008*sin(t*5.);o.squash=.03
			o.reach_l=Vector3(.415,.545,-.20);o.reach_r=o.reach_l;o.ears=-.10
		"Delight":
			var b:=pulse(t,2.6)
			o.hop=.055*b;o.squash=.05*(b-.5);o.nod=.17
			o.reach_l=Vector3(.30,.985,-.45);o.reach_r=o.reach_l;o.ears=-.16;o.wag=1.
		"Cozy":
			o.reach_l=Vector3(.14,.70,-.42);o.reach_r=o.reach_l
			o.roll=.085*sin(TAU*.42*t);o.rise=-.012+.012*sin(TAU*.42*t);o.nod=-.06;o.ears=.12
		"Sing":
			o.reach_l=Vector3(.09,.82,-.44);o.arm_r=Vector3(1.15,0,.85+.30*sin(TAU*.55*t))
			o.nod=.20+.05*sin(TAU*1.1*t);o.roll=.15*sin(TAU*.55*t);o.side=.03*sin(TAU*.55*t);o.wag=.5
		"Sigh":
			var out:=smoothstep(.55,1.1,t)
			o.rise=.02*sin(minf(t/.55,1.)*PI*.5)*(1.-out)-.035*out;o.lean=.06*(1.-out)-.16*out;o.nod=.10*(1.-out)-.34*out
			o.arm_l=Vector3(.34*out,0,.04);o.arm_r=o.arm_l;o.ears=.42*out
		"Cry":
			# Paws rub in small circles just under the squeezed eyes. The head bows to meet them.
			o.reach_l=Vector3(.165,1.075,-.545);o.reach_r=o.reach_l;o.wipe=Vector3(.045+.018*sin(t*9.),-.085+.022*cos(t*9.),-.075)
			o.lean=-.12;o.nod=-.30+.05*sin(t*15.);o.rise=-.03+.010*sin(t*15.);o.roll=.05*sin(t*4.);o.ears=.52
		"Gloom":
			o.lean=-.21;o.nod=-.40;o.rise=-.055;o.arm_l=Vector3(.52,0,.02);o.arm_r=o.arm_l;o.side=.012*sin(t*2.);o.ears=.60
		"Worry":
			o.reach_l=Vector3(.10,.965+.018*sin(t*11.),-.49);o.reach_r=Vector3(.10,.965-.018*sin(t*11.),-.49)
			o.roll=.10*sin(t*4.2);o.turn=.22*sin(t*2.1);o.nod=-.08;o.lean=-.06;o.ears=.35
		"Sorry":
			var down:=smoothstep(.1,.6,t)*(1.-smoothstep(span-.7,span-.2,t))
			o.lean=-.72*down;o.nod=-.18*down;o.rise=-.03*down;o.reach_l=Vector3(.13,.60,-.40);o.reach_r=o.reach_l;o.ears=.45*down
		"Gasp":
			var jump:=sin(PI*clampf(t/.34,0.,1.))
			o.hop=.17*jump;o.lean=.17;o.nod=.12;o.squash=.09*exp(-5.*t)*cos(t*16.);o.ears=-.34
			o.arm_l=Vector3(1.0,-.1,1.12+.05*sin(t*22.)*exp(-2.*t));o.arm_r=o.arm_l
		"Wonder":
			o.roll=.27;o.nod=.05;o.lean=-.05;o.reach_r=Vector3(.10,.98,-.50);o.arm_l=Vector3(.25,.5,.1);o.ears=-.10;o.turn=.10*sin(t*2.)
		"Idea":
			var up:=smoothstep(.45,.68,t)
			o.reach_l=Vector3(.12,.72,-.42);o.nod=lerpf(-.12,.18,up);o.roll=lerpf(.18,0.,up);o.hop=.10*sin(PI*clampf((t-.45)/.32,0.,1.))
			o.long=1.3;o.arm_r=Vector3(lerpf(1.5,.75,up),lerpf(.7,0.,up),lerpf(.0,1.36,up));o.ears=lerpf(.1,-.28,up)
		"Think":
			o.reach_r=Vector3(.055,.965+.010*sin(t*6.),-.50);o.reach_l=Vector3(-.02,.735,-.43)
			o.roll=.16;o.nod=.15;o.turn=.30*smoothstep(.2,.8,t)-.52*smoothstep(1.5,2.1,t);o.kick_r=.12*pulse(t,1.6)
		"Dizzy":
			var a:=TAU*.72*t
			o.roll=.20*sin(a);o.lean=.10*cos(a);o.side=.055*sin(a);o.nod=.10*cos(a+.6);o.arm_l=Vector3(.35,0,.85+.35*sin(a));o.arm_r=Vector3(.35,0,.85-.35*sin(a));o.ears=.2*sin(a)
			o.step_l=.035*maxf(0.,sin(a));o.step_r=.035*maxf(0.,-sin(a))
		"Fluster":
			o.arm_l=Vector3(1.05,0,.95+.50*sin(t*24.));o.arm_r=Vector3(1.05,0,.95+.50*sin(t*24.+1.6))
			o.turn=.42*sin(t*8.);o.rise=.015*sin(t*24.);o.step_l=.05*maxf(0.,sin(t*17.));o.step_r=.05*maxf(0.,-sin(t*17.));o.ears=.2
		"Scared":
			o.reach_l=Vector3(.10,.955,-.49);o.reach_r=o.reach_l
			o.side=.011*sin(t*62.);o.rise=-.065;o.lean=-.10;o.nod=.02;o.squash=-.035;o.ears=.62;o.roll=.02*sin(t*47.)
		"Pout":
			o.reach_l=Vector3(-.055,.745,-.43);o.reach_r=Vector3(-.055,.790,-.46)
			o.turn=.52*smoothstep(.2,.55,t);o.nod=.13;o.lean=.06;o.ears=.18;o.kick_r=.22*pulse(t,2.2)*smoothstep(.7,1.,t)
		"Fume":
			o.lean=-.15;o.nod=-.10+.03*sin(t*30.);o.side=.008*sin(t*44.);o.squash=.02*sin(t*12.)
			o.arm_l=Vector3(-.30,0,.52+.06*sin(t*30.));o.arm_r=o.arm_l
			o.step_l=.13*maxf(0.,sin(t*11.));o.step_r=.13*maxf(0.,-sin(t*11.));o.ears=.36
		"Resolve":
			var up:=smoothstep(.22,.42,t)*(1.-.12*pulse(t,1.4))
			o.long=1.25;o.arm_r=Vector3(lerpf(.9,1.05,up),0.,lerpf(.10,1.05,up));o.arm_l=Vector3(-.2,0,.45);o.lean=lerpf(-.17,.05,up);o.nod=lerpf(-.12,.10,up);o.hop=.07*sin(PI*clampf((t-.22)/.3,0.,1.));o.ears=-.12
		"Mischief":
			o.reach_l=Vector3(.052+.022*sin(t*13.),.82+.018*sin(t*13.),-.47);o.reach_r=Vector3(.052-.022*sin(t*13.),.82-.018*sin(t*13.),-.47)
			o.lean=-.17;o.nod=-.03;o.rise=-.03+.010*sin(t*17.);o.roll=.12;o.turn=.20*sin(t*1.7);o.wag=1.
		"Refuse":
			o.turn=.50*sin(t*9.)*(1.-smoothstep(span-.6,span-.1,t));o.nod=-.04
			o.reach_l=Vector3(-.05+.12*pulse(t,2.4),.84,-.47);o.reach_r=Vector3(-.05+.12*pulse(t,2.4),.80,-.50)
		"Wave":
			o.arm_r=Vector3(.45,0,1.26+.32*sin(t*13.));o.long=1.30;o.arm_l=Vector3(.1,0,.24);o.roll=-.10;o.nod=.09;o.rise=.012*sin(t*13.);o.ears=-.08;o.wag=.8
		"Blush":
			o.reach_l=Vector3(.215,1.015,-.47);o.reach_r=o.reach_l
			o.twist=.26*sin(t*3.4);o.nod=-.17;o.roll=.12*sin(t*3.4+.5);o.kick_r=-.18*pulse(t,1.2);o.ears=.36
		"Bow":
			var down:=smoothstep(.15,.65,t)*(1.-smoothstep(span-.8,span-.3,t))
			o.lean=-.58*down;o.nod=-.10*down;o.reach_r=Vector3(-.02,.74,-.42);o.arm_l=Vector3(-.15,0,.30+.62*down);o.kick_l=-.20*down;o.ears=.2*down
		"Clap":
			var gap:=.045+.20*pulse(t,3.2)
			o.reach_l=Vector3(gap,.845,-.50);o.reach_r=o.reach_l;o.nod=.09+.05*sin(t*10.);o.hop=.025*pulse(t,3.2);o.roll=.06*sin(t*5.);o.wag=1.
		"Agree":
			o.nod=-.05-.24*pulse(t,1.75)*(1.-smoothstep(span-.45,span,t));o.lean=-.03;o.reach_r=Vector3(.10,.78,-.43);o.arm_l=Vector3(.15,0,.1)
		"Hug":
			var shut:=smoothstep(.75,1.15,t)*(1.-smoothstep(span-.45,span,t))
			o.arm_l=Vector3(.85,-.45,1.02);o.arm_r=o.arm_l;o.closing=shut;o.reach_l=Vector3(.0,.79,-.45);o.reach_r=Vector3(.0,.84,-.48)
			o.nod=.10*(1.-shut)-.04*shut;o.roll=.12*sin(t*4.)*shut;o.squash=.035*(1.-2.*shut);o.wag=1.
		"Doze":
			var dip:=fmod(t,1.8)/1.8
			o.nod=-.14-.30*smoothstep(0.,.86,dip)*(1.-smoothstep(.88,1.,dip));o.lean=-.07;o.rise=-.025+.010*sin(t*2.6);o.arm_l=Vector3(.22,0,.03);o.arm_r=o.arm_l;o.ears=.46;o.roll=.05*sin(t*1.3)
		"Stretch":
			var up:=smoothstep(.1,.8,t)*(1.-smoothstep(span-.6,span-.15,t))
			o.long=1.30;o.arm_l=Vector3(.30,0,1.52*up);o.arm_r=o.arm_l;o.lean=.17*up;o.nod=.24*up;o.squash=.065*up;o.roll=.10*sin(t*3.)*up;o.ears=-.15*up
		"Yawn":
			var wide:=smoothstep(.25,.8,t)*(1.-smoothstep(1.7,2.1,t))
			o.nod=.26*wide-.12*(1.-wide);o.lean=.11*wide;o.squash=.03*wide;o.reach_r=Vector3(.085,.955,-.55);o.arm_l=Vector3(.3,0,.2+1.5*wide);o.ears=.3
		"Sneeze":
			var wind:=smoothstep(.1,.85,t)*(1.-smoothstep(.90,.98,t));var snap:=exp(-5.*maxf(0.,t-.98))*float(t>.92)
			o.nod=.36*wind-.46*snap;o.lean=.17*wind-.34*snap;o.rise=.03*wind-.05*snap;o.hop=.05*snap;o.arm_l=Vector3(.7*wind-.5*snap,0,.35+.5*snap);o.arm_r=o.arm_l;o.ears=.3*wind-.5*snap
		"Sway":
			var a:=TAU*.62*t
			o.roll=.20*sin(a);o.side=.075*sin(a);o.twist=.14*sin(a);o.nod=.08;o.arm_l=Vector3(.45,0,.95+.42*sin(a));o.arm_r=Vector3(.45,0,.95-.42*sin(a))
			o.step_l=.035*maxf(0.,-sin(a));o.step_r=.035*maxf(0.,sin(a));o.wag=1.;o.ears=.12*sin(a)
		"Bop":
			var b:=pulse(t,2.4);var a:=PI*2.4*t*.5
			o.rise=-.055*(1.-b);o.squash=.055*(b-.5);o.nod=.07-.17*(1.-b);o.twist=.20*sin(a*2.)
			o.arm_l=Vector3(1.35+.62*sin(a*2.),.2,.12);o.arm_r=Vector3(1.35-.62*sin(a*2.),.2,.12);o.kick_l=.2*maxf(0.,sin(a*2.));o.kick_r=.2*maxf(0.,-sin(a*2.));o.wag=1.
		"Twirl":
			var turn:=fmod(t,1.4)
			o.spin=TAU*smoothstep(.12,.98,turn);o.hop=.07*sin(PI*clampf((turn-.12)/.86,0.,1.));o.arm_l=Vector3(.1,0,1.42+.55*smoothstep(.95,1.1,turn)*(1.-smoothstep(1.25,1.4,turn)));o.arm_r=o.arm_l
			o.kick_r=-.6*sin(PI*clampf((turn-.12)/.86,0.,1.));o.nod=.12;o.roll=.05*sin(TAU*turn);o.squash=.05*sin(PI*clampf(turn/.98,0.,1.))-.02;o.ears=.24;o.wag=.4
		"Jig":
			var a:=TAU*1.05*t
			o.hop=.075*pulse(t,2.1);o.kick_l=1.05*maxf(0.,sin(a));o.kick_r=1.05*maxf(0.,-sin(a));o.step_l=.05*maxf(0.,sin(a));o.step_r=.05*maxf(0.,-sin(a))
			o.reach_l=Vector3(.415,.55,-.18);o.reach_r=o.reach_l;o.roll=-.09*sin(a);o.nod=.10;o.lean=.06;o.wag=1.
		"Wiggle":
			var a:=TAU*1.45*t
			o.twist=.40*sin(a);o.turn=-.28*sin(a);o.side=.05*sin(a);o.rise=-.05+.012*sin(a*2.);o.arm_l=Vector3(.75+.5*sin(a),0,.45);o.arm_r=Vector3(.75-.5*sin(a),0,.45);o.nod=.07;o.wag=2.;o.ears=.14*sin(a)
	return o
