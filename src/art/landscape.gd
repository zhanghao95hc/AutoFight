extends Node3D

const Forms = preload("res://src/art/forms.gd")
const Grid = preload("res://src/core/grid.gd")
const PINES = ["#123a39","#195049","#255c4a","#366944"]
const WOOD = ["#915638","#ac7044","#b37b52","#95603e","#774431"]
const ROCK = ["#595e5b","#737265","#7d817a","#4d5859"]
const SOD = ["#6f894d","#7c9852","#799354","#698651","#849754"]
const EARTH = ["#b19162","#bd9d6d","#b59264","#aa8a57"]
var rng := RandomNumberGenerator.new()
var forms := Forms.new()
var pigment:=preload("res://src/art/pigments.gd").new()
var glints: Node3D
var mill: Node3D
var sails: Node3D
var walls: Dictionary={}
var skyline: Array[Node3D]=[]
var bellows: Array[Node3D]=[]
var curtains: Array[Node3D]=[]
var last_turn:=-1
var barrels: Dictionary={}
var lamps: Array[Node3D]=[]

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
			if j!=0:
				forms.post(p+Vector3.UP*.40,Vector3(.12,.115,.12),Color("#ffcb59"))
				forms.point(p+Vector3.UP*.50,Vector3(.23,.13,.23),Color("#744329"))
			if j<1:
				var mid := p+Vector3(0,0.09,0.455)
				forms.rod(p+Vector3.UP*0.22,mid,0.035,Color("#d5ae6f"))
				forms.rod(mid,p+Vector3(0,0.22,0.91),0.035,Color("#d5ae6f"))
	for i in 12:
		var z := (i-5.5)/6.0
		var w:=_r(1.88,1.99)
		forms.box(Vector3(0,-0.02,z),Vector3(w,0.12,0.153),_pick(WOOD))
		pigment.bridge(z,w)
		for d in [-1,1]:
			forms.post(Vector3(0.79*d,0.047,z),Vector3(0.038,0.018,0.038),Color("#392e23"))


