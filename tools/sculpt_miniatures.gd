extends "res://tools/armoury.gd"
# Master for the field and portrait MeshLibrary. No runtime mesh generation.
const KIT=preload("res://src/art/roles.gd")
const CAST=["U01","U02","U03","U04","U05","U06","U07","U08","U09","U10","U11","U12",
	"E01","E02","E03","E04","E05","E06","E07","E08","E09","E11","E13","E14","E15","S02","S04"]
const COATS=["#125081","#19448d","#147564","#3b7738","#144b5d","#198978","#bc4122","#943e1d","#393790","#293474","#45235f","#422356",
	"#90302a","#983c20","#601e2f","#441f44","#a93424","#611737","#7a254d","#572b54","#701c3a","#512938","#572b4c","#672529","#58212a","#414158","#4b2966"]
const DETAILS=["#6ae5ff","#50c8ff","#5de2c4","#d7f973","#23e0cb","#b6ffdc","#ffad26","#ff9d2e","#a1f8ff","#f4b249","#cca0fc","#e788fc",
	"#ff6947","#ef9a49","#fa6b45","#eb4383","#ffb030","#e1c6a9","#ecb2a1","#f2974d","#e88294","#dc5837","#ff6f75","#ff7835","#ff8a34","#ebd6b3","#eab66e"]

func mask(code:String) -> void:
	var b:=Basis(X,-.1)
	bead(Vector3(0,1.025,.123),Vector3(.225,.21,.20),BONE,b)
	loft([[.78,.087,.09],[.855,.147,.116],[.98,.152,.11]],[IVORY,BONE],9,Vector3(0,0,.186))
	for d in [-1,1]:
		bead(Vector3(.094*d,1.033,.284),Vector3(.068,.066,.045),INK)
		stud(Vector3(.093*d,1.029,.325),.026,VIOLET if code!="E09" else RED)
		for j in [1,2]:rod(Vector3(.037*j*d,.815,.296),Vector3(.037*j*d,.88,.296),.009,HIDE)
		if code!="S02":horn(Vector3(.17*d,1.064,.02),Vector3(.296*d,1.221,.024),Vector3(.235*d,1.4,-.106),.071,LIGHT)
	if code=="S04":
		loft([[1.128,.241,.263],[1.185,.286,.287],[1.218,.244,.255]],[VIOLET,BRASS])
		gem(Vector3(0,1.18,.29),.073,LIGHT)
	elif code=="S02":vane(Y*1.164,Vector3(.087,.221,-.230),.064,BRASS)

