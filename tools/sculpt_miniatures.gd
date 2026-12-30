extends SceneTree

# Editable master for the enamel figurines. Run with Godot 4.7.1 --headless
# --script res://tools/sculpt_miniatures.gd. All geometry is in board units.
const OUT:="res://assets/field/sculpts.res"
const INK:=Color("#152135")
const BRASS:=Color("#efaf50")
const LIGHT:=Color("#ffe4a1")
const IVORY:=Color("#f2e8d4")
const BLUE:=Color("#40d7e8")
const RED:=Color("#ff6946")
const ROLES=["guard","blade","ranger","knife","mage","priest","gunner"]
var book:=MeshLibrary.new()
var st:=SurfaceTool.new()
var count:=0
var triangles:=0
var cloth: Color
var metal: Color
var enamel: Color
var piping: Color

func start() -> void:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(key: String) -> void:
	st.index()
	var mesh:=st.commit()
	mesh.resource_name=key
	book.create_item(count)
	book.set_item_name(count,key)
	book.set_item_mesh(count,mesh)
	count+=1

func face(pts: Array,col: Color,outward: Vector3) -> void:
	for j in range(1,pts.size()-1):
		var a: Vector3=pts[0]
		var b: Vector3=pts[j]
		var c: Vector3=pts[j+1]
		var n:=(c-a).cross(b-a)
		if n.length_squared()<1e-13:continue
		var flip:=n.dot(outward)<0
		n=n.normalized()*(-1 if flip else 1)
		for point in ([a,c,b] if flip else [a,b,c]):
			st.set_normal(n)
			st.set_color(col.srgb_to_linear())
			st.add_vertex(point)
		triangles+=1

# A profile is height, X radius, Z radius, and optional offsets in Z and X.
func loft(rows: Array,colors: Array,steps:=12,origin:=Vector3.ZERO,basis:=Basis.IDENTITY,teeth:=0.) -> void:
	var lower: Array=[]
	for i in rows.size():
		var row: Array=rows[i]
		var upper: Array=[]
		var offset:=Vector3(row[4] if row.size()>4 else 0.,row[0],row[3] if row.size()>3 else 0.)
		for j in steps:
			var a:=TAU*(j+.5)/steps
			var scale:=1.0-teeth*(j%2)
			upper.append(origin+basis*(offset+Vector3(sin(a)*row[1]*scale,0,cos(a)*row[2]*scale)))
		if i==0:face(upper,colors[0],-basis.y)
		else:
			for j in steps:
				var a:=TAU*j/steps
				var outward:=basis*Vector3(sin(a),0,cos(a))
				face([lower[j-1],lower[j],upper[j],upper[j-1]],colors[(i-1)%colors.size()],outward)
		lower=upper
	face(lower,colors[-1],basis.y)

# Convex enamel appliques on the front or back of the sculpt.
func plate(points: Array,p: Vector3,c: Color,depth:=.015,basis:=Basis.IDENTITY) -> void:
	var a: Array=[]
	var b: Array=[]
	var center:=Vector3.ZERO
	for i in range(0,points.size(),2):
		var v:=p+basis*Vector3(points[i],points[i+1],0)
		a.append(v)
		b.append(v+basis.z*depth)
		center+=v
	center/=a.size()
	face(a,c.darkened(.24),-basis.z)
	face(b,c,basis.z)
	for i in a.size():
		face([a[i-1],a[i],b[i],b[i-1]],c.darkened(.21),a[i].lerp(a[i-1],.5)-center)

func gem(p: Vector3,size: float,c: Color,rot:=Basis.IDENTITY) -> void:
	plate([0,size,size*.78,0,0,-size,-size*.78,0],p,c,.017,rot)

func base(foe: bool,boss: bool) -> void:
	start()
	var ring:=RED if foe else BLUE
	var n:=24 if foe else 32
	var teeth:=.135 if foe else 0.
	var r:=.472 if boss else .389
	loft([[.003,r*.87,r*.87],[.024,r,r],[.05,r,r],[.064,r*.99,r*.99],[.11,r*.985,r*.985],[.134,r*.91,r*.91],[.139,r*.76,r*.76]],
		[INK,Color("#362834"),LIGHT if boss else INK,ring,ring.lightened(.16),INK],n,Vector3.ZERO,Basis.IDENTITY,teeth)
	loft([[.139,r*.77,r*.77],[.144,r*.7,r*.7]], [Color("#56393c") if foe else Color("#22475d")],n)
	for i in (6 if foe else 4):
		var rot:=Basis(Vector3.UP,i*TAU/(6 if foe else 4))
		var tip:=.128 if foe else .065
		plate([-.047,0,0,tip,.047,0],rot*Vector3(0,.134,r*.86),LIGHT if boss else IVORY,.013,rot*Basis(Vector3.RIGHT,-PI*.5))
	finish("boss" if boss else "hostile" if foe else "friendly")

