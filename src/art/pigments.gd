extends RefCounted

# One draw for all walkable surfaces. Grid.world coordinates remain the picking reference.
const Kit=preload("res://src/art/field_kit.gd")
static var scenery:ShaderMaterial
var st:=SurfaceTool.new()

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func top(p: Vector3,map: String,t: String,path: bool,c: Color) -> void:
	var index: int={"M03":2,"M04":3,"M05":4}.get(map,1 if path else 0)
	if t=="hill":index=1
	var value: float=[.61,.60,.48,.77,.65][index]
	if t=="meadow":
		index=6
		value=.68
	if t=="hill":value=.77
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		st.set_normal(Vector3.UP)
		st.set_color(c.srgb_to_linear())
		st.set_uv(uv)
		st.set_uv2(Vector2(index,value))
		st.add_vertex(p+Vector3((uv.x-.5)*.983,.003,(uv.y-.5)*.983))

func bridge(z: float,w: float) -> void:
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		st.set_normal(Vector3.UP)
		st.set_color(Color("#a3734c").srgb_to_linear())
		st.set_uv(uv)
		st.set_uv2(Vector2(5.,1.02))
		st.add_vertex(Vector3((uv.x-.5)*w,.044,z+(uv.y-.5)*.153))

func bake(parent: Node3D,region:String) -> void:
	if not scenery:
		scenery=ShaderMaterial.new()
		scenery.shader=preload("res://assets/field/scenery.gdshader")
	for body in parent.find_children("*","MultiMeshInstance3D",true,false):
		body.material_override=scenery
	var tile_mat:=ShaderMaterial.new()
	tile_mat.shader=preload("res://assets/field/terrain.gdshader")
	tile_mat.set_shader_parameter("atlas",Kit.sheet("tiles"))
	var geo:=MeshInstance3D.new()
	geo.name="PaintedGround"
	geo.mesh=st.commit()
	geo.material_override=tile_mat
	geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(geo)
	# A single plane beneath the raised tiles and water. No collision or picking.
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/field/verge.gdshader")
	material.set_shader_parameter("atlas",Kit.sheet("verge"))
	material.set_shader_parameter("district",{"M03":Vector2.RIGHT,"M04":Vector2.DOWN,"M05":Vector2.ONE}.get(region,Vector2.ZERO))
	material.set_shader_parameter("shift",Vector2(68,-53) if region=="M02" else Vector2.ZERO)
	var ground:=PlaneMesh.new()
	ground.size=Vector2(72,60)
	ground.material=material
	var apron:=MeshInstance3D.new()
	apron.name="Verge"
	apron.mesh=ground
	apron.position.y=-.195
	apron.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(apron)