func costume(code:String) -> void:
	match code:
		"U01","U10","E03","E11","E15":
			for d in [-1,1]:
				var p:=Vector3(.284*d,.737,-.011)
				loft([[-.096,.154,.184],[.02,.172,.218],[.065,.171,.204],[.132,.12,.162],[.179,.061,.11]],[cloth,piping,metal,metal.lightened(.19)],8,p)
				if code=="E11":
					for j in 3:
						var q:=p+Vector3(0,.084,.072-.094*j)
						rod(q,q+Vector3(d*.128,.243,-.18),.069,STEEL,.002)
			if code=="U10":
				loft([[1.05,.26,.28],[1.15,.282,.294],[1.208,.206,.227],[1.284,.086,.094]],[BRASS,cloth,LIGHT])
				stud(Y*1.30,.071,BRASS)
			if code=="E15":
				loft([[.88,.284,.292],[1.022,.328,.32],[1.202,.324,.32],[1.25,.279,.28]],[HEAT,COAL,BRASS],8)
				for j in [-1,0,1]:
					plate([-.035,-.134,.035,-.134,.036,.134,-.036,.134],Vector3(.132*j,1.255,0),HEAT,.016,Basis(X,-PI*.5))
			if code=="E03":
				rail(Vector3(-.218,1.184,0),Vector3(.218,1.184,0),.054,BRASS)
				stud(Y*1.23,.089,RED)
		"U03","E02":
			var r:=.373 if code=="U03" else .328
			loft([[1.052,r,.295],[1.102,r,.317],[1.12,r*.944,.31],[1.21,.185,.176],[1.282,.051,.05]],[INK,BRASS,cloth,enamel],12)
			stud(Y*1.278,.063,LIGHT)
			for d in [-1,1]:
				rail(Vector3(.185*d,.437,-.232),Vector3(.24*d,.924,-.211),.057,HIDE)
		"U04":
			for i in 3:vane(Vector3(.13-.075*i,1.126,-.099),Vector3(.23-.15*i,.263+.08*(i%2),-.208),.071,enamel)
			rail(Vector3(-.093,.326,-.24),Vector3(-.252,.826,-.248),.092,HIDE)
			for i in 3:vane(Vector3(-.27+.061*i,.79,-.238),Vector3(-.077,.239+.05*(i%2),-.102),.038,IVORY)
		"U05","U12","E04","E13":
			for d in [-1,1]:
				vane(Vector3(.087*d,.816,-.156),Vector3(.242*d,.014,-.284),.087,enamel)
			if code=="U12":vane(Vector3(0,1.10,0),Vector3(0,.379,-.268),.188,VIOLET)
		"U06","E07":
			if code=="E07":
				loft([[1.075,.258,.269],[1.161,.307,.302],[1.289,.253,.26],[1.375,.161,.164]],[BRASS,IVORY,IVORY])
				gem(Vector3(0,1.389,0),.122,cloth,Basis(X,-PI*.5))
				horn(Vector3(0,.907,.22),Vector3(0,.896,.329),Vector3(0,.81,.471),.098,BRASS)
			else:
				for side in [-1,1]:
					horn(Vector3(.148*side,1.132,-.07),Vector3(.32*side,1.295,-.134),Vector3(.268*side,1.476,-.196),.041,IVORY)
					vane(Vector3(.239*side,1.186,-.09),Vector3(.144*side,.063,-.165),.083,JADE)
		"U07","E05","E14":
			loft([[1.11,.293,.29],[1.154,.337,.335],[1.207,.313,.315],[1.23,.20,.198]],[INK,BRASS,HEAT],10)
			if code=="E14":
				for d in [-1,1]:horn(Vector3(.147*d,1.14,0),Vector3(.22*d,1.29,-.06),Vector3(.163*d,1.53,-.11),.077,HEAT)
			else:
				bead(Y*1.243,Vector3(.198,.16,.198),HEAT)
				vane(Y*1.268,Vector3(.024,.228,-.099),.091,LIGHT)
		"U09":
			for i in range(-2,3):
				vane(Vector3(i*.072,1.151,-.08),Vector3(i*.075,.404-.077*abs(i),-.087),.088,AQUA)
		"E06":
			for h in [.93,1.143,1.25]:loft([[h,.258,.268],[h+.058,.281,.29]],[BONE],10)
		"E08":chime(Y*1.292,BRASS,1.72)
		"U11","E09","S02","S04":mask(code)
		"U08":
			for d in [-1,1]:
				loft([[.36,.111,.111],[.42,.123,.123],[.73,.126,.126],[.79,.089,.088],[.84,.078,.078]],[INK,cloth,BRASS,HEAT],8,Vector3(.124*d,0,-.279))
		"U02","E01":
			vane(Vector3(0,1.17,-.03),Vector3(0,.205,-.423),.092,enamel)

