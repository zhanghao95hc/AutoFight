extends SceneTree

const Battle = preload("res://src/core/battle.gd")
const Grid = preload("res://src/core/grid.gd")
const Roster = preload("res://src/core/roster.gd")
const Clock = preload("res://src/core/clock.gd")

var failures := 0
var checked := 0

func require(ok: bool, msg: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL ",msg)

func fixture(entries: Array, board := "M01") -> Battle:
	var army := []
	for item in entries:
		army.append({"id":1+army.size(),"code":item[0],"cell":item[1]})
	return Battle.new({"map":board,"army":army})

func trace(b: Battle, key: String, at_tick: int, src := -1) -> Array:
	return b.events.filter(func(e): return e.key==key and e.tick==at_tick and (src<0 or e.src==src))

func check_board(b: Battle) -> void:
	var seen := {}
	for u in b.units:
		if u.hp<=0:
			continue
		var cells := [u.pos,u.dest] if u.act=="walk" else [u.pos]
		for p in cells:
			require(b.grid.valid(p) and not seen.has(p),"overlap/invalid cell at %d, %s"%[b.tick,p])
			seen[p] = u.id

func t01() -> void:
	var b := fixture([["U01","D6"],["U02","F6"],["U01","D5"],["U02","F5"],["E01","E4"]])
	b.step()
	require(b.unit(1).dest==Grid.cell("E5") and b.unit(2).blocked==4,"reservation tie")
	for i in 25:
		check_board(b)
		b.step()
	require(b.unit(2).pos!=Grid.cell("F6") or b.unit(2).act!="","loser replans")
	var crossing := fixture([["U02","D6"],["E01","E6"]])
	crossing.unit(1).act="walk"
	crossing.unit(1).dest=Grid.cell("E5")
	require(crossing._crosses_reserved_edge(Grid.cell("E6"),Grid.cell("D5")),"crossing diagonals")
	require(not crossing._crosses_reserved_edge(Grid.cell("E6"),Grid.cell("F5")),"independent diagonals")
	var g := Grid.new("M01")
	var wall := Grid.cell("E5")
	g.tiles[wall]="wall"
	require(not g.can_step(Grid.cell("D5"),Grid.cell("E4")),"no diagonal corner cutting")
	require(not g.sight(Grid.cell("D5"),Grid.cell("E4")),"no line through wall corner")
	var reroute := g.route(Grid.cell("D5"),Grid.cell("E4"),0,{})
	require(reroute.g==16 and reroute.path[0]==Grid.cell("D4"),"route past corner")
	g = Grid.new()
	require(g.cost(Grid.cell("E5"))==8 and g.cost(Grid.cell("D5"))==16,"bridge vs river")
	require(g.radius(Grid.cell("G8"),4)==5 and g.radius(Grid.cell("G8"),1)==1,"hill")
	var s := fixture([["U01","C6"],["E01","I1"]])
	s.unit(1).cmd="C01"
	require(s.unit(1).hidden,"meadow stealth")
	for i in 80:
		s.step()
	require(not s.unit(1).hidden,"meadow expires")
	print("T01   contest, path, LOS, hill, grass, bridge 8 / river 16")

func t02() -> void:
	var b := fixture([["U02","E5"],["E01","E4"]])
	var u := b.unit(1)
	var t := b.unit(2)
	u.atk = 100
	t.armor = 50
	t.grant("test",50,100)
	b._queue(u,t,150,"U02",20)
	b._apply()
	var hit: Dictionary = b.events.back()
	require(hit.amount==120 and hit.absorbed==50 and hit.lost==70 and t.shield()==0 and t.hp==610,"damage and shield")
	require(u.damage==70 and hit.before==680 and hit.after==610,"actual HP event")
	print("T02   damage=",hit.amount," shield=",hit.absorbed," hp loss=",hit.lost)

func t03() -> void:
	for cmd in ["C01","C05"]:
		var data := Roster.setup(3)
		data.army[0].cmd=cmd
		data.army[0].ward=3 if cmd=="C05" else 0
		var b := Battle.new(data)
		require(b.tick==59 and b.unit(3).shield()==81,"snapshot")
		b.step()
		require(b.unit(12).pos==Grid.cell("G7") and trace(b,"land",60).size()==1,"landing G7")
		require(trace(b,"guard",60).size()==int(cmd=="C05"),"guard timing")
		for i in 8:
			b.step()
		var shots := trace(b,"hit",68,12)
		if cmd=="C01":
			require(shots.size()==1 and shots[0].amount==184 and shots[0].absorbed==81,"stab event")
			require(b.unit(3).hp==437 and b.unit(3).shield()==0,"C01 outcome")
		else:
			require(shots.is_empty() and b.unit(12).stun==80 and trace(b,"cancel",68).size()==1,"interrupt")
			require(b.unit(3).hp==540 and b.unit(3).shield()==81,"C05 outcome")
		print("T03   ",cmd," landing=",Grid.label(b.unit(12).pos)," step=",b.tick," hp=",b.unit(3).hp," shield=",b.unit(3).shield())

func t04() -> void:
	var data := Roster.setup(1)
	data.army[0].cmd="C05"
	data.army[0].ward=3
	var ref := Battle.new(data)
	while ref.outcome=="":
		ref.step()
	for mode in 4:
		for rep in 10:
			var b := Battle.new(data)
			var clock := Clock.new()
			clock.speed=4.0 if mode==2 else 1.0
			var paused_once := false
			var frames := 0
			while b.outcome=="" and frames<10000:
				frames+=1
				if mode==0:
					b.step()
					continue
				if mode==3 and not paused_once and b.tick>=43:
					var before := b.tick
					clock.paused = true
					clock.advance(b,20.0)
					require(b.tick==before,"pause")
					clock.paused = false
					paused_once = true
				clock.advance(b,1.0/(47+rep))
			require(b.tick==ref.tick and b.outcome==ref.outcome and b.events==ref.events,"full event stream mode %d"%mode)
			for u in b.units:
				require(u.hp==ref.unit(u.id).hp and u.kills==ref.unit(u.id).kills,"final units")
	print("T04   4 modes x 10, reference ticks=",ref.tick," events=",ref.events.size()," result=",ref.outcome)

func t05() -> void:
	var b := fixture([["U01","A1"],["E01","B1"]])
	for u in b.units:
		u.hp=1
		b._start(u,"attack",3-u.id,1)
	b.step()
	require(b.outcome=="loss" and trace(b,"death",1).size()==2 and b.unit(2).kills==1 and b.unit(1).kills==1,"double KO")
	b = fixture([["U02","A8"],["E01","J1"]])
	for u in b.units:
		u.cmd = "C01"
	for i in 1510:
		b.step()
	require(trace(b,"alert",1100).size()==1 and trace(b,"alert",1200).size()==1,"ember warning")
	require(trace(b,"hit",1220).size()==2 and trace(b,"hit",1200).is_empty(),"first burn 61s")
	require(b.outcome=="loss" and b.tick==1500 and b.unit(1).hp==325 and b.unit(2).hp==275,"timeout")
	print("T05   simultaneous KO loss, first burn 1220, timeout ",b.tick)

func encounters() -> void:
	var skills := {}
	for n in 3:
		for mode in ["C00","C01","C05"]:
			var data := Roster.setup(n)
			data.army[0].cmd=mode
			data.army[0].ward=3 if mode=="C05" else 0
			var b := Battle.new(data)
			while b.outcome=="":
				b.step()
				check_board(b)
			for e in b.events:
				if e.key in ["shield","hit","land"]:
					skills[e.skill]=true
			print(Roster.SCENES[n].id," ",mode," ",b.outcome," ",b.tick, " hp ",b.units.slice(0,4).map(func(u): return u.hp))
	for skill in ["F01","U01","U02","U03","U04","E02","E03","E04","stab"]:
		require(skills.has(skill),"missing encounter coverage "+skill)

func _init() -> void:
	t01()
	t02()
	t03()
	t04()
	t05()
	encounters()
	print("Checks ",checked,", failures ",failures)
	quit(1 if failures else 0)