func _water() -> void:
	forms.box(Vector3(0,-0.25,0),Vector3(66,0.34,2.02),Color("#195871"))
	for side in [-1,1]:
		for i in 4:
			var x: float=(1.5+i)*side
			for d in [-1,1]:
				forms.box(Vector3(x,-.066,d*.948),Vector3(.82,.013,.036),Color("#87ced6"))
			for j in 2:
				forms.box(Vector3(x+.132*side,-.066,-.5+j),Vector3(.022,.017,.97),Color("#4b8799"))
	var ripples := Forms.new()
	for i in 450:
		var p := Vector3(_r(-10,10),-0.077,_r(-0.98,0.98))
		if absf(p.x)<1.18:
			continue
		var color := _pick(["#44a5ae","#32959f","#1a536b","#92d3cf"])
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
	if grid.map_id=="M03":
		c=_pick(["#668282","#748789","#667580"]) if not path else Color("#98a49c")
	elif grid.map_id=="M04":
		c=_pick(["#58525a","#6b5958","#50474c","#544f52"]) if not path else Color("#975742")
		for corner in [-1,1]:
			forms.post(p+Vector3(.39*corner,.009,.39),Vector3(.052,.02,.052),Color("#d89051"))
	elif grid.map_id=="M05":
		c=_pick(["#80645e","#836459","#79605b"]) if not path else Color("#9a7662")
	if t=="wall":
		var column:=Node3D.new()
		add_child(column)
		column.position=p
		walls[cell]=column
		var wall:=Forms.new()
		for i in 4:
			wall.box(Vector3.UP*(0.13+i*0.26),Vector3(0.91 if i%2==0 else 0.98,0.25,0.89),_pick(ROCK))
		wall.box(Vector3.UP*1.09,Vector3(1.0,0.105,0.97),Color("#37393a"))
		for side in [-1,1]:
			wall.box(Vector3(0,1.15,0),Vector3(.805,.025,.084),Color("#fff0c7"),Vector3(0,45*side,0))
			wall.box(Vector3(0,.895,.449*side),Vector3(.76,.108,.05),Color("#b89a6e"))
			wall.box(Vector3(.46*side,.895,0),Vector3(.05,.108,.76),Color("#b89a6e"))
		wall.bake(column)
	elif t=="barrel":
		var node:=Node3D.new()
		node.position=p
		add_child(node)
		barrels[cell]=node
		var drum:=Forms.new()
		drum.post(Vector3.UP*0.39,Vector3(0.61,0.78,0.61),Color("#a3361b"))
		for h in [0.09,0.65,0.77]:
			drum.post(Vector3.UP*h,Vector3(0.65,0.067,0.65),Color("#28282b"))
		drum.post(Vector3.UP*0.815,Vector3(0.54,0.035,0.54),Color("#472313"))
		drum.box(Vector3(0,0.40,0.304),Vector3(0.22,0.22,0.025),Color("#ffe36b"),Vector3(0,0,45))
		for d in [-1,1]:
			drum.point(Vector3(d*.061,.856,-.05),Vector3(.122,.12,.28),Color("#ff8c21"),Vector3(86,15*d,0))
		drum.point(Vector3(0.13,0.91,0),Vector3(0.13,0.31,0.16),Color("#ffb431"))
		drum.bake(node)
	if t=="hill":
		c = Color("#b5925a")
		# Inlaid corners and dark underlay keep the raised chevrons readable in sunlight.
		for d in [-1,1]:
			for e in [-1,1]:
				var edge:=p+Vector3(d*.44,.012,e*.44)
				forms.box(edge-Vector3(d*.10,0,0),Vector3(.25,.013,.048),Color("#f7d387"))
				forms.box(edge-Vector3(0,0,e*.10),Vector3(.048,.013,.25),Color("#f7d387"))
		forms.box(p-Vector3.UP*0.24,Vector3(0.985,0.39,0.985),Color("#776751"))
		for i in [-1,0,1]:
			forms.box(p+Vector3(i*0.32,-0.12,0.478),Vector3(0.306,0.19,0.065),_pick(ROCK))
		for i in [0,1]:
			for side in [-1,1]:
				var chevron:=p+Vector3(.12*side,.012,.10-i*.18)
				forms.box(chevron,Vector3(.34,.014,.102),Color("#664320"),Vector3(0,-31*side,0))
				forms.box(chevron+Vector3.UP*.013,Vector3(.30,.014,.052),Color("#fff3ac"),Vector3(0,-31*side,0))
	else:
		forms.box(p-Vector3.UP*0.28,Vector3(0.993,0.47,0.993),Color("#6e5940"))
	forms.box(p-Vector3.UP*.05,Vector3(.977,.10,.977),c.darkened(.51))
	pigment.top(p,grid.map_id,t,path,c)
	if t=="rune":
		var glow:=Color("#83fbff") if grid.map_id=="M03" else Color("#ffbc5e")
		forms.post(p+Vector3.UP*0.012,Vector3(0.93,0.022,0.93),Color("#303445"))
		forms.post(p+Vector3.UP*0.025,Vector3(0.82,0.01,0.82),glow)
		forms.post(p+Vector3.UP*0.032,Vector3(0.74,0.01,0.74),Color("#373747"))
		for i in 8:
			var a:=i*PI/4
			forms.box(p+Vector3(0.28*cos(a),0.046,0.28*sin(a)),Vector3(0.13,0.011,0.035),glow,Vector3(0,-45*i,0))
		forms.box(p+Vector3.UP*0.044,Vector3(0.2,0.018,0.2),glow,Vector3(0,45,0))
	elif t=="meadow":
		for i in 28:
			var angle:=TAU*i/28
			_tuft(p+Vector3(sin(angle),0,cos(angle))*_r(.26,.44),_r(.15,.29))
		for i in [-1,0,1]:
			forms.point(p+Vector3(.1*i,.024,0.),Vector3(.10,.26,.033),Color("#deedb2"),Vector3(90,0,-32*i))

func _border(river: bool) -> void:
	# Parquet slab with inset brass rulers. A break at the river keeps its flow visible.
	var edge:=Color("#1d2935")
	var alloy:=Color("#d5b677")
	for side in [-1,1]:
		for i in 10:
			var p:=Vector3(i-4.5,-.045,side*4.058)
			forms.box(p,Vector3(.999,.112,.113),edge)
			forms.box(p+Vector3.UP*.063,Vector3(.99,.022,.025),alloy)
			forms.post(p+Vector3(.49,.067,0),Vector3(.065,.044,.065),alloy)
		for j in 8:
			if river and j in [3,4]:continue
			var p:=Vector3(side*5.058,-.045,j-3.5)
			forms.box(p,Vector3(.113,.112,.999),edge)
			forms.box(p+Vector3.UP*.063,Vector3(.025,.022,.99),alloy)
			forms.post(p+Vector3(0,.067,.49),Vector3(.065,.044,.065),alloy)
		for d in [-1,1]:
			var p:=Vector3(5.046*side,.025,4.046*d)
			forms.box(p,Vector3(.208,.065,.208),alloy,Vector3(0,45,0))
			forms.box(p+Vector3.UP*.036,Vector3(.128,.025,.128),edge,Vector3(0,45,0))