# Branch silhouettes are designed to be readable from the back and above.
func regalia(code:String,path:String) -> void:
	var a:=path=="A"
	start()
	var accent:=LIGHT if a else AQUA
	for side in [-1,1]:
		var d:=float(side)
		var shoulder:=Vector3(.25*d,.802,-.08)
		var temple:=Vector3(.164*d,1.136,-.059)
		var back:=Vector3(.14*d,.651,-.24)
		if a:
			plate([-.12,.111,.12,.111,.081,-.206,0,-.252,-.093,-.215],back,BRASS,.041,Basis(Y,PI))
		else:
			vane(back,Vector3(.183*d,-.345,-.078),.092,AQUA)
		match code:
			"U01":
				if a:
					loft([[0,.131,.172],[.056,.181,.197],[.174,.172,.189],[.198,.163,.178]],[INK,BRASS,STEEL],6,shoulder)
					rod(temple,temple+Vector3(.032*d,.319,-.062),.075,BRASS,.039)
				else:
					vane(temple,Vector3(.302*d,.18,-.126),.09,IVORY)
					vane(temple,Vector3(.252*d,.014,-.159),.07,enamel)
			"U02":
				if a:vane(shoulder,Vector3(.134*d,.245,-.12),.15,BRASS)
				else:
					rail(back,Vector3(.336*d,1.175,-.237),.041,INK)
					vane(temple,Vector3(.153*d,.159,-.352),.079,accent)
			"U03":
				if a:
					rail(shoulder,Vector3(.35*d,1.211,-.234),.051,BRASS)
					vane(Vector3(0,1.213,0),Vector3(.105*d,.23,-.23),.09,LIGHT)
				else:
					loft([[0,.108,.109],[.061,.111,.116],[.211,.084,.098],[.244,.075,.079]],[BRASS,COAL,enamel],7,shoulder)
					rod(temple,temple+Vector3(.151*d,.09,.15),.052,STEEL)
			"U04":
				if a:
					horn(temple,temple+Vector3(.166*d,.179,-.041),temple+Vector3(.118*d,.403,-.148),.069,BONE)
				else:
					for j in 3:
						vane(temple,Vector3(.307*d,.178-.083*j,-.167-.055*j),.057,AQUA if j%2 else IVORY)
			"U05":
				if a:
					horn(temple,temple+Vector3(.135*d,.082,-.019),temple+Vector3(.242*d,.317,-.037),.088,BRASS)
				else:
					for j in 2:vane(shoulder,Vector3(.263*d,.144-.137*j,-.176),.095,IVORY if j==1 else AQUA)
			"U06":
				if a:
					horn(temple,temple+Vector3(.219*d,.162,-.039),temple+Vector3(.232*d,.443,-.042),.059,BRASS)
					vane(temple+Vector3(.179*d,.13,0),Vector3(.148*d,.167,.024),.064,LIGHT)
				else:
					for j in 3:
						vane(shoulder,Vector3(.205*d,.117-.11*j,-.108*j),.122,IVORY)
			"U07":
				if a:
					vane(temple,Vector3(.11*d,.39,-.08),.131,HEAT)
					vane(temple,Vector3(.198*d,.262,-.13),.084,LIGHT)
				else:
					loft([[-.03,.067,.069],[.01,.105,.112],[.211,.098,.103],[.245,.12,.118],[.31,.055,.048]],[INK,HEAT,BRASS,COAL],7,shoulder)
			"U08":
				if a:
					loft([[.68,.108,.12],[.761,.128,.142],[.912,.126,.13],[.961,.124,.146]],[HIDE,INK,BRASS],7,X*.312*d)
				else:
					rail(shoulder,shoulder+Vector3(.067*d,.479,-.06),.066,INK)
					stud(shoulder+Vector3(.067*d,.505,-.06),.069,AQUA)
			"U09":
				if a:vane(shoulder,Vector3(.113*d,.481,-.075),.14,STEEL)
				else:
					for j in 3:stud(Vector3((.358-.053*j)*d,1.05+.197*j,-.122),.092,VIOLET)
			"U10":
				if a:
					vane(shoulder,Vector3(.115*d,.28,-.098),.16,LIGHT)
				else:
					chime(shoulder+Y*.138,enamel,.74)
					horn(temple,temple+Vector3(.219*d,.18,0),temple+Vector3(.134*d,.297,0),.069,AQUA)
			"U11":
				if a:
					bead(shoulder,Vector3(.165,.154,.135),BONE)
					for j in [-1,1]:stud(shoulder+Vector3(.056*j,.022,.128),.04,INK)
				else:
					vane(shoulder,Vector3(.193*d,.315,-.207),.136,VIOLET)
					stud(Vector3(.39*d,1.304,-.023),.088,AQUA)
			"U12":
				if a:
					horn(temple,temple+Vector3(.21*d,.087,.0),temple+Vector3(.258*d,.312,-.14),.087,BRASS)
				else:
					vane(shoulder,Vector3(.27*d,.132,-.105),.12,VIOLET)
					vane(shoulder,Vector3(.25*d,-.118,-.233),.1,AQUA)
	if code=="U06" and not a:
		loft([[1.19,.217,.21],[1.274,.317,.298],[1.359,.271,.242],[1.41,.16,.11]],[IVORY,JADE,IVORY],9)
	if code=="U08" and a:
		loft([[1.12,.28,.26],[1.222,.266,.259],[1.274,.186,.172]],[BRASS,HEAT],10)
	if code=="U11" and not a:
		for j in 9:
			var pt:=Vector3(.366,.0,0).rotated(Y,TAU*j/9)+Y*1.456
			rod(pt,pt.rotated(Y,TAU/9),.024,VIOLET)
	finish(code+path+"_mantle")

