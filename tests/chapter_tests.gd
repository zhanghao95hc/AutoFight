extends SceneTree

const Journey=preload("res://src/run/journey.gd")
const Archive=preload("res://src/run/archive.gd")
const Act=preload("res://src/core/act_battle.gd")
const DB=preload("res://src/core/chapter.gd")
const Grid=preload("res://src/core/grid.gd")
const GameClock=preload("res://src/core/clock.gd")
var checks:=0
var failures:=0
var archive:=Archive.new("user://tests/act1-core.save")

func check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func finish(b: Act) -> void:
	while b.outcome=="" and b.tick<1500:
		b.step()
		var reserved:=b.occupied()
		for u in b.units:
			if u.hp>0:
				check(reserved.get(u.pos)==u.id,"shared cell "+str(b.tick))
	check(b.outcome!="","termination")

func open_party(number:=17) -> Journey:
	var j:=Journey.new()
	j.begin(number,-1)
	check(j.enter("N1"),"first shop")
	check(j.buy(0) and j.buy(1) and j.merge(1,"A") and j.buy(2,"I7"),"purchase starter")
	return j

func reload_run(j: Journey) -> Journey:
	check(archive.store(j.s),"write checkpoint "+j.s.phase)
	var copy:=Journey.new()
	copy.s=archive.restore()
	check(j.s==copy.s,"restore "+j.s.phase)
	return copy

