extends "res://tests/performance.gd"

# Independent save and deterministic timestamps. Uses normal encounter + replay data
# and the existing 18+16 V09 stress fixture without changing the campaign.
const Cases=preload("res://tests/p5_common.gd")
var bosses:={}
var baseline:=false

func save_boss(j) -> void:
	if j.s.phase=="report" and j.s.node=="B":bosses[j.s.act]=j.s.duplicate(true)

func inspect_fx(label: String) -> void:
	var fx=g.table.get("signals")
	var kind: Dictionary=fx.Ground
	var tally: Dictionary={}
	for q in fx.floor_cells:
		var k: int=fx.floor_cells[q][0]
		tally[k]=tally.get(k,0)+1
		verify(Grid.inside(q),label+" overlays inside board")
	verify(fx.tiles.visible_instance_count==fx.floor_cells.size() and fx.floor_cells.size()<=80,label+" unique floor cells")
	verify(fx.sprites.visible_instance_count==fx.impacts and fx.impacts<=128,label+" transient batch")
	verify(fx.assist==g.profile.prefs.colors and fx.calm==g.profile.prefs.calm,label+" presentation preferences")
	verify(g.table.land.get_node_or_null("PaintedGround")!=null,label+" terrain material")
	var ground=g.table.land.get_node_or_null("Verge")
	verify(ground!=null and ground.position.y<-.08 and ground.mesh.material.get_shader_parameter("atlas")!=null,label+" illustrated ground below water")
	if g.sim.alive(g.selected):
		verify(fx.focus_ring.visible and fx.focus_ring.position.distance_to(g.table.pieces[g.selected].position)<.09,label+" grounded selection")
	if g.phase=="ready":
		verify(fx.impacts==0 and fx.floor_cells.size()==80,label+" deployment grid")
	if label=="warning1":
		verify(tally.get(kind.SMASH,0)==6,"six smash cells")
	if label=="warning2":
		verify(tally.get(kind.TOLL,0)==8 and tally.has(kind.HUSH),"toll and silence have separate shape masks")
	if label in ["warning3","rewind"]:
		verify(tally.get(kind.BREATH,0)==10*g.sim.hazards.breath_rows.size() and tally.has(kind.BREATH),"rows match the dragon")
		verify(not tally.has(kind.SCORCH),"no residual scorch")
	if label in ["fire136","fire141"]:
		verify(tally.get(kind.SCORCH,0)==10 and not tally.has(kind.BREATH),"breath became a single impact row")
	if label in ["fire136","fire141","fire151","expired","rewind"]:
		var skill=preload("res://src/art/skills.gd")
		var plumes:=0
		for index in fx.impacts:
			var channel:Color=fx.sprites.get_instance_custom_data(index)
			if int(channel.r)==skill.BASE+skill.Art.BREATH:plumes+=1
		verify(plumes==(1 if label in ["fire136","fire141"] else 0),"one dragon plume per resolved row "+label)
	if label=="expired":verify(not tally.has(kind.SCORCH),"cleared after 16 ticks")
	if label=="paused":
		verify(tally.has(kind.POOL) and g.hud.crowded and g.hud.tag_count==34,"persistent pool under 34 actors")
		verify(g.hud.field_alarms[0][2]=="余火","pool duration after impact")
	print("LAYERS ",label," floor ",tally," flashes ",fx.impacts," masks ",g.hud.overlay_hits.size())

func take(label: String) -> void:
	motion(Vector2(2,2))
	await frame()
	await photo(label)
	var hud=g.hud
	if g.page!="field":return
	var live:=0
	for u in g.sim.units:
		if u.hp>0:live+=1
	verify(hud.tag_count==live,label+" health bars")
	if not baseline:inspect_fx(label)
	for i in hud.label_rects.size():
		var r: Rect2=hud.label_rects[i]
		for j in i:verify(not r.intersects(hud.label_rects[j]),label+" tag overlap")
		for reserved in hud.keep_clear:verify(not r.intersects(reserved),label+" danger coverage")
	print("STATE ",label," ",g.sim.tick," ",live," ",g.sim.events.size()," ",g.sim.units.map(func(u):return u.hp))