func people() -> void:
	for i in CAST.size():
		var code:String=CAST[i]
		var foe:=code.begins_with("E")
		var role:String=ROLES[mini(6,KIT.role(code))] if not code.begins_with("S") else "blade"
		cloth=Color(COATS[i])
		enamel=Color(DETAILS[i])
		piping=Color("#d18552") if foe else BRASS
		metal=Color("#564158") if foe else Color("#aac7d7") if role in ["guard","blade"] else Color("#597484")
		start()
		breast(role)
		visor(foe)
		if code in ["S02","S04"]:bead(Y*1.037,Vector3(.222,.226,.231),BONE)
		elif role in ["guard","blade","gunner"]:helm(role,foe)
		else:hood(role,foe)
		costume(code)
		finish(code+"_body")
		for branch in (["","A","B"] if code.begins_with("U") else [""]):
			weapon(code,branch)
			support(code,branch)
			if branch:regalia(code,branch)

func creature(code:String) -> void:
	var deer:=code=="S01"
	var fur:=Color("#f9cb77") if deer else Color("#723446")
	var tip:=IVORY if deer else RED
	start()
	bead(Vector3(0,.478,0),Vector3(.199,.188,.359),fur)
	bead(Vector3(0,.533,.173),Vector3(.201,.187,.181),fur.lightened(.15))
	rod(Vector3(0,.52,.09),Vector3(0,.678,.22),.148,fur,.116)
	rail(Vector3(0,.565,.146),Vector3(0,.642,.201),.164,BRASS)
	vane(Vector3(0,.48,-.235),Vector3(.078,.148,-.201),.073,tip)
	for d in [-1,1]:
		if not deer:vane(Vector3(.084*d,.602,.105),Vector3(.17*d,.188,-.255),.095,COAL)
		else:
			for j in 3:stud(Vector3(.154*d,.558,-.224+.086*j),.03,IVORY)
	finish(code+"_body")
	start()
	bead(O,Vector3(.166,.159,.201),fur)
	bead(Vector3(0,-.043,.146),Vector3(.129,.105,.168),fur.lightened(.22))
	bead(Vector3(0,-.049,.281),Vector3(.077,.052,.05),INK)
	for d in [-1,1]:
		vane(X*.104*d,Vector3(.125*d,.208,-.114),.065,fur)
		stud(Vector3(d*.112,.044,.149),.049,INK if deer else LIGHT)
		if deer:
			horn(X*.091*d+Y*.091,Vector3(.248*d,.269,.017),Vector3(.302*d,.496,-.104),.033,BRASS)
			horn(Vector3(.192*d,.217,.02),Vector3(.133*d,.317,.041),Vector3(.148*d,.408,.044),.029,LIGHT)
		else:
			rod(Vector3(.103*d,-.064,.187),Vector3(.075*d,-.173,.198),.034,IVORY,.001)
	finish(code+"_head")
	start()
	loft([[-.277,.048,.057,.02],[-.208,.053,.059,.019],[-.183,.042,.049,.016],[-.105,.041,.038,-.022],[.015,.077,.067]],[INK,BRASS,fur,fur],7)
	finish(code+"_leg")

