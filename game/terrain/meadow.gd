extends RefCounted
## Small folded shapes share the terrain material. Stable patch seeds
## keep adjacent strokes and save restoration from rearranging the planting.
const UP:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var st:SurfaceTool
var dye:=.5
# Below 1 a blade is drawn in the darker greens of its range.
var shade:=1.
var kind:=17
var faces:=0

func begin(tool:SurfaceTool):
	st=tool
	faces=0

func vertex(p:Vector3,n:Vector3,t:float):
	st.set_normal(n)
	st.set_uv(Vector2(kind,dye))
	st.set_uv2(Vector2(t,0))
	st.add_vertex(p)

func face(a:Vector3,b:Vector3,c:Vector3,n:Vector3,ta:float,tb:float,tc:float):
	var normal:=(b-a).cross(c-a).normalized()
	if normal.dot(n)<0.:
		normal=-normal
	else:
		var tmp:=b
		b=c
		c=tmp
		var v:=tb
		tb=tc
		tc=v
	normal=(normal+n*1.45).normalized()
	vertex(a,normal,ta)
	vertex(b,normal,tb)
	vertex(c,normal,tc)
	faces+=1

func leaf(base:Vector3,delta:Vector3,normal:Vector3,width:float,id:int):
	kind=id
	dye=rng.randf()*shade
	var side:=delta.cross(normal).normalized()*width
	if id==18:
		# Broad folded leaf with a raised central vein and bowed sides.
		var rib:=base+delta*.41+normal*width*.58
		for i in [-1.,1.]:
			var a:Vector3=base+delta*.18+side*.76*i
			var b:Vector3=base+delta*.45+side*i+normal*width*.18
			var c:Vector3=base+delta*.74+side*.69*i
			var n:Vector3=(normal+side.normalized()*i*.41).normalized()
			face(base,a,rib,n,0.,.24,.8)
			face(a,b,rib,n,.24,.43,.8)
			face(b,c,rib,n,.43,.6,.8)
			face(c,base+delta,rib,n,.6,1.,.8)
		return
	var mid:=base+delta*.47
	var rib:=mid+normal*width*.52
	var tip:=base+delta
	for i in [-1.,1.]:
		var l:Vector3=mid+side*i
		face(base,l,rib,normal,.0,.44,.68)
		face(rib,l,tip,normal,.68,.44,1.)

func tuft(at:Vector3,size:float):
	for i in 5:
		var t:=i*2.4+rng.randf()
		var ray:=Vector3(cos(t),0,sin(t))
		var h:=size*rng.randf_range(.56,1.16)
		leaf(at,UP*h+ray*size*rng.randf_range(.32,.98),(UP-ray*1.3).normalized(),size*.201,17)

func stem(a:Vector3,b:Vector3,normal:Vector3,width:float):
	kind=18
	dye=.26
	var side:=(b-a).cross(normal).normalized()*width
	face(a-side,a+side,b+side,normal,.1,.1,.8)
	face(a-side,b+side,b-side,normal,.1,.8,.8)

# Cupped petals around a raised pollen center.
func bloom(root:Vector3,scale:float,gold:bool):
	var n:=(UP+Vector3(rng.randf_range(-.5,.5),0,rng.randf_range(.56,1.27))).normalized()
	var x:=n.cross(UP).normalized()
	var y:=x.cross(n)
	var head:=root+Vector3(rng.randf_range(-.055,.055),scale*rng.randf_range(.17,.26),.038)
	stem(root,head,Vector3.BACK,.011)
	stem(root,head,Vector3.RIGHT,.009)
	var offset:=rng.randf()
	for j in 5:
		var angle:=TAU*j/5.+offset
		var ray:=(x*cos(angle)+y*sin(angle))*scale
		var side:=ray.cross(n)
		var a:=head+ray*.015
		var b:=head+ray*.067-side*.036+n*.007
		var c:=head+ray*.067+side*.036+n*.007
		var d:=head+ray*.102-side*.021+n*.023
		var e:=head+ray*.102+side*.021+n*.023
		var mid:=head+ray*.066+n*.018
		kind=20 if gold else 19
		dye=rng.randf()
		face(a,b,mid,n,0,.6,.74)
		face(a,mid,c,n,0,.74,.6)
		face(mid,b,d,n,.74,.6,1.)
		face(mid,d,e,n,.74,1.,1.)
		face(mid,e,c,n,.74,1.,.6)
		kind=21
		var t:=angle+TAU/5.
		face(head+n*.042,head+n*.012+ray*.041,head+n*.012+(x*cos(t)+y*sin(t))*.041*scale,n,1.,.36,.36)