func cape(role: String) -> void:
	var width:=.329 if role=="guard" else .29
	var deep:=.21 if role in ["mage","priest"] else .29
	var back:=Basis(Vector3.UP,PI)
	for d in [-1,1]:
		var drape:=back*Basis(Vector3.UP,-.23*d)*Basis(Vector3.RIGHT,.25)
		var at:=Vector3(-d*.117,.57,-.235)
		var hem:=deep-.59
		plate([-.13,.18,.097,.18,width-.155,hem+.035,.008,hem-.025,-.122,hem+.04],at,cloth,.032,drape)
		for stripe in [0.,.036]:
			plate([-.11,hem+.06+stripe,0.,hem+.012+stripe,.14,hem+.06+stripe,0.,hem-.012+stripe],at+drape.z*.035,piping,.009,drape)
	var stem:=back*Basis(Vector3.RIGHT,.22)
	gem(Vector3(0,.591,-.286),.137,piping,stem)
	gem(Vector3(0,.591,-.309),.077,enamel,stem)

func breast(role: String) -> void:
	var wide:=1.16 if role=="guard" else .93 if role=="knife" else 1.
	loft([[.31,.226,.192],[.35,.23,.19],[.48,.168,.15],[.52,.167,.16],[.659,.232*wide,.195],[.71,.227*wide,.169],[.76,.164,.161],[.81,.19,.175]],
		[piping,cloth,INK,metal,metal.lightened(.08),piping,cloth])
	loft([[.46,.188,.173],[.527,.183,.169]],[Color("#683629")])
	gem(Vector3(0,.49,.165),.05,BRASS)
	gem(Vector3(0,.649,.19),.087,piping)
	for d in [-1,1]:
		var pos:=Vector3(.228*d*wide,.7,0)
		var pad:=Basis(Vector3.BACK,-d*.27).scaled(Vector3(wide,1.,1.))
		loft([[-.105,.117,.158],[-.083,.137,.166],[-.037,.144,.172],[-.012,.137,.173],[.075,.094,.127],[.099,.056,.085]],
			[INK,enamel,piping,metal,metal.lightened(.23)],8,pos,pad)
	cape(role)

func visor(foe: bool) -> void:
	loft([[.788,.164,.155],[.858,.219,.22],[.965,.226,.233],[1.086,.224,.208]],[INK,INK,cloth],12)
	for d in [-1,1]:
		var basis:=Basis(Vector3.UP,d*.32)
		plate([-.07,.043*d+.014,.06,-.04*d+.016,.055,-.043*d-.035,-.04,.024*d-.02],Vector3(d*.099,.941,.213),RED if foe else BLUE,.015,basis)
		plate([-.059,.025*d,.057,-.025*d,.041,-.025*d-.018,-.039,.025*d-.017],Vector3(d*.1,.946,.231),IVORY,.009,basis)

func helm(role: String,foe: bool) -> void:
	loft([[.987,.256,.273],[1.018,.274,.278],[1.053,.268,.268],[1.131,.224,.21],[1.193,.148,.136],[1.225,.05,.045]],
		[piping,metal,metal,metal.lightened(.06),metal.lightened(.16)],12)
	for d in [-1,1]:
		var rot:=Basis(Vector3.UP,.813*d)
		var point:=Vector3(.194*d,.907,.131)
		plate([-.076,.1,.09,.097,.101,-.049,.012,-.107,-.071,-.072],point,metal,.044,rot)
		gem(point+rot.z*.048,.052,piping,rot)
		if role=="guard":
			var wing:=Basis(Vector3.BACK,-.36*d)
			loft([[0,.068,.098],[.13,.082,.107,-.03],[.246,.042,.082,-.07],[.344,.007,.006,-.12]],[BRASS,piping,LIGHT],7,Vector3(.22*d,1.01,0),wing)
	plate([-.047,.174,.047,.174,.031,-.015,0,-.058,-.031,-.015],Vector3(0,.907,.242),piping,.024)
	if role=="gunner":
		for d in [-1,1]:
			var t:=Basis(Vector3.RIGHT,PI/2)
			loft([[0,.089,.089],[.067,.09,.09],[.073,.066,.066],[.09,.052,.052]],[INK,BRASS,Color("#55c7bd")],10,Vector3(d*.104,.944,.185),t)
	else:
		# Swept plume. Its taper and rearward kink read from the overhead camera.
		var tall:=.78 if role=="blade" else .62
		loft([[0,.066,.105],[.1,.087,.167,-.03],[.199,.073,.211,-.086],[.288,.051,.125,-.211],[.357,.008,.017,-.366]],
			[BRASS,enamel,cloth,enamel],8,Vector3(0,1.138,0),Basis.from_scale(Vector3(1.,tall,1.)))
		if foe:gem(Vector3(0,1.058,.275),.074,RED)