func artillery(code:String) -> void:
	start()
	var cart:=code=="E12"
	loft([[.136,.241,.244],[.215,.294,.296],[.259,.288,.286],[.415,.216,.228],[.491,.127,.129]],[INK,BRASS,HIDE,COAL],9)
	for d in [-1,1]:
		if cart:
			var b:=Basis(Z,PI*.5)
			loft([[-.065,.19,.19],[-.048,.226,.226],[.051,.221,.221],[.072,.182,.182]],[BRASS,COAL,BRASS],12,X*.287*d+Y*.349,b)
			rod(Vector3(.28*d,.349,0),Vector3(.39*d,.349,0),.096,BRASS,.06)
		else:
			rail(Vector3(.23*d,.178,.17),Vector3(.14*d,.5,.04),.061,STEEL)
	finish(code+"_body")
	start()
	gun(O,"A" if cart else "")
	if cart:
		for d in [-1,1]:
			var n:=Vector3(.495*d,.031,-.095)
			horn(Z*.179,Vector3(.26*d,.035,.13),n,.066,BRASS)
			rod(n,Vector3(0,.035,-.28),.013,IVORY)
			rod(Vector3(.057*d,.055,-.24),Vector3(.057*d,.074,.5),.022,STEEL)
			vane(Vector3(.057*d,.074,.45),Z*.135,.061,LIGHT)
	finish(code+"_barrel")

func colossus() -> void:
	var stone:=Color("#44677b")
	start()
	for d in [-1,1]:
		loft([[.138,.196,.249],[.26,.226,.264],[.319,.231,.241],[.58,.169,.184]],[stone,BRASS,INK],6,X*.219*d)
		loft([[-.18,.205,.275],[.027,.278,.284],[.106,.285,.288],[.23,.17,.187]],[stone,BRASS,stone],7,Vector3(.47*d,1.124,-.071))
		horn(Vector3(.219*d,1.607,0),Vector3(.369*d,1.798,0),Vector3(.514*d,2.042,-.117),.104,BRASS)
	loft([[.485,.279,.281],[.633,.423,.341],[1.057,.516,.38],[1.241,.459,.322],[1.389,.26,.254]],[BRASS,stone,COAL,BRASS],8)
	loft([[1.313,.237,.21],[1.413,.338,.257],[1.632,.333,.28],[1.721,.391,.344],[1.812,.363,.297],[1.861,.27,.243]],[INK,stone,COAL,BRASS,stone],8)
	plate([-.207,.037,.211,.037,.186,-.037,-.171,-.037],Vector3(0,1.563,.271),HEAT,.033)
	gem(Vector3(0,.934,.38),.255,HEAT)
	finish("B01_body")
	start()
	for j in 3:
		var w:=.281+j*.043
		plate([-w,.079,w,.079,w,-.033,0,-.134,-w,-.033],Vector3(0,.739+.199*j,.408),BRASS,.052)
	gem(Vector3(0,1.014,.473),.165,COAL)
	finish("B01_guard")
	start()
	loft([[-.58,.192,.234,.287],[-.466,.219,.25,.299],[-.319,.254,.254,.237],[-.231,.233,.214,.181],[.029,.156,.17,.016]],
	[COAL,stone,BRASS,stone],7)
	for j in [-1,0,1]:
		rail(Vector3(.115*j,-.485,.487),Vector3(.115*j,-.351,.474),.049,BRASS)
	finish("B01_fist")

func belfry(east:bool) -> void:
	var code:="B02E" if east else "B02"
	var patina:=Color("#6f389b") if east else Color("#205382")
	var glass:=Color("#fca3ed") if east else AQUA
	start()
	loft([[.137,.4,.4],[.229,.45,.45],[.297,.424,.424],[.617,.301,.306],[.719,.206,.197],[1.119,.288,.31],[1.197,.414,.395],[1.298,.404,.419],[1.411,.242,.229]],
		[INK,BRASS,patina,BRASS,COAL,patina,BRASS,patina],10)
	for side in [-1,1]:
		var a:=Vector3(.37*side,.393,-.093)
		rail(a,a+Y*.994,.048,BRASS)
		stud(a+Y*1.02,.099,glass)
		if east:horn(Vector3(.168*side,1.282,0),Vector3(.31*side,1.562,0),Vector3(.295*side,1.908,0),.138,patina)
	if not east:loft([[1.38,.233,.24],[1.563,.195,.173,-.039],[1.97,.004,.005,-.196]],[patina,STEEL],8)
	gem(Vector3(0,1.362,.323),.107,glass)
	finish(code+"_body")
	start()
	rail(O,-Y*.41,.024,BRASS)
	chime(-Y*.42,patina,1.46 if east else 1.67)
	stud(-Y*.66,.093,glass)
	finish(code+"_pendulum")

