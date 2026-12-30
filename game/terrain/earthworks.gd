extends Node3D
## Sparse 1 m earthworks over the authored banks. Half-metre finish cells
## ride the new surface. A link owns 2 x 3 cells and reserves its landings.
const RISE=1.5
const LIMIT=3
const MASK=1<<18
const DIR=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
var levels:Dictionary={}
var finishes:Dictionary={}
var links:Dictionary={}
var spans:Dictionary={}
var anchors:Dictionary={}
var chunks:Dictionary={}
# Edited cells wait here by chunk. Collision and visuals are tracked apart so
# a brush can respond at once while the planting catches up.
var dirty:Dictionary={}
var unshaped:Dictionary={}
var colliders:Dictionary={}
var touched:=Rect2()
const BUDGET_MS=4.
var reason:=""
var river
var surface:ShaderMaterial
# Optional ring pattern for a round square. It replaces plain brick there.
var plaza

func _ready():
	river=get_parent()
	surface=river.garden.material(3)

func cell(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x),floori(p.z))

func center(k:Vector2i)->Vector3:
	return Vector3(k.x+.5,0,k.y+.5)

func native(k:Vector2i)->float:
	return river.garden.height(center(k))

func base(k:Vector2i)->float:
	return native(k)+float(levels.get(k,0))*RISE

func height(p:Vector3)->float:
	if river.district and river.district.on_bridge(p,-.06):return river.district.deck(p.x)
	var k:=cell(p)
	if spans.has(k):
		var a:Vector2i=spans[k]
		var d:Vector2i=DIR[links[a]%4]
		var delta:=p-center(a)
		return base(a)+clampf((delta.x*d.x+delta.z*d.y+.5)/3.,0.,1.)*RISE
	return river.garden.height(p)+float(levels.get(k,0))*RISE

func pick(origin:Vector3,ray:Vector3)->Variant:
	if levels.is_empty() and links.is_empty():return null
	var query:=PhysicsRayQueryParameters3D.create(origin,origin+ray*130.,MASK)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():return null
	return hit.position-hit.normal*.002

func land(p:Vector3,m:float)->bool:
	var g=river.garden
	if g.inside(p):return g.inside(p,m) and not g.connector(p-g.ORIGIN,m)
	return river.bank_fits(p,Vector2.ONE*m)

func buildable(k:Vector2i)->bool:
	var p:=center(k)
	if not land(p,.499):return false
	if river.garden.inside(p):return river.garden.fits(p,Vector2(.48,.48),0.)
	# Reserve the ends of the three existing crossings and the garden bridge.
	for x in [1.3,6.5,19.7,25.3,36.4,44.]:
		if absf(p.x-x)<1.7 and absf(p.z)<1.6:return false
	if river.district and absf(p.z)<2. and (absf(p.x-river.district.BRIDGE.x)<2. or absf(p.x-river.district.BRIDGE.y)<2.):return false
	return not (absf(p.x-30.)<1.6 and p.z< -6.)

func clear(k:Vector2i)->bool:
	if not buildable(k):
		reason="Keep shores, bridges and landings clear"
		return false
	var p:=center(k)
	var world=river.get_parent()
	var door:Vector3=world.door_position()
	if absf(door.x-p.x)<1.25 and absf(door.z-p.z)<1.25:
		reason="Leave the cottage entrance open"
		return false
	var query:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(.99,6.,.99)
	query.shape=box
	query.transform.origin=p+Vector3.UP*(native(k)+3.08)
	query.collision_mask=3
	for hit in get_world_3d().direct_space_state.intersect_shape(query,16):
		if hit.collider.get_parent()!=self:
			reason="Move the object or character first"
			return false
	return true

func support(p:Vector3,e:Vector2,angle:float,walking:=false)->bool:
	if levels.is_empty() and links.is_empty():return true
	var bound:=Vector2(absf(cos(angle))*e.x+absf(sin(angle))*e.y,absf(sin(angle))*e.x+absf(cos(angle))*e.y)
	var h:=height(p)
	for z in range(floori(p.z-bound.y),floori(p.z+bound.y)+1):
		for x in range(floori(p.x-bound.x),floori(p.x+bound.x)+1):
			var k:=Vector2i(x,z)
			if walking:
				var q:=Vector3(clampf(x+.5,p.x-bound.x,p.x+bound.x),0,clampf(z+.5,p.z-bound.y,p.z+bound.y))
				if absf(height(q)-h)>.4:return false
			elif spans.has(k) or anchors.has(k) or absf(base(k)-h)>.05:return false
	return true

