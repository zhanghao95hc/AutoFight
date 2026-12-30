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

func miniature(id: String,p: Vector2,r: float,c: Color) -> void:
	draw_circle(p,r,Color("#091820"),true,-1,true)
	draw_circle(p,r-3,Color(c,.1),true,-1,true)
	draw_arc(p,r,-PI*.36,PI*1.36,48,Color(c,.67),1.4,true)
	diamond(p.x,p.y-r,3,c)
	if recruits.has(id):
		var half:=Vector2.ONE*r*1.26
		draw_texture_rect(recruits[id].get_texture(),Rect2(p-half,half*2),false)

func cartouche(p: Vector2,r: float,c: Color) -> void:
	draw_circle(p,r,Color("#112431"),true,-1,true)
	for j in 4:
		draw_arc(p,r,j*PI/2+.12,(j+1)*PI/2-.12,12,c,1.6,true)
		var d:=p+Vector2.RIGHT.rotated(j*PI/2)*r
		diamond(d.x,d.y,r*.09,c)
