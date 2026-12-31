extends SceneTree
# T16. A fixed-clock close-up, using the field piece, its actual turning
# plane and its registered feet. No changes to a campaign or player slot.
const Portrait=preload("res://src/art/portrait.gd")
const Sheets=[
	["U01","U02","U04","U05","U08","U09"],
	["U03","U06","U07","U10","U11","U12"],
	["U01A","U02B","U04B","U05A","U08B","U12A"],
	["E04","E10","E15","B01","B02","B03"]]
const TICKS=112
const FPS=30
const FRAMES=168

class Stage extends "res://src/ui/campaign_pages.gd":
	var views: Array=[]
	var page:=0
	var t:=0.
	func _draw() -> void:
		rect(0,0,1600,900,DEEP)
		flame(64,57)
		tx("余烬远征",100,71,36,GOLD,195,0,2)
		tx("棋子动作   /   "+["先锋","远征队","进阶","敌军与首领"][page],327,68,24,PAPER,380,0,1)
		tx("%02d   /   %02d"%[page+1,Sheets.size()],1302,68,20,DIM,240,END)
		for i in views.size():
			var v=views[i]
			var id:String=v.code
			var x:=44+i%3*508
			var y:=106+floori(i/3.)*339
			var variant:=id.begins_with("U") and id.length()==4
			var title:=DB.title({"code":id.left(3),"star":2,"branch":id.right(1)}) if variant else DB.name_of(id)
			var tone:=GOLD if variant or id.begins_with("B") else DANGER if id.begins_with("E") else TEAL
			panel_box(x,y,493,321)
			wash(Rect2(x+4,y+4,485,313),Color(tone,.075),Color(tone,0.),true)
			tx(id,x+25,y+44,17,tone)
			tx(title,x+25,y+91,28,PAPER,171,0,2)
			rule(x+25,y+113,96,Color(tone,.45))
			draw_texture_rect(v.get_texture(),Rect2(x+123,y-14,350,350),false)
		var track:=[0,16,46,66,92,102,112]
		for k in 6:
			var left:float=44.+track[k]*13.5
			var w:float=(track[k+1]-track[k])*13.5
			var on:bool=t>=track[k] and t<track[k+1]
			tx(["待机","行进","普攻","蓄力与释放","受击","退场"][k],left,834,19,GOLD if on else DIM,w,MID,1)
			rect(left+3,856,w-6,4,RULE)
			rect(left+3,856,clampf((t-track[k])*13.5,0.,w-6),4,GOLD if on else TEAL)

var stage:=Stage.new()
var failed:=0
func _initialize() -> void:call_deferred("run")

func sample(v,t:float) -> void:
	if t>=102.:v.preview(5,t-102.+3.)
	elif t>=92.:v.preview(4,t-92.+2.)
	elif t>=66.:v.preview(3,t-66.)
	elif t>=46.:v.preview(2,t-46.)
	elif t>=16. and not v.code.begins_with("B"):v.preview(1,t-16.)
	else:v.preview(0,t)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var movie:="movie" in args
	var out:="res://qa-output/actors/after/frames/"
	if "casting" in args:out="res://qa-output/casting/closeups/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.add_child(stage)
	for i in 6:
		var v=Portrait.new()
		root.add_child(v)
		v.size=Vector2i(320,320)
		stage.views.append(v)
	for page in Sheets.size():
		stage.page=page
		for n in 6:
			var v=stage.views[n]
			v.show_model(Sheets[page][n])
		for f in FRAMES:
			var probe:=f in [0,27,32,38,79,82,111,113,116,120,128,140,155,159,163]
			if not movie and not probe:continue
			stage.t=float(f)*20./FPS
			for v in stage.views:sample(v,stage.t)
			stage.queue_redraw()
			await RenderingServer.frame_post_draw
			if probe:
				for v in stage.views:
					var bounds:Rect2i=v.get_texture().get_image().get_used_rect()
					if not bounds.has_area() or not Rect2i(1,1,318,318).encloses(bounds):
						failed+=1
						printerr("FAIL ",v.code," pose ",f," ",bounds)
			var file:=out+"%04d.png"%(page*FRAMES+f)
			if root.get_texture().get_image().save_png(file)!=OK:failed+=1
		print("ACTORS page ",page+1)
	for v in stage.views:v.queue_free()
	stage.queue_free()
	await process_frame
	print("ACTORS 24 close-ups, ",failed," failures")
	quit(int(failed!=0))