func footprint(a:Vector2i,turn:int,ends:=false)->Array[Vector2i]:
	var cells:Array[Vector2i]=[]
	for i in range(-1 if ends else 0,4 if ends else 3):
		for j in 2:cells.append(a+DIR[turn]*i+DIR[(turn+1)%4]*j)
	return cells

func index_links():
	spans.clear()
	anchors.clear()
	for a in links:
		var turn:int=links[a]%4
		for k in footprint(a,turn,true):anchors[k]=a
		for k in footprint(a,turn):spans[k]=a

func mark(k:Vector2i):
	if margin_cells.has(k):
		for patch in margin_cells[k]:
			if not changed_margins.has(patch[0]):changed_margins[patch[0]]={}
			changed_margins[patch[0]][patch[1]]=true
	unshaped[k]=true
	var reach:=Rect2(k.x-1.,k.y-1.,3.,3.)
	touched=touched.merge(reach) if touched.has_area() else reach
	# An edit can expose a hem on the other side of a chunk boundary.
	for z in range(-1,2):
		for x in range(-1,2):
			var n:=k+Vector2i(x,z)
			var chunk:=Vector2i(n.x>>3,n.y>>3)
			if not dirty.has(chunk):dirty[chunk]={}
			dirty[chunk][n]=true

func connect_hill(a:Vector2i,turn:int,stairs:bool,check_only:=false)->bool:
	var h:=base(a)
	var cells:=footprint(a,turn,true)
	for i in cells.size():
		var k:=cells[i]
		if anchors.has(k):
			reason="Remove the existing connection first"
			return false
		if not clear(k):return false
		if i<8 and base(k)!=h:
			reason="Start on three flat cells facing uphill"
			return false
		if i>=8 and base(k)!=h+RISE:
			reason="Point the high end at a one-tier ledge"
			return false
	if check_only:return true
	links[a]=turn+(4 if stairs else 0)
	index_links()
	for t in cells:mark(t)
	return true

func remove_link(k:Vector2i,check_only:=false)->bool:
	if not spans.has(k):
		reason="Choose a placed stair or ramp"
		return false
	var a:Vector2i=spans[k]
	for t in footprint(a,links[a]%4):
		if not clear(t):return false
	if not check_only:
		for t in footprint(a,links[a]%4):mark(t)
		links.erase(a)
		index_links()
	return true

func change(k:Vector2i,level:int,check_only:=false)->bool:
	if anchors.has(k):
		reason="Remove stairs or ramp first"
		return false
	if level<0 or level>LIMIT:
		reason="Original ground" if level<0 else "Maximum height"
		return false
	if not clear(k):return false
	if check_only:return true
	if level==0:levels.erase(k)
	else:levels[k]=level
	mark(k)
	return true

func ink(p:Vector3)->String:
	var k:=cell(p*2.)
	var at:=center(k)*.5
	if spans.has(cell(at)) or not land(at,.249):return ""
	if river.garden.inside(at):return river.garden.cell(at)
	return "t%d,%d"%[k.x,k.y]

func tile_key(id:String)->Vector2i:
	if not id.begins_with("t"):
		# The legacy terrace texture starts at (22,-27) with 40 half-cells per row.
		return Vector2i(id.to_int()%40+44,floori(id.to_int()/40.)-54)
	var fields:=id.substr(1).split(",")
	return Vector2i(int(fields[0]),int(fields[1]))

func tile(id:String)->int:
	var k:=tile_key(id)
	if finishes.has(k):return finishes[k]
	return 0 if id.begins_with("t") else int(river.garden.tiles.get(id,0))

# Four triangular sectors (north, east, south, west). Crossings preserve
# unpainted sectors. A uniform cell still uses its original finish ID.
const MIX=4096
const EDGES=[Vector2(0,-.33),Vector2(.33,0),Vector2(0,.33),Vector2(-.33,0)]

func sector(value:int,i:int)->int:
	return value if value<MIX else (value>>(3*i))&7

func combine(value:int,mask:int,finish:int)->int:
	var packed:=MIX
	var first:=-1
	var uniform_finish:=true
	for i in 4:
		var part:=finish if mask&(1<<i) else sector(value,i)
		if i==0:first=part
		elif part!=first:uniform_finish=false
		packed|=part<<(3*i)
	return first if uniform_finish else packed

