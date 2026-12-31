extends RefCounted

# Shared by the board and the journal. Positions are world-space weapon sockets,
# contact points and feet. Every exposure is a pure sample of the display clock.
const Skill=preload("res://src/art/skills.gd")
const FX=preload("res://src/art/board_fx.gd")
const Art=Skill.Art

static func axis(fx:FX,delta:Vector3) -> Vector2:
	var v:=Vector2(delta.dot(fx.camera_basis.x),delta.dot(fx.camera_basis.y))
	return v.normalized() if v.length_squared()>.00001 else Vector2.RIGHT

static func _strip(fx:FX,a:Vector3,b:Vector3,width:float,alpha:float,t:float,tint:Color,enemy:bool) -> void:
	var basis:=fx.camera_basis
	var d:=b-a
	var along:=basis.x*d.dot(basis.x)+basis.y*d.dot(basis.y)
	if along.length_squared()<.002:return
	var up:=basis.z.cross(along).normalized()
	fx.place(Skill.BASE+Skill.TRAIL,(a+b)*.5+basis.z*.23,Basis(along,up*width,basis.z),alpha,t,enemy,tint)

static func _point(start:Vector3,finish:Vector3,arc:float,t:float) -> Vector3:
	return start.lerp(finish,t)+Vector3.UP*(4.*arc*t*(1.-t))

# A short piecewise path behind the round, including the mortar's apex.
# Compute it from this tick rather than caching positions across seeks.
static func shoot(fx:FX,row:int,start:Vector3,finish:Vector3,arc:float,t:float,enemy:bool,busy:bool,secondary:=false,portrait:=false) -> void:
	var point:=_point(start,finish,arc,t)
	var d:=finish-start+Vector3.UP*arc*(4.-8.*t)
	var weight:=.72 if secondary else 1.
	var size:float=(.98 if busy else 1.26)*weight
	if portrait:size*=.42
	var parts:=3 if arc>.2 and not busy else 1
	var tail:=maxf(0.,t-(.38 if busy else .68))
	for i in parts:
		var a:=_point(start,finish,arc,lerpf(tail,t,float(i)/parts))
		var b:=_point(start,finish,arc,lerpf(tail,t,float(i+1)/parts))
		var energy:=float(i+1)/parts
		_strip(fx,a,b,size*(.52+.42*energy),.87*energy,t,Skill.ink(row),enemy)
	fx.burst(Skill.BASE+row,point+fx.camera_basis.z*.3,size,.97,axis(fx,d).angle(),t,enemy)

static func channel(fx:FX,p,busy:bool,portrait:=false) -> void:
	var winding:bool=p.wind>=0.
	var age:float=p.release_age
	if not winding and (age<0. or age>=8.):return
	var school:=Skill.spark(p.code)
	var power:float=p.wind if winding else 1.-age/8.
	var phase:float=p.wind*.68 if winding else .68+.32*age/8.
	var basis:=fx.camera_basis
	var enemy:bool=p.code.begins_with("B") or p.code.begins_with("E")
	var radius:float=(1.23 if busy else 1.58)*(.83+.17*smoothstep(.0,.53,power) if winding else 1.+.27*(1.-power))
	if p.code.begins_with("B"):radius*=1.16
	if portrait:radius=minf(radius*.87,1.47)
	var foot:Vector3=p.global_position+Vector3.UP*.108
	var strength:=.48+.40*power if winding else .74*power
	# Place the wreath across the foot plane. The back edge falls behind the
	# body, while the front curls appear in front of the boot.
	var up:=Vector3.UP.cross(basis.x).normalized()
	var tilt:=(up*.49+basis.y*.24).normalized() if portrait else up
	fx.place(Skill.BASE+Skill.CIRCLE+school-Art.LIGHT,foot,Basis(basis.x*radius,tilt*radius,basis.z),strength,phase,enemy)
	if winding and power>.08 and p.frame_index!=20:
		var hand:Vector3=p.launch_point()+basis.z*.19
		var size:float=(.68 if busy else .92)*(.72+.28*power)
		if portrait:size*=.62
		fx.burst(Skill.BASE+school,hand,size,.57+power*.41,0.,power,enemy)