func bouquet(at:Vector3):
	var gold:=rng.randf()<.32
	for i in 9:
		var t:=i*2.4
		var ray:=Vector3(cos(t),0,sin(t))
		leaf(at,ray*rng.randf_range(.13,.244)+UP*rng.randf_range(.09,.21),(UP-ray).normalized(),.065,18)
	for i in rng.randi_range(3,5):
		var t:=i*2.4
		bloom(at+Vector3(cos(t),0,sin(t))*.109,rng.randf_range(.68,1.07),gold)

func trail(at:Vector3,out:Vector3,length:float):
	var side:=out.cross(UP)
	var count:=maxi(3,roundi(length/.122))
	var old:=at
	var phase:=rng.randf()*TAU
	for i in count:
		var t:=(i+1.)/count
		var next:=at+out*(.19+.032*sin(t*5.))+side*.092*sin(t*6.+phase)-UP*t*length
		stem(old,next,out,.015)
		var sign_x:=1. if i%2==0 else -1.
		var size:=(1.-.45*t)*rng.randf_range(.18,.265)
		leaf(next,(side*sign_x-UP*.67+out*.23)*size,(out+UP*.27).normalized(),size*.48,18)
		old=next

func grass_at(bank,p:Vector3,raised:bool)->bool:
	var k:Vector2i=bank.cell(p)
	if bank.anchors.has(k) or bank.levels.has(k)!=raised:return false
	var tile:Vector2i=bank.cell(p*2.)
	var finish:int=bank.finishes.get(tile,0)
	if bank.river.garden.inside(p):
		var id:String=bank.river.garden.cell(p)
		if id=="":return false
		finish=bank.tile(id)
		if finish==0 and bank.river.garden.inside(p,.44):return false
	return finish==0 or finish==1

func patch(bank,lip:Vector3,out:Vector3,width:float,raised:bool):
	var side:=out.cross(UP)
	rng.seed=hash(Vector3i((lip*100.).round()))
	var lush:=rng.randf()
	var twine:=rng.randf()
	var direction:=rng.randf_range(-.21,.21)
	for i in maxi(2,roundi(width*(13. if raised else 7.))):
		var p:=lip+side*rng.randf_range(-.48,.48)*width-out*rng.randf_range(.18,.428)
		var size:=rng.randf_range(.064,.135)*(.79+lush*.43)
		if grass_at(bank,p,raised):tuft(p-UP*.012,size)
	var at:=lip-out*.325+side*direction
	if lush>(.57 if raised else .77):
		var free:=true
		for v in [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			if not grass_at(bank,at+v*.213,raised):free=false
		if free:bouquet(at)
	if twine<(.34 if raised else .16) and grass_at(bank,lip-out*.18,raised):
		var root:=lip-UP*.025+side*direction*.78
		trail(root,out,rng.randf_range(.54,.89) if raised else rng.randf_range(.26,.43))
		if twine<.21 and raised:trail(root+side*.16,out,rng.randf_range(.27,.46))

func pile(at:Vector3):
	rng.seed=hash(Vector3i((at*100).round()))
	for i in 3:
		var point:=at+Vector3(rng.randf_range(.05,.45),-.009,rng.randf_range(.05,.45))
		tuft(point,rng.randf_range(.038,.072))

func ramp(at:Vector3,dx:Vector3,dz:Vector3):
	rng.seed=hash(Vector3i((at*100).round()))
	for i in 2:
		var out:=dx.normalized()*(1. if i else -1.)
		var base:=at+dx*i
		for j in 42:
			var t:=(j+rng.randf())/42.
			tuft(base+dz*t-out*rng.randf_range(.18,.48)+UP*.008,rng.randf_range(.043,.095))
		trail(base+dz*rng.randf_range(.72,.875),out,rng.randf_range(.36,.56))
