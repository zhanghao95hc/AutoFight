extends SceneTree

# A rendered regression. Feed actual pointer/key events through the game viewport.
# Simulation time is controlled independently so snapshots always land on the same tick.
const Game = preload("res://src/expedition.gd")
const Grid = preload("res://src/core/grid.gd")
const Archive=preload("res://src/run/archive.gd")
var g: Game
var failed := 0
var checks := 0
var out := "res://qa-output/p1-"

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
	verify(g.hud.buttons.has(id),"button "+id+" "+g.page+" "+g.overlay+" "+str(g.hud.buttons.keys()))
	if g.hud.buttons.has(id):
		await click(g.hud.buttons[id].get_center())
		if g.replay_only and g.tape.working:await wait_seek()

# Pointer tests check the landed frame. P6 seek tests cover the intermediate
# feedback frame, replacement requests, queued playback and cancellation.
func wait_seek() -> void:
	var end:=Time.get_ticks_msec()+5000
	while g.tape.working and Time.get_ticks_msec()<end:await frame()
	verify(not g.tape.working,"seek completed")

func key(code: Key) -> void:
	for value in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.unicode=code if code in range(48,58) else 0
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
			verify(screen.y<641 and g.BOARD.has_point(screen),"foot on field "+Grid.label(cell)+" "+str(screen))

func person(id: int) -> void:
	var u=g.sim.unit(id)
	verify(u!=null,"present "+str(id))
	if u:
		await click(g.table.screen(u.pos))
		verify(g.inspect_id==id,"inspect %s got %s"%[id,g.inspect_id])

func resume_at(phase: String) -> void:
	var expected: Dictionary=g.run.s.duplicate(true)
	var tick:=g.sim.tick
	if phase=="combat":
		expected.tick=tick
	await press("pause")
	await press("home")
	verify(g.page=="title","home")
	await press("continue")
	verify(g.run.s==expected and g.run.s.phase==phase,"restore "+phase)
	if phase=="combat":
		verify(g.sim.tick==tick and g.clock.paused,"restore combat tick and pause")

func start(number: int) -> void:
	await press("chapter")
	for i in 7:
		await key(KEY_BACKSPACE)
	for digit in str(number):
		await key(digit.unicode_at(0))
	if number==17:
		await photo("contract")
	await press("new")
	if g.overlay=="ask":
		await press("yes")
	verify(g.run.s.seed==number,"seed")
	await press("enter:N1")

func opening() -> void:
	await press("buy:0")
	await press("buy:1")
	await press("merge")
	await photo("branch")
	await press("branch:A")
	await press("buy:2")
	await press("deploy")
	verify(g.run.find(1).branch=="A" and g.run.links()==["F01","J03"] and g.run.s.gold==1,"T06 build")
	await press("bonds")
	await photo("links")
	await press("close")

