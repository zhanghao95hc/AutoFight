extends Node3D

const Kit=preload("res://src/art/field_kit.gd")
const Schedule=preload("res://src/core/encounters.gd")
const Skill=preload("res://src/art/skills.gd")
const Motion=preload("res://src/art/attack_pose.gd")
const Folio=preload("res://src/art/folio.gd")
static var pigment:ShaderMaterial
static var enamel:ShaderMaterial

var sprite:=MeshInstance3D.new()
var base:=MeshInstance3D.new()
var facing:=0.
var side:=1.
var broken:=false
var victorious:=false
var last_hit:=-100
var last_swing:=-100
var cast_due:=-100
var last_guard:=-100
var swing_type:=""
var charge:=0.
var wind:=-1.
var release_age:=-1.
var lean:=0.
var gleam:=Color.WHITE
var code:=""
var branch:=""
var tag_height:=0.
var frame_index:=0
var drawing:=0
var calm:=false
var pixel_size:=0.
var page:Dictionary
var tip:=Vector3.ZERO

func build(u) -> void:
	code=u.code
	branch=u.branch if code.begins_with("U") else ""
	page=Folio.BOOK[code+branch]
	gleam=Skill.hue(code).srgb_to_linear()
	facing=0. if u.enemy else PI
	if not pigment:
		pigment=ShaderMaterial.new()
		pigment.shader=preload("res://assets/field/sprite.gdshader")
		pigment.set_shader_parameter("atlas",Kit.sheet("company"))
		pigment.set_shader_parameter("slots",Vector2(Folio.COLUMNS,Folio.ROWS))
		enamel=ShaderMaterial.new()
		enamel.shader=preload("res://assets/field/token.gdshader")
	var disk:=PlaneMesh.new()
	var boss:=code.begins_with("B")
	var small:bool=u.derived or code.begins_with("S")
	disk.size=Vector2.ONE*(.944 if boss else .615 if small else .778)
	base.mesh=disk
	base.material_override=enamel
	base.position.y=.069
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.set_instance_shader_parameter("side",Vector4(float(u.enemy),float(u.elite),float(u.is_copy),u.star))
	add_child(base)
	var rest:Array=page.rest
	var height:=1.18 if boss else .82 if small else 1.02 if code=="E15" else .86
	var width:=1.38 if boss else .9 if small else 1.045 if code in ["U05","U08","E10"] else .94
	pixel_size=minf(height/rest[1],width/(rest[2]-rest[0]+1.))
	var card:=QuadMesh.new()
	card.size=Vector2(Folio.CELL)*pixel_size
	sprite.mesh=card
	sprite.material_override=pigment
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)

# Only primary releases drive a new attack. DoT, thorns, item effects and
# triggered extra hits still have their own independent victim reactions.
func observe(e:Dictionary,u) -> void:
	var label:String=e.skill
	match e.key:
		"interrupt":
			if label==code:cast_due=-100
			return
		"hit":
			# The second crossbow volley is a delayed effect of the same release.
			if label=="U03" and branch=="B" and e.tick in [cast_due+6,last_swing+6]:return
			if label not in ["attack","stab","west","wing","breath","smash",code]:return
		"cast":
			if label==code:
				# Includes non-damaging spells and casts that missed every target.
				# Only read the matching action, never the due tick of a later move.
				# On a cold seek the unit can already be performing the next action.
				# A cast with no damage still plays on its original release step.
				var span:int=Schedule.ACTIONS[code][2] if code in Schedule.ACTIONS else 12 if u.enemy else 8
				cast_due=u.due if u.start==e.tick else e.tick+span
				return
			if code=="B03" and not label:label="wing"
			elif label!="smash":return
		"shield":
			if code!="B02E" and (code not in ["U01","E03"] or label!=code):return
			label=code
		_:return
	if e.tick==last_swing and label=="attack":return
	last_swing=e.tick
	swing_type=label

func launch_point() -> Vector3:
	return to_global(tip)

func pose(u,time:float,face:Vector3,t:float,_delta:float,active:bool,selected:bool) -> void:
	visible=u.death<0 or time-u.death<9.
	if not visible:return
	scale=Vector3.ONE*(1.055 if selected and not code.begins_with("B") else 1.)
	if face.length_squared()>.0001:facing=atan2(face.x,face.z)
	var cam:=get_viewport().get_camera_3d()
	var view:=cam.global_basis if cam else Basis.IDENTITY
	var aim:=Vector3(sin(facing),0,cos(facing)).dot(view.x)
	side=signf(aim) if absf(aim)>.17 else (-1. if u.enemy else 1.)
	frame_index=Motion.at(self,u,time,active,t)
	drawing=Motion.drawing(self,u,time,active,t)
	var current:Dictionary=Folio.BOOK.B01X if broken else page
	var row:int=current.row
	var flash:=(.13 if calm else .37)*(1.-smoothstep(.35,2.,time-last_hit)) if time>=last_hit else 0.
	var cell:=Folio.cell(row,drawing)
	sprite.set_instance_shader_parameter("frame",Vector4(cell.x,cell.y,side,flash))
	var power:=smoothstep(0.,.64,wind) if wind>=0. else 1.-smoothstep(0.,6.,release_age) if release_age>=0. else 0.
	if calm:power*=.38
	base.set_instance_shader_parameter("fade",smoothstep(1.,9.,time-u.death) if u.death>=0 else 0.)
	sprite.set_instance_shader_parameter("channel",Vector4(gleam.r,gleam.g,gleam.b,power))
	base.set_instance_shader_parameter("inscription",Vector4(gleam.r,gleam.g,gleam.b,power))
	# Both the drawn frame and its muzzle rotate about the registered sole.
	# A small bias toward the camera prevents intersection with the top of the disk.
	var foot:=Vector3.UP*.094+view.z*.025
	var offset:=Vector2(Folio.CELL)*.5-Vector2(Folio.FOOT)-Vector2(.5,.5)
	var pose_axes:=view*Basis(Vector3.BACK,lean*side) if lean!=0. else view
	sprite.basis=pose_axes
	sprite.position=foot+(pose_axes.x*side*offset.x-pose_axes.y*offset.y)*pixel_size
	var socket:Array=current.tip[drawing]
	tip=foot+(pose_axes.x*side*socket[0]+pose_axes.y*socket[1])*pixel_size
	tag_height=.12+(page.rest[1]+1)*pixel_size/maxf(.38,view.y.y)
