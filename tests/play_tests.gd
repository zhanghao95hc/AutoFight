extends SceneTree

# A rendered regression. Feed actual pointer/key events through the game viewport.
# Simulation time is controlled independently so snapshots always land on the same tick.
const Game = preload("res://src/main.gd")
const Grid = preload("res://src/core/grid.gd")
const Battle = preload("res://src/core/battle.gd")
var g: Game
var failed := 0
var checks := 0
var out := "res://qa-output/"

func _initialize() -> void:
	call_deferred("run")

func verify(condition: bool, reason: String) -> void:
	checks+=1
	if not condition:
		failed+=1
		printerr("FAIL ",reason)

func frame(dt := 0.0) -> void:
	g.advance(dt)
	await RenderingServer.frame_post_draw

func photo(label: String) -> void:
	await frame()
	var img := root.get_texture().get_image()
	verify(img.save_png(out+label+".png")==OK,"write "+label)
	print("Frame ",label," ",img.get_size()," tick ",g.sim.tick," ",g.phase)

func motion(p: Vector2) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.relative=p-g.cursor
	root.push_input(e,true)

func mouse(p: Vector2, pressed: bool, key:=MOUSE_BUTTON_LEFT) -> void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.button_index=key
	e.pressed=pressed
	root.push_input(e,true)

func click(p: Vector2) -> void:
	motion(p)
	mouse(p,true)
	mouse(p,false)
	await frame()

func press(id: String) -> void:
	verify(g.hud.buttons.has(id),"button "+id)
	if g.hud.buttons.has(id):
		await click(g.hud.buttons[id].get_center())

func key(code: Key) -> void:
	for value in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=value
		root.push_input(event,true)
	await frame()

func drag(id: int, to: String) -> void:
	var a: Vector2=g.table.screen(g.sim.unit(id).pos)
	var b: Vector2=g.table.screen(Grid.cell(to))
	motion(a)
	mouse(a,true)
	motion(b)
	await frame()
	verify(g.drag_id==id,"drag selected %d"%id)
	mouse(b,false)
	await frame()

func inspect_projection() -> void:
	for y in 8:
		for x in 10:
			var cell:=Vector2i(x,y)
			var screen:=g.table.screen(cell)
			verify(g.table.cell_at(screen)==cell,"cell round trip "+Grid.label(cell))
			verify(g.BOARD.has_point(screen),"foot on field "+Grid.label(cell)+" "+str(screen))

