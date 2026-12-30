extends RefCounted
# Original mesh kit shared between the portraits and the full-size chessmen.
const MODELS=preload("res://assets/field/sculpts.res")
const ROLES=["guard","blade","ranger","knife","mage","priest","gunner","boss","summon"]
const NAMES=["守卫","斗士","射手","奇袭","术士","司祭","火炮","首领","衍生"]
const HERO=[0,1,2,2,3,5,4,6,4,0,5,3]
const OPPONENT=[1,2,0,3,4,4,5,4,5,3,0,6,3,4,0]
static var finish: ShaderMaterial
static var parts: Dictionary={}

static func role(code: String) -> int:
	if code.begins_with("B"):return 7
	if code.begins_with("S"):return 8
	var index:=int(code.substr(1,2))-1
	var set_ids: Array=HERO if code.begins_with("U") else OPPONENT
	return set_ids[index] if index>=0 and index<set_ids.size() else 1

static func badge(code: String) -> int:
	# The cannon is the fighter's sculpt, not a seventh playable profession.
	return 1 if code=="U08" else role(code)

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
	if u.derived:part.scale=Vector3(.79,1,.79)

static func dress(parent: Node3D,u,shield: bool) -> void:
	var prefix: String="red_" if u.enemy else "blue_"
	var role_index:=role(u.code)
	mount(parent,prefix+ROLES[role_index if role_index<7 else 1])
	if shield:mount(parent,prefix+("tower" if u.branch=="A" else "shield"))
