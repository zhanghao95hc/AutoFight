extends Node3D

const Forms = preload("res://src/art/forms.gd")
const Grid = preload("res://src/core/grid.gd")
const Backdrop=preload("res://src/art/backdrop.gd")
const Prop=Backdrop.Prop
const WOOD = ["#915638","#ac7044","#b37b52","#95603e","#774431"]
const ROCK = ["#595e5b","#737265","#7d817a","#4d5859"]
const SOD = ["#6f894d","#7c9852","#799354","#698651","#849754"]
const EARTH = ["#b19162","#bd9d6d","#b59264","#aa8a57"]
var rng := RandomNumberGenerator.new()
var forms := Forms.new()
var pigment:=preload("res://src/art/pigments.gd").new()
var glints: Node3D
var decor:=Backdrop.new()
var walls:Dictionary={}
var skyline:Array[Node3D]=[]
var last_turn:=-1
var barrels:Dictionary={}

static func world(p: Vector2i, g: Grid) -> Vector3:
	var height: float = {"hill":0.18,"river":-0.08,"bridge":0.04}.get(g.at(p),0.0)
	return Vector3(p.x-4.5,height,p.y-3.5)

func _pick(list: Array) -> Color:
	return Color(list[rng.randi_range(0,list.size()-1)])

func _r(a: float,b: float) -> float:
	return rng.randf_range(a,b)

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
		decor.put(node,6,Vector3.UP*.06,1.15,.94)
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
	for i in 4:
		var band:=Node3D.new()
		add_child(band)
		skyline.append(band)
	if river:_water()
	for y in 8:
		for x in 10:
			_tile(Vector2i(x,y),grid)
	_border(river)
	forms.bake(self)
	# Leave a margin beyond the board. The band facing the camera drops out
	# on a quarter turn so no foreground sprite overlaps the first rank.
	for i in 4:
		var across:=Vector3.RIGHT if i%2==0 else Vector3.BACK
		var out:Vector3=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][i]
		var radius:=4.+float(i%2)
		var band:=skyline[i]
		for j in 64:
			var x:=_r(-10.,10.)
			var depth:=_r(2.7,9.)
			if river and i%2==1 and absf(x)<1.55:continue
			var pt:=out*(radius+depth)+across*x-Vector3.UP*.15
			if keep:
				decor.put(band,Prop.BASALT if hot else Prop.STONES,pt,_r(1.,3.2),.17)
			else:
				decor.put(band,Prop.MAPLE if j%8==0 else Prop.FIR,pt,_r(1.25,3.6),.23 if depth<3. else .14)
		for j in 15:
			var x:=(j-7)*.92
			if river and i%2==1 and absf(x)<1.3:continue
			if absf(x)<1.2:continue
			var pt:=out*(radius+1.)+across*x-Vector3.UP*.12
			if keep:
				if j in [2,11]:decor.put(band,Prop.BASALT if hot else Prop.RUIN,pt,1.25,.31)
			elif j%3==0:
				decor.put(band,Prop.STONES if j%2==0 else 14,pt,_r(.65,1.3))
		if i%2==1:
			for sign_z in [-1,1]:
				var landmark:int={"M03":Prop.BELL,"M04":Prop.BOILER,"M05":Prop.FORGE}.get(grid.map_id,Prop.FIR)
				if sign_z>0:
					if keep:landmark=Prop.BASALT if hot else Prop.RUIN
					elif river and i==1:landmark=8 # spinning windmill
					else:landmark=Prop.MAPLE
				var depth:=2.2 if i==3 and landmark==Prop.BELL else 1.72
				decor.put(band,landmark,out*(radius+depth)+across*(2.35*sign_z),2.14,.40 if keep else .36)
				decor.put(band,3 if sign_z<0 else 2,out*(radius+.53)+across*(3.18*sign_z),1.49,.64)
				decor.put(band,7,out*(radius+.47)+across*(1.42*sign_z),.88,.64)
			if not river and (keep or i==3):decor.put(band,17 if hot else 15 if keep else Prop.SIGN,out*(radius+1.05),1.32,.49)
			if river and i==3:decor.put(band,Prop.SIGN,out*(radius+1.05)+across*1.94,1.16,.49)
			if keep:
				for j in [-3,-1,1,3]:
					decor.put(band,19 if hot else 18,out*(radius+.34)+across*(j+.3),.89,.45)
		elif not keep and not river:
			decor.put(band,8,out*(radius+1.27)+across*2.35,2.18,.52)
	pigment.bake(self,grid.map_id)
	decor.bake()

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

func animate(t: float) -> void:
	decor.material.set_shader_parameter("beat",floorf(t*5.))
	if glints:glints.position.x=roundf(sin(t*1.4)*7.)/32.

func sync_tiles(board: Grid) -> void:
	for cell in barrels:
		barrels[cell].visible=board.at(cell)=="barrel"
