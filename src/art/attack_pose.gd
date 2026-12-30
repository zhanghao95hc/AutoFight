extends RefCounted
# Local joint choreography in game time. w is the preparation, s the extension
# at contact and r the return. Every channel is rebuilt for each pose, including
# backward seeks, with no tweens and no mutations of the simulated fighter.
func duration(code:String,branch:String) -> float:
	if code in ["U05","E04","E10","E13"]:return 4.5
	if code in ["U08","E15","U12","B01"] or code=="U02" and branch=="A":return 8.
	if code.begins_with("B"):return 9.
	return 6.

func apply(p,w:float,s:float,r:float,skill:bool,bob:float,hit:float,guard:float) -> void:
	var code:String=p.code
	var a:bool=p.branch=="A"
	var b:bool=p.branch=="B"
	var k:=1. if skill else .72
	var travel:float=p.stride
	var hips:=Vector3(.061*w+.12*s*k-.22*hit,.19*w-.27*s,.049*travel)
	var shift:=Vector3(0,.014*bob+absf(travel)*.038-hit*.041-.031*w,.082*s+.156*guard-.088*hit)
	var main:=Vector3(.27-.51*w+.72*s,.11,-.24-.24*w)
	var second:=Vector3(.08,-.14,.12)
	var grip:=Vector3(.234,.698,.041)
	var other:=Vector3(-.234,.698,.041)
	match code:
		"U01","E03":
			var wall:=code=="E03"
			hips.x+=.16*w+.11*s
			hips.y+=.23*w-.26*s
			main=Vector3(.45-1.07*w+.41*s,.22,-.35-.18*r)
			second=Vector3(-.13-.31*w+.16*s,.54*s-.12*r,.18*w-.23*s)
			other+=Vector3(.069*w+.103*s,.094*w+.052*s,.013*w+(.10 if wall else .166)*s)
			if wall:shift.y-=.042*w
			if a:
				other.z+=.07*s
				hips.x+=.112*w
			if b:second.z+=.32*r
		"U02":
			if a:
				hips+=Vector3(-.29*w+.111*s,-.28*w,.067*w)
				main=Vector3(.19-.79*w+1.02*s,.18*w,-.254+.35*w-.183*r)
				grip.y+=.166*w
				grip.x-=.111*w
				other+=Vector3(.28*w,.11*w,.069*w)
			elif b:
				hips.y+=.632*w-.72*s+.29*r
				main=Vector3(.414-.81*w+.56*s,.28*w,-.62-.65*w+1.36*s)
				second=Vector3(.52-.53*w+.367*r,-.37*w,.603+.64*w-1.30*r)
				other.z+=.123*r
			else:
				hips.y+=.65*w-.58*s
				main=Vector3(.28-.73*w+.75*s,-.26*w,-.43-.56*w+1.18*s)
				grip.z+=.081*s
		"U03","E02":
			var recoil:float=(.142 if a else .085)*s
			hips.x-=.13*s
			hips.y+=.18+.16*w
			grip+=Vector3(-.115,.069+.084*w,.085-recoil)
			other+=Vector3(.116,.009+.047*w,.123-recoil)
			main=Vector3(.24-.235*w-.33*s,.02,-.09-.15*s if a else -.041)
			second=Vector3(.26,.28,.11-.32*r)
			if b:
				main.x-=.23*r
				other.z-=.126*r
			if code=="E02":
				grip.y+=.093*w
				main.z+=.42*w
		"U04":
			hips.y+=.51+.45*w-.44*s
			main=Vector3(.095-.133*w+.068*s,.07,-.733+.208*w-.12*s)
			grip+=Vector3(-.083,.104,.12+.14*w)
			other+=Vector3(.142,.144*w,.121-.317*w+.114*s)
			second=Vector3(-.15,.18+.66*w,-.104)
			if b:main.y+=.27*r
			if a:grip.y+=.062*w
		"U05","E04","E13","S04":
			var hook:=code=="S04"
			hips+=Vector3(.215+.14*w,.33*w-.49*s,.119*s)
			shift.z+=.111*s-.068*w
			shift.y-=.054*w
			main=Vector3(.58-.33*w+.47*s,.16-.31*s,-.62-.44*w+1.1*s)
			grip.z+=.114*s
			second=Vector3(.63-.47*r,-.228,.67+.25*w-.81*(r if b else s))
			if code=="E13":main.z-=.45*r
			if code=="E04":shift.y+=.084*r
			if a:main.y+=.5*w
			if b:shift.z-=.093*r
			if hook:main=Vector3(.16-.325*w+.92*s,.21-.63*s,-.42-.491*w)
		"U06","E07":
			hips.y+=.176*bob+.36*w-.13*s
			main=Vector3(.18-.452*w+.63*s,-.16*w,-.343+.49*w-.493*s)
			grip.y+=.109*w+.056*r
			second=Vector3(-.22-.151*s,-.29+.234*w,.182+.233*r)
			other.y+=.156*s
			if code=="E07":main.z+=.45*s
			if a:main.x+=.23*r
			if b:other.z+=.16*r
		"U07","E05","E14":
			var furnace:=code=="E14"
			hips+=Vector3(-.167*w+.10*s,.519*w-.36*s,-.086*r)
			main=Vector3(.193-(.94 if not furnace else .51)*w+.78*s,.13-.5*r,-.32-.57*w+.52*s)
			grip.y+=.172*w+.117*s
			grip.z+=.14*s
			if code=="E05":main.z-=.33*r
			if a:
				main.x-=.287*w
				grip.z+=.096*s
			if furnace:second.z+=.62*w
			if b:hips.y+=.27*r
		"U08":
			var kick:float=(.19 if a else .126)*s
			hips.x+=.052-.263*s
			shift.z-=kick
			grip+=Vector3(-.11,.09*w,.059-kick*.32)
			other+=Vector3(.126,.04*w,.131-kick*.41)
			main=Vector3(.103-(.662 if skill else .289)*w-.22*s,.024,-.093+.196*r)
			second=Vector3(.29-.47*w,.18,.047)
			if b:main.z+=.27*s
		"U09","U11","E09":
			var frost:=code=="U09"
			hips.x+=.053-.16*w+.158*s
			hips.y+=.304*w
			main=Vector3(.21-.42*w+.64*s,.26-.27*r,-.29-.38*w+.42*s)
			grip.y+=.177*w-.054*s if frost else -.059*w+.209*s
			second.z+=.37*(w if frost else s)
			other.y+=.13*(w if frost else s)
			if code=="E09":main.z+=.52*w-.286*s
			if b:main.y+=.75*r
			if a:main.z-=.21*w
		"U10","E06","E08":
			hips.y+=.271*w-.182*s
			main=Vector3(.25-.19*w+.457*s,-.22*s,-.45-.69*w+1.21*s-.261*r)
			second=Vector3(-.136*w,.28,.076*s)
			other.x+=.085*s
			if code=="E06":main.x-=.651*w
			if code=="E08":main.z+=.56*r
			if a:shift.y-=.057*s
			if b:main.z+=.37*r
		"U12":
			hips+=Vector3(.066*w,.75*w-.85*s+.325*r,.129*r)
			main=Vector3(.128-.459*w+.662*s,.257-.71*s,-.72-.414*w+1.027*s)
			grip+=Vector3(.076*w-.112*r,.08*w,.148*s-.099*r)
			if b:main.y+=.59*r
			if a:main.x+=.24*s
		"E11","E15":
			hips.x+=.079-.276*w+.138*s
			main=Vector3(.29-.926*w+.944*s,.18,-.43+.2*w-.28*r)
			grip.y+=.156*w-.096*s
			if code=="E15":
				second=Vector3(.21-.871*w+.841*s,-.094,.187)
				shift.y-=.071*s
			else:other.z+=.097*s
		"E01","S02":
			main=Vector3(.36-.72*w+.778*s,.28-.19*s,-.28-.311*w+.526*s)
			hips.y+=.23*w-.14*s
			if code=="S02":hips.x+=.197
	if p.victorious:main=Vector3(-.64,.22,-.47)
	p.torso.position=shift
	p.torso.rotation=hips
	p.arm.position=grip
	p.arm.rotation=main
	p.off.position=other
	p.off.rotation=second
