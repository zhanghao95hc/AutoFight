extends SceneTree

# GDD §16 and T16. Validate pixels, registrations and the visual clock independently
# of the combat simulation. Run after regenerating any of the sheets.
const Kit=preload("res://src/art/field_kit.gd")
const Book=preload("res://src/art/folio.gd")
const FX=preload("res://src/art/board_fx.gd")
const DB=preload("res://src/core/chapter.gd")
const Portrait=preload("res://src/art/portrait.gd")
var checks:=0
var failed:=0

func _initialize() -> void:
	call_deferred("run")

func expect(value:bool,info:String) -> void:
	checks+=1
	if not value:
		printerr("FAIL "+info)
		failed+=1

func sprites(key:String,size:int,cols:int,rows:int,unique:int) -> void:
	var img:=Kit.sheet(key).get_image()
	expect(img.get_size()==Vector2i(cols,rows)*size,key+" layout")
	var seen:Dictionary={}
	for i in rows*cols:
		var part:=img.get_region(Rect2i(i%cols*size,floori(float(i)/cols)*size,size,size))
		var occupied:=part.get_used_rect()
		expect(occupied.has_area(),"%s missing cell %s"%[key,i])
		if i<unique:
			var ident:=hash(part.get_data())
			expect(not seen.has(ident),"%s repeated %s / %s"%[key,i,seen.get(ident,-1)])
			seen[ident]=i

func check_view(view,id:String) -> void:
	view.show_model(id)
	var p=view.figure
	var u=view.model
	for turn in 4:
		var angle:=deg_to_rad(8.+turn*90.)
		view.lens.position=Vector3(sin(angle),1.33,cos(angle))*5.
		view.lens.look_at(Vector3.ZERO)
		var basis:Basis=view.lens.global_basis
		for flip in [-1.,1.]:
			p.pose(u,0.,basis.x*flip,0.,0.,true,false)
			expect(p.side==flip and p.sprite.global_basis.is_equal_approx(basis),id+" mirror")
			var sole:=Vector2(Book.FOOT)+Vector2(.5,.5)-Vector2(Book.CELL)*.5
			var registered:Vector3=p.sprite.to_global(Vector3(sole.x*flip,-sole.y,0)*p.pixel_size)
			expect(registered.is_equal_approx(Vector3.UP*.094+basis.z*.025),id+" sole")
			var socket:Array=Book.BOOK[id].tip[p.frame_index]
			var displacement:Vector3=p.launch_point()-registered
			expect(displacement.is_equal_approx((basis.x*flip*socket[0]+basis.y*socket[1])*p.pixel_size),id+" muzzle")
	u.start=0
	u.due=8
	for test in [["walk",0,3],["walk",2,4],["walk",4,5],["walk",6,6],["leap",3,16],["attack",5,8],[u.code,5,19]]:
		u.act=test[0]
		p.pose(u,test[1],Vector3.ZERO,0.,.01,true,false)
		expect(p.frame_index==test[2],id+" clock "+str(test))
	u.act=""
	p.last_guard=10
	p.pose(u,10.,Vector3.ZERO,0.,.01,true,false)
	expect(p.frame_index==14,id+" guard")
	u.stun=12
	p.pose(u,11.,Vector3.ZERO,0.,.01,true,false)
	expect(p.frame_index==13,id+" stun")
	p.victorious=true
	p.pose(u,24.,Vector3.ZERO,0.,.01,true,false)
	expect(p.frame_index==15,id+" victory")
	p.victorious=false
	if u.code in ["B02","B02E"]:
		u.stopped=true
		p.pose(u,24.,Vector3.ZERO,0.,.01,true,false)
		expect(p.frame_index==18,id+" stopped bell")
	if u.code=="B03":
		p.swing_type="wing"
		p.last_swing=24
		p.pose(u,24.,Vector3.ZERO,0.,.01,true,false)
		expect(p.frame_index==18,id+" spread wings")
	u.death=35
	p.pose(u,36.,Vector3.ZERO,0.,.01,true,false)
	expect(p.visible and p.frame_index==17,id+" fall")
	p.pose(u,44.,Vector3.ZERO,0.,.01,true,false)
	expect(not p.visible,id+" removed")

func run() -> void:
	sprites("icons",32,9,6,DB.ITEMS.size()+DB.RELICS.size())
	sprites("waymarks",24,6,2,12)
	sprites("landmarks",418,3,3,9)
	expect(Kit.sheet("verge").get_size()==Vector2(1536,1024),"four terrain backgrounds")
	sprites("seals",15,9,1,9)
	sprites("tiles",32,3,3,9)
	sprites("scenery",64,4,20,0)
	sprites("sparks",48,6,FX.Spark.size(),0)
	var actors:=Kit.sheet("company").get_image()
	var size:=Book.CELL
	expect(actors.get_size()==size*Vector2i(Book.COLUMNS,Book.ROWS),"company layout")
	var view:=Portrait.new()
	root.add_child(view)
	var rows:Dictionary={}
	for id in Book.BOOK:
		var def:Dictionary=Book.BOOK[id]
		expect(def.tip.size()==Book.COUNT and not rows.has(def.row),id+" index")
		rows[def.row]=id
		var poses:Dictionary={}
		var rest_area:=0
		for i in Book.COUNT:
			var pixels:=actors.get_region(Rect2i(Book.cell(def.row,i)*size,size))
			var bounds:=pixels.get_used_rect()
			expect(bounds.has_area() and Rect2i(Vector2i.ONE,size-Vector2i.ONE*2).encloses(bounds),id+" crop "+str(i))
			var tip:=Book.FOOT+Vector2i(def.tip[i][0],-def.tip[i][1])
			expect(Rect2i(Vector2i.ZERO,size).has_point(tip),id+" tip "+str(i))
			# A raised weapon can change the height a lot. Use opaque area to
			# catch accidental scaling when registering the three main poses.
			if i in [0,8,20]:
				var area:=0
				for y in range(bounds.position.y,bounds.end.y):
					for x in range(bounds.position.x,bounds.end.x):
						if pixels.get_pixel(x,y).a>.5:area+=1
				if i==0:rest_area=area
				else:expect(area>=rest_area*.70 and area<=rest_area*1.35,id+" pose area "+str(i))
			if i in [0,8,10,11,13,17] or (id=="B03" and i==18):
				var key:=hash(pixels.get_data())
				expect(not poses.has(key),id+" repeated pose "+str(i))
				poses[key]=i
		if id!="B01X":check_view(view,id)
	expect(rows.size()==60,"59 playable and opposing variants plus the broken gate")
	view.queue_free()
	await process_frame
	print("PIXELS ",checks," checks, ",failed," failures")
	quit(int(failed!=0))
