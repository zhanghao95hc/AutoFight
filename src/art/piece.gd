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
var victorious:=false
var orbital:=false
var last_hit := -100
var last_guard := -100
var last_swing := -100
var swing_type := ""
var facing := 0.0

func _shield(f,side: Color,iron: Color) -> void:
	f.box(Vector3(-0.26,0.51,0.23),Vector3(0.38,0.51,0.09),iron,Vector3(-7,-25,0))
	f.box(Vector3(-0.285,0.51,0.281),Vector3(0.31,0.43,0.035),side,Vector3(-7,-25,0))
	for d in [-1,1]:
		f.box(Vector3(-.307+.112*d,.51,.288+.053*d),Vector3(.021,.395,.034),GOLD,Vector3(-7,-25,0))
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
	if u.code in ["B01","B02","B02E","B03","S01","S03","E10","E12"]:
		_special(u)
		return
	if u.star==3:
		f.post(Vector3.UP*1.47,Vector3(0.61,0.06,0.61),GOLD)
		for i in 6:
			f.point(Vector3(cos(i*PI/3)*0.24,1.57,sin(i*PI/3)*0.24),Vector3(0.11,0.22,0.11),GOLD)
	if u.branch or u.elite or u.is_copy:
		var rim:=Color("#abd8ff") if u.is_copy else GOLD
		f.post(Vector3.UP*0.035,Vector3(0.87,0.065,0.87),rim)
		for d in [-1,1]:
			if u.branch=="B":
				f.rod(Vector3(d*0.17,0.74,-0.18),Vector3(d*0.28,1.4,-0.2),0.044,rim)
				f.box(Vector3(d*0.29,1.23,-0.24),Vector3(0.19,0.32,0.045),Color("#44dfd1"),Vector3(0,0,-10*d))
			else:
				f.point(Vector3(0.26*d,1.21,-0.035),Vector3(0.13,0.3,0.13),rim,Vector3(0,0,-27*d))
		f.bake(rig)
	var side := Color("#c53e28") if u.enemy else Color("#148ab0")
	var trim := Color("#ff7753") if u.enemy else Color("#6af4f4")
	var plate := Color("#554858") if u.enemy else Color("#5f8195")
	var metal := Color("#907f73") if u.enemy else STEEL
	var shield: bool = u.code in ["U01","E03","U10","E11","E15"]
	ranged = u.reach>1
	winged = u.code in ["E04","E13"]
	var hood: bool = winged or ranged or u.code=="U05"
	if u.code in ["U11","U12","E06","E07","E08","E09"]:
		side=Color("#773653") if u.enemy else Color("#553488")
		trim=Color("#ff908f") if u.enemy else Color("#cd9aff")
	if u.code in ["S02","S04"]:
		side=Color("#eee0b5")
		metal=side
		plate=Color("#998e73")
	if u.code in ["U04","U05","U06"]:
		side=Color("#18896c")
		plate=Color("#314f54")
	if u.code in ["U07","U08"]:
		side=Color("#e58224")
		plate=Color("#264560")
	if u.code=="U10":
		side=Color("#3355a0")
		plate=Color("#392d60")
	if winged:
		plate=Color("#382844")
		metal=Color("#935666")
	# Carved base and a faction inlay remain level during movement and recoil.
	f.post(Vector3.UP*0.044,Vector3(0.775,0.084,0.775),INK)
	f.post(Vector3.UP*.039,Vector3(.780,.022,.780),Color("#be8749"))
	f.post(Vector3.UP*.085,Vector3(.775,.048,.775),trim)
	for j in 4:
		var inlay:=Vector3.FORWARD.rotated(Vector3.UP,j*PI*.5)*.305
		f.box(inlay+Vector3.UP*.125,Vector3(.068,.018,.068),GOLD if u.branch else trim,Vector3(0,45,0))
	f.post(Vector3.UP*0.104,Vector3(0.7,0.037,0.7),plate.darkened(0.4))
	if u.star==3:
		for i in 12:
			var tip:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
			f.box(tip*.39+Vector3.UP*.105,Vector3(.114,.056,.059 if i%2 else .102),GOLD,Vector3(0,i*30,0))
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
		if u.branch=="A":
			f.box(Vector3(-0.26,0.57,0.24),Vector3(0.52,0.75,0.1),plate,Vector3(-7,-25,0))
			f.box(Vector3(-0.26,0.9,0.31),Vector3(0.57,0.08,0.12),GOLD,Vector3(-7,-25,0))
		elif u.branch=="B":
			f.box(Vector3(-0.42,0.45,0.34),Vector3(0.066,0.43,0.05),trim,Vector3(-15,0,-12))
	elif u.code in ["U02","U05"] and u.branch=="B":
		var offhand:=Node3D.new()
		torso.add_child(offhand)
		offhand.position=Vector3(-0.28,0.56,0.02)
		offhand.rotation=Vector3(0.41,-0.12,0.53)
		var blade:=Forms.new()
		_sword(blade,false,false)
		blade.bake(offhand)
	# Mantle, neckcloth, fastener and the emblem on the back.
	f.taper(Vector3(0,0.535,-0.189),Vector3(0.51,0.46,0.16),side,Vector3(17,0,0))
	# Distinct hems visible from the deployment camera behind the party.
	var braid:=GOLD if not u.enemy else metal
	f.box(Vector3(0,.365,-.323),Vector3(.455,.042,.029),braid,Vector3(17,0,0))
	f.box(Vector3(0,.535,-.278),Vector3(.177,.177,.023),braid,Vector3(17,0,45))
	f.box(Vector3(0,.535,-.294),Vector3(.087,.087,.015),side.darkened(.35),Vector3(17,0,45))
	f.box(Vector3(0,.654,.184),Vector3(.106,.106,.032),braid,Vector3(0,0,45))
	for d in [-1,1]:
		f.rod(Vector3(.17*d,.698,.105),Vector3(.038*d,.644,.186),.026,braid)
	f.post(Vector3.UP*0.76,Vector3(0.457,0.118,0.44),side)
	f.oval(Vector3.UP*0.958,Vector3(0.475,0.475,0.46),INK)
	if hood:
		f.oval(Vector3(0,1.002,-0.058),Vector3(0.544,0.518,0.49),side if not winged else plate)
		f.taper(Vector3(0,1.082,0.055),Vector3(0.514,0.145,0.486),plate if winged else side)
		f.box(Vector3(0,0.887,0.193),Vector3(0.311,0.106,0.099),side)
		f.post(Vector3(0,1.048,.055),Vector3(.519,.025,.491),braid)
		if u.code in ["U03","U04","E02"]:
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
	_regalia(f,u,trim)
	f.bake(torso)
	orbital=u.code in ["U07","U09","U11","E05","E08","E14"]
	if orbital:
		var rune:=Color("#a0f5ff") if u.code=="U09" else Color("#b887fc") if u.code in ["U11","E08"] else Color("#ffc151")
		for j in (3 if u.branch=="A" else 2 if u.branch=="B" else 1):
			f.box(Vector3(-.41,.91+j*.15,-.025),Vector3(.13,.13,.13),rune,Vector3(0,45,45))
		f.bake(crest)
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
	if u.code in ["U09","U11","E06","E07","E08","E09","E14","U12"]:
		var gem:=Color("#a6fafc") if u.code=="U09" else (Color("#bb66fa") if not u.enemy else GOLD)
		f.rod(Vector3(0,-0.52,0.24),Vector3(0,0.83,0.24),0.056,INK)
		if u.code=="U12":
			f.rod(Vector3(0,0.74,0.24),Vector3(-0.49,0.63,0.24),0.082,STEEL)
			f.point(Vector3(-0.58,0.54,0.24),Vector3(0.13,0.31,0.079),STEEL,Vector3(0,0,137))
		else:
			f.box(Vector3(0,0.82,0.24),Vector3(0.24,0.24,0.24),gem,Vector3(0,0,45))
			for d in [-1,1]:
				f.point(Vector3(d*0.17,0.8,0.24),Vector3(0.11,0.39,0.11),STEEL,Vector3(0,0,-12*d))
	elif u.code in ["U06","U07","E05","U10"]:
		f.rod(Vector3(0,-0.50,0.24),Vector3(0,0.78,0.24),0.065,LEATHER)
		f.taper(Vector3(0,0.63,0.24),Vector3(0.30,0.24,0.30),GOLD if u.code=="U10" else plate)
		f.oval(Vector3(0,0.81,0.24),Vector3(0.21,0.29,0.21),Color("#92ff9a") if u.code=="U06" else (GOLD if u.code=="U10" else Color("#ff590e")))
		if u.code=="U06":
			for sx in [-1,1]:
				f.rod(Vector3(0,0.58,0.24),Vector3(sx*0.21,0.97,0.24),0.037,GOLD)
	elif u.code=="U08":
		f.post(Vector3(-0.15,0,0.36),Vector3(0.30,0.72,0.30),INK,Vector3(80,0,0))
		f.post(Vector3(-0.15,0.06,0.67),Vector3(0.37,0.11,0.37),GOLD,Vector3(80,0,0))
		f.post(Vector3(-0.15,0.07,0.735),Vector3(0.205,0.04,0.205),INK,Vector3(80,0,0))
	elif ranged:
		_bow(f,u.code=="U04")
	else:
		_sword(f,u.code=="U02" and u.branch!="B",u.enemy)
	if u.branch and u.code in ["U09","U11","U12"]:
		var accent:=Color("#a7f8ff") if u.code=="U09" else Color("#ffc775") if u.branch=="A" else Color("#ec74e0")
		if u.branch=="A":
			for i in 3:
				f.point(Vector3((i-1)*.17,.97-.10*abs(i-1),.24),Vector3(.13,.5,.15),accent,Vector3(0,0,26-26*i))
		else:
			for i in 8:
				var a:=PI*i/4
				f.box(Vector3(.31*cos(a),.8+.31*sin(a),.24),Vector3(.088,.26,.085),accent,Vector3(0,0,45*i))
	if u.branch=="A" and u.code in ["U02","U05"]:
		arm.scale=Vector3(1.65,1.18,1)
	elif u.branch and u.code in ["U03","U04"]:
		arm.scale=Vector3(1.24,1.20,1) if u.branch=="A" else Vector3(1,1,1.18)
		if u.branch=="B":
			f.box(Vector3(-0.14,0.14,0.17),Vector3(0.23,0.25,0.23),GOLD)
	elif u.branch and u.code in ["U06","U10","U07"]:
		f.post(Vector3(0,0.83,0.24),Vector3(0.41,0.045,0.41),GOLD,Vector3(32 if u.branch=="A" else -32,0,0))
	elif u.branch and u.code=="U08":
		if u.branch=="A":
			f.post(Vector3(-.15,.08,.75),Vector3(.47,.15,.47),GOLD,Vector3(80,0,0))
		else:
			for d in [-1,1]:
				f.post(Vector3(-.15+d*.23,.13,.41),Vector3(.18,.54,.18),GOLD,Vector3(72,0,0))
	f.bake(arm)
	facing = 0.0 if u.enemy else PI
	rig.rotation.y=facing
	rig.scale=Vector3.ONE*(1.26 if u.code=="E15" else 1.055 if shield else (0.88 if ranged else 0.96))

