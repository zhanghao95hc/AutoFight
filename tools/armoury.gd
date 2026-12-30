extends "res://tools/enamel_shapes.gd"
# The grip is the origin of the weapon. The margin around the blade catches light
# from above even when the player is looking down the length of a short sword.
const GRIP:=Vector3(0,-.11,.205)
const BOW=["U03","U04","E02"]
const SHIELDS=["U01","E03","U10","E11"]
const KNIVES=["U05","E04","E13","E10"]
const STAFF=["U06","U07","U09","U11","U12","E05","E06","E07","E08","E09","E14","S04"]

func blade(h:float,w:float,sweep:float,p:Vector3,steel:Color,edge:Color,d:=1.) -> void:
	# Raised spine, two bevels, offset point and an inlaid fuller.
	var lean:=Basis(Z,-d*.21)
	var rows:=[[.08,.47*w,.026,0.,0.],[.17,.92*w,.043,0.,.03*sweep],[.74*h,w,.048,0.,sweep*.4],[.88*h,.81*w,.032,0.,sweep*.64],[h,.002,.004,0.,sweep]]
	loft(rows,[BRASS,steel,edge,edge],5,p,lean)
	for sign_z in [-1,1]:
		plate([-.012,0,.011,0,.015,.42*h,0,.57*h,-.015,.42*h],p+lean*Vector3(.016,.16,.036*sign_z),INK,.01,lean*Basis(Y,0 if sign_z==1 else PI))
	rod(p-Y*.16,p+Y*.125,.029,HIDE)
	stud(p-Y*.16,.048,BRASS)
	for side in [-1,1]:
		var point:=p+Vector3((w+.07)*side,.11,.0)
		rod(p+Y*.11,point,.039,BRASS,.028)
		rod(point,point+Vector3(.043*side,.075,0),.035,LIGHT,.006)
	gem(p+Vector3(.01,.11,.039),.045,enamel)

func bow(code:String,branch:String) -> void:
	var cross:=code!="U04"
	var span:=.39 if cross else .58 if branch=="A" else .48
	var root:=GRIP+Vector3(-.13,0,.20) if cross else GRIP+Z*.07
	var bv:=Basis(Z,-PI*.5 if cross else .20)
	if cross:
		rail(root-Z*.41,root+Z*.15,.052,HIDE)
		for d in [-1,1]:
			rod(root+Vector3(.067*d,0,-.24),root+Vector3(.05*d,0,.11),.021,metal)
		if branch=="B":
			loft([[0,.12,.08],[.035,.126,.083],[.154,.11,.074],[.18,.114,.079]],[BRASS,INK,BRASS],6,root-Z*.21)
		if branch=="A":
			rod(root-Z*.3,root+Z*.16,.081,metal,.103)
			stud(root+Y*.1,.05,AQUA)
	for side in [-1,1]:
		var mid:=root+bv*Vector3(.025,span*.55*side,.063)
		var tip:=root+bv*Vector3(0,span*side,-.124)
		rod(root,mid,.052,HIDE,.066)
		rod(mid,tip,.066,STEEL if cross else BRASS,.022)
		vane(tip,bv*Vector3(.018,.095*side,.073),.039,LIGHT)
		rod(tip,root-Z*(.315 if cross else .27),.008,IVORY)
		if branch=="B":
			var extra:=tip+bv*Vector3(.045,-.08*side,.125)
			rod(mid,extra,.036,enamel,.011)
		elif branch=="A":
			rod(mid,tip.lerp(mid,.46),.071,BRASS)
	stud(root+Z*.06,.068,enamel)

func gun(p:Vector3,branch:String) -> void:
	var wide:=1.25 if branch=="A" else .92 if branch=="B" else 1.
	var angle:=Basis(X,1.38)*Basis.from_scale(Vector3(wide,1.,wide))
	loft([[-.23,.10,.10],[-.18,.16,.16],[-.133,.161,.161],[.12,.13,.13],[.24,.126,.126],[.26,.168,.168],[.34,.168,.168],[.346,.133,.133],[.345,.098,.098],[.348,.095,.095]],
		[INK,BRASS,COAL,metal,INK,BRASS,LIGHT,BRASS,INK],12,p,angle)
	for side in [-1,1]:
		var a:Vector3=p+X*.15*side
		rail(a-Z*.13,a+Z*.21,.025,BRASS)
		if branch=="B":
			rod(a,a+Z*.33,.064,COAL)
			rod(a+Z*.29,a+Z*.34,.076,BRASS)
			rod(a+Z*.34,a+Z*.35,.046,INK)
	gem(p+Vector3(0,.143,.012),.075,HEAT,Basis(X,-PI*.5))

