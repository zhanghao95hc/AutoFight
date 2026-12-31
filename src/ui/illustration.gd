extends "res://src/ui/interface.gd"

const Portrait=preload("res://src/art/portrait.gd")
const LANDMARKS=["M01","M02","M03","M04","M05","camp"]
var paintings: Dictionary={}
var recruits: Dictionary={}

func painting(key: String) -> Texture2D:
	if not paintings.has(key):
		var path:="res://assets/art/"+key+".png"
		# The cmd launcher can start directly from a fresh checkout without an editor import.
		if FileAccess.file_exists(path):
			var source:=Image.new()
			var status:=source.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
			if status==OK:
				paintings[key]=ImageTexture.create_from_image(source)
			else:
				push_error("Cannot decode "+path)
				return null
		else:
			paintings[key]=load(path)
	return paintings[key]

func landscape(id: String,r: Rect2,anchor:=Vector2(.5,.5)) -> void:
	var index:=LANDMARKS.find(id)
	var sheet:=painting("regions" if index>=0 else "expedition")
	if sheet==null:
		draw_rect(r,NIGHT)
		return
	var area:=Rect2(Vector2.ZERO,sheet.get_size())
	if index>=0:
		var cell:=sheet.get_size()/Vector2(2,3)
		area=Rect2(Vector2(index%2,floori(index/2.0))*cell,cell).grow(-3)
	var crop:=r.size*minf(area.size.x/r.size.x,area.size.y/r.size.y)
	draw_texture_rect_region(sheet,r,Rect2(area.position+(area.size-crop)*anchor,crop))

func vista(id: String,shade:=.78) -> void:
	landscape(id,Rect2(0,0,1600,900))
	wash(Rect2(0,0,1600,900),Color(DEEP,shade-.08),Color(DEEP,.96))

func company_art(index:int,box:Rect2,preview:=false) -> void:
	var sheet:=painting("contracts")
	var band:=sheet.get_size()/Vector2(1,3)
	# Exclude the thin horizontal seams between illustrations.
	var src:=Rect2(Vector2(0,band.y*index),band).grow(-3)
	if preview:
		src.size.x=band.x*.33
		src.size.y=src.size.x*box.size.y/box.size.x
		src.position.y+=(band.y-src.size.y)*.48
	draw_texture_rect_region(sheet,box,src)
	if preview:return
	wash(Rect2(box.position,Vector2(box.size.x*.53,box.size.y)),Color("#0b1024f9"),Color("#0b102400"),true)
	wash(Rect2(box.position.x,box.end.y-128,box.size.x,128),Color(DEEP,0),Color(DEEP,.72))

func cinders(x: float,y: float,w: float,h: float) -> void:
	for i in 32:
		var dy:=fposmod(i*.173-motion_time*(.04+.003*(i%7)),1.)
		var dx:=fposmod(i*.3727,1.)*w+sin(i+motion_time*.8)*11
		var a: float=(.5+.25*cos(i+motion_time*1.8))*sin(dy*PI)
		diamond(x+dx,y+h*dy,1.4+i%3,Color(GOLD,a))

# Use a single pose of each distinct recruit. No active preview viewports in combat.
func update_recruits(ids: Array) -> void:
	for code in recruits.keys():
		if code not in ids:
			recruits[code].queue_free()
			recruits.erase(code)
	for code in ids:
		if not code or recruits.has(code):continue
		var view:=Portrait.new()
		add_child(view)
		view.show_model(code)
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		RenderingServer.frame_post_draw.connect(view.set.bind("render_target_update_mode",SubViewport.UPDATE_DISABLED),CONNECT_ONE_SHOT)
		recruits[code]=view

func miniature(id: String,p: Vector2,r: float,c: Color,frame:=true) -> void:
	if frame:cartouche(p,r,c)
	if recruits.has(id):
		var half:=Vector2.ONE*r*1.22
		draw_texture_rect(recruits[id].get_texture(),Rect2((p-half).round(),(half*2).round()),false)
	else:
		faceplate(id,p,r)

func cartouche(p:Vector2,r:float,c:Color) -> void:
	var frame:=Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r)
	chip(frame,Color(c,.73))
	chip(frame.grow(-2),DEEP)
	chip(frame.grow(-4),NIGHT)
	rect(p.x-r*.4,p.y+r-3,r*.8,2,c)
