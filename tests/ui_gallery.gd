extends "res://tests/act_play.gd"
# Same seed, input, battle steps, and isolated slots on both sides of a visual revision.
const Cases=preload("res://tests/p5_common.gd")
var samples:={}
var original:=false

func snapshot(j) -> void:
	var s: Dictionary=j.s
	if s.phase=="report" and s.node=="B":samples[s.act]=s.duplicate(true)

func capture(label: String) -> void:
	motion(Vector2(3,4))
	for i in 4:await frame(.09 if g.phase!="battle" and g.page!="beacon" else 0.)
	await photo(label)
	if original:return
	var hud=g.hud
	for id in hud.buttons:
		var area: Rect2=hud.buttons[id]
		verify(Rect2(0,0,1600,900).encloses(area) and area.has_area(),label+" button "+id)
	if label in ["title","company"]:
		var key:="expedition" if label=="title" else "contracts"
		verify(hud.paintings.has(key) and hud.paintings[key].get_width()>1200,"painting "+key)
	if label in ["company","shop"]:
		var entries: Array=hud.DB.STARTERS[0] if label=="company" else g.run.s.shop
		var unique:={}
		for code in entries:unique[code]=true
		verify(hud.recruits.size()==unique.size(),"reuse duplicate portraits")
		for code in unique:
			var view: SubViewport=hud.recruits[code]
			verify(view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"single pose "+code)
			var used:=view.get_texture().get_image().get_used_rect()
			verify(used.size.y>100 and used.size.x>35,"visible miniature "+code)
	if g.page=="field" and g.phase=="battle":
		verify(hud.recruits.is_empty(),"release portraits")
		verify(hud.tag_count==g.sim.units.filter(func(unit):return unit.hp>0).size(),"all health bars")
		for i in hud.label_rects.size():
			var bounds: Rect2=hud.label_rects[i]
			for zone in hud.keep_clear:
				verify(not zone.intersects(bounds),label+" clear warning")
			for j in i:
				verify(not bounds.intersects(hud.label_rects[j]),label+" clear labels and numbers")

func run() -> void:
	var params:=OS.get_cmdline_user_args()
	original="before" in params
	var folder: String="before" if original else "after"
	var path:="res://qa-output/art-review/"+folder
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out=path+"/"+str(root.size.x)+("-large-" if "large" in params else "-")
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/gallery-%s"%OS.get_process_id())
	root.add_child(g)
	if "large" in params:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.colors=true
		g.profile.prefs.calm=true
	await capture("title")
	await press("begin")
	g.seed_text="17"
	await capture("company")
	await press("new")
	await capture("map")
	await press("enter:N1")
	inspect_projection()
	await capture("shop")
	if not original:
		var hit: Rect2=g.hud.buttons["buy:0"]
		motion(hit.get_center())
		await frame(.02)
		await frame(.09)
		await frame(.09)
		verify(g.hud.focus("buy:0")>.99 and g.hud.buttons["buy:0"]==hit,"stationary hover target")
		verify((g.hud.motion_time==0.)==g.profile.prefs.calm,"calm")
	await press("buy:0")
	await press("buy:1")
	await press("merge")
	await capture("branch")
	await press("branch:A")
	await press("buy:2")
	await press("deploy")
	await capture("deploy")
	await press("primary")
	await frame(1.1)
	await frame(5.25)
	verify(g.phase=="battle","combat")
	await capture("combat")
	await frame(77)
	await capture("report")
	await press("primary")
	await capture("loot")
	await press("claim:0")
	await capture("fork")
	await press("scout:1:0")
	await capture("scout")
	await press("close")
	await press("enter:N2A")
	await person(3)
	await press("bag")
	await capture("gear")
	await press("wear:0")
	await press("close")
	verify(g.run.find(3).gear.size()==1,"equip")
	await capture("bridge")
	var s:=Cases.campaign(4,0,false,snapshot)
	for act in [1,2,3]:
		g.run.s=samples[act].duplicate(true)
		g.sync_state(false)
		await capture("boss-report"+str(act))
		await press("review")
		g.seek_review(105 if act==3 else 85)
		await capture("review"+str(act))
		if not original:
			var tick:=g.sim.tick
			var track: Rect2=g.hud.buttons.timeline
			motion(track.get_center())
			await frame()
			verify(g.sim.tick==tick and g.clock.paused,"hover never scrubs")
		if act==3:
			g.seek_review(136)
			await capture("breath")
		await press("review_back")
		verify(g.run.s==samples[act],"read-only")
	g.run.s=s
	g.sync_state(false)
	await capture("final")
	print("ART GALLERY ",checks," checks, ",failed," failures")
	await finish_checks()
