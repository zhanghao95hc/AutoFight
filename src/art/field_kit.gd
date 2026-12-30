extends "res://src/art/roles.gd"
# Original mesh kit shared between the portraits and the full-size chessmen.
const MODELS=preload("res://assets/field/sculpts.res")
static var finish: ShaderMaterial
static var parts: Dictionary={}

static func mount(parent: Node3D,key: String) -> MeshInstance3D:
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://assets/field/enamel.gdshader")
		var outline:=ShaderMaterial.new()
		outline.shader=preload("res://assets/field/edge.gdshader")
		finish.next_pass=outline
		for idx in MODELS.get_item_list():
			parts[MODELS.get_item_name(idx)]=MODELS.get_item_mesh(idx)
	var part:=MeshInstance3D.new()
	part.name=key
	part.mesh=parts[key]
	part.material_override=finish
	parent.add_child(part)
	return part

static func base(parent: Node3D,u) -> void:
	var boss: bool=u.code.begins_with("B")
	var part:=mount(parent,"boss" if boss else "hostile" if u.enemy else "friendly")
	if u.derived or u.code.begins_with("S"):part.scale=Vector3(.79,1,.79)

# World sizes are independent of deployment cells and input hit targets.
static func ratio(u) -> float:
	if u.code.begins_with("B"):return .94
	if u.derived or u.code.begins_with("S"):return .765
	return .85 if u.code=="E15" else .88
