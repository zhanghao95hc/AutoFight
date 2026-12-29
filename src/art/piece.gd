extends Node3D

const Forms = preload("res://src/art/forms.gd")
const STEEL = Color("#b7cfce")
const INK = Color("#24212a")
const GOLD = Color("#ffbb56")
const LEATHER = Color("#7c4628")
var rig := Node3D.new()
var torso := Node3D.new()
var arm := Node3D.new()
var legs := []
var crest := Node3D.new()
var ranged := false
var winged := false
var last_hit := -100
var last_guard := -100
var last_swing := -100
var swing_type := ""
var facing := 0.0

func _shield(f,side: Color,iron: Color) -> void:
	f.box(Vector3(-0.26,0.51,0.23),Vector3(0.38,0.51,0.09),iron,Vector3(-7,-25,0))
	f.box(Vector3(-0.285,0.51,0.281),Vector3(0.31,0.43,0.035),side,Vector3(-7,-25,0))
	f.box(Vector3(-0.30,0.53,0.313),Vector3(0.16,0.16,0.028),GOLD,Vector3(-7,-25,45))

func _sword(f,heavy: bool,red: bool) -> void:
	var blade := Color("#ffba87") if red else Color("#e6faff")
	var h := 0.72 if heavy else 0.55
	var w := 0.155 if heavy else 0.095
	f.rod(Vector3(0,-0.2,0.24),Vector3(0,0.14,0.24),0.063,LEATHER)
	f.box(Vector3(0,0.115,0.24),Vector3(0.29,0.055,0.086),GOLD)
	f.box(Vector3(0,0.13+h*0.39,0.24),Vector3(w,h*0.78,0.052),blade)
	f.box(Vector3(0,0.13+h*0.39,0.274),Vector3(w*0.24,h*0.76,0.017),STEEL)
	f.point(Vector3(0,0.13+h*0.89,0.24),Vector3(w*1.15,h*0.27,0.059),blade)

func _bow(f,longbow: bool) -> void:
	if longbow:
		for d in [-1,1]:
			f.rod(Vector3(-0.20,0,0.42),Vector3(-0.20,0.34*d,0.34),0.055,GOLD)
			f.rod(Vector3(-0.20,0.34*d,0.34),Vector3(-0.20,0.49*d,0.19),0.039,LEATHER)
			f.rod(Vector3(-0.20,0.49*d,0.19),Vector3(-0.20,0,0.055),0.012,Color("#fff9cc"))
	else:
		f.box(Vector3(-0.14,0,0.20),Vector3(0.115,0.11,0.7),LEATHER)
		for d in [-1,1]:
			f.rod(Vector3(-0.14,0,0.46),Vector3(-0.14+d*0.35,0,0.31),0.057,GOLD)
			f.rod(Vector3(-0.14+d*0.35,0,0.31),Vector3(-0.14,0,0.04),0.014,STEEL)
	f.rod(Vector3(-0.17,0.06,0.02),Vector3(-0.17,0.06,0.58),0.032,STEEL)
	f.point(Vector3(-0.17,0.06,0.60),Vector3(0.065,0.15,0.065),STEEL,Vector3(90,0,0))

