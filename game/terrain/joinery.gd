extends RefCounted
## Decorative geometry only. Local grain coordinates follow each board.
const UP:=Vector3.UP
const STEPS:=5
var st:SurfaceTool
var dye:=0.
var kind:=22
var origin:Vector3
var along:Vector3
var cross_grain:Vector3

func vertex(p:Vector3,n:Vector3):
	var d:=p-origin
	st.set_normal(n)
	st.set_uv(Vector2(kind,dye))
	st.set_uv2(Vector2(d.dot(along),d.dot(cross_grain)))
	st.add_vertex(p)

func face(a:Vector3,b:Vector3,c:Vector3,out:Vector3):
	var n:=(b-a).cross(c-a).normalized()
	if n.dot(out)<0.:
		n=-n
	else:
		var swap:=b
		b=c
		c=swap
	vertex(a,n)
	vertex(b,n)
	vertex(c,n)

func band(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3):
	face(a,b,c,n)
	face(a,c,d,n)

# Rounded plank perimeter, with a rolled bevel on both long edges.
func plank(center:Vector3,length:Vector3,width:Vector3,thick:float,tone:float):
	origin=center
	along=length.normalized()
	var w:=width.normalized()
	var up:=along.cross(w)
	if up.y<0.:up=-up
	cross_grain=w+up
	kind=22
	dye=tone
	var previous:=PackedVector3Array()
	for section in [Vector2(-.5,.022),Vector2(-.39,0),Vector2(.36,0),Vector2(.465,.011),Vector2(.5,.027)]:
		var rim:=PackedVector3Array()
		var mid:Vector3=center+up*thick*section.x
		for corner in 4:
			var sx:=1. if corner in [0,3] else -1.
			var sz:=1. if corner<2 else -1.
			for j in 3:
				var t:=PI*.5*(corner+j*.5)
				rim.append(mid+along*(sx*(length.length()*.5-.04)+cos(t)*(.04-section.y))+w*(sz*(width.length()*.5-.04)+sin(t)*(.04-section.y)))
		for i in rim.size():
			if not previous.is_empty():
				band(previous[i-1],previous[i],rim[i],rim[i-1],(rim[i-1]+rim[i])*.5-mid)
			if absf(section.x)==.5:face(mid,rim[i-1],rim[i],up*section.x)
		previous=rim

func roundwood(base:Vector3,height:float,r:float,tone:float,peg:=false):
	origin=base
	dye=tone
	var steps:=8 if peg else 18
	var previous:=PackedVector3Array()
	for level in [Vector2(0,1.05),Vector2(.48,1.),Vector2(.95,.975),Vector2(.987,.94),Vector2(1.,.84)]:
		var rim:=PackedVector3Array()
		var mid:Vector3=base+UP*height*level.x
		for i in steps:
			var t:=TAU*i/steps
			var ray:=Vector3(cos(t),0,sin(t))
			rim.append(mid+ray*r*level.y*(1.+.035*sin(3.*t+tone*5.)+.024*sin(7.*t)))
		for i in steps:
			if previous.is_empty():continue
			kind=25 if peg else 23
			along=UP
			cross_grain=Vector3.RIGHT+Vector3.BACK
			band(previous[i-1],previous[i],rim[i],rim[i-1],rim[i]-mid)
			if level.x==1.:
				kind=25 if peg else 24
				along=Vector3.RIGHT
				cross_grain=Vector3.BACK
				face(mid,rim[i-1],rim[i],UP)
		previous=rim

func flight(tool:SurfaceTool,p:Vector3,dx:Vector3,dz:Vector3,rise:Vector3):
	st=tool
	var run:=dz+rise
	var side:=dx.normalized()
	# Stacked blocks, each nearly as thick as its rise. Feet follow the smooth
	# incline, so the tops sit slightly above it.
	var rise_each:=rise.y/STEPS
	var ahead:=dz.normalized()
	for i in STEPS:
		var mid:Vector3=p+dx*.5+run*((i+.5)/STEPS)+UP*.045
		var tone:=.14+.36*fposmod(.31+i*.618,1.)
		plank(mid-UP*(rise_each*.5-.007),dx-side*(.074+.02*(i%2)),dz/STEPS+ahead*.05,rise_each-.014,tone)
		for sign_x in [-1.,1.]:
			roundwood(mid+side*sign_x*.758+ahead*.06*sign_x-UP*.005,.016,.026,.5,true)
	for index in 2:
		var out:=side*(1. if index else -1.)
		var edge:=p+dx*index-out*.054
		# Sill and diagonal brace sit proud of the skirt, below the rail.
		var foot:=p+dx*index+out*.027
		plank(foot+dz*.53+UP*.067,dz*.86,out*.095,.135,.16)
		var brace:=dz*.453-UP*.614
		plank(foot+dz*.695+UP*.425,brace,out*.113,.139,.44)
		plank(edge+run*.5+UP*.1,run,side*.194,.27,.22)
		for t in [.042,.958]:
			roundwood(edge+dz*t-UP*(.05+p.y),.58+rise.y*t+p.y,.18,.4+t*.45)
	st=null
