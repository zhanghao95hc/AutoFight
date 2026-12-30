extends Node3D
const Kit=preload("res://src/art/field_kit.gd")

const Landscape = preload("res://src/art/landscape.gd")
const Piece = preload("res://src/art/piece.gd")
const Grid = preload("res://src/core/grid.gd")

var signals:=preload("res://src/art/board_fx.gd").new()
var camera := Camera3D.new()
var landing_mark := MeshInstance3D.new()
var land: Landscape
var pieces := {}
var grid: Grid
var rotation_index := 0
var zoom := 1.0
var shake:=Vector2.ZERO
var shaken:=false
var in_campaign:=false
var reviewing:=false
var margin:=Vector2.ZERO
var reveal:=0.0
var pan := Vector2.ZERO
var ambient := 0.0
var low_detail:=false
var sun:=DirectionalLight3D.new()
var fill:=DirectionalLight3D.new()
var last_event := 0
var active_map := ""
var lift := 0.0
var battle
var finale_time:=0.0
var framing := "battle"

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#203e41")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#b4d3ed")
	env.ambient_light_energy=0.48
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=0.81
	env.ssao_enabled=true
	env.ssao_radius=0.55
	env.ssao_intensity=2.0
	env.ssao_detail=0.7
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-46,-56,0)
	sun.light_energy=1.40
	sun.light_color=Color("#ffe2be")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=50
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias=0.015
	sun.shadow_normal_bias=0.38
	sun.shadow_blur=1.2
	add_child(sun)
	fill.rotation_degrees=Vector3(-24,137,0)
	fill.light_energy=0.33
	fill.light_color=Color("#cadfff")
	add_child(fill)
	add_child(camera)
	add_child(signals)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.far=48.0
	camera.current=true
	var slab:=BoxMesh.new()
	slab.size=Vector3(0.92,0.012,0.92)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color("#eb491a90")
	slab.material=mat
	landing_mark.mesh=slab
	landing_mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(landing_mark)
	landing_mark.visible=false
	align_camera()

func align_camera() -> void:
	var yaw := deg_to_rad(13.0+rotation_index*90.0)
	var pitch := deg_to_rad(46)
	var scale_px := (92.0 if rotation_index%2==0 else 80.0) * zoom
	var center:=Vector2(616,466)
	if framing=="prep":
		center=Vector2(635,371)
		yaw=deg_to_rad(9.0+rotation_index*90.0)
		scale_px=(71.0 if rotation_index%2==0 else 62.0)*zoom
	elif framing=="beacon":
		var t:=smoothstep(0.0,4.8,finale_time)
		center=Vector2(800,553)
		yaw=deg_to_rad(8-11*t)
		pitch=deg_to_rad(26-5*t)
		scale_px=75+11*t
	elif framing=="title":
		center=Vector2(1075,467)
		yaw=deg_to_rad(-24+sin(ambient*0.13)*4)
		pitch=deg_to_rad(32)
		scale_px=143.0
	if in_campaign and framing in ["prep","battle"]:
		var prep:=framing=="prep"
		yaw=deg_to_rad(8.+rotation_index*90.)
		pitch=deg_to_rad(53.)
		var bottom:=637 if prep else 766 if reviewing else 809
		var lateral:=absf(cos(yaw))*5+absf(sin(yaw))*4
		var depth:=(absf(sin(yaw))*5+absf(cos(yaw))*4)*sin(pitch)
		var room:=(bottom-82.0)*0.5
		var max_px:=minf((room-29)/(depth+0.1),(367.0 if prep else 530.0)/lateral)
		scale_px=max_px*minf(.95*zoom,1.0)*(1-.075*smoothstep(0,1,reveal))
		center.y=82+room+22
		var dx:=maxf(0,(375 if prep else 534)-lateral*scale_px)
		var dy:=maxf(0,room-28-depth*scale_px)
		pan.x=clampf(pan.x,-dx,dx)
		pan.y=clampf(pan.y,-dy,dy)
	shaken=shake!=Vector2.ZERO
	center+=shake
	camera.size=(900.0+2.0*margin.y)/scale_px
	var view := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	camera.position=view*26
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.position += camera.basis.x*(800-center.x-pan.x)/scale_px + camera.basis.y*(center.y-450+pan.y)/scale_px