static func accent(fx:FX,row:int,point:Vector3,t:float,enemy:bool,busy:bool) -> void:
	if t>=.74:return
	var span:float=(.77 if busy else 1.03)*(.72+.42*smoothstep(.0,.39,t))
	fx.place(Skill.BASE+Skill.ACCENT,point+fx.camera_basis.z*.34,fx.camera_basis.scaled(Vector3.ONE*span),.89*(1.-smoothstep(.22,.74,t)),t,enemy,Skill.ink(row))

# A single hero stroke per resolved volley. Additional recipients get small
# directional splinters. Open sword trails wrap around the attacker's grip.
static func impact(fx:FX,row:int,origin:Vector3,contact:Vector3,phase:float,enemy:bool,busy:bool,secondary:=false,portrait:=false) -> void:
	if row<0 or phase<0. or phase>=1.:return
	var basis:=fx.camera_basis
	var d:=contact-origin
	var direction:=axis(fx,d)
	var forward:=basis.x*direction.x+basis.y*direction.y
	var at:=contact+basis.y*.33
	if secondary:
		accent(fx,row,at,phase,enemy,busy)
		return
	var size:=1.90
	var turn:=.0
	var strength:=.96
	match row:
		Art.CLEAVE,Art.TWINS,Art.REAP:
			turn=direction.angle()
			size=2.74 if row==Art.CLEAVE else 2.21
			if not portrait:
				at=origin.lerp(contact,.34 if row==Art.CLEAVE else .55)+basis.y*.33
		Art.AMBUSH,Art.DIVE:
			turn=direction.angle()*.20
			at-=forward*.11
			size=2.03
		Art.LANCE,Art.ECHO,Art.PLUMES,Art.SNIPE:
			turn=direction.angle()
			at+=forward*(.21*phase-.20 if portrait else .65*phase-.27)
			size=2.04
		Art.SMASH,Art.CRUSH,Art.MORTAR,Art.PIT,Art.LANTERNS:
			size=2.55 if row in [Art.SMASH,Art.MORTAR] else 2.25
			at-=basis.y*.13
		Art.FROST,Art.RESONANCE,Art.HUSH:
			size=2.73
			at-=basis.y*.14
			if row==Art.RESONANCE and not portrait:at=origin+basis.y*.23
		Art.WINGS,Art.BREATH:
			size=2.38
		Art.AEGIS,Art.BLOOM,Art.STITCH:
			at+=basis.y*(.17*phase)
			size=1.96 if row!=Art.STITCH else 1.47
		Art.BONES:at+=basis.y*(.29*phase-.12)
	# The board camera looks down the weapon axis for northward strikes.
	# Offset the glint slightly past the nearer rank's nameplate.
	if not portrait and direction.y>.8 and d.length()<1.38 and d.length()>.5:
		at+=basis.x*(.19 if direction.x>=0. else -.19)
	if busy:
		size*=.77
		strength*=.8
	if portrait:
		size=minf(1.27,size*.64)
		if row in [Art.AEGIS,Art.BLOOM,Art.HUSH,Art.RESONANCE]:size=1.36
		if row in [Art.FROST,Art.MORTAR,Art.SMASH,Art.CRUSH,Art.PIT]:at+=basis.y*.2
		if row in [Art.BLOOM,Art.RESONANCE,Art.HUSH,Art.STITCH,Art.CHIME]:
			at+=basis.x*.66+basis.y*.09
	# Rapid leading edge, broad contact, then a long tail of flying debris.
	var spread:=.89+.13*smoothstep(0.,.23,phase)+.06*phase
	strength*=1.-smoothstep(.51,1.,phase)
	# A large camera-facing quad can sink into the board at its bottom.
	# Lift ground bursts onto their contact edge and pull them forward
	# along the orthographic ray, which leaves the screen position fixed.
	var depth:=.48
	if not portrait:
		if row in [Art.MORTAR,Art.FROST,Art.PIT,Art.SMASH,Art.CRUSH]:
			at+=basis.y*size*.17
		depth=maxf(depth,(size*spread*.5*basis.y.y-at.y+.1)/maxf(.3,basis.z.y))
	if not portrait and row in [Art.BLOOM,Art.HUSH,Art.RESONANCE,Art.STITCH]:
		at+=basis.x*(.37 if busy else .62)+basis.y*.17
		strength*=.86
	fx.burst(Skill.BASE+row,at+basis.z*depth,size*spread,strength,turn,phase,enemy)
	if not busy and row in [Art.LANCE,Art.ECHO,Art.PLUMES,Art.AMBUSH,Art.SNIPE] and phase<.36:
		_strip(fx,origin+basis.y*.41,contact+basis.y*.33,.61,.79*(1.-phase/.36),phase,Skill.ink(row),enemy)

