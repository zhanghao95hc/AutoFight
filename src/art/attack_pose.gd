extends RefCounted
# Frame numbers follow the authored contact sheets in tools/pixels/build.mjs.
# These beats are visual subdivisions of the action supplied by the simulation.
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
	if active and u.act not in ["","walk","leap"]:
		# Launch on the same three-tick interval as Battlefield._flight.
		if u.act=="attack" and u.reach>1 and u.due-time<3.:return 9
		if elapsed<beats[0]*(.82 if a else 1.14 if b else 1.):return 7
		if elapsed<beats[1]+(.03 if a else -.04 if b else 0.):return 8 if u.act=="attack" else 19
		return 9
	if p.charge>0.:return 19 if p.charge>.4 else 7
	if age>=0. and age<span:
		if age<span*.31:
			if p.code=="B03" and p.swing_type=="wing":return 18
			return 20 if spell else 10
		if p.code=="U02" and b and age>span*.62:return 10
		return 11 if age<span*.7 else 12
	if time>=p.last_guard and time-p.last_guard<4.:return 14
	if time>=p.last_hit and time-p.last_hit<2.:return 13
	if active and u.act=="walk":return 3+mini(3,int(elapsed*4.))
	if active and u.act=="leap":return 16
	var beat:=int((time*.05 if active else ambient)*6.+u.id*7.)
	return 2 if beat%21==11 else 1 if beat%9<4 else 0