func try_route(number: int, extra: bool) -> void:
	await start(number)
	inspect_projection()
	await photo("first")
	await opening()
	await resume_at("prep")
	for step in range(5 if extra else 4):
		var node: String=g.run.s.node
		if node=="N3":
			var shop: Array=g.run.s.shop
			var i:=0
			for card in shop:
				if card in ["U07","U08","U06","U10"]:
					i=shop.find(card)
					break
			var a: Vector2=g.hud.buttons["buy:"+str(i)].get_center()
			var b:=g.table.screen(Grid.cell("F7"))
			motion(a)
			mouse(a,true)
			motion(b)
			await frame()
			mouse(b,false)
			await frame()
			verify(g.run.front().size()==5,"drag recruit")
		if g.run.s.bag:
			var hero:=2 if g.run.find(3).gear else 3
			if extra:
				var a: Vector2=g.hud.buttons["carry:0"].get_center()
				var b:=g.table.screen(g.sim.unit(hero).pos)
				motion(a)
				mouse(a,true)
				motion(b)
				await frame()
				mouse(b,false)
				await frame()
			else:
				await person(hero)
				await press("bag")
				await press("wear:0")
				await photo("gear")
				await press("close")
			verify(not g.run.s.bag or g.run.s.node=="N3","equipped")
		if node=="N2A":
			await person(1)
			await press("cmd:C05")
			await press("choose:3")
			verify(g.run.find(1).ward==3,"protect")
			await photo("protect")
			await press("cmd:C00")
			await press("cmd:C06")
			await person_target(2)
			verify(g.run.find(1).ward==2,"follow")
			await press("cmd:C00")
		if node=="B":
			for u in g.run.front():
				await person(u.id)
				await press("cmd:C04")
			verify(g.run.front().all(func(u):return u.cmd=="C04"),"flank")
		await photo("prep-"+node)
		await press("primary")
		await frame(1.1)
		verify(g.phase=="battle","enter fight "+node)
		await frame(2.5)
		if node=="N1":
			await resume_at("combat")
			await press("primary")
		if node in ["B","X","N2B"]:
			await frame(1.85)
			if node=="B":
				verify(g.sim.smash_due>0,"smash warning")
		await photo("fight-"+node)
		await frame(76.0)
		await frame()
		verify(g.run.s.phase=="report","report")
		print("UI ",number," ",node," ",g.sim.outcome," ",g.sim.tick," gold=",g.run.s.gold," fire=",g.run.s.fire)
		if g.sim.outcome!="win":
			verify(false,"expected win "+node)
			return
		if node=="N1":
			verify(g.run.s.gold==9,"T06 gold")
			await resume_at("report")
		if node=="B":
			verify(g.sim.unit(101).hp==0,"B01 down")
			await press("review")
			await press("boss_jump")
			await photo("review")
			await press("timeline")
			await frame(2.0)
			verify(g.sim.tick==roundi(g.run.s.tick/2.0),"seek tick")
			await press("review_back")
			await press("log")
			await photo("combat-log")
			await press("close")
		await photo("report-"+node)
		await press("primary")
		if node=="N1":
			await resume_at("reward")
			await photo("loot")
		await press("claim:0")
		match node:
			"N1":
				await resume_at("map")
				await photo("fork")
				await press("enter:N2B" if extra else "enter:N2A")
			"N2A","N2B":
				await press("event")
				await photo("event-"+g.run.s.event)
				await press("visit:boat" if extra else "crate:0")
				verify(g.run.s.stage==3 and (g.run.s.gold==21 if extra else g.run.s.gold==14),"V01")
				await press("enter:N3")
			"N3":
				if extra:
					await press("enter:X")
					await press("yes")
				else:
					await press("visit:skip")
					await photo("camp")
					await press("forge_list")
					await press("forge:0")
					await photo("forge")
					await resume_at("forge")
					await press("recast:-1")
					await press("enter:B")
			"X":
				await press("visit:pay")
				await press("enter:B")
	verify(g.page=="won","complete")
	await photo("won-"+str(number))
	await press("party")
	await photo("party")
	await press("close")
	await press("review")
	await press("jump_end")
	await press("primary")
	await frame(6.0)
	await press("log")
	verify(g.sim.tick==g.run.s.last.tick and g.sim.unit(101).hp==0,"final battle log")
	await press("close")
	await press("review_back")
	await press("home")

func person_target(id: int) -> void:
	await click(g.table.screen(g.sim.unit(id).pos))