func build(grid: Grid) -> void:
	rng.seed = 2605 if grid.map_id=="M02" else 1203
	var river := grid.map_id=="M02"
	var keep:=grid.map_id in ["M03","M04","M05"]
	var hot:=grid.map_id in ["M04","M05"]
	var edges: Array=[]
	for i in 4:
		var band:=Node3D.new()
		add_child(band)
		skyline.append(band)
		edges.append(Forms.new())
	if river:
		_water()
		_waystation()
	for side in [-1,1]:
		forms.box(Vector3(0,-0.82,side*15.0),Vector3(72,1.25,28.01 if river else 30.01),Color("#4d2925") if hot else Color("#374653") if keep else Color("#526139"))
	for y in 8:
		for x in 10:
			_tile(Vector2i(x,y),grid)
	# Uneven forest floor and a shallow scree margin. All dressing stays outside the 80 cells.
	for i in 650:
		var p:=Vector3(_r(12.0,24.0)*(-1 if i%2 else 1),-.18,_r(-14,14))
		if river and absf(p.z)<1.1:continue
		if keep:
			forms.taper(p,Vector3(2.23,_r(.64,3.4),1.98),_pick(["#4d342d","#51312b","#3d2629"] if hot else ["#465665","#525f63","#516967"]))
		else:
			_pine(p,_r(1.8,4.6),i%9==0)
	for i in 1350:
		var p := Vector3(_r(-14,14),-0.18,_r(-11,11))
		if (absf(p.x)<5.45 and absf(p.z)<4.40) or (river and absf(p.z)<1.0):
			continue
		if absf(p.x)<1.38 and absf(p.z)<8.46:
			continue
		var far := absf(p.x)>6.55 or p.z< -5.6 or p.z>7
		var dressing := rng.randf()
		if river and p.distance_to(Vector3(6.65,-0.18,1.9))<1.34:
			continue
		if keep and absf(p.x)<6.8 and p.z< -3.9:
			continue
		var plain:=forms
		var side_idx: int=(1 if p.x>0 else 3) if absf(p.x)*.8>absf(p.z) else (0 if p.z>0 else 2)
		if far:forms=edges[side_idx]
		if keep and not hot:
			forms.box(p,Vector3(.94,_r(.08,.48),.92),_pick(["#495e66","#3e5559","#4f696a"]),Vector3(0,_r(0,15),0))
		elif keep and hot:
			forms.taper(p,Vector3(1.32,_r(0.21,1.45) if far else 0.44,1.23),_pick(["#5c3c35","#4a3431","#382731","#69392c"]),Vector3(0,_r(0,48),0))
		elif dressing<0.33 and (absf(p.x)>1.25 or absf(p.z)>8):
			_pine(p,_r(1.55,3.8) if far else _r(0.38,1.14),rng.randf()<0.18)
		elif dressing<0.58:
			_stone(p,_r(0.42,1.55) if far else _r(0.18,0.62))
		else:
			forms.taper(p,Vector3(1.22,0.25,1.24),_pick(["#68753e","#485e3d","#445937","#374e39"]),Vector3(0,_r(0,40),0))
		forms=plain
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
		var plain:=forms
		for sign_x in [-1,1]:
			forms=edges[3 if sign_x<0 else 1]
			_flag(Vector3(sign_x*5.6,-0.12,d*2.6),d<0)
		forms=plain
	_border(river)
	forms.bake(self)
	if keep:
		forms=edges[2]
		if grid.map_id!="M04":_backdrop(hot)
		if hot:_foundry(grid.map_id=="M04")
		else:_mist()
	for i in 4:edges[i].bake(skyline[i])
	pigment.bake(self)

func expose_units(turn: int,sim,dt: float) -> void:
	if walls.is_empty():return
	var back: Vector2i=[Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT][turn]
	for tile in walls:
		var height:=1.0
		for u in sim.units:
			if u.hp and (u.pos==tile+back or u.act=="walk" and u.dest==tile+back):
				height=.31
				break
		var column: Node3D=walls[tile]
		column.scale.y=move_toward(column.scale.y,height,dt*9 if dt>0 else 1.0)

func orient(turn: int) -> void:
	if last_turn==turn:return
	last_turn=turn
	for i in skyline.size():
		skyline[i].visible=i!=turn