func pose(u, time: float, face: Vector3, t: float, delta: float, active: bool, selected: bool) -> void:
	var dying := clampf((time-u.death)/9.0,0,1) if u.death>=0 else 0.0
	visible = dying<1
	if not visible:
		return
	if u.code in ["B01","B02","B02E","B03","S01","S03","E10","E12"]:
		if u.code!="B01" and face.length_squared()>0.0001:
			rotation.y=lerp_angle(rotation.y,atan2(face.x,face.z),minf(1.0,delta*20))
		var impulse:=sin(PI*clampf((time-last_swing)/10.0,0,1))
		torso.rotation.x=impulse*0.33-0.05*sin(t*3.0)
		if u.code in ["S01","E10"]:
			var stride:=sin(2*PI*(time-u.start)/maxf(1,u.due-u.start)) if active and u.act=="walk" else 0.0
			torso.rotation.x+=.17*stride
			torso.position.y=absf(stride)*.057
		if u.code=="B03":
			for i in 2:
				legs[i].rotation.z=(0.16+0.22*sin(t*3.5)+0.27*impulse)*(2*i-1)
			arm.rotation.x=impulse*0.42+0.06*sin(t*3.1)
		elif u.stopped:
			torso.scale.y=0.45
		else:
			torso.scale.y=1.0
		scale=Vector3.ONE*(1.0-dying*0.88)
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
	var flourish:=sin(PI*clampf(time/17.0,0,1)) if active and u.star==3 else 0.0
	if ranged:
		arm.position.z=.12*wind-.10*slash
		arm.rotation.x+=.44*slash-.19*wind
		torso.rotation.y-=wind*.44
	if u.code in ["U05","E04","E13"]:
		torso.position.y-=.075
		torso.rotation.x+=.19
	if u.act.begins_with("U") or u.act.begins_with("E"):
		arm.rotation.z-=.75*wind
	if victorious:
		arm.rotation.z=-1.15-.16*bob
		torso.rotation.x=-.08
	else:
		arm.rotation.z-=flourish
	crest.position.y=.059*sin(t*3+u.id) if orbital else 0.0
	crest.rotation.x = -0.3*wind+0.08*bob
	crest.rotation.y=.62*sin(t*1.6) if orbital else 0.0
	rig.rotation.z = 0.26*sin(time*1.8) if u.stun>time else 0.0
	rotation.x=-dying*1.32
	scale = Vector3.ONE*(1.0-dying*0.88)*(1.055 if selected else 1.0)