func paint(id:String,value:int):
	var k:=tile_key(id)
	var garden_cell:=not id.begins_with("t")
	if garden_cell:
		river.garden.set_tile(id,value if value<MIX else 0)
		if river.garden.tiles.has(id):drawn_tiles[id]=river.garden.tiles[id]
		else:drawn_tiles.erase(id)
	if value==0 or (garden_cell and value<MIX):finishes.erase(k)
	else:finishes[k]=value
	mark(Vector2i(k.x>>1,k.y>>1))

func diagonal(start:Vector3,end:Vector3,width:int)->Dictionary:
	var a:=cell(start*2.)
	var delta:=cell(end*2.)-a
	var dx:=1 if delta.x>=0 else -1
	var dz:=1 if delta.y>=0 else -1
	var length:=maxi(0,roundi((absi(delta.x)+absi(delta.y))*.5))
	var result:={}
	for step in range(-width,length+width+1):
		for cross_index in range(-width,width+1):
			var k:=a+Vector2i(dx*step,dz*(step+cross_index))
			var mask:=0
			for i in 4:
				var u:float=step+dx*EDGES[i].x
				var v:float=step+cross_index+dz*EDGES[i].y
				if absf(u-v)<width and u+v> -1. and u+v<2.*length+1.:mask|=1<<i
			if mask:
				var id:=ink(center(k)*.5)
				if id!="":result[id]=mask
	return result

func copy_state()->Dictionary:
	return {"levels":levels.duplicate(),"finishes":finishes.duplicate(),"links":links.duplicate()}

func snapshot()->Dictionary:
	var data:={}
	for pair in [["levels",levels],["links",links],["finishes",finishes]]:
		var rows:=[]
		for k in pair[1]:rows.append([k.x,k.y,pair[1][k]])
		data[pair[0]]=rows
	return data

func decode(data:Variant)->Dictionary:
	if not data is Dictionary:return {}
	var out:={}
	for key in ["levels","links","finishes"]:
		var rows=data.get(key)
		if not rows is Array or rows.size()>12000:return {}
		var table:={}
		for row in rows:
			if not row is Array or row.size()!=3:return {}
			for v in row:
				if not (v is float or v is int) or not is_finite(v) or absf(v)>8192 or v!=floor(v):return {}
			var k:=Vector2i(row[0],row[1])
			var value:=int(row[2])
			if table.has(k):return {}
			if key=="finishes":
				if not land(center(k)*.5,.249) or value<1 or value>=MIX*2:return {}
				if value<MIX and (value>6 or river.garden.inside(center(k)*.5)):return {}
				for i in 4:
					if sector(value,i)>6:return {}
			elif not buildable(k):return {}
			elif key=="links":
				if value<0 or value>7:return {}
			elif value<1 or value>LIMIT:return {}
			table[k]=value
		out[key]=table
	var seen:={}
	for a in out.links:
		var h:=native(a)+float(out.levels.get(a,0))*RISE
		var cells:=footprint(a,out.links[a]%4,true)
		for i in cells.size():
			var k:=cells[i]
			if seen.has(k) or not buildable(k):return {}
			if native(k)+float(out.levels.get(k,0))*RISE!=h+(RISE if i>=8 else 0.):return {}
			seen[k]=true
	return out

# The garden's finish map is restored separately by town_save. Compare it
# with the tiles last drawn here so both kinds of edit refresh together.
var drawn_tiles:={}

func restore(data:Dictionary,later:=false):
	for id in differing(drawn_tiles,river.garden.tiles):
		var key:=tile_key(id)
		mark(Vector2i(key.x>>1,key.y>>1))
	drawn_tiles=river.garden.tiles.duplicate()
	for k in differing(levels,data.levels):mark(k)
	for k in differing(finishes,data.finishes):mark(Vector2i(k.x>>1,k.y>>1))
	for a in differing(links,data.links):
		for table in [links,data.links]:
			if table.has(a):
				for k in footprint(a,table[a]%4,true):mark(k)
	levels=data.levels.duplicate()
	links=data.links.duplicate()
	finishes=data.finishes.duplicate()
	index_links()
	flush(true,later)

func differing(before:Dictionary,after:Dictionary)->Array:
	var keys:=[]
	for k in before:
		if after.get(k)!=before[k]:keys.append(k)
	for k in after:
		if not before.has(k):keys.append(k)
	return keys

# Collision always follows immediately. Pass later while brushing to spread
# the decorative geometry over the next few frames.
func flush(geometry:=true,later:=false):
	for k in unshaped:shape_cell(k)
	unshaped.clear()
	if not later:settle(INF)
	if not touched.has_area():return
	var area:=touched
	touched=Rect2()
	if river.district:river.district.replant()
	if geometry:
		for npc in get_tree().get_nodes_in_group("villagers"):npc.touch(area)
	var beach=river.get_parent().beach
	if is_instance_valid(beach):
		for shell in beach.shells:
			var painted:=tile(ink(shell.position)) if ink(shell.position)!="" else 0
			shell.position.y=height(shell.position)+(.078 if painted else .024)