func _foundry(refinery: bool) -> void:
	var metal:=Color("#3d3036")
	var brass:=Color("#c47334")
	for side in [-1,1]:
		var hub:=Vector3(6.21*side,0,-1.21)
		var stand:=skyline[1 if side>0 else 3]
		var mount:=Forms.new()
		for i in 5:
			var p:=hub+Vector3(0,0,1.3*i-1.9)
			mount.box(p,Vector3(1.51,.31,1.29),metal)
			for k in 4:
				mount.box(p+Vector3(0,.18,.28*k-.41),Vector3(1.21,.07,.135),Color("#e35719"))
		mount.bake(stand)
		var pump:=Node3D.new()
		pump.position=hub+Vector3.UP*.24
		stand.add_child(pump)
		bellows.append(pump)
		for i in 6:
			mount.post(Vector3.UP*(.11+i*.16),Vector3(1.33-i*.06,.18,1.33-i*.06),metal if i%2 else brass)
		mount.box(Vector3.UP,Vector3(1.25,.16,1.19),brass)
		mount.bake(pump)
		if refinery:
			for i in 3:
				var base:=Vector3((2.2+i*1.57)*side,0,-5.66)
				forms.post(base+Vector3.UP*.82,Vector3(1.44,1.96,1.44),Color("#83371d"))
				for j in 3:forms.post(base+Vector3.UP*(.13+j*.81),Vector3(1.53,.13,1.53),metal)
				forms.post(base+Vector3.UP*2,Vector3(.67,1+i*.49,.67),metal)
				forms.post(base+Vector3.UP*(2.5+i*.245),Vector3(.71,.11,.71),brass)

func _mist() -> void:
	for side in [-1,1]:
		var bank:=Node3D.new()
		bank.position=Vector3(7.1*side,.16,0)
		add_child(bank)
		curtains.append(bank)
		for i in 12:
			var fog:=MeshInstance3D.new()
			var blob:=SphereMesh.new()
			blob.radial_segments=12
			blob.rings=5
			var haze:=StandardMaterial3D.new()
			haze.albedo_color=Color("#94c3e20a")
			haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			blob.material=haze
			fog.mesh=blob
			fog.position=Vector3(_r(-.8,.8),.02,_r(-6,6))
			fog.scale=Vector3(2.3,.20,2.6)
			fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bank.add_child(fog)

func _backdrop(hot: bool) -> void:
	var stone:=Color("#4b3738") if hot else Color("#657384")
	var trim:=Color("#d89b44")
	var glow:=Color("#ff630d") if hot else Color("#8bd9ed")
	for i in range(-5,6):
		var base:=Vector3(i,-0.23,-5.07)
		forms.box(base+Vector3.UP*0.29,Vector3(0.99,0.61,0.71),stone)
		forms.box(base+Vector3.UP*0.65,Vector3(1.0,0.11,0.78),trim)
		if hot:
			forms.box(base+Vector3(0,0.37,0.361),Vector3(0.85,0.08,0.03),glow)
	for side in [-1,1]:
		var p:=Vector3(side*3.9,-0.14,-5.2 if hot else -5.52-side*.51)
		forms.taper(p+Vector3.UP*0.62,Vector3(1.61,1.25,1.61),stone)
		forms.box(p+Vector3.UP*1.26,Vector3(1.53,0.19,1.5),trim)
		if hot:
			for i in 9:
				forms.point(p+Vector3(_r(-0.45,0.45),1.72,_r(-0.45,0.45)),Vector3(0.41,_r(1.07,2.04),0.41),glow if i%2 else Color("#ffb126"),Vector3(0,0,_r(-25,25)))
		else:
			for dx in [-1,1]:
				forms.post(p+Vector3(0.58*dx,1.91,0),Vector3(0.19,1.36,0.32),stone)
			forms.taper(p+Vector3.UP*2.0,Vector3(0.87,0.89,0.87),trim)
			forms.oval(p+Vector3.UP*1.55,Vector3.ONE*0.2,glow)
			forms.point(p+Vector3.UP*3.07,Vector3(2.32,1.35,2.32),Color("#2f5268"))
		for i in 4:
			var brazier:=Vector3(side*5.27,0.01,-3.65+i*2.22)
			forms.post(brazier+Vector3.UP*0.24,Vector3(0.42,0.55,0.42),stone)
			forms.post(brazier+Vector3.UP*0.51,Vector3(0.48,0.07,0.48),trim)
			forms.point(brazier+Vector3.UP*0.71,Vector3(0.32,0.67,0.32),glow)

func animate(t: float) -> void:
	for i in bellows.size():bellows[i].scale.y=.8+.24*sin(t*2.24+i*PI)
	for i in curtains.size():curtains[i].position.z=.85*sin(t*.42+i*PI)
	if sails:
		sails.rotation.z=t*0.52
	if glints:
		glints.position.x = 0.12*sin(t*0.65)
	for i in lamps.size():
		lamps[i].scale.y=0.94+sin(t*7+i)*0.11+cos(t*12+i)*0.04