func _regalia(f,u,trim: Color) -> void:
	var bone:=Color("#f2e1bd")
	match u.code:
		"U09":
			for i in 5:
				f.point(Vector3((i-2)*.1,1.27-.051*abs(i-2),0),Vector3(.14,.40,.124),Color("#acfbff"),Vector3(0,0,46-i*23))
		"U11","E09","S02","S04":
			var z:=.286
			f.oval(Vector3(0,1.02,z-.072),Vector3(.46,.35,.26),bone)
			f.box(Vector3(0,.884,z),Vector3(.29,.15,.085),bone)
			for d in [-1,1]:
				f.oval(Vector3(d*.095,1.02,z+.055),Vector3(.12,.112,.047),INK)
				f.box(Vector3(.046*d,.86,z+.045),Vector3(.021,.09,.012),INK)
				if not u.derived:f.point(Vector3(.23*d,1.2,0),Vector3(.12,.46,.16),bone,Vector3(0,0,-36*d))
		"U12":
			f.point(Vector3(0,1.28,-.084),Vector3(.48,.54,.41),Color("#572483"),Vector3(-32,0,0))
		"E02":
			f.box(Vector3(0,1.14,0),Vector3(.59,.08,.56),LEATHER)
		"E06":
			for h in [.89,1.13]:
				f.post(Vector3.UP*h,Vector3(.574,.083,.57),bone)
		"E07":
			for axis in [0,90]:f.box(Vector3(0,1.146,.217),Vector3(.21,.05,.06),bone,Vector3(0,0,axis))
			f.point(Vector3(0,.91,.33),Vector3(.14,.39,.14),GOLD,Vector3(99,0,0))
		"E08":
			f.taper(Vector3.UP*1.26,Vector3(.58,.36,.58),GOLD)
			f.oval(Vector3.UP*1.48,Vector3.ONE*.16,trim)
		"E11","E15":
			for d in [-1,1]:
				f.box(Vector3(.32*d,.81,0),Vector3(.32,.33,.5),INK,Vector3(0,0,-14*d))
				for i in 3:
					f.point(Vector3(.37*d,1.06,(i-1)*.14),Vector3(.15,.37,.15),trim,Vector3(0,0,-27*d))
		"E13","E14","E05":
			for d in [-1,1]:
				f.point(Vector3(.20*d,1.28,-.13),Vector3(.2,.51,.16),GOLD if u.code=="E05" else trim,Vector3(-21,0,-27*d))