func build(u) -> void:
	var f := Forms.new()
	var side := Color("#c53e28") if u.enemy else Color("#148ab0")
	var trim := Color("#ff7753") if u.enemy else Color("#6af4f4")
	var plate := Color("#554858") if u.enemy else Color("#5f8195")
	var metal := Color("#907f73") if u.enemy else STEEL
	var shield: bool = u.code in ["U01","E03"]
	ranged = u.reach>1
	winged = u.code=="E04"
	var hood: bool = winged or ranged
	if u.code=="U04":
		side=Color("#18896c")
		plate=Color("#314f54")
	if winged:
		plate=Color("#382844")
		metal=Color("#935666")
	# Carved base and a faction inlay remain level during movement and recoil.
	f.post(Vector3.UP*0.044,Vector3(0.775,0.084,0.775),INK)
	f.post(Vector3.UP*0.083,Vector3(0.769,0.036,0.769),trim)
	f.post(Vector3.UP*0.104,Vector3(0.7,0.037,0.7),plate.darkened(0.4))
	if u.enemy:
		for i in 6:
			var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6.0)
			f.box(d*0.382+Vector3.UP*0.088,Vector3(0.089,0.04,0.08),side,Vector3(0,i*60,0))
	f.bake(self)
	add_child(rig)
	rig.add_child(torso)
	torso.add_child(arm)
	torso.add_child(crest)
	for d in [-1,1]:
		var leg := Node3D.new()
		rig.add_child(leg)
		leg.position=Vector3(0.122*d,0.395,0)
		f.box(Vector3(0,-0.137,0.022),Vector3(0.146,0.246,0.15),INK)
		f.box(Vector3(0,-0.214,0.06),Vector3(0.166,0.104,0.235),LEATHER)
		f.box(Vector3(0,-0.143,0.075),Vector3(0.142,0.08,0.075),metal)
		f.bake(leg)
		legs.append(leg)
	f.taper(Vector3.UP*0.455,Vector3(0.47,0.24,0.39),side)
	f.taper(Vector3.UP*0.603,Vector3(0.45,0.32,0.365),plate,Vector3(0,0,180))
	f.post(Vector3.UP*0.475,Vector3(0.421,0.068,0.36),LEATHER)
	f.box(Vector3(0,0.49,0.193),Vector3(0.105,0.078,0.035),GOLD)
	for d in [-1,1]:
		f.oval(Vector3(d*0.222,0.692,0),Vector3(0.221,0.214,0.275),metal)
		f.oval(Vector3(d*0.244,0.638,0),Vector3(0.202,0.098,0.279),GOLD if shield else side)
	f.rod(Vector3(-0.207,0.635,0),Vector3(-0.258,0.527,0.183),0.117,LEATHER)
	if shield:
		_shield(f,side,metal)
	# Mantle, neckcloth, fastener and the emblem on the back.
	f.taper(Vector3(0,0.535,-0.189),Vector3(0.51,0.46,0.16),side,Vector3(17,0,0))
	f.box(Vector3(0,0.535,-0.278),Vector3(0.16,0.16,0.023),GOLD,Vector3(17,0,45))
	f.post(Vector3.UP*0.76,Vector3(0.457,0.118,0.44),side)
	f.oval(Vector3.UP*0.958,Vector3(0.475,0.475,0.46),INK)
	if hood:
		f.oval(Vector3(0,1.002,-0.058),Vector3(0.544,0.518,0.49),side if not winged else plate)
		f.taper(Vector3(0,1.082,0.055),Vector3(0.514,0.145,0.486),plate if winged else side)
		f.box(Vector3(0,0.887,0.193),Vector3(0.311,0.106,0.099),side)
		if ranged:
			f.post(Vector3(-0.176,0.613,-0.204),Vector3(0.148,0.48,0.149),LEATHER,Vector3(0,0,-18))
			for j in 3:
				f.rod(Vector3(-0.16,0.66,-0.22),Vector3(-0.15-j*0.057,0.985,-0.26),0.027,GOLD)
	else:
		f.post(Vector3.UP*0.953,Vector3(0.508,0.233,0.491),metal)
		f.oval(Vector3.UP*1.055,Vector3(0.512,0.31,0.51),metal)
		f.post(Vector3.UP*1.047,Vector3(0.539,0.041,0.51),GOLD)
		f.box(Vector3(0,0.948,0.221),Vector3(0.34,0.093,0.108),INK)
		f.box(Vector3(0,0.948,0.291),Vector3(0.042,0.185,0.035),GOLD)
		if u.code=="U02":
			f.oval(Vector3(0,1.207,-0.054),Vector3(0.127,0.21,0.44),side,Vector3(-22,0,0))
			f.oval(Vector3(0,1.24,-0.194),Vector3(0.144,0.145,0.267),trim,Vector3(-32,0,0))
		elif shield:
			f.box(Vector3(0,1.174,0),Vector3(0.091,0.119,0.42),GOLD)
			for d in [-1,1]:
				f.point(Vector3(0.239*d,1.155,0),Vector3(0.118,0.286,0.128),GOLD,Vector3(0,0,-26*d))
	for d in [-1,1]:
		f.box(Vector3(0.085*d,0.951,0.282 if not hood else 0.218),Vector3(0.077,0.032,0.035),trim,Vector3(0,0,10*d))
	f.bake(torso)
	if winged:
		for d in [-1,1]:
			for i in 4:
				f.taper(Vector3(d*(0.31+0.063*i),0.79+0.072*i,-0.19),Vector3(0.148,0.59-0.034*i,0.12),
					plate.lightened(0.055*i),Vector3(-35,0,-d*(25+8*i)))
		f.point(Vector3(0,0.909,0.258),Vector3(0.156,0.237,0.19),GOLD,Vector3(108,0,0))
		f.bake(crest)
	arm.position=Vector3(0.24,0.613,0)
	f.rod(Vector3.ZERO,Vector3(0,-0.035,0.24),0.127,LEATHER)
	f.oval(Vector3(0,0,0.24),Vector3.ONE*0.136,metal)
	if ranged:
		_bow(f,u.code=="U04")
	else:
		_sword(f,u.code=="U02",u.enemy)
	f.bake(arm)
	facing = 0.0 if u.enemy else PI
	rig.rotation.y=facing
	rig.scale=Vector3.ONE*(1.055 if shield else (0.88 if ranged else 0.96))

func pose(u, time: float, face: Vector3, t: float, delta: float, active: bool, selected: bool) -> void:
	var dying := clampf((time-u.death)/9.0,0,1) if u.death>=0 else 0.0
	visible = dying<1
	if not visible:
		return
	var moving: bool = u.act=="walk" and active
	var winding: bool = u.act not in ["","walk","leap"] and active
	var impact := clampf((time-last_swing)/6.0,0.0,1.0)
	var hit := sin(PI*clampf((time-last_hit)/6.0,0.0,1.0))
	var dodge := sin(PI*clampf((time-last_guard)/7.0,0.0,1.0))
	var wind := clampf((time-u.start)/maxf(1,u.due-u.start),0,1) if winding else 0.0
	var gait := sin((time-u.start)*PI*2.0/maxf(1,u.due-u.start)) if moving else 0.0
	var slash := sin(PI*impact)
	if face.length_squared()>0.0001:
		facing = atan2(face.x,face.z)
	rig.rotation.y=lerp_angle(rig.rotation.y,facing,minf(1.0,delta*20))
	var bob := sin(t*2.7+u.id*4.0)
	torso.position=Vector3(0,bob*0.014+absf(gait)*0.048-hit*0.044,0.146*slash+0.17*dodge-0.11*hit)
	torso.rotation=Vector3(0.115*wind+0.15*slash-hit*0.2,0.36*wind-0.54*slash,0.04*gait)
	legs[0].rotation.x=0.47*gait
	legs[1].rotation.x=-0.47*gait
	arm.rotation=Vector3(-0.13-wind*0.16,0,0) if ranged else Vector3(0.33-wind*1.12+slash*1.22,0.32,-0.28-wind*0.3)
	crest.rotation.x = -0.3*wind+0.08*bob
	rig.rotation.z = 0.26*sin(time*1.8) if u.stun>time else 0.0
	rotation.x=-dying*1.32
	scale = Vector3.ONE*(1.0-dying*0.88)*(1.055 if selected else 1.0)
