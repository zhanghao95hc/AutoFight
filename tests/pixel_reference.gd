extends "res://tests/field_motion.gd"
# Place the exact second strip of the approved study beside the same poses
# rendered by the game. The source artwork is only read by this QA script.
const STUDY="res://tools/pixels/masters/reference.png"
const FILE="res://qa-output/px15/reference.png"
const IDS=["U01","U04","U08","U09","U05"]

class Review extends "res://src/ui/campaign_pages.gd":
	var study:Texture2D
	var poses:Array=[]
	const CUTS=[Rect2(12,301,294,274),Rect2(345,302,252,276),Rect2(621,350,345,228),
		Rect2(965,299,287,279),Rect2(1278,336,341,243)]
	func _draw() -> void:
		rect(0,0,1600,900,DEEP)
		tx("余烬远征",42,52,31,GOLD,206,0,2)
		tx("02    /    战棋像素",252,50,25,PAPER)
		tx("原始样张与游戏渲染    ·    五名团员",910,49,19,TEAL,645,END)
		rule(42,71,1513,GILT)
		if poses.size()!=15:return
		for i in 5:
			var x:=200+271*i
			tx(DB.name_of(IDS[i]),x,109,22,PAPER,267,MID,1)
			for j in 4:
				var y:=125+189*j
				if i==0:
					tx(["02 样张","待机","蓄力","出手"][j],27,y+100,23,GOLD if j==0 else TEAL,152,MID,1)
				rect(x,y,267,185,Color("#222539") if j==0 else Color("#142732") if i%2==0 else Color("#182d3b"))
				var center:=Vector2(x+133,y+92)
				if j==0:
					var source:Rect2=CUTS[i]
					var extent:=source.size*minf(155./source.size.y,230./source.size.x)
					draw_texture_rect_region(study,Rect2(center-extent*.5,extent),source)
				else:
					draw_texture_rect(poses[(j-1)*5+i],Rect2(center-Vector2(128,128),Vector2(256,256)),false)

func run() -> void:
	var source:=Image.load_from_file(ProjectSettings.globalize_path(STUDY))
	if not source or source.get_size()!=Vector2i(1619,971):
		printerr("FAIL reference study")
		quit(1)
		return
	var review:=Review.new()
	review.study=ImageTexture.create_from_image(source)
	root.add_child(review)
	var views:=[]
	for id in IDS:
		var v:=Portrait.new()
		root.add_child(v)
		v.show_model(id)
		v.size=Vector2i(256,256)
		v.lens.size*=1.32
		views.append(v)
	for t in [-1.,5.,8.]:
		for v in views:place(v,t)
		await RenderingServer.frame_post_draw
		for v in views:
			var img:Image=v.get_texture().get_image()
			var area:=img.get_used_rect()
			check(Rect2i(1,36,254,184).encloses(area) and area.get_area()>1000,v.code+" "+str(t)+" "+str(area))
			review.poses.append(ImageTexture.create_from_image(img))
	review.queue_redraw()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILE.get_base_dir()))
	check(root.get_texture().get_image().save_png(FILE)==OK,"save review sheet")
	print("REFERENCE ",checks," checks, ",failures," failures")
	for v in views:v.queue_free()
	review.queue_free()
	sheet.free()
	await process_frame
	quit(int(failures!=0))