func _process(_delta:float):
	settle(BUDGET_MS)

# Finish queued visuals within a time limit. A batch keeps showing its old
# mesh until every changed piece is ready, so edits never leave a gap.
func settle(budget:float):
	if dirty.is_empty() and changed_margins.is_empty():return
	var stop:=Time.get_ticks_usec()+budget*1000.
	for chunk in dirty.keys():
		var waiting:Dictionary=dirty[chunk]
		for k in waiting.keys():
			emit_cell(k)
			waiting.erase(k)
			if Time.get_ticks_usec()>stop:return
		dirty.erase(chunk)
		join_chunk(chunk)
		if garden_paths.has(chunk):refresh_path(chunk)
		if Time.get_ticks_usec()>stop:return
	for chunk in changed_margins.keys():
		var waiting:Dictionary=changed_margins[chunk]
		for i in waiting.keys():
			emit_margin(chunk,i)
			waiting.erase(i)
			if Time.get_ticks_usec()>stop:return
		changed_margins.erase(chunk)
		join_margin(chunk)
		if Time.get_ticks_usec()>stop:return

var st:SurfaceTool
var body:StaticBody3D
var count:=0

# UV.y carries exposed north/east/south/west edges. UV2 is local
# to the whole metre patch, including when split into painted triangles.
var hem:=0
var hem_origin:=Vector3.ZERO
var ramp_axis:=Vector3.ZERO

func fabric_uv(point:Vector3,finish:int):
	st.set_uv(Vector2(finish,hem))
	var local:=point-hem_origin
	if hem==16:
		st.set_uv2(Vector2(local.dot(ramp_axis),local.y*sqrt(5.)))
	else:
		st.set_uv2(Vector2(local.x,local.z))

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,finish:int):
	var normal:=(b-a).cross(d-a).normalized()
	for point in [a,d,c,a,c,b]:
		st.set_normal(-normal if (finish>=7 and finish<15) or finish==27 else normal)
		fabric_uv(point,finish)
		st.add_vertex(point)
	count+=1

# Round only exposed corners. The shared edge of adjacent cells stays
# fixed, even across chunk boundaries. The walkable grid is unchanged.
func rounded(point:Vector3)->Vector3:
	var d:=point-hem_origin
	var x:=clampf(d.x,.41,.59)
	var z:=clampf(d.z,.41,.59)
	if (hem & (8 if d.x<.5 else 2)) and (hem & (1 if d.z<.5 else 4)):
		var delta:=Vector3(d.x-x,0,d.z-z)
		point+=delta.limit_length(.41)-delta
	return point

func cap_face(a:Vector3,b:Vector3,c:Vector3,finish:int,depth:int):
	if depth>0:
		var ab:=(a+b)*.5
		var bc:=(b+c)*.5
		var ca:=(c+a)*.5
		cap_face(a,ab,ca,finish,depth-1)
		cap_face(ab,b,bc,finish,depth-1)
		cap_face(ca,bc,c,finish,depth-1)
		cap_face(ab,bc,ca,finish,depth-1)
		return
	for point in [a,b,c]:
		var d:Vector3=point-hem_origin
		var edge:=((hem&1 and d.z<.001) or (hem&2 and d.x>.999) or (hem&4 and d.z>.999) or (hem&8 and d.x<.001))
		st.set_normal(Vector3.UP)
		fabric_uv(point,finish)
		st.add_vertex(rounded(point)-Vector3.UP*(.037 if edge else 0.))
	count+=1

func lip_direction(point:Vector3,out:Vector3)->Vector3:
	var d:=point-hem_origin
	var delta:=Vector3(d.x-clampf(d.x,.41,.59),0,d.z-clampf(d.z,.41,.59))
	if (hem & (8 if d.x<.5 else 2)) and (hem & (1 if d.z<.5 else 4)):
		return delta.normalized()
	return out

const PATCHWORK:=preload("res://terrain/patchwork.gd")
var turf:=PATCHWORK.new()
var banks:=PATCHWORK.new()
var meadow:=preload("res://terrain/meadow.gd").new()
var margins:={}
var margin_cells:={}
var changed_margins:={}
var foliage:={}