func reset_camera() -> void:
	rotation_index=0
	pan=Vector2.ZERO
	zoom=1.0
	align_camera()

# Light direction stays fixed so a turn of the camera never reverses a terrain cue.
func _light_region(id: String) -> void:
	var colors: Array={
		"M01":["#ffe8ca","#b8e3ff",1.19,.34],
		"M02":["#ffdcad","#a7e4ff",1.25,.39],
		"M03":["#bedbff","#77d9ff",1.10,.49],
		"M04":["#ffc590","#b1dbff",1.26,.41],
		"M05":["#ffcab3","#ff9659",1.17,.47]
	}.get(id,["#ffe2be","#cadfff",1.40,.33])
	sun.light_color=Color(colors[0])
	fill.light_color=Color(colors[1])
	sun.light_energy=colors[2]
	fill.light_energy=colors[3]

func attach(sim) -> void:
	signals.reset()
	grid = sim.grid
	battle = sim
	last_event=0
	var layout:=str(grid.map_id,":",grid.at(Grid.cell("B4")),":",grid.at(Grid.cell("C4")))
	if active_map!=layout:
		if land:
			land.free()
		active_map=layout
		_light_region(grid.map_id)
		land=Landscape.new()
		add_child(land)
		land.build(grid)
	for key in pieces.keys():
		if not sim.by_id.has(key) or pieces[key].get_meta("code")!=_appearance(sim.unit(key)):
			pieces[key].free()
			pieces.erase(key)
	for u in sim.units:
		ensure_piece(u)
		var actor: Piece = pieces[u.id]
		actor.position=pos(u.pos)
		actor.facing=0 if u.enemy else PI
		actor.last_guard=-100
		actor.last_hit=-100
		actor.last_swing=-100
		actor.cast_due=-100
		actor.charge=0.
		actor.victorious=false
		actor.swing_type=""
		actor.turn_snap=true
		actor.visible=true
		actor.pose(u,sim.tick,Vector3.ZERO,ambient,1.0,false,false)
		if in_campaign and framing in ["prep","battle"]:actor.scale*=Kit.ratio(u)
	land.sync_tiles(sim.grid)

func _appearance(u) -> Array:
	return [u.code,u.star,u.branch,u.elite,u.is_copy,u.enemy,u.derived]

func ensure_piece(u) -> void:
	if not pieces.has(u.id):
		var piece := Piece.new()
		add_child(piece)
		piece.build(u)
		piece.set_meta("code",_appearance(u))
		pieces[u.id]=piece

func pos(p: Vector2i) -> Vector3:
	return Landscape.world(p,grid)

func screen(p: Vector2i, offset := Vector3.ZERO) -> Vector2:
	return project(pos(p)+offset)

func project(p: Vector3) -> Vector2:
	return camera.unproject_position(p)-margin

func cell_at(xy: Vector2) -> Vector2i:
	xy+=margin
	var ray := camera.project_ray_origin(xy)
	var dir := camera.project_ray_normal(xy)
	# Resolve raised surfaces before the base plane.
	for level in [0.18,0.04,0.0,-0.08]:
		var hit: Vector3 = ray+dir*((level-ray.y)/dir.y)
		var p := Vector2i(floori(hit.x+5.0),floori(hit.z+4.0))
		if Grid.inside(p) and is_equal_approx(pos(p).y,level):
			return p
	return Grid.NONE

func pick(xy: Vector2, allies_only := false) -> int:
	var best := 1.0
	var id := 0
	for u in battle.units:
		if u.hp<=0 or (allies_only and u.enemy):
			continue
		var p := project(pieces[u.id].position)
		var q := project(pieces[u.id].position+Vector3.UP)
		var w := p.y-q.y
		# The base of a back-row piece can overlap the silhouette in front.
		if xy.distance_to(p)<w*0.33:
			return u.id
		var d := Vector2((p.x-xy.x)/(w*0.52),(p.y-xy.y-w*0.55)/(w*0.83)).length()
		if d<best:
			best=d
			id=u.id
	if id:
		return id
	var cell := cell_at(xy)
	for u in battle.units:
		if u.hp>0 and u.pos==cell and (not allies_only or not u.enemy):
			return u.id
	return 0

