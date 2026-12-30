extends "res://tests/full_play.gd"
# Trace real button centres for the exported game. The external Windows driver
# sends window messages to its own process only. No hook is built into the game.
var trace: FileAccess

func mark(line: String) -> void:
	trace.store_line(line)

func motion(pos: Vector2) -> void:
	mark("move %d %d"%[roundi(pos.x*.8),roundi(pos.y*.8)])
	super.motion(pos)

func mouse(pos: Vector2,pressed: bool,k:=MOUSE_BUTTON_LEFT) -> void:
	mark("%s %d %d"%["down" if pressed else "up",roundi(pos.x*.8),roundi(pos.y*.8)])
	super.mouse(pos,pressed,k)

func key(code: Key) -> void:
	mark("key %d"%[8 if code==KEY_BACKSPACE else int(code)])
	await super.key(code)

func press(id: String) -> void:
	mark("button "+id)
	await super.press(id)

func photo(_label: String) -> void:
	await frame()

func expected() -> void:
	var s:=g.run.s
	mark("check %s %d %s %d %d %d %d"%[s.phase,s.act,s.node if s.node else "-",s.fire,s.gold,s.history.size(),s.seed])

func fight_here(win: bool) -> void:
	expected()
	await press("primary")
	await frame(1.1)
	await key(KEY_4)
	await frame(77)
	await frame()
	verify(g.phase=="done" and g.run.s.last.win==win,"fight")
	expected()
	await press("primary")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size() and args[0]=="read":
		# Only the separate, newly created playtest slot can be inspected.
		var path:=OS.get_environment("APPDATA").path_join("AutoFight-Playtest/expedition.v2")
		var slot:=Archive.new(path)
		var s:=slot.restore()
		if not s:
			quit(2)
			return
		print("STATE %s %d %s %d %d %d %d"%[s.phase,s.act,s.node if s.node else "-",s.fire,s.gold,s.history.size(),s.seed])
		if s.phase=="lost":print("BOOK ",slot.book().rows.size())
		quit()
		return
	trace=FileAccess.open("res://qa-output/p6/stock.txt",FileAccess.WRITE)
	g=Game.new()
	g.auto_run=false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	g.archive=Archive.new("user://tests/p6-driver-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id()))
	root.add_child(g)
	for i in 8:await frame()
	var bot:=Player.new()
	bot.favorite="U01"
	await begin_full(17,0)
	expected()
	for act in range(1,4):
		for node in ["N1","N2A","N3","B"]:
			if node=="N3":
				await press("event")
				await press("visit:pass")
			if node=="B":
				await press("visit:skip")
				await press("visit:pay")
			await press("enter:"+node)
			await prepare_team(bot)
			if failed:break
			await fight_here(true)
			if act==3 and node=="B":break
			bot.j.s=g.run.s.duplicate(true)
			await press("claim:"+str(bot.prize()))
		if failed:break
		if act<3:await press("cross")
	if not failed:
		expected()
		await frame(5.5)
		await press("same")
		await press("new")
		await press("enter:N1")
		for id in [2,3]:
			await person(id)
			await press("bench")
		for i in 3:await fight_here(false)
		expected()
		verify(g.page=="lost" and g.archive.book().rows.size()==2,"two endings")
	trace.close()
	print("P6 STOCK ",checks," checks, ",failed," failures")
	await finish_checks()