static func projectile(code:String) -> int:
	match code:
		"U03","U04","E02","E12":return FX.Spark.QUARREL
		"U07","E05","E14","B03":return FX.Spark.EMBER
		"U08","S03","B01":return FX.Spark.BOMB
		"U06","E07":return FX.Spark.LEAF
	return FX.Spark.CRYSTAL

static func basic(code:String,branch:String) -> int:
	match code:
		"U03","U04":return FX.Spark.VOLLEY if branch=="B" else FX.Spark.PIERCE
		"U02":return FX.Spark.DOUBLE if branch=="B" else FX.Spark.SWEEP if branch=="A" else FX.Spark.ARC
		"U06","S01","E07":return FX.Spark.ANTLERS
		"U10","B02","B02E":return FX.Spark.CHIME
		"U12","S04":return FX.Spark.CRESCENT
		"E10","E04","E13":return FX.Spark.CLAW
		"U07","E05","E14","B03":return FX.Spark.FLAME
		"E01","S02":return FX.Spark.HIT
		"U01","E03","E11","E15","B01":return FX.Spark.THUMP
		"U05":return FX.Spark.DOUBLE
		"E02","E12":return FX.Spark.PIERCE
		"U08","S03":return FX.Spark.FLARE
		"U09":return FX.Spark.SHARD
	return FX.Spark.RUNE

# A journal-only demonstration endpoint, kept inside the miniature window.
# No fake target, hit record, damage number or change to the fighter's mana.
static func demonstrate(fx:FX,u,p,spell:bool,tick:float) -> void:
	var age:float=tick-u.due
	var point:=Vector3(.80,.0,0.)
	var tip:Vector3=p.launch_point()
	var enemy:bool=u.enemy
	if not spell:
		if u.reach>1 and age<0. and age> -3.:
			var t:=1.+age/3.
			fx.burst(projectile(u.code),tip.lerp(point+Vector3.UP*.45,t),.33,.86,0.,t,enemy)
		if age>=0. and age<4.:
			var t:=age/4.
			var kind:=basic(u.code,u.branch)
			var blade:=kind in [FX.Spark.ARC,FX.Spark.CRESCENT,FX.Spark.SWEEP]
			var at:=point+fx.camera_basis.y*.44
			if u.reach<=1:
				at=tip+fx.camera_basis.x*.04
				if blade:at+=fx.camera_basis.y*(.20-.10*t)
			var roll:=lerpf(.4,-.51,t) if blade else 0.
			fx.burst(kind,at+fx.camera_basis.z*.38,.62 if blade else .53,.94*(1.-t*t),roll,t,enemy)
		return
	var row:=Skill.art(u.code,u.branch)
	if row<0:return
	channel(fx,p,false,true)
	var flight:=Skill.flight(u,tick)
	if flight>=0.:
		for n in [-1,0,1] if u.code=="U04" else [0]:
			var target:=point+Vector3.UP*(.48+float(n)*.27)
			shoot(fx,Skill.SHOTS[u.code],tip,target,.22 if u.code=="U08" else .03,flight,enemy,false,n!=0,true)
	if age>=0. and age<Skill.SPAN:
		var self_cast:=row in [Art.AEGIS,Art.BLOOM,Art.HUSH,Art.RESONANCE,Art.STITCH,Art.CHIME,Art.WINGS]
		impact(fx,row,Vector3.ZERO,Vector3.ZERO if self_cast else point,age/Skill.SPAN,enemy,false,false,true)
