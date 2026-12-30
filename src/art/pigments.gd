extends RefCounted

# One draw for all walkable surfaces. Grid.world coordinates remain the picking reference.
const ALBEDO="res://assets/field/ground.png"
static var textures: Dictionary={}
static var scenery: ShaderMaterial
var st:=SurfaceTool.new()

static func sheet(path: String) -> Texture2D:
	if not textures.has(path):
		if FileAccess.file_exists(path):
			var source:=Image.new()
			if source.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
				push_error("Cannot decode "+path)
				return null
			source.generate_mipmaps()
			textures[path]=ImageTexture.create_from_image(source)
		else:
			textures[path]=load(path)
	return textures[path]

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func top(p: Vector3,map: String,t: String,path: bool,c: Color) -> void:
	var index: int={"M03":2,"M04":3,"M05":4}.get(map,1 if path else 0)
	if t=="hill":index=1
	var value: float=[.61,.60,.48,.77,.65][index]
	if t=="meadow":value*=.68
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

func bake(parent: Node3D) -> void:
	if not scenery:
		scenery=ShaderMaterial.new()
		scenery.shader=preload("res://assets/field/scenery.gdshader")
	for body in parent.find_children("*","MultiMeshInstance3D",true,false):
		body.material_override=scenery
	var tile_mat:=ShaderMaterial.new()
	tile_mat.shader=preload("res://assets/field/terrain.gdshader")
	tile_mat.set_shader_parameter("atlas",sheet(ALBEDO))
	var geo:=MeshInstance3D.new()
	geo.name="PaintedGround"
	geo.mesh=st.commit()
	geo.material_override=tile_mat
	geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(geo)