func wyrm() -> void:
	var ruby:=Color("#aa3032")
	var basalt:=Color("#392442")
	start()
	bead(Vector3(0,.66,-.079),Vector3(.481,.54,.541),basalt)
	loft([[.204,.133,.19],[.371,.328,.254],[.693,.328,.266],[.978,.252,.203],[1.239,.165,.148,.039]],[BRASS,ruby,ruby,basalt],9,Z*.146)
	for j in 4:
		plate([-.186,.067,.186,.067,.131,-.027,0,-.087,-.131,-.027],Vector3(0,.469+j*.143,.394),BRASS,.033)
		vane(Vector3(0,.631+j*.104,-.513+j*.063),Vector3(0,.164,-.215),.118,HEAT)
	for d in [-1,1]:
		bead(Vector3(.291*d,.351,-.036),Vector3(.186,.23,.245),ruby)
		for j in 3:rod(Vector3((.18+j*.097)*d,.206,.102),Vector3((.184+j*.106)*d,.158,.328),.054,LIGHT,.004)
	horn(Vector3(0,.516,-.367),Vector3(.282,.26,-.647),Vector3(.552,.36,-.823),.134,ruby)
	finish("B03_body")
	start()
	loft([[-.184,.213,.185],[.087,.192,.202,.096],[.222,.248,.267,.191],[.363,.297,.267,.161],[.541,.198,.216,.124]],[ruby,BRASS,basalt,ruby],8)
	bead(Vector3(0,.252,.426),Vector3(.191,.106,.219),ruby)
	for d in [-1,1]:
		horn(Vector3(.149*d,.418,.063),Vector3(.25*d,.596,-.081),Vector3(.372*d,.809,-.312),.102,BRASS)
		rod(Vector3(.079*d,.388,.403),Vector3(.231*d,.431,.305),.033,LIGHT,.052)
		rod(Vector3(.133*d,.218,.529),Vector3(.125*d,.092,.522),.041,IVORY,.003)
		vane(Vector3(.167*d,.29,.123),Vector3(.28*d,.019,-.219),.111,HEAT)
	finish("B03_head")
	start()
	bead(Z*.131,Vector3(.189,.067,.212),basalt)
	bead(Vector3(0,.056,.142),Vector3(.162,.025,.172),HEAT)
	finish("jaw")
	for d in [-1,1]:
		start()
		var wrist:=Vector3(.419*d,.567,-.152)
		rod(O,wrist,.081,basalt,.054)
		horn(wrist,wrist+Vector3(.073*d,.104,0),wrist+Vector3(.101*d,.213,-.069),.051,LIGHT)
		var prev:=O
		for i in 4:
			var end:=Vector3(d*(.208+.19*i),.02+.115*i,-.604+.113*i)
			rod(wrist,end,.043,basalt,.013)
			var mid:Vector3=(end+prev)*.5+Vector3(0,.093,.077)
			for points in [[prev,wrist,mid],[mid,wrist,end]]:
				var normal:=Vector3(0,.79,-.52)
				face(points,ruby.lightened(.041*i),normal)
				face(points,Color("#72242d"),-normal)
			prev=end
		finish("wing"+str(d))

func _initialize() -> void:
	base(false,false)
	base(true,false)
	base(true,true)
	boot()
	for id in ["crown","bounty","copy"]:banner(id)
	people()
	creature("E10")
	creature("S01")
	artillery("S03")
	artillery("E12")
	colossus()
	belfry(true)
	belfry(false)
	wyrm()
	var err:=ResourceSaver.save(book,OUT,ResourceSaver.FLAG_COMPRESS)
	print("SCULPTS ",count," meshes ",triangles," faces ",error_string(err))
	quit(err)