func sync_tiles(board: Grid) -> void:
	for cell in barrels:
		barrels[cell].visible=board.at(cell)=="barrel"

func _waystation() -> void:
	_windmill()
	var post:=Vector3(-5.63,0.0,1.42)
	forms.box(post+Vector3.UP*0.35,Vector3(0.1,1.15,0.13),Color("#573228"),Vector3(0,0,8))
	for i in 2:
		var p:=post+Vector3(-i*0.12,0.64+i*0.19,0.09)
		forms.box(p,Vector3(0.74+i*0.22,0.18,0.086),Color("#984f2f"),Vector3(0,0,8-14*i))
		for d in [-1,1]:
			forms.box(p+Vector3(d*0.19,0,0.05),Vector3(0.08,0.045,0.02),Color("#dec48a"))
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			var p:=Vector3(1.18*sign_x,0,4.38*sign_z)
			forms.box(p+Vector3.UP*0.22,Vector3(0.38,0.83,0.38),Color("#504c43"))
			forms.box(p+Vector3.UP*0.65,Vector3(0.51,0.10,0.51),Color("#927553"))
			forms.taper(p+Vector3.UP*0.79,Vector3(0.39,0.2,0.39),Color("#413024"),Vector3(180,0,0))
			var flame:=Node3D.new()
			flame.position=p+Vector3.UP*0.87
			add_child(flame)
			lamps.append(flame)
			var f:=Forms.new()
			f.point(Vector3.UP*0.16,Vector3(0.26,0.42,0.25),Color("#ff7324"),Vector3(0,0,-12))
			f.point(Vector3(0,0.14,0.065),Vector3(0.17,0.31,0.17),Color("#ffe68b"))
			f.bake(flame,false,true)
			var light:=OmniLight3D.new()
			light.light_color=Color("#ff9b32")
			light.light_energy=1.2
			light.omni_range=1.7
			light.position=Vector3.UP*0.18
			flame.add_child(light)
			for i in 9:
				var pt:=Vector3(sign_x*_r(1.45,4.9),-0.08,sign_z*_r(1.02,1.17))
				_stone(pt,_r(0.09,0.31))
	for i in 7:
		var p:=Vector3(-5.83+0.13*i,0.015,-2.1+i*0.52)
		forms.box(p,Vector3(0.67,0.065,0.47),_pick(WOOD))

func _windmill() -> void:
	mill=Node3D.new()
	add_child(mill)
	mill.position=Vector3(6.65,-0.18,1.9)
	mill.rotation.y=-0.45
	var f:=Forms.new()
	var wall:=Color("#f1ce92")
	var frame:=Color("#63392b")
	var roof:=Color("#993829")
	f.taper(Vector3.UP*0.9,Vector3(1.23,1.8,1.23),wall)
	f.post(Vector3.UP*0.15,Vector3(1.34,0.39,1.34),Color("#635652"))
	f.post(Vector3.UP*1.66,Vector3(1.08,0.2,1.08),frame)
	f.point(Vector3.UP*2.09,Vector3(1.53,0.88,1.53),roof)
	f.point(Vector3.UP*2.53,Vector3(0.29,0.47,0.29),Color("#d69840"))
	f.box(Vector3(0,0.61,0.56),Vector3(0.37,0.64,0.15),frame)
	f.rod(Vector3(0,1.64,0.36),Vector3(0,1.64,0.84),0.17,frame)
	for d in [-1,1]:
		f.box(Vector3(d*0.5,1.12,0),Vector3(0.13,0.31,0.22),frame)
		f.box(Vector3(d*0.57,1.12,0),Vector3(0.03,0.23,0.15),Color("#feb550"))
	f.bake(mill)
	sails=Node3D.new()
	mill.add_child(sails)
	sails.position=Vector3(0,1.64,0.87)
	for i in 4:
		var axis:=Vector3.UP.rotated(Vector3.BACK,i*PI/2)
		var crossbar:=Vector3.RIGHT.rotated(Vector3.BACK,i*PI/2)
		f.rod(Vector3.ZERO,axis*1.08,0.062,frame)
		for j in 5:
			var root:=axis*(0.39+j*0.146)
			f.box(root+crossbar*0.13,Vector3(0.24,0.14,0.035),wall if j!=3 else roof,Vector3(0,0,90*i))
			f.rod(root,root+crossbar*0.27,0.014,frame)
	f.oval(Vector3(0,0,0.04),Vector3.ONE*0.24,Color("#d68a3f"))
	f.bake(sails)