func register_rim(ring:Array[Vector3],transform_to_river:Transform3D):
	for i in ring.size():
		var a:=transform_to_river*ring[i-1]
		var b:=transform_to_river*ring[i]
		var lip:=(a+b)*.5
		if absf(lip.z)<1.62 and lip.y<.1:continue
		if absf(lip.x-30.)<1.61 and lip.z< -5.:continue
		if lip.x>1.7 and lip.x<6. and lip.y>1.:continue
		var out:=Vector3.UP.cross(b-a).normalized()
		add_margin(lip,out,a.distance_to(b))

func add_margin(lip:Vector3,out:Vector3,width:float):
	# Nothing grows through the foot of the arched bridge.
	if river.district and absf(lip.z)<3. and absf(lip.x-river.district.BRIDGE.y)<2.:return
	var k:=cell(lip)
	var chunk:=Vector2i(k.x>>3,k.y>>3)
	if not margins.has(chunk):margins[chunk]=[]
	margins[chunk].append([lip,out,width])
	# Roots can reach into a neighbouring metre, across the batch edge.
	for x in range(k.x-1,k.x+2):
		for z in range(k.y-1,k.y+2):
			var cell_key:=Vector2i(x,z)
			if not margin_cells.has(cell_key):margin_cells[cell_key]=[]
			margin_cells[cell_key].append([chunk,margins[chunk].size()-1])

func plant_banks():
	for x in 20:
		for z in [-27.,-11.]:
			if z==-11. and absf(x-7.5)<1.7:continue
			add_margin(Vector3(22.5+x,1.5 if z< -19 else 0.,z),Vector3.FORWARD if z< -19 else Vector3.BACK,1.)
	for chunk in margins:
		for i in margins[chunk].size():emit_margin(chunk,i)
		join_margin(chunk)

func emit_margin(chunk:Vector2i,i:int):
	var batch:=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	meadow.begin(batch)
	var patch:Array=margins[chunk][i]
	meadow.patch(self,patch[0],patch[1],patch[2],false)
	meadow.st=null
	banks.store([chunk,i],batch,meadow.faces==0)

func join_margin(chunk:Vector2i):
	var keys:=[]
	for i in margins[chunk].size():keys.append([chunk,i])
	swap_mesh(foliage,chunk,banks.join(keys))

# Replace one decorative batch in place.
func swap_mesh(table:Dictionary,chunk:Vector2i,mesh:ArrayMesh):
	if mesh==null:
		if table.has(chunk):
			var old=table[chunk]
			remove_child(old)
			old.queue_free()
			table.erase(chunk)
		return
	if not table.has(chunk):
		var node:=MeshInstance3D.new()
		node.material_override=surface
		add_child(node)
		table[chunk]=node
	table[chunk].mesh=mesh

var joinery:=preload("res://terrain/joinery.gd").new()
var cobbles:=preload("res://terrain/cobbles.gd").new()
var fieldstone:=preload("res://terrain/fieldstone.gd").new()

func cliff(p:Vector3,rise:float):
	var corners:=[Vector3.ZERO,Vector3.RIGHT,Vector3.RIGHT+Vector3.BACK,Vector3.BACK]
	for i in 4:
		var start:Vector3=p+corners[i]
		var end:Vector3=p+corners[(i+1)%4]
		var neighbor:Vector2i=cell(p)+DIR[i]
		if not (hem & (1<<i)):
			# A raised approach has no turf hem beneath the connector.
			# Continue its stone plinth only up to the lower landing.
			var low:=base(neighbor)
			var high:=p.y+rise
			if spans.has(neighbor):low+=RISE
			if low<high:
				fieldstone.build(st,self,start,end,low,high)
			quad(start,end,end+Vector3.UP*rise,start+Vector3.UP*rise,9)
			continue
		fieldstone.build(st,self,start,end,base(neighbor),p.y+rise)
		meadow.begin(st)
		meadow.patch(self,(start+end)*.5+Vector3.UP*rise,(end-start).cross(Vector3.DOWN),1.,true)
		meadow.st=null
		for j in 8:
			var a:=rounded(start.lerp(end,j/8.))
			var b:=rounded(start.lerp(end,(j+1)/8.))
			var out:=(end-start).cross(Vector3.DOWN)
			var normal_a:=lip_direction(a,out)
			var normal_b:=lip_direction(b,out)
			var va:=a+Vector3.UP*(rise-.028)
			var vb:=b+Vector3.UP*(rise-.028)
			var last_a:=a
			var last_b:=b
			for layer in [Vector2(.233,-.012),Vector2(.164,.066),Vector2(.094,.098),Vector2(.035,.069),Vector2.ZERO]:
				var next_a:Vector3=va-Vector3.UP*layer.x+normal_a*layer.y
				var next_b:Vector3=vb-Vector3.UP*layer.x+normal_b*layer.y
				quad(last_a,last_b,next_b,next_a,9)
				last_a=next_a
				last_b=next_b

