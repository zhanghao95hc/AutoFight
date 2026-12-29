extends RefCounted

# Reusable low-poly moulds. Each group is instanced in a single draw call per shape.
var groups := {}

func stamp(shape: String, p: Vector3, size: Vector3, tint: Color, r := Vector3.ZERO) -> void:
	if not groups.has(shape):
		groups[shape] = []
	groups[shape].append([Transform3D(Basis.from_euler(r*PI/180)*Basis.from_scale(size),p),tint])

func box(p: Vector3, size: Vector3, c: Color, r := Vector3.ZERO) -> void:
	stamp("box",p,size,c,r)

func oval(p: Vector3, size: Vector3, c: Color, r := Vector3.ZERO) -> void:
	stamp("oval",p,size,c,r)

func post(p: Vector3,size: Vector3,c: Color,r := Vector3.ZERO) -> void:
	stamp("post",p,size,c,r)

func taper(p: Vector3,size: Vector3,c: Color,r := Vector3.ZERO) -> void:
	stamp("taper",p,size,c,r)

func point(p: Vector3,size: Vector3,c: Color,r := Vector3.ZERO) -> void:
	stamp("point",p,size,c,r)

func rod(a: Vector3, b: Vector3, width: float, c: Color) -> void:
	var axis := b-a
	var rot := Basis(Quaternion(Vector3.UP,axis.normalized()))
	if not groups.has("post"):
		groups["post"]=[]
	groups["post"].append([Transform3D(rot*Basis.from_scale(Vector3(width,axis.length(),width)),a.lerp(b,0.5)),c])

func bake(parent: Node3D, shadows := true, flat := false) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.roughness = 0.8
	if flat:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for shape in groups:
		var mesh: PrimitiveMesh
		if shape=="box":
			mesh = BoxMesh.new()
		elif shape=="oval":
			var s := SphereMesh.new()
			s.radial_segments = 9
			s.rings = 4
			mesh = s
		else:
			var s := CylinderMesh.new()
			s.radial_segments = 12 if shape=="post" else 7
			s.height = 1
			s.bottom_radius = 0.5
			s.top_radius = {"post":0.5,"taper":0.32,"point":0.0}[shape]
			mesh = s
		mesh.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = groups[shape].size()
		for i in batch.instance_count:
			var item = groups[shape][i]
			batch.set_instance_transform(i,item[0])
			batch.set_instance_color(i,item[1].srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		if not shadows:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	groups.clear()