func _special(u) -> void:
	var f:=Forms.new()
	var stone:=Color("#61636a")
	var base:=Color("#483b33")
	add_child(rig)
	rig.add_child(torso)
	torso.add_child(crest)
	torso.add_child(arm)
	f.post(Vector3.UP*0.053,Vector3(0.94,0.106,0.94),Color("#ce5227") if u.enemy else Color("#7ef5df"))
	f.post(Vector3.UP*0.10,Vector3(0.84,0.07,0.84),base)
	if u.enemy:
		for i in 8:
			f.box(Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)*.47+Vector3.UP*.072,Vector3(.128,.09,.096),INK,Vector3(0,i*45,0))
	f.bake(rig)
	if u.code=="B03":
		_dragon(f)
		return
	elif u.code in ["B02","B02E"]:
		_bell(f,u.code=="B02E")
	elif u.code=="B01":
		for d in [-1,1]:
			f.box(Vector3(0.23*d,0.38,0),Vector3(0.36,0.49,0.47),stone)
			f.box(Vector3(0.23*d,0.32,0.04),Vector3(0.39,0.095,0.50),GOLD)
			f.box(Vector3(0.58*d,1.21,0),Vector3(0.4,0.45,0.62),base,Vector3(0,0,-14*d))
			f.box(Vector3(0.63*d,1.17,0),Vector3(0.41,0.085,0.67),GOLD)
			f.box(Vector3(0.55*d,0.96,0.22),Vector3(0.35,0.46,0.50),stone)
			f.box(Vector3(0.55*d,0.78,0.44),Vector3(0.39,0.36,0.39),INK)
			f.point(Vector3(0.39*d,1.84,0),Vector3(0.19,0.59,0.23),GOLD,Vector3(0,0,-24*d))
		f.box(Vector3(0,0.97,0),Vector3(0.89,0.89,0.56),stone)
		f.box(Vector3(0,1.58,0),Vector3(0.67,0.58,0.61),base)
		f.box(Vector3(0,1.6,0.315),Vector3(0.53,0.116,0.065),Color("#ff470a"))
		f.box(Vector3(0,1.79,0),Vector3(0.79,0.1,0.73),GOLD)
		f.box(Vector3(0,1.86,0),Vector3(0.73,0.102,0.63),stone)
		f.box(Vector3(0,1.03,0.31),Vector3(0.34,0.34,0.12),Color("#fb5821"),Vector3(0,0,45))
		f.bake(torso)
		for i in 3:
			f.box(Vector3(0,0.79+0.202*i,0.38),Vector3(0.74+0.065*i,0.18,0.15),GOLD)
		f.box(Vector3(0,1.0,0.49),Vector3(0.3,0.3,0.10),base,Vector3(0,0,45))
		f.bake(crest)
	elif u.code in ["S01","E10"]:
		var fur:=Color("#ffeeaa") if u.code=="S01" else Color("#753031")
		f.oval(Vector3.UP*0.48,Vector3(0.35,0.37,0.69),fur)
		f.oval(Vector3(0,0.75,0.22),Vector3(0.26,0.35,0.33),fur)
		f.oval(Vector3(0,.68,.38),Vector3(.205,.16,.245),fur)
		f.oval(Vector3(0,.71,.48),Vector3(.10,.075,.09),INK)
		if u.code=="E10":
			f.post(Vector3(0,.58,.19),Vector3(.415,.115,.349),GOLD,Vector3(17,0,0))
			f.rod(Vector3(0,.51,-.17),Vector3(0,.70,-.45),.102,fur)
		for d in [-1,1]:
			f.oval(Vector3(.098*d,.79,.33),Vector3(.062,.043,.055),GOLD if u.enemy else INK)
			if u.code=="S01":
				f.rod(Vector3(0,0.8,0.22),Vector3(0.32*d,1.16,0.21),0.053,GOLD)
				f.rod(Vector3(0.16*d,0.96,0.22),Vector3(0.10*d,1.17,0.17),0.04,GOLD)
			else:
				f.point(Vector3(.108*d,.926,.18),Vector3(.15,.29,.18),fur,Vector3(-14,0,-21*d))
				f.point(Vector3(.078*d,.632,.446),Vector3(.052,.14,.05),STEEL,Vector3(174,0,0))
				f.point(Vector3(.153*d,.568,0),Vector3(.17,.4,.20),INK,Vector3(-44,0,-31*d))
			for z in [-0.2,0.2]:
				f.post(Vector3(0.11*d,0.26,z),Vector3(0.08,0.39,0.08),LEATHER)
	else:
		if u.code=="E12":
			for d in [-1,1]:
				f.post(Vector3(.34*d,.344,0),Vector3(.5,.102,.5),INK,Vector3(0,0,90))
				f.post(Vector3(.40*d,.344,0),Vector3(.27,.124,.27),GOLD,Vector3(0,0,90))
				f.rod(Vector3(0,.75,.3),Vector3(.62*d,.77,.11),.085,GOLD)
				f.rod(Vector3(.62*d,.77,.11),Vector3(0,.81,-.285),.023,STEEL)
		f.taper(Vector3.UP*0.34,Vector3(0.68,0.45,0.68),LEATHER)
		f.post(Vector3(0,0.62,0.10),Vector3(0.43,0.82,0.43),INK,Vector3(66,0,0))
		f.post(Vector3(0,0.75,0.42),Vector3(0.46,0.10,0.46),GOLD,Vector3(66,0,0))
	f.bake(torso)