func update_pose(dt: float, time: float, active: bool, selected: int,
		drag_id: int, hovered: Vector2i, preflight := -1.0) -> void:
	if framing in ["beacon","title"]:signals.reset()
	ambient += dt
	if reveal>0:
		reveal=maxf(0,reveal-dt*1.3) if framing=="prep" and not drag_id else 0.0
		align_camera()
	elif framing=="title":
		align_camera()
	if not low_detail:land.animate(ambient)
	land.orient(rotation_index)
	land.expose_units(rotation_index,battle,dt)
	if land.mill:
		land.mill.visible=rotation_index!=1
	land.sync_tiles(battle.grid)
	for u in battle.units:
		ensure_piece(u)
	landing_mark.visible=false
	while last_event < battle.events.size():
		var e: Dictionary=battle.events[last_event]
		last_event+=1
		if e.key=="hit":
			pieces[e.dst].last_hit=e.tick
		if e.key=="guard":
			pieces[e.src].last_guard=e.tick
		if e.src and pieces.has(e.src):
			pieces[e.src].observe(e,battle.unit(e.src))
	for u in battle.units:
		var actor: Piece = pieces[u.id]
		if u.hp>0 and u.code=="E04" and battle.tick<60:
			var victim=battle.unit(u.target) if u.act=="leap" else battle.lock_target(u)
			var location: Vector2i=battle.landing(u,victim)
			if location!=Grid.NONE:
				landing_mark.position=pos(location)+Vector3.UP*0.02
				landing_mark.visible=true
		var base := pos(u.pos)
		var face := Vector3.ZERO
		if u.id==drag_id and hovered!=Grid.NONE:
			base = pos(hovered)+Vector3.UP*0.43
		elif active:
			var ratio := clampf((time-u.start)/maxf(u.due-u.start,1),0,1)
			if u.act=="walk":
				face=pos(u.dest)-base
				base=base.lerp(pos(u.dest),ratio)+Vector3.UP*0.05*sin(ratio*PI)
			elif u.act=="leap" and battle.alive(u.target):
				var landing: Vector2i=battle.landing(u,battle.unit(u.target))
				if landing!=Grid.NONE:
					face=pos(landing)-base
					var leap := clampf((ratio-0.32)/0.68,0,1)
					if preflight>=0:
						leap=preflight
					base=base.lerp(pos(landing),leap)+Vector3.UP*1.65*sin(leap*PI)
			elif battle.alive(u.target) and u.target!=u.id and u.act!="":
				face=pos(battle.unit(u.target).pos)-base
			elif battle.alive(u.focus):
				face=pos(battle.unit(u.focus).pos)-base
			if u.stun>time:
				for e in battle.events.slice(maxi(0,battle.events.size()-30)):
					if e.key=="guard" and e.dst==u.id:
						face=pos(battle.unit(e.src).pos)-base
		actor.charge=0.
		# An avoided breath or toll still completes its release.
		if u.code=="B03" and battle.hazards.scorch_tick>actor.last_swing:
			actor.last_swing=battle.hazards.scorch_tick
			actor.swing_type="breath"
		if u.code=="B02" and battle.hazards.toll_tick>actor.last_swing:
			actor.last_swing=battle.hazards.toll_tick
			actor.swing_type="west"
		if u.code=="B03" and battle.hazards.breath_due>time:
			actor.charge=clampf(1.-(battle.hazards.breath_due-time)/36.,0.,1.)
		if u.code=="B02" and battle.hazards.west_due>time:
			actor.charge=clampf(1.-(battle.hazards.west_due-time)/20.,0.,1.)
		if u.code=="B01":
			face=Vector3.FORWARD*-1
			actor.crest.visible=not battle.fractured
			if battle.smash_due>battle.tick:
				actor.charge=clampf(1.-(battle.smash_due-time)/30.,0.,1.)
		actor.position=base
		face.y=0
		actor.victorious=active and u.hp>0 and battle.outcome==("loss" if u.enemy else "win")
		actor.pose(u,time,face,ambient,dt,active,selected==u.id)
		if actor.visible and in_campaign and framing in ["prep","battle"]:
			actor.scale*=Kit.ratio(u)
