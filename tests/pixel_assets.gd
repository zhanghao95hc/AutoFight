extends SceneTree

# GDD §16 and T16. Validate pixels, registrations and the visual clock independently
# of the combat simulation. Run after regenerating any of the sheets.
const Kit=preload("res://src/art/field_kit.gd")
const Book=preload("res://src/art/folio.gd")
const FX=preload("res://src/art/board_fx.gd")
const DB=preload("res://src/core/chapter.gd")
const Portrait=preload("res://src/art/portrait.gd")
const Skill=preload("res://src/art/skills.gd")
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
			var socket:Array=Book.BOOK[id].tip[p.drawing]
			var displacement:Vector3=p.launch_point()-registered
			expect(displacement.is_equal_approx((basis.x*flip*socket[0]+basis.y*socket[1])*p.pixel_size),id+" muzzle")
	u.start=0
	u.due=8
	for test in [["walk",0,3],["walk",2,4],["walk",4,5],["walk",6,6],["leap",3,16],["attack",5,8],[u.code,5,19]]:
		u.act=test[0]
		p.pose(u,test[1],Vector3.ZERO,0.,.01,true,false)
		expect(p.frame_index==test[2],id+" clock "+str(test))
	u.act="walk"
	var steps:={}
	for t in 8:
		p.pose(u,t,Vector3.RIGHT,0.,0.,true,false)
		steps[p.drawing]=true
	expect(steps.size()==8,id+" eight steps")
	u.act=u.code
	var drive_time:=4.5 if u.code in Skill.SHOTS else 7.5
	for dir in [Vector3.RIGHT,Vector3.LEFT]:
		p.pose(u,drive_time,dir,0.,0.,true,false)
		var tip:Array=Book.BOOK[id].tip[27]
		var socket:=Vector2(Book.FOOT)+Vector2(.5,.5)+Vector2(tip[0],-tip[1])-Vector2(Book.CELL)*.5
		var muzzle:Vector3=p.sprite.to_global(Vector3(socket.x*p.side,-socket.y,0)*p.pixel_size)
		expect(p.drawing==27 and p.launch_point().is_equal_approx(muzzle),id+" drive muzzle")
		p.pose(u,drive_time+.75,dir,0.,0.,true,false)
		if u.code in Skill.SHOTS:expect(p.drawing==20,id+" live shot")
		p.pose(u,drive_time,dir,5.,.2,true,false)
		expect(p.drawing==27 and p.launch_point().is_equal_approx(muzzle),id+" seek inside the windup")
	u.act=""
	p.last_swing=8
	p.swing_type=u.code
	p.pose(u,10.1,Vector3.ZERO,0.,0.,true,false)
	expect(p.frame_index==20 and p.drawing==28,id+" full release to recoil")
	p.last_swing=-100
	p.swing_type=""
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
	for t in 4:
		p.pose(u,35.+2.25*t,Vector3.ZERO,0.,0.,true,false)
		expect(p.visible and p.drawing==[17,30,31,32][t],id+" death phase "+str(t))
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
	sprites("sparks",64,6,FX.Spark.size(),0)
	sprites("skills",Skill.CELL,Skill.FRAMES,Skill.ROWS,0)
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
		var gait:Dictionary={}
		var rest_area:=0
		for i in Book.COUNT:
			var pixels:=actors.get_region(Rect2i(Book.cell(def.row,i)*size,size))
			var bounds:=pixels.get_used_rect()
			expect(bounds.has_area() and Rect2i(Vector2i.ONE,size-Vector2i.ONE*2).encloses(bounds),id+" crop "+str(i))
			var tip:=Book.FOOT+Vector2i(def.tip[i][0],-def.tip[i][1])
			expect(Rect2i(Vector2i.ZERO,size).has_point(tip),id+" tip "+str(i))
			# A raised weapon can change the height a lot. Use opaque area to
			# catch accidental scaling when registering the four painted poses.
			if i in [0,8,20,27]:
				var area:=0
				for y in range(bounds.position.y,bounds.end.y):
					for x in range(bounds.position.x,bounds.end.x):
						if pixels.get_pixel(x,y).a>.5:area+=1
				if i==0:rest_area=area
				else:expect(area>=rest_area*.70 and area<=rest_area*1.35,id+" pose area "+str(i))
			if i in [3,4,5,6,23,24,25,26]:
				gait[hash(pixels.get_data())]=true
			if i in [0,8,10,11,13,17,27,30,31,32] or (id=="B03" and i==18):
				var key:=hash(pixels.get_data())
				expect(not poses.has(key),id+" repeated pose "+str(i))
				poses[key]=i
		if not id.begins_with("B"):expect(gait.size()==8,id+" distinct walk drawings")
		if id!="B01X":check_view(view,id)
	expect(rows.size()==60,"59 playable and opposing variants plus the broken gate")
	view.queue_free()
	await process_frame
	print("PIXELS ",checks," checks, ",failed," failures")
	quit(int(failed!=0))
