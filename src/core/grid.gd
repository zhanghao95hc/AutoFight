extends RefCounted

const NONE := Vector2i(-1,-1)
const DIRS := [Vector2i(-1,-1), Vector2i(0,-1), Vector2i(1,-1),
	Vector2i(-1,0), Vector2i(1,0), Vector2i(-1,1), Vector2i(0,1), Vector2i(1,1)]
const NAMES := {"ground":"平地","meadow":"草丛","hill":"高地","river":"河流","bridge":"桥面","wall":"石墙","barrel":"油桶","rune":"法阵"}
var tiles := {}
var map_id: String
var _edges: Dictionary={}
var _terrain: Dictionary={}

func _init(id := "M02",mirror:=false) -> void:
	map_id = id
	if id == "M01":
		for s in ["B2","I2","B7","I7"]:
			tiles[cell(s)] = "hill"
		for s in ["C3","H3","C6","H6"]:
			tiles[cell(s)] = "meadow"
	elif id=="M03" or id=="M05":
		var court:=id=="M03"
		for p in (["D4","D5","G4","G5"] if court else ["A4","J4"]):
			tiles[cell(p)]="wall"
		for p in (["B4","I5"] if court else ["C5","H5"]):
			tiles[cell(p)]="rune"
		for p in (["C2","H2","C7","H7"] if court else ["B2","I2","B7","I7"]):
			tiles[cell(p)]="hill"
	elif id=="M04":
		for s in ["C4","D5","G4","H5"]:
			tiles[cell(s)]="barrel"
		for s in ["E4","F5"]:
			tiles[cell(s)]="wall"
		for s in ["B3","I3","B6","I6"]:
			tiles[cell(s)]="meadow"
	else:
		for s in ["D1","G1","D8","G8"]:
			tiles[cell(s)] = "hill"
		for y in [3,4]:
			for x in 10:
				tiles[Vector2i(x,y)] = "bridge" if x in [4,5] else "river"

	if mirror:
		var flipped: Dictionary={}
		for tile in tiles:
			flipped[Vector2i(9-tile.x,tile.y)]=tiles[tile]
		tiles=flipped

static func cell(s: String) -> Vector2i:
	return Vector2i(s.unicode_at(0)-65, int(s.substr(1))-1)

static func label(p: Vector2i) -> String:
	return char(65+p.x) + str(p.y+1)

static func dist(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x-b.x), absi(a.y-b.y))

static func rank_cell(p: Vector2i) -> int:
	return p.y*10 + p.x

func at(p: Vector2i) -> String:
	return tiles.get(p, "ground")

func valid(p: Vector2i) -> bool:
	return inside(p) and at(p) not in ["wall","barrel"]

static func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < 10 and p.y >= 0 and p.y < 8

func cost(p: Vector2i) -> int:
	return 16 if at(p) == "river" else 8

func radius(p: Vector2i, base: int) -> int:
	return base + 1 if base >= 3 and at(p) == "hill" else base

func can_step(p: Vector2i, q: Vector2i) -> bool:
	if dist(p,q)!=1 or not valid(q):
		return false
	return p.x==q.x or p.y==q.y or (valid(Vector2i(p.x,q.y)) and valid(Vector2i(q.x,p.y)))

# Replays never change walls. Exploding barrels alter movement, not sight.
# A replay owns one grid. The cache is discarded on restore, never serialized.
var _rays: Dictionary={}
func sight(a: Vector2i, b: Vector2i) -> bool:
	if not replay_cache:return _trace(a,b)
	var key:=Vector4i(a.x,a.y,b.x,b.y)
	if not _rays.has(key):_rays[key]=_trace(a,b)
	return _rays[key]

# Supercover ray. Compare boundary times by cross multiplication, including corners.
func _trace(a: Vector2i, b: Vector2i) -> bool:
	var d := (b-a).abs()
	var step := (b-a).sign()
	var p := a
	var i := 0
	var j := 0
	while p != b:
		var dx := (2*i+1)*d.y
		var dy := (2*j+1)*d.x
		var next := p
		if dx <= dy:
			next.x += step.x
			i += 1
		if dx >= dy:
			next.y += step.y
			j += 1
		if not inside(next) or at(next)=="wall":
			return false
		if next.x!=p.x and next.y!=p.y and (at(Vector2i(next.x,p.y))=="wall" or at(Vector2i(p.x,next.y))=="wall"):
			return false
		p = next
	return true

