extends RefCounted
## Build low, bevelled stones within the same half-cell masks as the editor.
var rng:=RandomNumberGenerator.new()
const UP:=Vector3.UP

func pave(tool:SurfaceTool,bank,at:Vector3,mask:int,raised:bool):
	var key:Vector2i=bank.cell(at*2.)
	rng.seed=hash(key)
	var corners:=[at,at+Vector3.RIGHT*.5,at+Vector3(.5,0,.5),at+Vector3.BACK*.5]
	if mask==15:
		for i in 4:
			var node:Vector3=corners[i]
			var k:Vector2i=bank.cell(node*2.)
			var interior:=true
			for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.LEFT,Vector2i(-1,-1)]:
				var tile:Vector2i=k+offset
				var mid:Vector3=bank.center(tile)*.5
				var value:int=bank.finishes.get(tile,0)
				if bank.river.garden.inside(mid):
					var id:String=bank.river.garden.cell(mid)
					value=bank.tile(id) if id!="" else 0
					if value==0 and bank.garden_path(mid):value=3
				if value!=3 or bank.spans.has(bank.cell(mid)):
					interior=false
					break
			if interior:
				corners[i]+=Vector3(.084*sin(k.y*4.2+k.x*.72),0,.047*sin(k.x*3.1+k.y*1.76))
		stone(tool,bank,bank.clear_stairs(key,corners),raised)
		return
	corners=bank.clear_stairs(key,corners)
	var middle:Vector3=(corners[0]+corners[2])*.5
	# Merge neighbouring triangular sectors into a single half-stone.
	for i in 4:
		if not mask&(1<<i) or mask&(1<<((i+3)%4)):continue
		var j:=(i+1)%4
		if mask&(1<<j):
			stone(tool,bank,[corners[i],corners[j],corners[(i+2)%4]],raised)
			if mask&(1<<((i+2)%4)):
				stone(tool,bank,[corners[(i+2)%4],corners[(i+3)%4],middle],raised)
		else:stone(tool,bank,[corners[i],corners[j],middle],raised)

func stone(tool:SurfaceTool,bank,polygon:Array,raised:bool):
	var center:=Vector3.ZERO
	for v in polygon:center+=v
	center/=polygon.size()
	var dye:=rng.randf()
	var height:=rng.randf_range(.028,.048)
	var boundary:=PackedVector3Array()
	for i in polygon.size():
		var v:Vector3=polygon[i]
		var radius:=rng.randf_range(.29,.47)
		var left:=v.lerp(polygon[i-1],radius)
		var right:=v.lerp(polygon[(i+1)%polygon.size()],radius)
		for j in 4:
			var t:=j/3.
			var pt:=left.lerp(v,t).lerp(v.lerp(right,t),t)
			boundary.append(pt.lerp(center,.036+rng.randf_range(0.,.018)))
	var last:=PackedVector3Array()
	tool.set_uv(Vector2(26,dye))
	for band in [Vector2(1.,-.08),Vector2(.95,.58),Vector2(.818,.916)]:
		var ring:=PackedVector3Array()
		for v in boundary:
			var point:Vector3=center.lerp(v,band.x)+UP*band.y*height
			if raised:point=bank.rounded(point)
			ring.append(point)
		if not last.is_empty():
			for i in ring.size():
				tri(tool,last[i-1],ring[i-1],ring[i])
				tri(tool,last[i-1],ring[i],last[i])
		last=ring
	if raised:center=bank.rounded(center)
	for i in last.size():tri(tool,last[i-1],last[i],center+UP*height)

func tri(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3):
	var n:=(b-a).cross(c-a).normalized()
	if n.y<0.:
		n=-n
		var tmp:=b
		b=c
		c=tmp
	tool.set_normal((n+UP*.24).normalized())
	for v in [a,c,b]:
		tool.set_uv2(Vector2.ZERO)
		tool.add_vertex(v)