func reaper(p:Vector3,d:float,h:float,branch:String) -> void:
	var end:=p+Y*h
	rail(p-Y*.40,end,.037,COAL)
	var long:=.55 if branch=="A" else .44
	var q:=end+Vector3(long*d*.69,.005,.065)
	var t:=end+Vector3(long*d,-.28,.13)
	rod(end,q,.075,STEEL,.092,5)
	rod(q,t,.093,EDGE,.002,5)
	rod(end+Y*.05,q+Y*.057,.026,VIOLET,.041)
	stud(end,.082,BRASS)
	if branch=="B":
		horn(end,end-X*d*.14,end+Vector3(-.24*d,-.16,0),.049,VIOLET)

func chime(p:Vector3,c:Color,r:=1.) -> void:
	loft([[-.125,.163,.163],[-.09,.17,.17],[-.055,.123,.123],[.087,.089,.089],[.125,.055,.055]],
		[LIGHT,BRASS,c,BRASS],10,p,Basis.from_scale(Vector3.ONE*r))
	bead(p-Y*.133*r,Vector3.ONE*.044*r,LIGHT)

func staff(code:String,branch:String) -> void:
	if code in ["U12","S04"]:
		reaper(GRIP,-1.,.67 if code=="U12" else .58,branch)
		return
	var p:=GRIP+Y*.64
	rail(GRIP-Y*.42,p,.033,HIDE if code in ["U06","U07","E07"] else INK)
	match code:
		"U06","E07":
			for side in [-1,1]:
				var a:=p+Vector3(.116*side,.032,0)
				horn(p-Y*.147,a,p+Vector3(.19*side,.218,0),.033,BRASS)
				vane(a,Vector3(.06*side,.163,.05),.049,JADE if code=="U06" else IVORY)
				if branch=="A":vane(a,Vector3(.14*side,.08,-.08),.056,IVORY)
			if branch=="B":
				for side in [-1,1]:stud(p+X*.065*side,.071,JADE)
			else:stud(p,.094,JADE if code=="U06" else RED)
		"U07","E05","E14":
			var n:=2 if branch=="B" else 1
			for i in n:
				var a:=p+X*((i-.5*(n-1))*.208)
				var w:=.165 if branch=="A" else .119 if n==1 else .089
				loft([[-.18,.051,.051],[-.12,w,w],[-.088,w,w],[.085,w*.8,w*.8],[.13,w,w],[.204,.031,.031]],
					[INK,BRASS,HEAT,LIGHT,COAL],6,a)
				for side in [-1,1]:
					rod(a+Vector3(side*w,-.12,0),a+Vector3(side*w,.122,0),.019,BRASS)
				stud(a+Y*.21,.039,LIGHT)
		"U09":
			for side in [-1,0,1]:
				var a:Vector3=p+X*side*.082
				vane(a-Y*.15,Vector3(.085*side,.39-.11*abs(side),0),.093,AQUA)
			if branch=="A":
				for d in [-1,1]:rod(p+Vector3(d*.18,-.18,0),p+Vector3(d*.22,.24,0),.037,STEEL,.01)
			if branch=="B":
				for j in 7:stud(p+Vector3(.224,0,0).rotated(Z,j*TAU/7),.063,IVORY)
		"E06","E08":
			chime(p,COAL if code=="E06" else VIOLET)
			if code=="E08":chime(p-Y*.20,VIOLET,.69)
		_:
			bead(p,Vector3(.124,.112,.12),BONE)
			for d in [-1,1]:
				bead(p+Vector3(.042*d,0,.092),Vector3.ONE*.036,INK)
				horn(p+X*.075*d,p+Vector3(.151*d,.092,0),p+Vector3(.135*d,.208,0),.041,IVORY)
			for j in (3 if branch=="A" else 2):
				rod(p-Y*(.15+.071*j),p-Y*(.19+.071*j),.065,BONE)
			if branch=="B":bead(p+Y*.187,Vector3(.088,.12,.075),VIOLET)

