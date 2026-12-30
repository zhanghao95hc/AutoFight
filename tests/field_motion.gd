extends SceneTree
# T16. Isolated joint tests. The sheet normalises wind-up to eight ticks for
# direct pose comparison. Match timings and VFX are exercised by field_art.
const Portrait=preload("res://src/art/portrait.gd")
const Catalog=preload("res://src/core/chapter.gd")
const OUT="res://qa-output/field-v14/action/"
const FRAMES=56
class Sheet extends "res://src/ui/campaign_pages.gd":
	var views:Array=[]
	var page:=0
	var frame:=0
	func _draw() -> void:
		rect(0,0,1600,900,DEEP)
		tx("余烬远征",44,58,32,GOLD,210,MID,2)
		tx(["守桥人与斥候","林间信使与炮匠","霜巫与守夜人","灰河与钟楼","熔炉、首领与衍生物"][page],292,54,26,PAPER)
		tx("动作拆解    /    等长起手    ·    %02d   /   05"%(page+1),1052,52,18,TEAL,498,END)
		rule(42,79,1516,GILT)
		for i in views.size():
			var v=views[i]
			var id:String=v.code
			var x:=44+(i%4)*379
			var y:=94+floori(i*.25)*248
			var variant:=id.begins_with("U") and id.length()==4
			var name_text:=DB.title({"code":id.left(3),"star":2,"branch":id.right(1)}) if variant else DB.name_of(id)
			var tone:=GOLD if id.begins_with("B") else DANGER if id.begins_with("E") else TEAL
			rect(x,y,373,242,Color("#192f3d") if i%2 else Color("#142a35"))
			tx(id,x+19,y+33,16,tone,75)
			tx(name_text,x+19,y+66,22,PAPER,136,0,1)
			draw_texture_rect(v.get_texture(),Rect2(x+122,y,242,242),false)
		var status:="准备" if frame<6 else "蓄势" if frame<20 else "释放" if frame<26 else "收势" if frame<42 else "归位"
		tx(status,48,875,20,GOLD)
		rule(135,866,1418,GILT)
		rect(135,864,1418.*frame/(FRAMES-1),4,TEAL)

var sheet:=Sheet.new()
var failures:=0
var checks:=0
var traces:Dictionary={}

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,msg:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func signature(p) -> Array:
	var joints:=[p.rig.transform,p.torso.transform,p.arm.transform,p.off.transform,p.crest.transform]
	for leg in p.legs:joints.append(leg.transform)
	return joints

func place(v,t:float) -> void:
	var p=v.figure
	var u=v.model
	var clock:=maxf(0.,t)
	u.start=0
	u.due=8
	u.act=u.code if t>=0. and t<8. else ""
	p.cast_due=-100
	p.last_swing=-100
	p.swing_type=""
	if t>=8.:p.observe({"key":"hit","tick":8,"skill":u.code,"src":1,"dst":2},u)
	p.pose(u,clock,Vector3.BACK,0,.025,true,false)

func joints_test(v) -> void:
	var p=v.figure
	var u=v.model
	var trace:=[]
	check(p.tag_height>.45 and p.tag_height<2.6,v.code+" invalid label anchor "+str(p.tag_height))
	for t in [-1.,5.,8.,11.,19.]:
		place(v,t)
		var state:=signature(p)
		check(p.launch_point().is_finite() and p.position==Vector3.ZERO,v.code+" socket and origin")
		if t<19.:
			check(not trace.has(state),v.code+" unchanged at "+str(t))
		else:
			p.last_swing=-100
			p.pose(u,t,Vector3.BACK,0,.025,true,false)
			check(state==signature(p),v.code+" failure to settle")
		trace.append(state)
		place(v,t)
		check(state==signature(p),v.code+" pause")
	place(v,5.)
	check(trace[1]==signature(p),v.code+" rewind")
	# Check per-model motion separately from the silhouette and material.
	var digest:=hash([trace[1].slice(1),trace[2].slice(1),trace[3].slice(1)])
	check(not traces.has(digest),v.code+" duplicate attack "+str(traces.get(digest,"")))
	traces[digest]=v.code
	place(v,8.)
	for tag in ["reflect","burn","pool","extra","follow","ricochet","ember","flare"]:
		p.observe({"key":"hit","tick":10,"skill":tag,"src":1,"dst":2},u)
		check(p.last_swing==8,v.code+" triggered "+tag)
	p.observe({"key":"cast","tick":0,"skill":u.code},u)
	check(p.cast_due==8,v.code+" scheduled")
	p.observe({"key":"interrupt","tick":4,"skill":u.code},u)
	check(p.cast_due<0,v.code+" interrupted")
	if v.code=="U03B":
		p.observe({"key":"cast","tick":0,"skill":"U03"},u)
		p.observe({"key":"hit","tick":14,"skill":"U03"},u)
		check(p.last_swing==8,"delayed volley")
	p.observe({"key":"heal","tick":28,"skill":""},u)
	check(p.last_swing==8,v.code+" delayed heal")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.add_child(sheet)
	var codes:=[]
	for i in [0,4,8]:
		for suffix in ["","A","B"]:
			for j in 4:codes.append(Catalog.POOL[i+j]+suffix)
	for i in range(1,16):codes.append("E%02d"%i)
	codes.append_array(["B01","B02","B02E","B03","S01","S02","S03","S04"])
	var movie:="movie" in OS.get_cmdline_user_args()
	for page in 5:
		sheet.page=page
		for id in codes.slice(page*12,page*12+12):
			var v:=Portrait.new()
			root.add_child(v)
			v.show_model(id)
			v.size=Vector2i(256,256)
			v.lens.size*=1.21 if id.left(3) in ["U07","E14","E05"] else 1.12
			v.figure.rotation.y=.42 if id.left(3) in ["U06","U09","U11","U12","E07","E09","S04"] else -.12
			sheet.views.append(v)
			joints_test(v)
		for i in FRAMES:
			var probe:=i in [0,16,22,28,38,55]
			if not movie and not probe:continue
			sheet.frame=i
			for v in sheet.views:place(v,(i-6)*.5)
			sheet.queue_redraw()
			await RenderingServer.frame_post_draw
			if movie or probe:
				for v in sheet.views:
					var bounds:Rect2i=v.get_texture().get_image().get_used_rect()
					check(bounds.get_area()>250 and Rect2i(1,1,254,254).encloses(bounds),v.code+" framing "+str(i)+" "+str(bounds))
			var path:=OUT+"%04d.png"%(page*FRAMES+i)
			check(root.get_texture().get_image().save_png(path)==OK,"frame "+path)
		for v in sheet.views:v.queue_free()
		sheet.views.clear()
		await process_frame
	check(traces.size()==59,"all attacks")
	print("MOTION ",traces.size()," unique traces, ",checks," checks, ",failures," failures")
	sheet.queue_free()
	await process_frame
	quit(int(failures!=0))