func in_range(a: Vector2i, b: Vector2i, r: int) -> bool:
	return dist(a,b) <= r and sight(a,b)

func _neighbors(p: Vector2i) -> Array:
	if not _edges.has(p):
		var adj: Array=[]
		for dir in DIRS:
			var q: Vector2i=p+dir
			if can_step(p,q):adj.append(q)
		_edges[p]=adj
	return _edges[p]

# Memoize only during deterministic playback. Keyed by full board and path
# constraints, never by hash alone. Cleared when a wall or barrel changes.
var replay_cache:=false
var _routes: Dictionary={}

# Search a set of legal attack squares. Keep equal-cost solutions until the
# destination and the lexicographically earliest full route have been decided.
func route(start: Vector2i, goal: Vector2i, reach: int, occupied: Dictionary,
		leash := NONE, bonus := true, rules: Dictionary={}) -> Dictionary:
	if tiles!=_terrain:
		_terrain=tiles.duplicate()
		_edges.clear()
		_routes.clear()
	if not replay_cache:return _route(start,goal,reach,occupied,leash,bonus,rules)
	var key:=[start,goal,reach,occupied.keys(),leash,bonus,rules.duplicate(true)]
	if _routes.has(key):return _routes[key].duplicate(true)
	var result:=_route(start,goal,reach,occupied,leash,bonus,rules)
	if _routes.size()>=1024:_routes.clear()
	_routes[key]=result.duplicate(true)
	return result

func _route(start: Vector2i,goal: Vector2i,reach: int,occupied: Dictionary,leash: Vector2i,bonus: bool,rules: Dictionary) -> Dictionary:
	var avoided: Array=rules.get("avoid_rows",[])
	if reach==1 and dist(start,goal)>1:
		var available:=false
		for dir in DIRS:
			var q: Vector2i=goal+dir
			if valid(q) and not occupied.has(q) and q.y not in avoided and (leash==NONE or dist(leash,q)<=1):
				available=true
				break
		if not available:return {}
	var max_r := reach + (1 if bonus and reach >= 3 else 0)
	var stride: int=rules.get("stride",8)
	var water: int=rules.get("water",16)
	var danger: Dictionary=rules.get("danger",{})
	var open := [{"p":start,"g":0,"f":0,"key":""}]
	# Lowest f at the back. Insert before equal priorities to preserve FIFO.
	var priority: Array[int]=[0]
	var flank: bool=rules.get("flank",false)
	var best := {start: [0,""]}
	var result := {}
	var limit := 1000000
	while not open.is_empty():
		var node: Dictionary = open.pop_back()
		priority.pop_back()
		if node.f > limit:
			break
		var p: Vector2i = node.p
		if best[p][1] != node.key:
			continue
		if (not flank or p.y<=2) and in_range(p,goal,radius(p,reach) if bonus else reach):
			if node.g < limit or rank_cell(p)<rank_cell(result.p) or (p==result.p and node.key < result.key):
				result = node
				limit = node.g
			continue
		for q: Vector2i in _neighbors(p):
			if occupied.has(q) or q.y in avoided or (leash!=NONE and dist(leash,q)>1):
				continue
			var g: int = node.g + (water if at(q)=="river" else stride)+int(danger.get(q,0))
			var f := g + maxi(0,dist(q,goal)-max_r)*stride
			if f>limit or (best.has(q) and best[q][0]<g):
				continue
			var key: String = node.key + char(40+rank_cell(q))
			if best.has(q) and best[q][0]==g and best[q][1]<=key:
				continue
			best[q] = [g,key]
			var insert:=priority.bsearch(-f)
			priority.insert(insert,-f)
			open.insert(insert,{"p":q,"g":g,"f":f,"key":key})
	# The tie-break string already encodes every visited cell. Materialize
	# only the winning path instead of copying every partial route.
	if result:
		var path: Array=[]
		var route_key: String=result.key
		for i in route_key.length():
			var cell_id:=route_key.unicode_at(i)-40
			@warning_ignore("integer_division")
			path.append(Vector2i(cell_id%10,cell_id/10))
		result.path=path
	return result