func weapon(code:String,branch:String) -> void:
	start()
	hand(1)
	if code in BOW:bow(code,branch)
	elif code in STAFF:staff(code,branch)
	elif code=="U08":gun(GRIP-X*.117,branch)
	elif code=="U10":
		rail(GRIP-Y*.16,GRIP+Y*.46,.044,HIDE)
		chime(GRIP+Y*.39,BRASS,1.22 if branch=="A" else .94)
		if branch=="B":chime(GRIP+Y*.21,STEEL,.74)
	elif code in ["E11","E15","U01","E03"]:
		rail(GRIP-Y*.17,GRIP+Y*.433,.039,HIDE)
		var p:=GRIP+Y*.412
		if code=="E15":
			loft([[-.16,.169,.20],[-.13,.19,.214],[.12,.19,.214],[.15,.16,.185]],[BRASS,COAL,BRASS],6,p)
			gem(p+Z*.196,.089,HEAT)
		elif code=="E11":
			for j in 6:rod(p,p+X.rotated(Y,j*PI/3)*.192,.065,STEEL,.005)
			stud(p,.12,COAL)
		else:
			loft([[-.142,.053,.053],[0,.121,.121],[.068,.10,.10],[.145,.023,.023]],[BRASS,metal,EDGE],7,p)
			if branch=="B":vane(p,Vector3(-.19,.125,0),.064,AQUA)
	elif code in KNIVES:blade(.485 if branch!="A" else .62,.083,.157,GRIP,metal,EDGE)
	else:
		var heavy:=branch=="A"
		blade(.87 if heavy else .63 if branch=="B" or code=="S02" else .76,.137 if heavy else .082,.13 if code=="E01" else .024,GRIP,metal,EDGE)
	finish(code+branch+"_hand")

func support(code:String,branch:String) -> void:
	start()
	hand(-1)
	if code in SHIELDS:
		var b:=Basis.from_euler(Vector3(-.16,-.48,0))
		var p:=GRIP+Z*.057
		if code=="U10":
			var size:=.315 if branch=="A" else .278
			loft([[-.05,size*.93,size*.93],[0,size,size],[.048,size,size],[.07,size*.80,size*.80],[.10,.127,.127],[.136,.078,.078]],
				[INK,BRASS,LIGHT,cloth,BRASS],12,p,b*Basis(X,PI*.5))
			if branch=="B":
				for j in 4:stud(p+b*(X.rotated(Z,PI*j*.5)*.203+Z*.081),.045,IVORY)
		else:
			var high:=branch=="A" or code=="E03"
			var rim:=[-.25,.31,-.17,.376,.17,.376,.25,.31,.243,-.261,.139,-.37,-.139,-.37,-.243,-.261] if high else [-.23,.222,0,.319,.23,.222,.207,-.098,0,-.328,-.207,-.098]
			for j in 3:
				plate(rim,p+b.z*j*.034,[INK,piping,cloth][j],.041,b*Basis.from_scale(Vector3.ONE*(1.-.103*j)))
			gem(p+b.z*.123,.122,LIGHT,b)
			gem(p+b.z*.142,.069,enamel,b)
			for side in [-1,1]:
				if branch=="B":vane(p+b*Vector3(.065*side,.076,.132),Vector3(.134*side,.16,0),.057,IVORY)
				if code=="E11":rod(p+b*Vector3(.13*side,.09,.116),p+b*Vector3(.17*side,.152,.27),.048,STEEL,.004)
	elif code in ["U02","U05"] and branch=="B" or code in ["E04","E13"]:
		blade(.56 if code=="U02" else .41,.067,-.067,GRIP,STEEL,EDGE,-1.)
	elif code=="U05":vane(GRIP,Vector3(-.116,-.17,.155),.06,JADE)
	elif code in ["U11","U09","E09","E07","E14","U06"]:
		stud(GRIP+Y*.12,.075,enamel)
	finish(code+branch+"_off")
