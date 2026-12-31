extends RefCounted

# Four separately culled borders share one material. Indices 0–19 use the
# four-frame scenery sheet. 20–28 use the larger isolated landmark paintings.
enum Prop { FIR=20, MAPLE, STONES, BELL, BOILER, FORGE, RUIN, BASALT, SIGN }
const Kit=preload("res://src/art/field_kit.gd")
# Each batch has a foot position, an authored size, illumination and phase.
var material:=ShaderMaterial.new()
var by_parent:Dictionary={}

func _init() -> void:
	material.shader=preload("res://assets/field/diorama.gdshader")
	material.set_shader_parameter("atlas",Kit.sheet("scenery"))
	material.set_shader_parameter("landmarks",Kit.sheet("landmarks"))

func put(parent:Node3D,kind:int,origin:Vector3,height:float,light:=.35) -> void:
	if not by_parent.has(parent):by_parent[parent]=[]
	by_parent[parent].append([origin,Color(kind,height,light,float(by_parent[parent].size()%4))])

func bake() -> void:
	var card:=QuadMesh.new()
	card.material=material
	for parent in by_parent:
		var batch:=MultiMesh.new()
		batch.mesh=card
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.instance_count=by_parent[parent].size()
		for j in batch.instance_count:
			var data:Array=by_parent[parent][j]
			batch.set_instance_transform(j,Transform3D(Basis.IDENTITY,data[0]))
			batch.set_instance_custom_data(j,data[1])
		var layer:=MultiMeshInstance3D.new()
		layer.multimesh=batch
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.extra_cull_margin=5.
		parent.add_child(layer)
	by_parent.clear()