func triangle(p:Vector3,i:int,finish:int):
	var corners:=[Vector3.ZERO,Vector3.RIGHT,Vector3.RIGHT+Vector3.BACK,Vector3.BACK]
	if hem>0:
		cap_face(p+Vector3(.25,0,.25),p+corners[i]*.5,p+corners[(i+1)%4]*.5,finish,2)
		return
	for point in [p+Vector3(.25,0,.25),p+corners[i]*.5,p+corners[(i+1)%4]*.5]:
		st.set_normal(Vector3.UP)
		fabric_uv(point,finish)
		st.add_vertex(point)
	count+=1

func top(p:Vector3,dx:Vector3,dz:Vector3,finish:int):
	quad(p,p+dz,p+dz+dx,p+dx,finish)

func sides(p:Vector3,dx:Vector3,dz:Vector3,lo:float,hi:float,finish:=7):
	var a:=p+Vector3.UP*lo
	var b:=p+dz+Vector3.UP*hi
	quad(p,p+dx,a+dx,a,finish)
	quad(p+dz,b,b+dx,p+dz+dx,finish)
	quad(p,a,b,p+dz,finish)
	quad(p+dx,p+dx+dz,b+dx,a+dx,finish)

func collider(shape:Shape3D,at:Vector3)->CollisionShape3D:
	var node:=CollisionShape3D.new()
	node.shape=shape
	node.position=at
	body.add_child(node)
	return node

# Soft turf return over the ramp's fieldstone edge.
func slope_trim(start:Vector3,out:Vector3,run:Vector3):
	var profile:=[Vector2(-.012,-.151),Vector2(.072,-.14),Vector2(.096,-.09),Vector2(.083,-.045),Vector2(.052,-.004),Vector2(0.,.018)]
	var finish:=16
	for i in 12:
		var a:=start+run*i/12.
		var b:=start+run*(i+1)/12.
		for j in profile.size()-1:
			var u:Vector3=out*profile[j].x+Vector3.UP*profile[j].y
			var v:Vector3=out*profile[j+1].x+Vector3.UP*profile[j+1].y
			if run.cross(Vector3.UP).dot(out)>0.:
				quad(a+u,a+v,b+v,b+u,finish)
			else:
				quad(a+u,b+u,b+v,a+v,finish)

# Use a closed prism, including a short skirt below the lower lawn.
func slope_shape(p:Vector3,dx:Vector3,dz:Vector3)->CollisionShape3D:
	var shape:=ConvexPolygonShape3D.new()
	var up:=Vector3.UP*RISE
	var bottom:=p-Vector3.UP*.12
	shape.points=PackedVector3Array([bottom,bottom+dx,bottom+dz,bottom+dx+dz,p,p+dx,p+dz+up,p+dx+dz+up])
	return collider(shape,Vector3.ZERO)

func slope(p:Vector3,dx:Vector3,dz:Vector3,stairs:bool,authored:=false):
	var up:=Vector3.UP*RISE
	var bottom:=p-Vector3.UP*.12
	if stairs:
		sides(bottom,dx,dz,.12,RISE+.12,27)
		top(p-up*.12,dx,dz+up,27)
		if not authored:joinery.flight(st,p,dx,dz,up)
		return
	sides(bottom,dx,dz,.12,RISE+.12,9)
	fieldstone.support(st,p,dz,-dx.normalized(),false)
	fieldstone.support(st,p+dx,dz,dx.normalized(),false)
	if authored:return
	slope_trim(p,-dx.normalized(),dz+up)
	slope_trim(p+dx,dx.normalized(),dz+up)
	meadow.begin(st)
	meadow.ramp(p,dx,dz+up)
	meadow.st=null
	hem=16
	hem_origin=p
	ramp_axis=dx.normalized()
	for i in 12:top(p+(dz+up)*i/12.+Vector3.UP*.018,dx,(dz+up)/12.,1)
	hem=0

func new_body()->StaticBody3D:
	var node:=StaticBody3D.new()
	node.collision_layer=1|MASK
	add_child(node)
	return node

func begin_chunk():
	body=new_body()
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0