# 40 images/s, two poses per fixed simulation tick. No frame interpolation in post.
func film_segment(start: int) -> void:
	g.clock.speed=1
	g.clock.paused=false
	await frame()
	var tick:=g.sim.tick
	for i in 160:
		if i:await frame(.025)
		var img:=root.get_texture().get_image()
		verify(img.save_png(out+"%04d.png"%(start+i))==OK,"write clip")
		verify(g.sim.tick==tick+floori(i*.5),"fixed time")
		if i%2==0:
			print("FRAME ",start+i," ",g.sim.tick," ",g.sim.events.size()," ",g.sim.units.map(func(u):return u.hp))

func film() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	g.profile.prefs.slow=false
	Cases.campaign(4,0,false,save_boss)
	for act in [2,3]:
		g.run.s=bosses[act].duplicate(true)
		g.sync_state(false)
		await frame()
		await press("review")
		g.seek_review(52 if act==2 else 82)
		await film_segment(0 if act==2 else 160)
		await press("review_back")
	await stress_board()
	for n in 68:await frame(.05)
	await film_segment(320)
	print("FIELD FILM ",checks," checks, ",failed," failures")
	await finish_checks()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	baseline="before" in args
	var folder:="res://qa-output/field-art/"+("before" if baseline else "after")
	if "px15" in args:folder="res://qa-output/px15/framesets"
	if "px16" in args:folder="res://qa-output/px16/framesets"
	if "casting" in args:folder="res://qa-output/casting/field"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out=folder+"/"+str(root.size.x)+("-assist-" if "assist" in args else "-")
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/field-art-%s-%s"%[OS.get_process_id(),Time.get_ticks_msec()])
	root.add_child(g)
	if "assist" in args:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.calm=true
		g.profile.prefs.colors=true
	await frame()
	if "movie" in args:
		out=folder+"/frames/"
		await film()
		return
	await press("begin")
	g.seed_text="17"
	await frame(.2)
	await take("crew")
	await press("new")
	await press("enter:N1")
	await frame(.2)
	await take("M01")
	await press("buy:0")
	await press("buy:1")
	await press("merge")
	await frame(.24)
	await take("upgrade")
	await press("branch:A")
	for spec in [[1,6,"B","M02"],[2,6,"B","M03"],[1,4,"X","M04"],[3,6,"B","M05"]]:
		var j=g.run
		j.begin(55)
		j.s.act=spec[0]
		j._region()
		j.s.stage=spec[1]
		j._options()
		verify(j.enter(spec[2]),"station "+spec[3])
		for i in j.s.army.size():
			j.s.army[i].star=i+1
			if i>0:j.s.army[i].branch="A" if i==1 else "B"
		g.sync_state(false)
		await frame(.15)
		await take(spec[3])
	Cases.campaign(4,0,false,save_boss)
	for act in [1,2,3]:
		g.run.s=bosses[act].duplicate(true)
		g.sync_state(false)
		await frame()
		await press("review")
		g.seek_review(105 if act==3 else 85)
		await take("warning"+str(act))
		if act==3:
			for mark in [136,141,151]:
				g.seek_review(mark)
				await take("fire"+str(mark))
			if not baseline:
				g.seek_review(154)
				await frame()
				inspect_fx("expired")
				g.seek_review(105)
				await frame()
				inspect_fx("rewind")
				var fx=g.table.get("signals")
				var rows: Dictionary=fx.floor_cells.duplicate(true)
				var count: int=fx.impacts
				await frame(.2)
				verify(g.sim.tick==105 and fx.floor_cells==rows and fx.impacts==count,"paused render state is stable")
		await press("review_back")
		verify(g.run.s==bosses[act],"review read only")
	await stress_board()
	g.profile.prefs.slow=false
	for step in 145:
		await frame(.05)
		if step in [46,84,129]:
			await take("crowd"+str(step+1))
	g.clock.paused=true
	await take("paused")
	print("FIELD ART ",checks," checks, ",failed," failures")
	await finish_checks()

func stress_board() -> void:
	g.run.begin(800)
	g.run.s.act=3
	g.run._region()
	g.run.s.stage=3
	g.run._options()
	g.run.enter("N3")
	g.run.s.army.clear()
	g.run.s.next=1
	for i in 8:g.run._add(FRIENDS[i],char(66+i)+("6" if i<4 else "8"))
	snapshot=g.run.s.duplicate(true)
	await load_board()