func _dragon(f) -> void:
	var ruby:=Color("#9c2b26")
	var basalt:=Color("#3e2842")
	var ember:=Color("#ff6723")
	f.oval(Vector3(0,0.63,-0.13),Vector3(0.99,1.02,1.17),basalt)
	f.oval(Vector3(0,0.71,0.18),Vector3(0.62,0.88,0.59),ruby)
	for i in 4:
		f.box(Vector3(0,0.45+i*0.14,0.42),Vector3(0.45-i*0.041,0.092,0.07),GOLD,Vector3(12,0,0))
	f.rod(Vector3(0,0.6,-0.45),Vector3(0.28,0.26,-0.76),0.24,basalt)
	f.rod(Vector3(0.28,0.26,-0.76),Vector3(0.53,0.36,-1.16),0.14,ruby)
	for d in [-1,1]:
		f.oval(Vector3(0.31*d,0.34,0.02),Vector3(0.32,0.59,0.42),ruby)
		for i in 3:
			f.point(Vector3((0.21+i*0.096)*d,0.22,0.33),Vector3(0.12,0.29,0.13),GOLD,Vector3(85,0,0))
		# The wings hinge at the shoulders. Each spar carries a tapered membrane.
		var wing:=Node3D.new()
		torso.add_child(wing)
		wing.position=Vector3(0.32*d,0.84,-0.15)
		legs.append(wing)
		f.rod(Vector3.ZERO,Vector3(0.54*d,0.59,-0.15),0.124,basalt)
		f.point(Vector3(0.58*d,0.73,-0.16),Vector3(0.14,0.35,0.16),GOLD,Vector3(5,0,-25*d))
		for i in 3:
			var end:=Vector3((0.51+i*0.29)*d,0.09+i*0.13,-0.77+i*0.16)
			f.rod(Vector3(0.54*d,0.59,-0.15),end,0.066,basalt)
			f.box(Vector3((0.40+i*0.15)*d,0.25+i*0.08,-0.42+i*0.072),Vector3(0.41,0.07,0.72-i*0.095),ruby.lightened(0.07*i),Vector3(-43,i*d*22,15*d))
		f.bake(wing)
	f.bake(torso)
	arm.position=Vector3(0,1.01,0.18)
	f.rod(Vector3(0,-0.25,-0.16),Vector3(0,0.22,0.12),0.42,ruby)
	f.box(Vector3(0,0.32,0.17),Vector3(0.57,0.46,0.52),basalt)
	f.box(Vector3(0,0.24,0.47),Vector3(0.45,0.22,0.41),ruby)
	f.box(Vector3(0,0.09,0.42),Vector3(0.36,0.07,0.45),ember)
	f.box(Vector3(0,0.012,0.39),Vector3(0.41,0.11,0.46),basalt,Vector3(8,0,0))
	for d in [-1,1]:
		f.point(Vector3(0.25*d,0.58,0.08),Vector3(0.18,0.65,0.18),GOLD,Vector3(-36,0,-20*d))
		f.point(Vector3(0.17*d,0.095,0.59),Vector3(0.075,0.19,0.073),STEEL,Vector3(180,0,0))
		f.box(Vector3(0.182*d,0.39,0.434),Vector3(0.16,0.064,0.052),GOLD,Vector3(0,0,22*d))
		f.box(Vector3(0.21*d,0.49,0.4),Vector3(0.26,0.09,0.1),ruby,Vector3(0,0,25*d))
	f.bake(arm)