func finish_chunk():
	if count>0:
		var mesh:=MeshInstance3D.new()
		st.index()
		mesh.mesh=st.commit()
		mesh.material_override=surface
		body.add_child(mesh)
	st=null
	fieldstone.mesh=null

# Original terrace paving lives outside the editable chunk dictionary.
# Only rebuild a strip when a paint or elevation edit changes its visibility.
var garden_paths:={}
var path_shapes:={}
var path_nodes:={}

func garden_path(at:Vector3)->bool:
	var v:Vector3=at-river.garden.ORIGIN
	if river.garden.connector(v):return false
	var d:=absf(v.x-clampf((v.z-4.6)*.79-5.,-5.,-2.))
	if v.z<0.:d=Vector2(v.x+5.,v.z).length()*.65
	if v.x> -3.4 and v.x<6.2 and v.z>3.94:
		d=minf(d,absf(v.z-5.84+.054*(v.x-1.)*(v.x-1.))*1.24)
	return d<1.36

func refresh_path(chunk:Vector2i):
	var visible_cells:={}
	for key in garden_paths[chunk]:
		var mid:=center(key)*.5
		if levels.has(cell(mid)) or spans.has(cell(mid)):continue
		var value:=tile(river.garden.cell(mid))
		var mask:=0
		for i in 4:
			if sector(value,i)==0:mask|=1<<i
		if mask:visible_cells[key]=mask
	if path_shapes.get(chunk)==visible_cells:return
	path_shapes[chunk]=visible_cells
	if path_nodes.has(chunk):
		var old=path_nodes[chunk]
		remove_child(old)
		old.queue_free()
		path_nodes.erase(chunk)
	if visible_cells.is_empty():return
	var batch:=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for key in visible_cells:
		var point:=Vector3(key.x*.5,0,key.y*.5)
		point.y=river.garden.height(point+Vector3(.25,0,.25))+.004
		cobbles.pave(batch,self,point,visible_cells[key],false)
	var instance:=MeshInstance3D.new()
	batch.index()
	instance.mesh=batch.commit()
	instance.material_override=surface
	add_child(instance)
	path_nodes[chunk]=instance

func authored_slopes():
	for i in 1280:
		var key:=tile_key(str(i))
		var mid:=center(key)*.5
		if not garden_path(mid):continue
		var chunk:=Vector2i(key.x>>4,key.y>>4)
		if not garden_paths.has(chunk):garden_paths[chunk]=[]
		garden_paths[chunk].append(key)
	for chunk in garden_paths:refresh_path(chunk)
	begin_chunk()
	for x in [-5.,5.]:
		var foot:Vector3=river.garden.ORIGIN+Vector3(x+1.5,0,4)
		slope_shape(foot,Vector3.LEFT*3.,Vector3.FORWARD*4.)
		slope(foot,Vector3.LEFT*3.,Vector3.FORWARD*4.,x<0,true)
	finish_chunk()

# Keep path stones clear of the bottom step, posts and top landing.
func clear_stairs(key:Vector2i,points:Array)->Array:
	var at:=center(key)*.5
	var k:=cell(at)
	var frame:=[]
	if anchors.has(k) and links[anchors[k]]>=4:frame=slope_frame(anchors[k])
	else:
		var q:Vector3=at-river.garden.ORIGIN
		if absf(q.x+5.)<2. and q.z>-1. and q.z<5.:frame=[river.garden.ORIGIN+Vector3(-3.5,0,4),Vector3.LEFT*3.,Vector3.FORWARD*4.]
	if frame.is_empty():return points
	var ahead:Vector3=frame[2].normalized()
	var length:float=frame[2].length()
	for i in points.size():
		var reach:float=(points[i]-frame[0]).dot(ahead)
		if reach<length*.5:points[i]-=ahead*maxf(0.,reach+.17)
		else:points[i]+=ahead*maxf(0.,length+.1-reach)
	return points

# A placed connector starts at the low outside corner of its anchor cell.
func slope_frame(k:Vector2i)->Array:
	var turn:int=links[k]%4
	var dir:Vector2i=DIR[turn]
	var right:Vector2i=DIR[(turn+1)%4]
	var f:=Vector3(dir.x,0,dir.y)
	var r:=Vector3(right.x,0,right.y)
	return [Vector3(k.x+.5,base(k),k.y+.5)-(f+r)*.5,r*2.,f*3.]

