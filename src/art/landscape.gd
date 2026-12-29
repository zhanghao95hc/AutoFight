extends Node3D

const Forms = preload("res://src/art/forms.gd")
const Grid = preload("res://src/core/grid.gd")
const PINES = ["#123a39","#195049","#255c4a","#366944"]
const WOOD = ["#915638","#ac7044","#b37b52","#95603e","#774431"]
const ROCK = ["#595e5b","#737265","#7d817a","#4d5859"]
const SOD = ["#888f50","#929957","#949756","#878f52","#93995a"]
const EARTH = ["#b19866","#bba571","#bd9e69","#ad9260"]
var rng := RandomNumberGenerator.new()
var forms := Forms.new()
var glints: Node3D

static func world(p: Vector2i, g: Grid) -> Vector3:
	var height: float = {"hill":0.18,"river":-0.08,"bridge":0.04}.get(g.at(p),0.0)
	return Vector3(p.x-4.5,height,p.y-3.5)

func _pick(list: Array) -> Color:
	return Color(list[rng.randi_range(0,list.size()-1)])

func _r(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func _stone(p: Vector3,s: float) -> void:
	forms.taper(p,Vector3(s*1.25,s*_r(0.65,1.1),s),_pick(ROCK),Vector3(_r(-20,20),_r(-70,70),_r(-16,16)))

func _pine(p: Vector3,h: float, copper := false) -> void:
	forms.post(p+Vector3.UP*h*0.28,Vector3(0.09,0.57,0.09)*h,Color("#50382b"))
	var c := _pick(["#944024","#c65c24","#ce812a"]) if copper else _pick(PINES)
	for i in 4:
		var w := h*(0.55-0.089*i)
		forms.point(p+Vector3.UP*h*(0.40+i*0.145),Vector3(w,0.49*h,w),c.lightened(0.032*i),Vector3(0,_r(0,90),0))

func _flag(p: Vector3,red: bool) -> void:
	forms.post(p+Vector3.UP*0.95,Vector3(0.055,1.9,0.055),Color("#845130"))
	forms.point(p+Vector3.UP*2.0,Vector3(0.15,0.31,0.15),Color("#e3b665"))
	forms.rod(p+Vector3(-0.4,1.78,0),p+Vector3(0.36,1.78,0),0.05,Color("#5c3c25"))
	var c := Color("#a72d20") if red else Color("#116275")
	forms.box(p+Vector3(0,1.35,0.05),Vector3(0.6,0.85,0.046),c)
	forms.box(p+Vector3(0,1.36,0.08),Vector3(0.20,0.20,0.02),Color("#ffce71"),Vector3(0,0,45))
	for d in [-1,1]:
		forms.box(p+Vector3(0.267*d,1.32,0.078),Vector3(0.022,0.81,0.012),Color("#d1a64c"))
		forms.box(p+Vector3(0.15*d,0.91,0.05),Vector3(0.29,0.23,0.04),c,Vector3(0,0,-20*d))

func _bridge() -> void:
	for side in [-1,1]:
		forms.box(Vector3(0.80*side,-0.16,0),Vector3(0.19,0.28,2.7),Color("#583a31"))
		for j in [-1,0,1]:
			var p := Vector3(0.96*side,0.10,j*0.91)
			forms.post(p,Vector3(0.135,0.67,0.135),Color("#603e2c"))
			forms.post(p+Vector3.UP*0.25,Vector3(0.148,0.085,0.148),Color("#c09b5b"))
			forms.post(p+Vector3.UP*0.34,Vector3(0.12,0.025,0.12),Color("#aa7342"))
			if j<1:
				var mid := p+Vector3(0,0.09,0.455)
				forms.rod(p+Vector3.UP*0.22,mid,0.035,Color("#d5ae6f"))
				forms.rod(mid,p+Vector3(0,0.22,0.91),0.035,Color("#d5ae6f"))
	for i in 12:
		var z := (i-5.5)/6.0
		forms.box(Vector3(0,-0.02,z),Vector3(_r(1.88,1.99),0.12,0.153),_pick(WOOD))
		for d in [-1,1]:
			forms.post(Vector3(0.79*d,0.047,z),Vector3(0.038,0.018,0.038),Color("#392e23"))
		for j in 4:
			forms.box(Vector3(_r(-0.68,0.68),0.042,z+_r(-0.05,0.05)),Vector3(_r(0.08,0.40),0.003,0.008),Color("#72482f"))

func _water() -> void:
	forms.box(Vector3(0,-0.26,0),Vector3(32,0.34,2.02),Color("#1c747a"))
	var ripples := Forms.new()
	for i in 450:
		var p := Vector3(_r(-10,10),-0.077,_r(-0.98,0.98))
		if absf(p.x)<1.18:
			continue
		var color := _pick(["#458d85","#369da0","#1a6778","#4a9d9d"])
		if absf(p.z)>0.80:
			color = _pick(["#86bbab","#afcfac","#469b84"])
		ripples.box(p,Vector3(_r(0.05,0.34),0.004,_r(0.008,0.037)),color)
	glints = Node3D.new()
	add_child(glints)
	ripples.bake(glints,false)
	_bridge()

func _tuft(p: Vector3, size: float) -> void:
	for i in [-1,0,1]:
		forms.point(p+Vector3(i*size*0.19,size*0.43,0),Vector3(size*0.25,size*_r(0.8,1.2),size*0.24),
			_pick(["#817f31","#a5a337","#d4b656","#668835"]),Vector3(_r(-24,24),0,i*-20))

func _tile(cell: Vector2i, grid: Grid) -> void:
	var t := grid.at(cell)
	if t in ["bridge","river"]:
		return
	var p := world(cell,grid)
	var x := cell.x
	var y := cell.y
	var path := x in [4,5] or (x in [3,6] and y in [2,5])
	var c := _pick(EARTH) if path else _pick(SOD)
	if t=="hill":
		c = Color("#cfaf77")
		forms.box(p-Vector3.UP*0.24,Vector3(0.985,0.39,0.985),Color("#776751"))
		for i in [-1,0,1]:
			forms.box(p+Vector3(i*0.32,-0.12,0.478),Vector3(0.306,0.19,0.065),_pick(ROCK))
		for i in [0,1]:
			for side in [-1,1]:
				forms.box(p+Vector3(0.09*side,0.009,0.26-i*0.115),Vector3(0.24,0.012,0.033),Color("#fff1a2"),Vector3(0,-31*side,0))
	else:
		forms.box(p-Vector3.UP*0.28,Vector3(0.993,0.47,0.993),Color("#6e5940"))
	forms.box(p-Vector3.UP*0.05,Vector3(0.988,0.10,0.988),c)
	for i in 18:
		var at := p + Vector3(_r(-0.42,0.42),0.002,_r(-0.43,0.43))
		var mult := _r(0.90,1.09)
		forms.box(at,Vector3(_r(0.025,0.124),0.004,_r(0.022,0.075)),Color(c.r*mult,c.g*mult,c.b*mult),Vector3(0,_r(-36,45),0))
	if t=="meadow":
		for i in 32:
			_tuft(p+Vector3(_r(-0.43,0.43),0,_r(-0.42,0.42)),_r(0.19,0.35))
	elif t!="hill":
		for i in (1 if path else 3):
			var at := p+Vector3(_r(-0.4,0.4),0,_r(0.30,0.43)*(-1 if rng.randf()<0.5 else 1))
			if path:
				_stone(at,_r(0.04,0.08))
			else:
				_tuft(at,_r(0.065,0.16))

func build(grid: Grid) -> void:
	rng.seed = 2605 if grid.map_id=="M02" else 1203
	var river := grid.map_id=="M02"
	if river:
		_water()
	for side in [-1,1]:
		forms.box(Vector3(0,-0.82,side*8.0),Vector3(36,1.25,14.01 if river else 16.01),Color("#526139"))
	for y in 8:
		for x in 10:
			_tile(Vector2i(x,y),grid)
	# Uneven forest floor and a shallow scree margin. All dressing stays outside the 80 cells.
	for i in 1350:
		var p := Vector3(_r(-14,14),-0.18,_r(-11,11))
		if (absf(p.x)<5.45 and absf(p.z)<4.40) or (river and absf(p.z)<1.0):
			continue
		if absf(p.x)<1.38 and absf(p.z)<8.46:
			continue
		var far := absf(p.x)>6.55 or p.z< -5.6 or p.z>7
		var Vector3 := rng.randf()
		if Vector3<0.33 and (absf(p.x)>1.25 or absf(p.z)>8):
			_pine(p,_r(1.55,3.8) if far else _r(0.38,1.14),rng.randf()<0.18)
		elif Vector3<0.58:
			_stone(p,_r(0.42,1.55) if far else _r(0.18,0.62))
		else:
			forms.taper(p,Vector3(1.22,0.25,1.24),_pick(["#68753e","#485e3d","#445937","#374e39"]),Vector3(0,_r(0,40),0))
	for d in [-1,1]:
		for i in 45:
			var z := _r(-4.0,4.0)
			if river and absf(z)<1.05:
				continue
			_stone(Vector3(_r(5.13,5.47)*d,-0.115,z),_r(0.16,0.45))
		for i in 45:
			var x := _r(-5.0,5.0)
			if absf(x)>1.2:
				_tuft(Vector3(x,-0.16,_r(4.08,4.5)*d),_r(0.15,0.39))
		for i in 8:
			forms.box(Vector3(0,-0.16,(4.28+i*0.54)*d),Vector3(_r(1.74,2.24),0.09,0.53),_pick(EARTH))
		_flag(Vector3(-5.43,-0.12,d*2.6),d<0)
		_flag(Vector3(5.43,-0.12,d*2.6),d<0)
	forms.bake(self)

func animate(t: float) -> void:
	if glints:
		glints.position.x = 0.12*sin(t*0.65)
