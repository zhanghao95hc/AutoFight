extends "res://tests/act_play.gd"

const Player=preload("res://tests/route_strategy.gd")

func begin_full(seed_id: int,team: int) -> void:
	await press("begin")
	await press("company:"+str(team))
	for i in 7:
		await key(KEY_BACKSPACE)
	for ch in str(seed_id):
		await key(ch.unicode_at(0))
	await photo("company"+str(team))
	await press("new")
	if g.overlay=="ask":
		await press("yes")
	verify(g.run.s.seed==seed_id and g.run.s.contract==team and g.run.s.full,"contract")

func drag_card(label: String,cell: String) -> void:
	verify(g.hud.buttons.has(label),"card "+label)
	if failed:
		return
	var a: Vector2=g.hud.buttons[label].get_center()
	var b: Vector2=g.table.screen(Grid.cell(cell))
	motion(a)
	mouse(a,true)
	motion(b)
	await frame()
	mouse(b,false)
	await frame()

func prepare_team(bot) -> void:
	bot.j.s=g.run.s.duplicate(true)
	for move in bot.prepare():
		match move[0]:
			"roll":await press("roll")
			"buy":
				if move[2]:
					await drag_card("buy:"+str(move[1]),move[2])
				else:
					await press("buy:"+str(move[1]))
			"deploy":await drag_card("reserve:"+str(move[1]),move[2])
			_:
				if g.run.find(move[1]).cell:
					await person(move[1])
				else:
					await press("reserve:"+str(move[1]))
				match move[0]:
					"cmd":await press("cmd:"+move[2])
					"merge":
						await press("merge")
						if g.run.find(move[1]).star==2:
							await photo("star")
						await press("branch:"+move[2])
					"equip":
						await press("bag")
						await press("wear:"+str(g.run.s.bag.find(move[2])))
						await press("close")
		if failed:
			printerr("Failed move ",move)
			return
	verify(g.run.s==bot.j.s,"actions match strategy")
	if failed:
		for k in g.run.s:
			if g.run.s[k]!=bot.j.s[k]:
				printerr("Diverged ",k,": ",g.run.s[k]," vs ",bot.j.s[k])

func expedition(team: int,extra: bool) -> void:
	var bot:=Player.new()
	bot.extra=extra
	if team==0:
		bot.favorite="U01"
	await begin_full(17 if not extra else 73,team)
	for act in range(1,4):
		var keys:=["N1",bot.fork(),"N3","B"]
		if extra:
			keys.insert(3,"X")
		for node in keys:
			if node=="N3":
				await press("event")
				await photo(g.run.s.event)
				await press("visit:pass")
			if node=="B":
				if not extra:
					await press("visit:skip")
				await press("visit:pay")
				await photo("route"+str(act))
			await press("enter:"+node)
			if node=="X":
				await press("yes")
			if failed:
				return
			verify(g.run.s.phase=="prep" and g.run.s.act==act,"region")
			inspect_projection()
			await prepare_team(bot)
			if failed:
				return
			if node in ["N3","B"]:
				await photo("prep%d-%s"%[act,node])
			if node=="B" and act>1:
				await press("preview")
				await photo("predicted"+str(act))
				await press("preview")
			if node=="B" and act==3:
				await press("map")
				await press("party")
				if g.run.s.relics:
					await press("relic:"+str(g.run.s.relics.size()-1))
				await photo("party")
				await press("bonds")
				await photo("bonds")
				await press("close")
			await press("primary")
			await frame(1.1)
			if node=="B":
				await frame(5.25 if act==3 else 4.25)
				await photo("boss"+str(act))
				if act==3:
					verify(g.sim.hazards.breath_due==136,"dragon windup")
				if act==2:
					await resume_at("combat")
					await press("primary")
			await frame(76.0)
			await frame()
			print("Full UI ",team," ",act," ",node," ",g.sim.outcome," ",g.sim.tick," ",g.run.s.gold)
			verify(g.run.s.phase=="report" and g.sim.outcome=="win","battle")
			if failed or g.last_error:
				verify(not g.last_error,g.last_error)
				return
			await press("primary")
			if act==3 and node=="B":
				break
			bot.j.s=g.run.s.duplicate(true)
			await press("claim:"+str(bot.prize()))
		if act<3:
			await photo("cross"+str(act))
			await resume_at("cross")
			await press("cross")
	verify(g.page=="beacon" and g.archive.restore().phase=="won","beacon after final save")
	await frame(2.9)
	await photo("beacon")
	for unit in g.sim.units:
		var present: bool=unit.hp>0 and not unit.enemy and not unit.derived
		verify(g.table.pieces[unit.id].visible==present,"epilogue roster")
	if team==0:
		await frame(2.5)
	elif team==1:
		await key(KEY_SPACE)
	else:
		await press("finish")
	verify(g.page=="won" and g.run.s.history.size()==(15 if extra else 12),"won")
	if team==0:
		verify(g.run.s.army.any(func(u):return u.star==3),"earned 3-star")
	await photo("won"+str(team))
	var snapshot: Dictionary=g.run.s.duplicate(true)
	await press("records")
	await photo("records")
	for i in g.run.s.history.size():
		if not g.overlay:
			await press("records")
		await press("playback:"+str(i))
		await press("timeline")
		verify(g.sim.tick==roundi(g.run.s.history[i].tick/2.0),"timeline")
		if g.run.s.history[i].node=="B":
			await press("boss_jump")
			await photo("review"+str(g.run.s.history[i].act))
		await press("jump_end")
		await press("primary")
		await frame(10.0)
		verify(g.sim.tick==g.run.s.history[i].tick and g.sim.outcome=="win","replay "+str(i))
		await press("review_back")
		verify(g.page=="won" and g.run.s==snapshot and g.archive.restore()==snapshot,"read-only replay")
		if failed:
			return
	await press("home")
	await press("continue")
	verify(g.page=="won" and g.run.s==snapshot,"resume summary")
	await press("home")
	await press("book")
	await photo("book")
	await press("latest")
	verify(g.page=="won" and g.run.s==snapshot,"recent run replay")
	await press("home")

