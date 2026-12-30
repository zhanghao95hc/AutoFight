extends Node3D
# Rigid articulated miniatures. All children below the plinth are posed in the
# unit's facing frame. The grid transform belongs exclusively to the table.
const Kit=preload("res://src/art/field_kit.gd")
const Motion=preload("res://src/art/attack_pose.gd")
const BODIES={
	"U01":Vector3(1.00,.938,.95),"U02":Vector3(.94,1.,.92),"U03":Vector3(.91,.925,.92),
	"U04":Vector3(.83,1.013,.84),"U05":Vector3(.87,.873,.88),"U06":Vector3(.865,.981,.875),
	"U07":Vector3(.94,.892,.921),"U08":Vector3(1.045,.886,.99),"U09":Vector3(.852,1.015,.86),
	"U10":Vector3(1.024,.896,.96),"U11":Vector3(.843,1.034,.894),"U12":Vector3(.86,.99,.84),
	"E01":Vector3(.91,.931,.89),"E02":Vector3(.94,.965,.956),"E03":Vector3(1.036,.964,.98),
	"E04":Vector3(.84,.848,.88),"E05":Vector3(.902,.922,.954),"E06":Vector3(.981,1.018,.96),
	"E07":Vector3(.836,.984,.82),"E08":Vector3(.896,1.036,.934),"E09":Vector3(.91,.951,.89),
	"E11":Vector3(1.02,.952,.986),"E13":Vector3(.921,.925,.925),"E14":Vector3(.98,.948,.994),
	"E15":Vector3(1.11,1.106,1.069),"S02":Vector3(.688,.733,.741),"S04":Vector3(.771,.791,.747)
}
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var rig:=Node3D.new()
var torso:=Node3D.new()
var arm:=Node3D.new()
var off:=Node3D.new()
var crest:=Node3D.new()
var legs:Array[Node3D]=[]
var facing:=0.
var turn_snap:=true
var victorious:=false
var last_hit:=-100
var last_swing:=-100
var cast_due:=-100
var last_guard:=-100
var swing_type:=""
var charge:=0.
var code:=""
var branch:=""
var motion:=Motion.new()
var stride:=0.
var sole:=0.
var humanoid:=false
var tag_height:=0.

# Use the top of the painted body and its permanent decorations. Compute once
# in the neutral pose so raised weapons and breathing do not bob the labels.
func _measure_top() -> void:
	var top:=0.
	for node in torso.get_children():
		if node is MeshInstance3D:top=maxf(top,node.mesh.get_aabb().end.y)
	if code in ["S01","E10","B03","E12","S03"]:
		var socket:=1.004 if code=="B03" else .54 if code=="E12" else .58 if code=="S03" else .72
		for part in arm.get_children():
			if part is MeshInstance3D:top=maxf(top,socket+part.mesh.get_aabb().end.y)
	tag_height=rig.position.y+rig.scale.y*top+.095

func _joint(parent:Node3D,at:Vector3,key:String) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=at
	Kit.mount(node,key)
	return node

