extends SceneTree
# T16. A reference sheet rendered by the actual MultiMesh and impact shader.
const FX=preload("res://src/art/board_fx.gd")
const HUD=preload("res://src/ui/battlefield.gd")
const OUT="res://qa-output/field-v14/"
const IDS=[FX.Spark.ARC,FX.Spark.DOUBLE,FX.Spark.THUMP,FX.Spark.PIERCE,FX.Spark.SHARD,
	FX.Spark.RUNE,FX.Spark.FLARE,FX.Spark.THORNS,FX.Spark.WARD,FX.Spark.HEAL,
	FX.Spark.QUARREL,FX.Spark.EMBER,FX.Spark.BOMB,FX.Spark.CRYSTAL,FX.Spark.LEAF]
class Sheet extends "res://src/ui/campaign_pages.gd":
	const TITLES=["弧斩","交叉刃","盾击","贯穿","冰晶","符印","爆裂","反伤","护盾","治疗","羽箭","火种","炮弹","晶锥","飞叶"]
	const TAGS=["剑士","猎刃","盾卫","弩手","霜巫","招魂师","炮匠","铁渣卫","架盾","春返","直线","抛射","高抛","低弧","轻抛"]
	var textures:Array=[]
	func _draw() -> void:
		rect(0,0,1600,900,DEEP)
		tx("余烬远征",42,60,32,GOLD,210,MID,2)
		tx("战场特效    /    命中、支援与弹道",292,55,25,PAPER)
		tx("同倍率放大    ·    下排为飞行形态",1020,54,19,TEAL,531,END)
		rule(42,81,1516,GILT)
		for i in textures.size():
			var x:=44+(i%5)*303
			var y:=100+floori(i*.2)*251
			rect(x,y,295,242,Color("#0e202b"))
			draw_texture_rect(textures[i],Rect2(x+50,y+4,195,195),false)
			tx(TITLES[i],x+29,y+220,23,PAPER)
			tx(TAGS[i],x+150,y+219,18,GOLD if i<10 else TEAL,114,END)
var view:=SubViewport.new()
var fx:=FX.new()
var sheet:=Sheet.new()
var errors:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,message:String) -> void:
	if not ok:
		printerr("FAIL "+message)
		errors+=1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.add_child(sheet)
	root.add_child(view)
	view.size=Vector2i(192,192)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var cam:=Camera3D.new()
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("#0e202b")
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position=Vector3.BACK*2
	cam.size=1.08
	view.add_child(cam)
	view.add_child(fx)
	var classifier:=HUD.new()
	var codes:=["U02","U05","U01","U03","U09","U11","U08","E11"]
	for i in codes.size():
		check(classifier._signature({"skill":"reflect" if i==7 else "attack"},codes[i])==IDS[i],"mapping "+codes[i])
	classifier.free()
	var outlines:={}
	for id in IDS:
		fx.begin(Basis.IDENTITY,false,false)
		fx.burst(id,Vector3.ZERO,1.,.84,0.,.30)
		fx.flush(null)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img:=view.get_texture().get_image()
		var lit:=PackedInt32Array()
		for y in 192:
			for x in 192:
				if img.get_pixel(x,y).get_luminance()>.40:lit.append(192*y+x)
		check(lit.size()>50 and not outlines.has(hash(lit)),"missing or duplicate mask "+str(id))
		outlines[hash(lit)]=id
		sheet.textures.append(ImageTexture.create_from_image(img))
		fx.begin(Basis.IDENTITY,true,true)
		fx.burst(id,Vector3.ZERO,1.,.84,0.,.30,true)
		fx.flush(null)
		var data:=fx.sprites.get_instance_custom_data(0)
		check(data.g<.42 and data.g>.35 and data.a==2.,"reduced flash and accessible attack "+str(id))
	sheet.queue_redraw()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUT+"effects.png")==OK,"sheet")
	print("SIGNALS ",outlines.size()," luminance masks, ",errors," failures")
	sheet.queue_free()
	view.queue_free()
	await process_frame
	quit(int(errors>0))