func test_opening() -> void:
	var j:=open_party()
	check(j.s.gold==1 and j.front().size()==4 and j.links()==["F01","J03"],"T06 formation")
	var alt:=Journey.new()
	alt.s=j.s.duplicate(true)
	alt.find(6).code="U03"
	check(alt.links()==["F01"],"T06 duplicate")
	j=reload_run(j)
	check(j.deploy_lock(),"lock")
	var b:=Act.new(j.s.locked_battle)
	for i in 57:
		b.step()
	j.s.tick=b.tick
	var restored:=reload_run(j)
	var resume:=Act.new(restored.s.locked_battle)
	while resume.tick<restored.s.tick:
		resume.step()
	check(resume.events==b.events and b.tick==57,"T08 checkpoint events")
	finish(resume)
	check(restored.settle(resume) and restored.s.gold==9 and restored.s.fire==3,"T06 income")
	j=reload_run(restored)
	check(not j.settle(resume) and j.dismiss(),"T08 no duplicate settlement")
	j=reload_run(j)
	var prize=j.s.candidates.N1[1]
	check(j.claim(1) and j.s.bag==[prize],"T08 reward")
	j=reload_run(j)
	check(not j.claim(1) and j.s.stage==1 and j.s.gold==9 and j.s.bag.size()==1,"T08 no duplicate")
	check(j.enter("N2A") and j.s.gold==9 and j.s.shop[0]=="U01","T06 second encounter")
	print("T06, T08   gold ",j.s.gold,", links ",j.links(),", checkpoints 5/5")
	check(archive.store(j.s),"backup generation")
	var file:=FileAccess.open(archive.path,FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	check(archive.restore().phase=="map" and not archive.message.is_empty(),"T08 invalid file fallback")

func test_retry() -> void:
	var j:=open_party()
	j.s.gold=21
	var offers=j.s.shop.duplicate()
	check(j.deploy_lock(),"T07 lock")
	var b:=Act.new(j.s.locked_battle)
	# A test-only defeat, then replay the identical encounter after a paid reroll.
	for u in b.units:
		if not u.enemy:
			u.hp=0
	b.step()
	check(b.outcome=="loss" and j.settle(b) and j.s.fire==2 and j.s.gold==21,"T07 deduct")
	j=reload_run(j)
	check(not j.settle(b) and j.dismiss() and j.s.shop==offers,"T07 retry")
	check(j.reroll() and j.s.gold==19 and j.deploy_lock(),"T07 roll again")
	b=Act.new(j.s.locked_battle)
	finish(b)
	check(j.settle(b) and b.outcome=="win","T07 victory")
	j=reload_run(j)
	check(j.s.gold==28 and j.s.fire==2 and not j.settle(b),"T07 no extra credit")
	print("T07   gold ",j.s.gold,", fire ",j.s.fire)

func test_statue() -> void:
	var j:=Journey.new()
	j.begin(87,-1)
	j.s.stage=6
	j._options()
	check(j.enter("B"),"boss")
	var b:=Act.new(j.battle_data())
	var boss:=b.unit(101)
	check(boss.enemy and b.boss_id==101 and boss.hp==4200,"B01 is hostile")
	var u:=b.unit(1)
	u.atk=132
	for i in 3:
		u.pos=Grid.cell(["E6","C3","E6"][i])
		if i==2:
			boss.hp=2100
			b._apply()
		b._queue(u,boss,100,"attack")
		b._apply()
		var result: int=b.events.back().get("amount",-1)
		check(result==[10,100,65][i],"T09 facing "+str(result))
		print("T09   ",Grid.label(u.pos)," damage ",result)
	for v in b.units:
		if not v.enemy:
			v.hp=9999
		v.atk=1
	while b.tick<110:
		b.step()
	check(b.events.any(func(e):return e.key=="warning" and e.tick==80),"B01 warning")

func play(seed_value: int, extra: bool) -> void:
	var j:=open_party(seed_value)
	for step in range(5 if extra else 4):
		var node: String=j.s.node
		if node=="N3":
			var i:=0
			for card in j.s.shop:
				if card in ["U07","U08","U06","U10"]:
					i=j.s.shop.find(card)
					break
			check(j.buy(i,"F7"),"fifth party member")
		if j.s.bag:
			j.equip(2 if j.find(3).gear.size() else 3,0)
		if node=="B":
			for u in j.front():
				j.order(u.id,"C04")
		check(j.deploy_lock(),"valid formation")
		var b:=Act.new(j.s.locked_battle)
		finish(b)
		if node=="B":
			check(b.unit(101).hp==0 and b.boss_total>=4200,"boss down")
		print(seed_value," ",node," ",b.outcome," ",b.tick," HP ",b.units.filter(func(u):return not u.enemy).map(func(u):return u.hp))
		if b.outcome!="win":
			check(false,"complete route "+node)
			return
		check(j.settle(b) and j.dismiss() and j.claim(0),"claim "+node)
		match node:
			"N1":
				check(j.enter("N2B" if extra else "N2A"),"choose fork")
			"N2A","N2B":
				check(j.visit("pass") and j.enter("N3"),"leave event")
			"N3":
				if extra:
					check(j.enter("X"),"optional encounter")
				else:
					check(j.visit("skip") and j.visit("pay") and j.enter("B"),"skip bounty")
			"X":
				check(j.visit("pay") and j.enter("B"),"camp")
	check(j.s.phase=="won","first act complete")

func test_roster() -> void:
	for code in DB.P1_POOL:
		for branch in ["A","B"]:
			var j:=open_party()
			j.find(2).code=code
			j.find(2).branch=branch
			j.find(2).gear=["I08","I16"]
			j.s.relics=["R02","R06","R13","R08","R18"]
			j.s.node="X"
			var b:=Act.new(j.battle_data())
			finish(b)
			check(b.events.any(func(e):return e.src==2 and e.key=="cast" and e.skill==code),"cast "+code+branch)
	print("18 branches on M04")

func test_decisions() -> void:
	var a:=open_party()
	check(a.order(1,"C06",3) and not a.order(3,"C06",1),"reject follow cycle")
	check(a.deploy(3,"") and a.s.broken==[1] and not a.deploy_lock(),"lost link requires consent")
	a=reload_run(a)
	check(a.order(1,"C00") and not a.s.broken and a.deploy(3,"B7"),"acknowledge")
	check(a.order(3,"C05",2) and not a.order(2,"C05",2),"guard and self guard")
	check(a.lock_shop(),"lock stock")
	var leftovers: Array=a.s.shop.duplicate()
	var fight:=Act.new(a.battle_data())
	check(a.deploy_lock(),"lock")
	finish(fight)
	check(a.settle(fight) and a.dismiss() and a.claim(0),"shop transfer")
	a.s.bounty="U04"
	check(a.enter("N2B") and a.s.shop==leftovers and not a.s.locked,"carry empty slots exactly once")
	var copy:=Journey.new()
	copy.s=a.s.duplicate(true)
	check(a.reroll() and copy.reroll() and copy.s.shop==a.s.shop and a.s.gold==7,"paid reroll deterministic")
	a.s.relics.append("R23")
	a.s.phase="map"
	a.s.stage=3
	a._options()
	check(a.enter("N3") and a.s.shop[0]=="U04" and a.s.free,"bounty survives lock")
	check(a.reroll() and a.s.gold==7 and a.deploy_lock(),"R23 first roll")
	check(a.settle(Act.new(a.s.locked_battle),true) and a.dismiss() and a.reroll() and a.s.gold==5,"no repeated discount")
	var j:=Journey.new()
	j.begin(11,-1)
	check(j.enter("N1"),"full bench")
	j.s.gold=45
	check(j.buy(0),"reserve shield")
	for i in 7:
		j._add("U06")
	check(not j.buy(1) and j.merge(1,"B",1) and j.s.gold==39 and j.bench().size()==7,"purchase and merge at limit")
	j.s.bag=["I04","I01","I08","I01"]
	check(j.equip(1,0) and j.equip(1,0) and not j.equip(1,1),"equipment slots")
	check(j.equip(1,0,1) and j.find(1).gear==["I04","I08"] and j.s.bag==["I01","I01"],"replace")
	check(j.sell(1) and j.s.gold==45 and j.s.bag.size()==4 and j.s.bounty=="","sell ascended")
	for id in range(3,j.s.next):
		j.sell(id)
	check(not j.sell(2),"keep last member")
	print("Shop, orders, merge, sale and equipment passed")

func test_visits() -> void:
	for key in ["V01","V02"]:
		for action in ["boat","crate"] if key=="V01" else ["trade","U01","U02"]:
			var j:=Journey.new()
			j.begin(6,-1)
			j.s.stage=2
			j.s.event=key
			j._options()
			j.s.bag=["I08"]
			if action=="trade":
				check(not j.visit("trade") and j.equip(2,0),"no overheal")
				j.s.fire=2
			check(j.visit(action) and j.s.stage==3 and not j.visit(action),key+" "+action)
			match action:
				"trade":check(j.s.fire==3 and not j.equipment(),"trade removes worn item")
				"boat":check(j.s.gold==14,"boat income")
				"crate":check(j.s.gold==7 and j.s.bag.size()==2,"crate income")
				_:check(j.bench().size()==1 and j.bench()[0].code==action,"volunteer")
	var j:=Journey.new()
	j.begin(88,-1)
	j.s.stage=2
	j.s.bag=["I06","I04"]
	check(j.equip(2,0) and j.equip(2,0) and j.forge(0),"forge")
	j=reload_run(j)
	var roll: Array=j.s.forge
	check(roll.size()==3 and not roll.has("I06") and not roll.has("I04"),"exclude both slots")
	check(j.recast(1) and j.find(2).gear[0]==roll[1] and j.s.stage==3,"reforge worn item")
	j.s.stage=5
	check(not j.visit("heal") and j.forge(1) and j.recast(-1) and j.find(2).gear[1]=="I04","camp keep")
	var k:=Journey.new()
	k.begin(20,-1)
	k.s.stage=5
	k.s.fire=2
	check(k.visit("heal") and k.s.stage==6 and k.s.fire==3,"heal at camp")
	print("V01, V02, forge and camp passed")

func test_battle_variants() -> void:
	var j:=open_party()
	j.s.node="X"
	j.s.relics=["R05","R02"]
	j.s.mirror=3
	var b:=Act.new(j.battle_data())
	check(b.unit(201).owner==3 and b.unit(201).is_copy and b.unit(201).cmd=="C00","marked lowest star")
	check(b.unit(3).max_hp==616 and b.unit(3).atk==105,"empty seat values")
	check(b.unit(101).max_hp==1733 and b.unit(101).atk==69,"elite bonus")
	check(b.grid.at(Grid.cell("C4"))=="barrel" and not b.grid.sight(Grid.cell("E3"),Grid.cell("E5")),"oil field")
	b._flames(b.unit(3),Grid.cell("C4"),100,"U07",true)
	b._apply()
	check(b.events.filter(func(e):return e.key=="blast").size()==2 and b.grid.valid(Grid.cell("D5")),"chain explosion")
	j.s.node="N2A"
	j.find(1).gear=["I16"]
	b=Act.new(j.battle_data())
	var u:=b.unit(1)
	u.hp=1
	u.shields.clear()
	u.stun=10
	b._queue(b.unit(101),u,100,"attack")
	b._apply()
	check(u.saved and u.hp==roundi(u.max_hp*0.25) and u.stun==0,"I16 protection")
	u.hp=1
	b._queue(b.unit(101),u,100,"attack")
	b._apply()
	check(u.hp==0,"I16 once")
	for cmd in DB.ORDERS:
		check(j.order(1,cmd,3),"bind "+cmd)
		var inputs:=j.battle_data()
		b=Act.new(inputs)
		while not b.outcome:
			b.step()
		var again:=Act.new(inputs)
		var clock:=GameClock.new()
		clock.speed=4.0
		while not again.outcome:
			clock.advance(again,0.047)
		check(b.events==again.events and b.tick==again.tick and b.outcome==again.outcome,"deterministic "+cmd)
	print("Equipment, oil barrels and all orders passed")

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	test_opening()
	test_retry()
	test_statue()
	play(17,false)
	play(73,true)
	test_roster()
	test_decisions()
	test_visits()
	test_battle_variants()
	print("Act checks ",checks,", failures ",failures)
	quit(1 if failures else 0)
