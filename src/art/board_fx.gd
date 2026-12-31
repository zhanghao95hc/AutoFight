extends Node3D
const Skill=preload("res://src/art/skills.gd")

# A depth-tested instance per marked cell. A warning can supersede a preview or an
# impact, never the other way round. Both batches are rebuilt from the displayed tick.
enum Ground { TINT, RIPPLE, SCORCH, POOL, HUSH, CAST, SMASH, TOLL, BREATH }
enum Spark { HIT, SWEEP, ICE, FLAME, HEAL, WARD, ARC, DOUBLE, THUMP, PIERCE, SHARD, RUNE, FLARE, QUARREL, EMBER, BOMB, CRYSTAL, LEAF, THORNS,
	CRESCENT, CHIME, ANTLERS, VOLLEY, CLAW, BONE, WINGS }
const DEPTHS=128
var tiles: MultiMesh
var sprites: MultiMesh
var floor_cells: Dictionary={}
var focus_ring:=MeshInstance3D.new()
var gilding:=ShaderMaterial.new()
var impacts:=0
var camera_basis:=Basis.IDENTITY
var assist:=false
var calm:=false

func _ready() -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://assets/field/warnings.gdshader")
	tiles=_batch(plane,pigment,80)
	var sprite:=ShaderMaterial.new()
	sprite.shader=preload("res://assets/field/impacts.gdshader")
	sprite.set_shader_parameter("atlas",preload("res://src/art/field_kit.gd").sheet("sparks"))
	sprite.set_shader_parameter("skills",preload("res://src/art/field_kit.gd").sheet("skills"))
	sprite.set_shader_parameter("sheet_rows",Vector2(Spark.size(),Skill.ROWS))
	sprite.set_shader_parameter("skill_frames",float(Skill.FRAMES))
	sprites=_batch(QuadMesh.new(),sprite,DEPTHS)
	var ring:=PlaneMesh.new()
	ring.size=Vector2.ONE*1.18
	gilding.shader=preload("res://assets/field/selection.gdshader")
	gilding.render_priority=1
	ring.material=gilding
	focus_ring.mesh=ring
	focus_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	focus_ring.visible=false
	add_child(focus_ring)

func select_piece(p: Vector3,tint: Color,boss: bool) -> void:
	focus_ring.position=p+Vector3.UP*.088
	focus_ring.scale=Vector3.ONE*(1.18 if boss else 1.)
	gilding.set_shader_parameter("gilding",tint)
	focus_ring.visible=true

func _batch(form: PrimitiveMesh,mat: ShaderMaterial,capacity: int) -> MultiMesh:
	var layer:=MultiMeshInstance3D.new()
	var batch:=MultiMesh.new()
	form.material=mat
	batch.mesh=form
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.use_custom_data=true
	batch.instance_count=capacity
	batch.visible_instance_count=0
	layer.multimesh=batch
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.custom_aabb=AABB(Vector3(-7,-1,-6),Vector3(14,7,12))
	add_child(layer)
	return batch

func reset() -> void:
	focus_ring.visible=false
	impacts=0
	floor_cells.clear()
	if tiles:tiles.visible_instance_count=0
	if sprites:sprites.visible_instance_count=0

func begin(basis: Basis,access: bool,reduced: bool) -> void:
	focus_ring.visible=false
	floor_cells.clear()
	impacts=0
	assist=access
	calm=reduced
	camera_basis=basis

func cell(q: Vector2i,kind: int,tint: Color,alpha: float,strength: float,dir:=0.) -> void:
	if q.x<0 or q.x>9 or q.y<0 or q.y>7:return
	if floor_cells.has(q) and floor_cells[q][0]>kind:return
	floor_cells[q]=[kind,tint,alpha,strength,dir]

func flush(table) -> void:
	var i:=0
	for pos in floor_cells:
		var mark: Array=floor_cells[pos]
		var kind: int=mark[0]
		var join:=0
		if kind>Ground.TINT:
			for n in 4:
				var q: Vector2i=pos+[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][n]
				if floor_cells.has(q) and floor_cells[q][0]==kind:join+=1<<n
		var tint: Color=mark[1]
		if assist and kind>=Ground.POOL:tint=Color("#ffb328")
		tiles.set_instance_transform(i,Transform3D(Basis.IDENTITY,table.pos(pos)+Vector3.UP*.056))
		tiles.set_instance_custom_data(i,Color(kind,mark[3],join,mark[4]))
		tiles.set_instance_color(i,Color(tint.srgb_to_linear(),mark[2]))
		i+=1
	tiles.visible_instance_count=i
	sprites.visible_instance_count=impacts

func burst(id: int,p: Vector3,diameter: float,opacity: float,roll:=0.,phase:=0.,hostile:=false) -> void:
	var basis:=camera_basis*Basis(Vector3.BACK,roll)*Basis.from_scale(Vector3.ONE*diameter)
	place(id,p,basis,opacity,phase,hostile)

func place(id:int,p:Vector3,basis:Basis,opacity:float,phase:float,hostile:bool,tint:=Color.WHITE) -> void:
	if opacity<=.01 or impacts>=DEPTHS:return
	sprites.set_instance_transform(impacts,Transform3D(basis,p))
	sprites.set_instance_color(impacts,tint.srgb_to_linear())
	sprites.set_instance_custom_data(impacts,Color(id,minf(1.,opacity)*(.46 if calm else 1.),phase,(2. if assist else 1.) if hostile else 0.))
	impacts+=1