func build(u) -> void:
	code=u.code
	branch=u.branch if code.begins_with("U") else ""
	Kit.base(self,u)
	add_child(rig)
	rig.add_child(torso)
	torso.add_child(arm)
	torso.add_child(off)
	torso.add_child(crest)
	facing=0 if u.enemy else PI
	rig.rotation.y=facing
	Kit.mount(torso,code+"_body")
	if u.elite:Kit.mount(torso,"bounty")
	if u.is_copy:Kit.mount(self,"copy")
	if u.star==3:Kit.mount(torso,"crown")
	humanoid=BODIES.has(code)
	if humanoid:
		rig.scale=BODIES[code]
		# Local soles meet the top of the painted plinth at every body scale.
		sole=.141/rig.scale.y+.23
		for side in [-1,1]:
			legs.append(_joint(rig,Vector3(.116*side,sole,.01*side),"boot"))
		Kit.mount(arm,code+branch+"_hand")
		Kit.mount(off,code+branch+"_off")
		if branch:Kit.mount(torso,code+branch+"_mantle")
		if code in ["E04","E13"]:
			for d in [-1,1]:
				var wing:=_joint(torso,Vector3(.16*d,.77,-.157),"wing"+str(d))
				wing.scale=Vector3(.61,.71,.69) if code=="E04" else Vector3(.76,.48,.69)
				legs.append(wing)
		_measure_top()
		return
	match code:
		"S01","E10":
			rig.scale=Vector3(.874,.905,.911) if code=="S01" else Vector3(.96,.93,1.07)
			sole=.141/rig.scale.y+.277
			for d in [-1,1]:
				for z in [-1,1]:legs.append(_joint(rig,Vector3(.116*d,sole,.183*z),code+"_leg"))
			Kit.mount(arm,code+"_head")
		"S03","E12":
			Kit.mount(arm,code+"_barrel")
		"B01":
			Kit.mount(arm,"B01_fist")
			Kit.mount(off,"B01_fist")
			Kit.mount(crest,"B01_guard")
		"B02","B02E":
			Kit.mount(arm,code+"_pendulum")
		"B03":
			rig.scale=Vector3(.93,.95,.87)
			rig.position.y=.008
			Kit.mount(arm,"B03_head")
			torso.remove_child(crest)
			arm.add_child(crest)
			crest.position=Vector3(0,.134,.222)
			Kit.mount(crest,"jaw")
			for d in [-1,1]:
				legs.append(_joint(torso,Vector3(.34*d,.87,-.176),"wing"+str(d)))
	_measure_top()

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
				cast_due=u.due if u.start==e.tick else -100
				return
			if code=="B03" and not label:label="wing"
			elif label!="smash":return
		"shield":
			if code!="B02E" and code not in ["U01","E03"]:return
			label=code
		_:return
	if e.tick==last_swing and label=="attack":return
	last_swing=e.tick
	swing_type=label

# Socket in the articulated hand frame. The muzzle follows turns, elevation
# and recoil while the target still comes from the simulation.
func launch_point() -> Vector3:
	match code:
		"U03","E02":return arm.to_global(Vector3(-.13,-.11,.555))
		"U04":return arm.to_global(Vector3(0,-.11,.32))
		"U08":return arm.to_global(Vector3(-.117,-.044,.546))
		"E12","S03":return arm.to_global(Vector3(0,0,.48))
		"B03":return arm.to_global(Vector3(0,.186,.618))
		"B01","B02","B02E":return arm.global_position
		_:return arm.to_global(Vector3(0,.53,.205))

