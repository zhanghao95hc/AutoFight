extends RefCounted
# Frame numbers follow the authored contact sheets in tools/pixels/build.mjs.
# These beats are visual subdivisions of the action supplied by the simulation.
const Skill=preload("res://src/art/skills.gd")
const STRIDE=[3,23,4,24,5,25,6,26]
const BREATH=[0,0,1,1,21,21,1,1,0,0,2,22,2,0,0,0]
const FALL=[17,30,31,32]
const TEMPO={
	"U01":[.31,.83,6.5],"U02":[.29,.74,6.],"U03":[.36,.91,5.],
	"U04":[.22,.94,6.],"U05":[.48,.77,4.5],"U06":[.33,.75,7.],
	"U07":[.21,.82,6.5],"U08":[.26,.9,8.],"U09":[.2,.69,7.5],
	"U10":[.43,.84,7.],"U11":[.35,.8,7.5],"U12":[.27,.72,8.],
	"E01":[.31,.81,5.5],"E02":[.45,.88,5.],"E03":[.36,.8,7.],
	"E04":[.41,.72,4.5],"E05":[.28,.84,6.],"E06":[.4,.78,6.],
	"E07":[.29,.7,7.],"E08":[.34,.91,6.],"E09":[.21,.76,7.],
	"E10":[.5,.86,4.5],"E11":[.32,.78,7.],"E12":[.51,.92,5.],
	"E13":[.32,.75,4.5],"E14":[.39,.7,6.5],"E15":[.22,.82,8.],
	"B01":[.28,.81,8.],"B02":[.3,.72,9.],"B02E":[.25,.76,9.],"B03":[.21,.83,9.],
	"S01":[.32,.9,5.5],"S02":[.42,.7,5.],"S03":[.25,.85,6.5],"S04":[.29,.8,5.5]
}

static func at(p,u,time:float,active:bool,ambient:float) -> int:
	p.wind=-1.
	p.release_age=-1.
	p.lean=0.
	if u.death>=0:return 17
	if u.stopped and p.code in ["B02","B02E"]:return 18
	if u.stun>time:return 13
	if p.victorious:return 15 if int(time/6.)%2==0 else 1
	var beats:Array=TEMPO[p.code]
	var elapsed:=clampf((time-u.start)/maxf(1,u.due-u.start),0.,1.)
	var a:bool=p.branch=="A"
	var b:bool=p.branch=="B"
	var scheduled:bool=p.cast_due<=time and p.cast_due>p.last_swing
	var age:float=time-(p.cast_due if scheduled else p.last_swing)
	var spell:bool=scheduled or p.swing_type!="attack"
	var span:float=beats[2]*(1.18 if a else .88 if b else 1.)
	if active and (u.act==p.code or u.act=="stab" or p.charge>0.):
		# Hold the anticipation through the last beat. Only a travelling
		# missile crosses the release silhouette before the damage tick.
		p.wind=p.charge if p.charge>0. else elapsed
		var launched:=Skill.flight(u,time)
		if launched>=0.:
			p.lean=_recoil(p)*(1.-launched*.78)
			return 20
		p.lean=_drawback(p)*smoothstep(0.,.75,p.wind)
		return 7 if p.wind<clampf(beats[0]*.61,.12,.27) else 19
	if active and u.act=="attack":
		if u.reach>1 and u.due-time<3.:return 9
		if elapsed<beats[0]*(.82 if a else 1.14 if b else 1.):return 7
		if elapsed<beats[1]+(.03 if a else -.04 if b else 0.):return 8
		return 9
	if spell and age>=0. and age<Skill.SPAN and active and u.act not in ["walk","leap"]:
		p.release_age=age
		# The illustrated extension is held for 3–4 ticks. The old
		# 31% of the basic attack span was often barely more than one.
		var hold:=3. if p.code in ["B02","B02E","E12"] else clampf(3.+(span-4.)*.2,3.,4.)
		var settle:=clampf(span*1.38+2.,8.,11.)
		var shot:bool=p.code in Skill.SHOTS
		var push:=_recoil(p)*(.22 if shot else 1.)
		p.lean=push*(1.-smoothstep(0.,settle*.76,age))
		if age<hold:
			if p.code=="B03" and p.swing_type=="wing":return 18
			return 20
		if age<settle*.72:
			if p.code=="U02" and b and age>settle*.56:return 10
			return 11
		if age<settle:return 12
	if not spell and age>=0. and age<span and u.act not in ["walk","leap"]:
		if age<span*.31:return 10
		if p.code=="U02" and b and age>span*.62:return 10
		return 11 if age<span*.7 else 12
	if time>=p.last_guard and time-p.last_guard<4.:return 14
	if time>=p.last_hit and time-p.last_hit<2.:return 13
	if active and u.act=="walk":return 3+mini(3,int(elapsed*4.))
	if active and u.act=="leap":return 16
	var rest:=_breath(u,time if active else ambient*20.)
	return 1 if rest==21 else 2 if rest==22 else rest

static func _breath(u,tick:float) -> int:
	var pace:=.22 if u.code in ["U01","U08","U10","E15","B01","B03"] else .35 if u.code in ["U05","U12","E04","E10"] else .28
	return BREATH[posmod(floori(tick*pace)+u.id*7,BREATH.size())]

# Keep the action beat for the HUD. Sample the drawing inside that beat from
# the same clock, including when a replay jumps directly into a release.
static func drawing(p,u,time:float,active:bool,ambient:float) -> int:
	var beat:int=p.frame_index
	if p.victorious and beat in [1,15]:
		return 33 if beat==15 and fmod(time,12.)<3. else beat
	match beat:
		0,1,2:
			if active and u.star>=3 and time<3.:return 33
			return _breath(u,time if active else ambient*20.)
		3,4,5,6:
			var progress:=clampf((time-u.start)/maxf(1.,u.due-u.start),0.,1.)
			return STRIDE[mini(7,int(progress*8.))]
		8,19:
			# For bows the string is still fully drawn on the last tick
			# before flight. Boss warnings use their own countdown.
			if p.charge>0.:return 27 if p.charge>=.88 else beat
			var flying:bool=u.code in Skill.SHOTS if beat==19 else u.reach>1
			var remaining:float=u.due-time-(Skill.FLIGHT if flying else 0.)
			if (beat==19 or flying) and remaining<=1.65:return 27
		20:
			var flight:=Skill.flight(u,time)
			if flight>.55 or p.release_age>=1.8 or (p.release_age>=0. and u.code in Skill.SHOTS):return 28
		12:
			var age:float=time-maxi(p.cast_due if p.cast_due<=time else -100,p.last_swing)
			var span:float=TEMPO[p.code][2]*(1.18 if p.branch=="A" else .88 if p.branch=="B" else 1.)
			var end:=clampf(span*1.38+2.,8.,11.) if p.release_age>=0. else span
			if age>=end*.86:return 29
		17:
			return FALL[clampi(int((time-u.death)*4./9.),0,3)]
	return beat

# Radians around the registered boot. Bells stay anchored to their frames.
static func _drawback(p) -> float:
	match p.code:
		"B02","B02E","E12":return 0.
		"U05","U12","E04","E13":return -.086
		"U02","U10","E15","B01":return .105 if p.branch=="A" else .075
		"U07","U09","U11","E05","E09":return .064
	return .041

static func _recoil(p) -> float:
	match p.code:
		"B02","B02E","E12":return 0.
		"U08":return .105
		"U03","U04","E02":return .075
		"U05","U12","E04","E13":return -.086
		"U02","U10","E15","B01":return -.128 if p.branch=="A" else -.09
	return -.065