func hood(role: String,foe: bool) -> void:
	var h:=.44 if role=="mage" else .337
	loft([[.978,.273,.293,.022],[1.015,.288,.303,.022],[1.153,.234,.244,-.034],[1.224,.167,.173,-.084],[1.+h,.027,.028,-.236]],
		[piping,cloth,cloth.lightened(.045),enamel],10)
	loft([[.786,.167,.177,-.082],[.975,.262,.206,-.082],[1.059,.256,.196,-.081]],[cloth,cloth],10)
	loft([[.803,.215,.225,.031],[.879,.222,.233,.03],[.909,.223,.244,.032]],[cloth,cloth.lightened(.085)],12)
	for d in [-1,1]:
		var rot:=Basis(Vector3.BACK,-.4*d)
		var point:=Vector3(d*.205,1.093,-.013)
		if role=="ranger":
			if d<0:continue
			loft([[0,.037,.038],[.112,.063,.107,-.06],[.221,.035,.071,-.167],[.285,.006,.007,-.26]],[BRASS,IVORY,LIGHT],7,point,rot)
		elif role=="knife":
			loft([[0,.083,.095],[.113,.061,.066,-.012],[.192,.007,.011,-.027]],[enamel,INK],6,point,rot)
		elif role=="priest":
			loft([[0,.056,.039],[.155,.063,.048],[.233,.039,.031,-.012,-d*.08],[.29,.014,.017,-.018,-d*.132]],[BRASS,IVORY,LIGHT],7,point,rot)
		elif role=="mage":
			gem(Vector3(d*.236,1.003,.124),.061,BRASS)
	if role in ["priest","mage"]:
		gem(Vector3(0,1.093,.239),.109,piping)
		gem(Vector3(0,1.095,.261),.066,enamel)
	if foe:
		plate([-.135,-.023,0,.03,.135,-.023,0,-.15],Vector3(0,.892,.268),INK,.031)
		gem(Vector3(0,.856,.3),.046,RED)

func shield(foe: bool,large: bool) -> void:
	start()
	var scale:=1.2 if large else .94
	var basis:=Basis.from_euler(Vector3(-.12,-.42,0))*Basis.from_scale(Vector3(scale,scale,1.))
	var p:=Vector3(-.286,.575,.246)
	for i in 3:
		var inset:=basis*Basis.from_scale(Vector3.ONE*(1.-.111*i))
		plate([-.23,.222,0,.319,.23,.222,.207,-.098,0,-.328,-.207,-.098],p+basis.z*i*.041,[INK,piping,cloth][i],.053,inset)
	gem(p+basis.z*.141,.143,piping,basis)
	gem(p+basis.z*.167,.08,enamel,basis)
	for d in [-1,1]:
		gem(p+basis*Vector3(d*.145,.159,.141),.029,LIGHT,basis)
	finish(("red_" if foe else "blue_")+("tower" if large else "shield"))

func _initialize() -> void:
	base(false,false)
	base(true,false)
	base(true,true)
	for foe in [false,true]:
		piping=Color("#d88c50") if foe else BRASS
		metal=Color("#49394c") if foe else Color("#abc4d3")
		for i in ROLES.size():
			var role: String=ROLES[i]
			cloth=Color(["#933539","#a33a34","#8c2a32","#561e42","#722452","#713542","#9c3a25"][i] if foe else ["#146288","#124a83","#166552","#205765","#544791","#227e72","#a44a26"][i])
			enamel=RED if foe else [BLUE,Color("#43a1f1"),Color("#92ce78"),BLUE,Color("#b38eef"),Color("#91f2cb"),Color("#ffbb57")][i]
			start()
			breast(role)
			visor(foe)
			if role in ["guard","blade","gunner"]:helm(role,foe)
			else:hood(role,foe)
			finish(("red_" if foe else "blue_")+role)
			if role=="guard":
				shield(foe,false)
				shield(foe,true)
	var err:=ResourceSaver.save(book,OUT,ResourceSaver.FLAG_COMPRESS)
	print("SCULPTS ",count," meshes ",triangles," faces ",error_string(err))
	quit(err)