func run() -> void:
	var code:=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	assert(code==OK)
	FileAccess.open(out+".gdignore",FileAccess.WRITE).close()
	g=Game.new()
	g.auto_run=false
	root.add_child(g)
	for i in 15:
		await frame(1.0/60)
	motion(Vector2(0,0))
	await photo("01-bridge")
	verify(g.phase=="ready" and g.scenario==1 and g.sim.units.size()==8,"fresh load")
	inspect_projection()
	await press("stage:0")
	await photo("02-road")
	inspect_projection()
	await drag(1,"B6")
	verify(g.sim.unit(1).pos==Grid.cell("B6"),"deploy")
	await drag(1,"F6")
	verify(g.sim.unit(1).pos==Grid.cell("F6") and g.sim.unit(2).pos==Grid.cell("B6"),"swap")
	await drag(1,"F2")
	verify(g.sim.unit(1).pos==Grid.cell("F6") and g.notice_sec>0,"reject enemy deployment")
	await press("reset")
	await press("cmd:C01")
	verify(g.sim.unit(1).cmd=="C01","hold")
	await press("cmd:C05")
	await press("ward:3")
	verify(g.sim.unit(1).ward==3,"select ward")
	for i in 4:
		await key(KEY_E)
		inspect_projection()
	verify(g.table.rotation_index==0,"quarter turns")
	mouse(Vector2(530,370),true,MOUSE_BUTTON_WHEEL_UP)
	verify(g.table.zoom>1.0,"wheel zoom")
	await key(KEY_R)
	verify(g.table.zoom==1.0,"reset camera")
	await key(KEY_SPACE)
	verify(g.preview,"preview")
	await photo("03-preview")
	await press("help")
	await photo("04-help")
	await key(KEY_ESCAPE)
	verify(g.overlay=="","close overlay")
	await press("stage:1")
	await press("cmd:C05")
	await click(g.table.screen(Grid.cell("G8")))
	verify(g.sim.unit(1).ward==3,"bind on board")
	await press("primary")
	await frame(1.0)
	verify(g.phase=="battle","start")
	await frame(1.5)
	await key(KEY_SPACE)
	var paused_tick:=g.sim.tick
	await frame(1.0)
	verify(g.clock.paused and g.sim.tick==paused_tick,"paused")
	await key(KEY_4)
	await key(KEY_SPACE)
	await frame(0.10)
	verify(g.sim.tick==paused_tick+8,"4x")
	await key(KEY_2)
	await frame(0.7)
	await photo("05-flight")
	await frame(0.40)
	await photo("06-intercept")
	await press("log")
	var t:=g.sim.tick
	await frame(1.0)
	verify(g.sim.tick==t,"overlay freezes")
	await press("filter:1")
	await press("scroll:12")
	verify(g.scroll>0,"log pagination")
	await key(KEY_ESCAPE)
	await frame(4.0)
	await photo("07-battle")
	await frame(40.0)
	await frame(0.8)
	verify(g.phase=="done" and g.sim.outcome=="win","victory")
	await photo("08-result")
	await press("primary")
	verify(g.phase=="ready" and g.sim.unit(1).ward==3 and g.sim.tick==0,"return to deployment")
	await press("stage:3")
	await photo("09-drill")
	for cmd in ["C01","C05"]:
		await press("primary" if cmd=="C01" else "compare")
		await frame(0.5)
		await frame(0.5)
		for i in 10:
			await frame(0.1)
		verify(g.sim.tick==68 and g.clock.paused and g.checkpoint,"checkpoint "+cmd)
		verify(g.sim.unit(3).hp==(437 if cmd=="C01" else 540),"drill hp "+cmd)
		verify(g.sim.unit(3).shield()==(0 if cmd=="C01" else 81),"drill shield "+cmd)
		verify(g.table.pieces[12].position.is_equal_approx(g.table.pos(Grid.cell("G7"))),"raven landing mesh")
		await photo("10-"+cmd)
		await press("log")
		await photo("11-"+cmd)
		await press("close")
	verify(g.comparison.size()==2,"compare")
	await press("primary")
	await frame(35.0)
	verify(g.phase=="done","drill can finish")
	await press("stage:2")
	await photo("12-front")
	await press("primary")
	await frame(1.0)
	await frame(5.0)
	await press("back")
	verify(g.sim.tick==0 and g.phase=="ready" and g.scenario==2,"abort and reset")
	# Leave the marksmen exposed, then restore the front line without changing the foe.
	await drag(1,"E8")
	await drag(2,"F8")
	await drag(3,"E6")
	await drag(4,"F6")
	await press("primary")
	await frame(1.0)
	await frame(76.0)
	await frame(1.0)
	verify(g.phase=="done" and g.sim.outcome=="loss","defeat with exposed backline")
	await photo("13-loss")
	await press("primary")
	await press("reset")
	await press("primary")
	await frame(1.0)
	await frame(76.0)
	verify(g.phase=="done" and g.sim.outcome=="win","retry after defeat")
	if "--repeat" in OS.get_cmdline_user_args():
		await rendered_repeats()
	print("Rendered checks ",checks,", failures ",failed)
	quit(1 if failed else 0)

func rendered_repeats() -> void:
	await press("stage:1")
	await press("cmd:C05")
	await press("ward:3")
	var ref:=Battle.new(g.config)
	while ref.outcome=="":
		ref.step()
	for mode in 3:
		for rep in 10:
			await press("primary")
			await frame(1.0)
			await key(KEY_4 if mode==1 else KEY_2)
			if mode==2:
				await frame(2.5)
				await key(KEY_SPACE)
				await key(KEY_Q)
				await frame(0.75)
				verify(g.sim.tick==50,"repeat pause")
				await key(KEY_R)
				await key(KEY_SPACE)
			while g.phase=="battle":
				await frame(0.25)
			verify(g.sim.events==ref.events and g.sim.tick==ref.tick,"render stream %d/%d"%[mode,rep])
			for u in g.sim.units:
				verify(u.hp==ref.unit(u.id).hp and u.kills==ref.unit(u.id).kills,"render final stats")
			await press("primary")
		print("Rendered T04 ",["1x","4x","pause + camera"][mode]," x10 checked, tick ",ref.tick)