func shape_cell(k:Vector2i):
	for old in colliders.get(k,[]):
		old.get_parent().remove_child(old)
		old.queue_free()
	colliders.erase(k)
	var rise:=float(levels.get(k,0))*RISE
	if rise==0. and not links.has(k):return
	var chunk:=Vector2i(k.x>>3,k.y>>3)
	if not chunks.has(chunk):chunks[chunk]=new_body()
	body=chunks[chunk]
	var shapes:=[]
	if rise>0.:
		var box:=BoxShape3D.new()
		box.size=Vector3(1.,rise,1.)
		shapes.append(collider(box,Vector3(k.x+.5,native(k)+rise*.5,k.y+.5)))
	if links.has(k):
		var frame:=slope_frame(k)
		shapes.append(slope_shape(frame[0],frame[1],frame[2]))
	colliders[k]=shapes

# Join every cached cell of an 8 m chunk into its single visible mesh.
func join_chunk(chunk:Vector2i):
	var keys:=[]
	var solid:=false
	for z in 8:
		for x in 8:
			var k:=chunk*8+Vector2i(x,z)
			keys.append(k)
			solid=solid or colliders.has(k)
	var mesh:=turf.join(keys)
	if mesh==null and not solid:
		if chunks.has(chunk):
			var old=chunks[chunk]
			remove_child(old)
			old.queue_free()
			chunks.erase(chunk)
		return
	if not chunks.has(chunk):chunks[chunk]=new_body()
	var node:MeshInstance3D=chunks[chunk].get_node_or_null("Surface")
	if node==null:
		node=MeshInstance3D.new()
		node.name="Surface"
		node.material_override=surface
		chunks[chunk].add_child(node)
	node.mesh=mesh

func emit_cell(k:Vector2i):
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0
	draw_cell(k)
	turf.store(k,st,count==0)
	st=null
	fieldstone.mesh=null
	hem=0

func draw_cell(k:Vector2i):
	hem=0
	var ground:=native(k)
	var rise:=float(levels.get(k,0))*RISE
	var p:=Vector3(k.x,ground,k.y)
	# Anchor grain and turf before any face, or it depends on drawing order.
	hem_origin=p
	if links.has(k):
		var frame:=slope_frame(k)
		slope(frame[0],frame[1],frame[2],links[k]>=4)
	if spans.has(k):
		# The closed timber skirt continues through raised approaches.
		# Keep the underlying paint in the save, hidden until removal.
		if rise==0.:return
		if links[spans[k]]>=4:
			sides(p,Vector3.RIGHT,Vector3.BACK,rise,rise,27)
			top(p+Vector3.UP*rise,Vector3.RIGHT,Vector3.BACK,27)
			return
	if rise>0. and not spans.has(k):
		for side in 4:
			var neighbor:Vector2i=k+DIR[side]
			if base(neighbor)<ground+rise and not spans.has(neighbor):
				hem|=1<<side
	if rise>0.:cliff(p,rise)
	for j in 2:
		for i in 2:
			var key:=k*2+Vector2i(i,j)
			var at:=p+Vector3(i*.5,rise,j*.5)
			var finish:=int(finishes.get(key,0))
			var garden_cell:bool=river.garden.inside(at+Vector3(.25,0,.25))
			if garden_cell and finish==0:
				var id:String=river.garden.cell(at+Vector3(.25,0,.25))
				if river.garden.tiles.get(id,0)==3:finish=3
				elif rise>0. and not river.garden.tiles.has(id) and garden_path(at+Vector3(.25,0,.25)):finish=3
			if rise==0. and finish==0:continue
			var offset:=.009 if rise>0. or garden_cell else .058
			var top_at:=at+Vector3.UP*offset
			if (finish==1 or (finish==0 and rise>0. and not garden_cell)) and not anchors.has(k):
				meadow.begin(st)
				meadow.pile(top_at)
				meadow.st=null
			var mask:=0
			var paved:=false
			for edge in 4:
				if sector(finish,edge)==3:mask|=1<<edge
				if sector(finish,edge)==4:paved=true
			if paved and plaza and plaza.stones.has(key):
				plaza.draw(st,key,at.y)
				count+=1
			if mask:cobbles.pave(st,self,top_at,mask,hem>0)
			if finish>=MIX or hem>0:
				for face in 4:
					var value:=sector(finish,face) if finish>=MIX else finish
					if value==0 and rise==0.:continue
					if value==4 and rise==0. and plaza and plaza.covers(at+Vector3(.25,0,.25)):continue
					triangle(top_at,face,value if value!=0 or garden_cell else 1)
			elif finish!=4 or rise>0. or not plaza or not plaza.covers(at+Vector3(.25,0,.25)):
				top(top_at,Vector3.RIGHT*.5,Vector3.BACK*.5,finish if finish>0 or garden_cell else 1)