func _bell(f,east: bool) -> void:
	var enamel:=Color("#6b3588") if east else Color("#17486b")
	var glow:=Color("#ffc1e5") if east else Color("#79e5ff")
	f.taper(Vector3.UP*0.49,Vector3(0.86,0.69,0.86),enamel)
	f.post(Vector3.UP*0.21,Vector3(0.87,0.07,0.87),GOLD)
	f.oval(Vector3.UP*0.9,Vector3(0.53,0.79,0.48),INK)
	f.box(Vector3(0,1.03,0.22),Vector3(0.28,0.06,0.06),glow)
	f.point(Vector3.UP*1.48,Vector3(0.54,0.77,0.54),enamel,Vector3(-17,0,0))
	f.post(Vector3.UP*1.24,Vector3(0.87,0.07,0.87),GOLD)
	for side in [-1,1]:
		f.rod(Vector3(0,0.85,0),Vector3(0.34*side,0.63,0.18),0.17,enamel)
		f.rod(Vector3(0.38*side,0.58,-0.14),Vector3(0.44*side,1.39,-0.14),0.046,GOLD)
		f.oval(Vector3(0.44*side,1.4,-0.14),Vector3.ONE*0.117,glow)
	f.taper(Vector3(0,0.72,0.4),Vector3(0.39,0.39,0.39),GOLD)
	f.post(Vector3(0,0.55,0.4),Vector3(0.45,0.055,0.45),GOLD)
	f.oval(Vector3(0,0.49,0.4),Vector3.ONE*0.13,glow)