func retry() -> void:
	await start(17)
	for id in [2,3]:
		await person(id)
		await press("bench")
	await press("lock")
	await press("primary")
	await frame(1.1)
	await frame(76.0)
	await frame()
	await photo("retreat")
	verify(g.run.s.fire==2 and g.sim.outcome!="win","natural defeat")
	print("UI real defeat ",g.sim.outcome," tick=",g.sim.tick," fire=",g.run.s.fire)
	await resume_at("report")
	var original=g.run.s.duplicate(true)
	await press("review")
	verify(g.review_loss==667 and g.sim.tick==607,"review before first loss")
	await frame(4.5)
	verify(g.sim.tick==667 and g.clock.paused and g.run.s==original,"replay without settlement")
	await press("review_back")
	await press("primary")
	verify(g.run.s.fire==2 and g.run.s.locked and g.run.s.gold==10,"retry same shop")
	await press("lock")
	for id in [2,3]:
		await press("reserve:"+str(id))
		await click(g.table.screen(Grid.cell("F6" if id==2 else "B7")))
	await opening()
	await drag(2,"G6")
	await photo("redeploy")
	await press("primary")
	await frame(1.1)
	await frame(76.0)
	await frame()
	await photo("recovered")
	print("UI retry ",g.sim.outcome," tick=",g.sim.tick," fire=",g.run.s.fire," gold=",g.run.s.gold)
	verify(g.sim.outcome=="win" and g.run.s.fire==2 and g.run.s.gold==9,"retry won")
	await press("pause")
	await press("home")

func alternate_choices() -> void:
	var seed_number:=1
	var scout:=Game.Journey.new()
	scout.begin(seed_number,-1)
	while scout.s.event!="V02":
		seed_number+=1
		scout.begin(seed_number,-1)
	await start(seed_number)
	await opening()
	for node in ["N1","N2A"]:
		await press("primary")
		await frame(1.1)
		await frame(10.0)
		if g.phase=="battle":
			verify(g.archive.restore().tick==200,"periodic checkpoint")
			await frame(65.0)
		verify(g.sim.outcome=="win","side path win")
		await press("primary")
		await press("claim:0")
		if node=="N1":
			await press("party")
			await press("outfit:3")
			await press("wear:0")
			verify(g.run.find(3).gear.size()==1,"equip between battles")
			await press("close")
			await press("enter:N2A")
	await press("event")
	await photo("event-V02")
	await press("visit:U02")
	verify(g.run.bench().size()==1,"V02 recruit")
	await press("enter:N3")
	await press("map")
	await photo("route")
	await press("close")
	await person(1)
	await press("cmd:C05")
	await press("choose:3")
	await person(3)
	await press("bench")
	await press("primary")
	verify(g.phase=="ready" and g.inspect_id==1 and g.run.s.broken==[1],"stale order blocks departure")
	await press("cmd:C00")
	verify(not g.run.s.broken,"restore autonomous")
	for i in 3:
		await press("primary")
		await frame(1.1)
		await frame(1.0)
		await press("quit_battle")
		if i==0:
			await press("close")
			verify(g.run.s.fire==3 and g.phase=="battle","cancel forfeit")
			await press("quit_battle")
		await press("yes")
		verify(g.run.s.fire==2-i and g.phase=="done","yield once")
		await press("primary")
	verify(g.page=="lost" and g.run.s.fire==0,"lost ending")
	await photo("lost")
	await press("same")
	await press("new")
	verify(g.page=="map" and g.run.s.seed==seed_number and g.run.s.fire==3,"same seed restart")
	await press("pause")
	await press("home")
	print("V02 seed ",seed_number," defeat and restart passed")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	FileAccess.open("res://qa-output/.gdignore",FileAccess.WRITE).close()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/act-ui-%s"%OS.get_process_id())
	root.add_child(g)
	for i in 15:
		await frame(1.0/60)
	motion(Vector2(0,0))
	await photo("title")
	await press("help")
	await photo("manual")
	await press("close")
	await press("drill")
	verify(g.page=="drill","drill")
	await press("home")
	await try_route(17,false)
	if not failed:
		await try_route(73,true)
	if not failed:
		await retry()
	if not failed:
		await alternate_choices()
	verify(not g.last_error,"save")
	print("ACT UI ",checks," checks, ",failed," failures")
	await finish_checks()

func finish_checks() -> void:
	var stem:=g.archive.path
	if stem.begins_with("user://tests/"):
		for suffix in ["",".records",".atlas",".options"]:
			for extra in ["",".bak"]:
				var path: String=stem+suffix+extra
				if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	g.queue_free()
	# Let the WASAPI mixer retire its queued Ogg playbacks before the tree exits.
	await create_timer(.18).timeout
	quit(1 if failed else 0)