func pose(u,time:float,face:Vector3,t:float,delta:float,active:bool,selected:bool) -> void:
	var dying:=clampf((time-u.death)/9.,0.,1.) if u.death>=0 else 0.
	visible=dying<1.
	if not visible:return
	scale=Vector3.ONE*(1.-dying*.88)*(1.055 if selected and humanoid else 1.)
	rotation.x=-dying*1.32
	if face.length_squared()>.0001:facing=atan2(face.x,face.z)
	if turn_snap or not active:
		rig.rotation.y=facing
		turn_snap=not active
	else:rig.rotation.y=lerp_angle(rig.rotation.y,facing,minf(1.,delta*23.))
	rig.rotation.z=.22*sin(time*1.8) if u.stun>time else 0.
	var elapsed:=clampf((time-u.start)/maxf(1,u.due-u.start),0.,1.)
	stride=sin(elapsed*TAU) if active and u.act=="walk" else 0.
	# Use the replay clock for combat, including idle breathing during a wind-up.
	var beat:=time*.05 if active else t
	var phase:=sin(beat*2.71+u.id*3.76)
	var hit:=sin(PI*clampf((time-last_hit)/6.,0.,1.))
	var guard:=sin(PI*clampf((time-last_guard)/7.,0.,1.))
	var winding:bool=active and u.act not in ["","walk","leap"]
	var scheduled:=cast_due<=time and cast_due>last_swing
	var ability:bool=u.act!="attack" if winding else scheduled or swing_type!="attack"
	var wind:=smoothstep(0.,.70,elapsed) if winding else 0.
	var strike:=smoothstep(.68,1.,elapsed) if winding else 0.
	var age:=time-(cast_due if scheduled else last_swing)
	var span:=motion.duration(code,branch)
	var release:float=strike if winding else 1.-smoothstep(.0,span,age) if age>=0. else 0.
	var draw:=wind*(1.-strike)
	var rebound:=sin(PI*clampf(age/span,0.,1.)) if not winding else 0.
	if humanoid:
		motion.apply(self,draw,release,rebound,ability,phase,hit,guard)
		for i in 2:
			var step:=stride*(1. if i==0 else -1.)
			legs[i].rotation.x=step*.57
			legs[i].position.y=sole+maxf(0.,step)*.037
		if code in ["E04","E13"]:
			for j in 2:
				var amp:=.83 if u.act=="leap" else .38
				legs[2+j].rotation.z=(1.-2*j)*(.05+amp*phase+.37*draw-.47*release)
	else:_mechanism(u,phase,maxf(charge,draw),release,rebound,hit)

func _mechanism(u,phase:float,wind:float,s:float,follow:float,hit:float) -> void:
	torso.position=Vector3.ZERO
	torso.rotation=Vector3.ZERO
	torso.scale.y=1.
	match code:
		"S01","E10":
			var deer:=code=="S01"
			for i in 4:
				var k:=stride*(1. if i in [0,3] else -1.)
				legs[i].rotation.x=k*.64
				legs[i].position.y=sole+.043*maxf(0.,k)
			torso.position=Vector3(0,.035*absf(stride)-wind*.044+.041*follow,.13*s-.057*hit)
			arm.position=Vector3(0,.72+phase*.009-(.074 if deer else .043)*s,.198+.091*s)
			arm.rotation=Vector3((-.32 if deer else .28)*wind+(.61 if deer else -.18)*s,.27*follow if not deer else 0.,.05*phase)
		"S03","E12":
			arm.position=Vector3(0,.54 if code=="E12" else .58,.055-.156*s+.026*follow)
			arm.rotation.x=(-.07 if code=="E12" else -.23)-(.16 if code=="E12" else .48)*wind-.092*s
			arm.rotation.z=.111*follow if code=="S03" else 0.
		"B01":
			torso.rotation.x=-.085*wind+.109*s
			for j in 2:
				var node:=arm if j==0 else off
				node.position=Vector3((1.-2*j)*.46,1.131+.137*wind-.206*s,.113+.117*s)
				node.rotation=Vector3(-1.96*wind+.18*s-.17*follow,0.,(.13+.19*wind)*(1.-2*j))
		"B02","B02E":
			var east:=code=="B02E"
			torso.scale.y=.45 if u.stopped else 1.
			torso.position.y=.137*(1.-torso.scale.y)
			arm.position=Vector3(0,1.159,.338)
			arm.rotation=Vector3(-.18-.26*s,0.,(-1. if east else 1.)*(phase*.19+.73*wind-.96*s+.41*follow))
		"B03":
			var lash:=s if swing_type=="wing" else 0.
			arm.position=Vector3(0,1.004+.087*wind,.137+.116*s)
			arm.rotation=Vector3(-.284*wind+.211*s-.036*phase,.16*follow,0)
			crest.rotation.x=.46*wind+.53*s
			for i in 2:
				legs[i].rotation.z=(1.-2*i)*(.24+.105*phase+.22*wind-.74*lash)
				legs[i].scale=Vector3(.66+.31*lash,.86,.62)