func trial() -> void:
	await begin_full(17,0)
	await press("enter:N1")
	for id in [2,3]:
		await person(id)
		await press("bench")
	await press("primary")
	await frame(1.1)
	await frame(76.0)
	await frame()
	verify(g.sim.outcome=="loss" and g.sim.tick==667 and g.run.s.fire==2,"T15 defeat")
	var original: Dictionary=g.run.s.duplicate(true)
	await press("trial")
	verify(g.official!=null and g.run.s.army.size()==1 and not g.hud.buttons.has("roll"),"trial scope")
	await person(1)
	await press("cmd:C02")
	await photo("trial")
	await press("primary")
	await frame(1.1)
	await frame(76.0)
	await frame()
	await photo("comparison")
	verify(g.sim.outcome=="win" and g.sim.tick==1130 and g.trial_outcome.alive==1 and not g.trial_base.win,"T15 reversal")
	await press("trial_back")
	verify(g.run.s==original and g.archive.restore()==original and g.sim.tick==667,"T15 no write")
	print("T15 loss 667 to win 1130, official fire ",g.run.s.fire)
	for i in 2:
		await press("primary")
		verify(g.run.s.phase=="prep" and g.run.find(1).cmd=="C00","official retry")
		await press("primary")
		await frame(1.1)
		await frame(76.0)
		await frame()
	await press("primary")
	verify(g.page=="lost","defeat summary")
	await photo("lost")
	await press("home")


# Supplemental interactions use prepared inventories and event fixtures.
# The three campaigns above build their inventories exclusively via the UI.
func transactions() -> void:
	for code in ["V03","V04","V05","V06"]:
		var j=g.run
		j.begin(8)
		j.s.act=2 if code in ["V03","V04"] else 3
		j.s.stage=2
		j.s.event=code
		j.s.fire=2
		j.s.bag=["I01","I02","I03","I04","I05","I07"]
		j.find(1).gear=["I08"]
		if code=="V04":
			for i in 8:
				j._add("U02")
		j._options()
		g.sync_state()
		await frame()
		await press("event")
		match code:
			"V03":
				await press("visit:cure")
				verify(j.s.gold==4 and j.s.fire==3,"UI cure")
			"V04":
				await press("commission:U01")
				await press("branch:A")
				verify(j.s.gold==5 and j.find(1).star==2 and j.bench().size()==8,"UI full reserve")
			"V05":
				await press("exchange_list")
				await press("equipment_page:1")
				await press("choose_item:5")
				await press("exchange:I19")
				verify(j.s.bag.has("I19") and not j.s.bag.has("I07"),"UI replacement")
			"V06":
				await press("beacon_list")
				await press("equipment_page:1")
				await press("beacon:6")
				await resume_at("forge")
				await press("recast:1")
				verify(j.s.gold==12 and j.find(1).gear!=["I08"],"UI reforge")
		verify(j.s.phase=="map" and j.s.stage==3 and g.archive.restore()==j.s,"UI event "+code)
		if failed:
			return

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p2-"
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/full-ui-%s"%OS.get_process_id())
	root.add_child(g)
	for i in 12:
		await frame(1.0/60)
	await photo("title")
	await trial()
	if not failed:
		await expedition(0,true)
	if not failed:
		await expedition(1,false)
	if not failed:
		await expedition(2,true)
	if not failed:
		await begin_full(8,0)
		var current: Dictionary=g.run.s.duplicate(true)
		await press("pause")
		await press("home")
		await press("book")
		verify(g.book.rows.size()==4,"three wins and one loss")
		await press("past:1")
		await press("past:0")
		await press("latest")
		await press("records")
		await press("playback:0")
		await press("review_back")
		await press("home")
		await press("continue")
		verify(g.run.s==current and g.archive.restore()==current,"new campaign protected while reviewing previous")
	if not failed:
		await transactions()
	verify(not g.last_error,"no save error")
	for path in [g.archive.path,g.archive.path+".bak",g.archive.path+".records",g.archive.path+".records.bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("FULL UI ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
