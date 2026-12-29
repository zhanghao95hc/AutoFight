extends "res://tests/act_play.gd"
const Advice=preload("res://src/run/advice.gd")
const Cases=preload("res://tests/p5_common.gd")

func economics() -> void:
	# Boundary fixtures exercise UI logic with a fixed inventory, never persist a player slot.
	for c in 3:
		var j:=g.Journey.new()
		j.begin(17,c)
		verify(j.enter("N1"),"contract")
		var code: String=j.s.bounty
		for step in 2:
			var before:=j.s.duplicate(true)
			var label: Array=Advice.tutorial(j,step)
			verify(before==j.s and label[0] and label[1],"guide is read only")
		verify(j.s.shop[0]==code,"starter card")
		j.s.gold=3
		verify("1 份" in Advice.tutorial(j,1)[1],"only affordable quantity")
		verify(j.buy(0,"C8"),"reversed placement")
		verify(not Advice.tutorial(j,0)[0].begins_with("招募"),"zero funds")
		j.s.gold=12
		verify(j.lock_shop(),"lock")
		var stock: Array=j.s.shop.duplicate()
		verify(j.deploy_lock() and j.settle(Cases.finish(j.s.locked_battle)) and j.dismiss(),"first")
		if j.s.phase=="prep":
			verify(j.s.shop==stock and j.s.locked,"retry preserves lock")
		else:
			verify(j.claim(0) and j.enter("N2A") and j.s.shop==stock and not j.s.locked,"locked store carried")
	var j:=g.Journey.new()
	j.begin(17,0)
	j.enter("N1")
	verify(j.buy(0),"material")
	var material: int=j.bench()[0].id
	j.s.bag=["I01","I03"]
	verify(j.equip(material,0) and j.equip(1,0),"gear before merge")
	for i in 7:j._add("U02")
	var full:=j.s.duplicate(true)
	verify("直接合成" in Advice.shop(j,1)[1] and "腾位" in Advice.shop(j,2)[1] and full==j.s,"full preview")
	g.run.s=full.duplicate(true)
	g.sync_state(false)
	await frame()
	await press("buy:1")
	await photo("direct")
	await press("branch:A")
	verify(g.run.s.gold==4 and g.run.s.bag==["I01"] and g.run.find(1).gear==["I03"] and g.run.find(1).star==2,"direct gear return")
	var bid:=int(j.bench()[1].id)
	var spot: String=j.find(3).cell
	var desc:=Advice.placement(j,j.find(bid).code,spot,bid)
	var before:=j.links()
	verify(full==j.s and j.deploy(bid,spot) and Advice.links_change(before,j.links()) in desc,"swap costs")
	verify(j.merge(1,"B",1),"direct B")
	for i in 2:
		j._add("U01")
		j.s.army.back().star=2
		j.s.army.back().branch="A"
	verify(not j.merge(1,"A") and j.merge(1,"B") and j.find(1).star==3 and j.find(1).branch=="B","three stars use main branch")
	j.s.act=3
	j.s.node="B"
	verify(Advice.interest(j,40)==0 and "终战无利息" in Advice.cost(j,3),"last battle income")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p5/ui-"+str(root.size.x)+"-"
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/preview-"+str(OS.get_process_id()))
	root.add_child(g)
	await frame()
	await economics()
	for c in 3:
		g.company=c
		g.new_run(17)
		await frame()
		await press("enter:N1")
		var state:=g.run.s.duplicate(true)
		await press("map")
		for i in 20:
			await press("scout:"+str(i%7))
			if i==1:
				await press("scout:1:1")
				await photo("fork")
		await press("close")
		await press("close")
		verify(state==g.run.s and state==g.archive.restore(),"read-only preview")
		if not g.hud.buttons.has("intro_tip"):await press("drawer:hint")
		await press("intro_tip")
		verify(g.skip_tips,"skip")
		await press("intro_tip")
		verify(not g.skip_tips,"restore")
		if g.drawer:await press("drawer:hint")
		await press("roll")
		verify(not Advice.tutorial(g.run,0)[0].begins_with("招募"),"after reroll")
		g.run.s.gold=0
		verify(not Advice.tutorial(g.run,1)[0].begins_with("招募"),"no funds")
	g.company=0
	g.new_run(17)
	g.profile.prefs.font=130
	g.profile.prefs.scale=130
	await frame()
	await press("enter:N1")
	motion(g.hud.buttons["buy:0"].get_center())
	await photo("shop")
	await press("buy:1")
	await press("buy:0")
	await press("merge")
	await press("branch:A")
	verify(g.run.buy(2,"I7"),"form shooter bond")
	g.build_prep()
	verify(Advice.tutorial(g.run,1)[0]=="准备开战","no stale instruction")
	g.run.s.gold=12
	verify("1 → 0" in Advice.cost(g.run,3) and "1 → 1" in Advice.cost(g.run,2),"interest preview")
	await press("roll")
	verify(g.run.s.gold==10,"reroll cost")
	g.run.s.free=true
	await press("roll")
	verify(g.run.s.gold==10 and not g.run.s.free,"free roll")
	await press("primary")
	await frame(1.2)
	await frame(77)
	await press("primary")
	await press("claim:0")
	var fork:=g.run.s.duplicate(true)
	await press("scout:1:0")
	await photo("rewards")
	await press("scout:1:1")
	await press("close")
	verify(g.run.s==fork,"unchanged offers")
	await press("enter:N2B")
	var ref:=g.Journey.new()
	ref.s=fork
	ref.enter("N2B")
	verify(g.run.s==ref.s,"same store and hazards")
	var end:=Cases.campaign(4,0,false)
	g.run.s=end
	g.sync_state(false)
	g.profile.prefs.colors=true
	g.profile.prefs.numbers=false
	await photo("final")
	g.start_review(11)
	g.seek_review(105)
	await photo("danger")
	print("P5 UI ",checks," checks, ",failed," failures")
	await finish_checks()
