extends SceneTree

const J=preload("res://src/run/journey.gd")
const DB=preload("res://src/core/chapter.gd")
const A=preload("res://src/core/act_battle.gd")
const Grid=preload("res://src/core/grid.gd")
const Archive=preload("res://src/run/archive.gd")
var checks:=0
var errors:=0

func check(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		if errors<15:
			printerr("FAIL ",msg)
		errors+=1

func setup(act:=1,stage:=0) -> J:
	var j:=J.new()
	j.begin(17)
	j.s.act=act
	j.s.stage=stage
	j._options()
	if stage!=2:
		check(j.enter(J.MARCH[stage][0]),"setup")
	return j

func stars() -> void:
	for code in DB.POOL:
		for branch in ["A","B"]:
			var j:=setup()
			j.s.army.clear()
			j._add(code)
			j._add(code,"C6")
			j._add(code)
			var id: int=j.s.army[1].id
			for i in 3:
				var u: Dictionary=j.s.army[i]
				u.star=2
				u.branch=branch if i==1 else ("B" if branch=="A" else "A")
				u.gear=["I%02d"%(2*i+1),"I%02d"%(2*i+2)]
			check(not j.merge(id,"B" if branch=="A" else "A"),"T10 no branch switch")
			check(j.merge(id,branch),"T10 promotion")
			var keep:=j.find(id)
			check(keep.star==3 and keep.branch==branch and keep.gear==["I03","I04"] and keep.cell=="C6","T10 keeper")
			j.s.bag.sort()
			check(j.s.bag==["I01","I02","I05","I06"] and j.s.army.size()==1,"T10 materials")
			var b:=A.new(j.battle_data())
			while not b.outcome:
				b.step()
			check(not b.broken_chain and b.unit(id).star==3,"T10 combat "+code+branch)
	print("T10 all 24 branch combinations")

func lethal(b,attacker,victim) -> void:
	b._queue(attacker,victim,99999,"attack")
	b._apply()

func chains() -> void:
	var j:=setup()
	j.s.relics=["R01","R03"]
	j.find(1).code="U11"
	var b:=A.new(j.battle_data())
	b._spawn(b.unit(1),"S02",b.unit(1).pos)
	var bone=b.units.back()
	check(bone.code=="S02","T11 initial bone")
	lethal(b,b.unit(101),bone)
	var skeleton=b.units.back()
	check(skeleton.code=="S04" and b.altar==1 and skeleton.pos==bone.pos,"T11 conversion")
	var total:=b.units.size()
	lethal(b,b.unit(101),skeleton)
	check(b.units.size()==total and b.altar==2 and b.contract_count==1,"T11 terminated")
	for i in 9:
		b._spawn(b.unit(1),"S04",Vector2i(i,7))
	check(b.units.size()==total+8 and "衍生物上限" in b.events.back().msg,"T11 cap")
	b=A.new(j.battle_data())
	for d in Grid.DIRS:
		b.grid.tiles[b.unit(1).pos+d]="wall"
	b._spawn(b.unit(1),"S02",b.unit(1).pos)
	check("无可用空位" in b.events.back().msg,"T11 no slot")
	j=setup()
	j.s.relics=["R07","R17"]
	b=A.new(j.battle_data())
	var target=b.unit(1)
	var original_shield: int=target.shield()
	target.hp-=100
	var enemy=b.unit(101)
	enemy.pos=target.pos+Vector2i.UP
	enemy.resist=0
	var old: int=enemy.hp
	b._heal(b.unit(2),target,300)
	b._apply()
	check(target.hp==target.max_hp and target.shield()-original_shield==120 and b.unit(2).healed==100 and old-enemy.hp==60,"T11 heal split %d %d"%[target.shield(),old-enemy.hp])
	j.s.relics=["R11"]
	j.find(2).gear=["I16"]
	b=A.new(j.battle_data())
	lethal(b,b.unit(101),b.unit(2))
	check(b.unit(2).saved and b.unit(2).hp>0 and not b.coffin,"T11 wick")
	lethal(b,b.unit(101),b.unit(2))
	check(b.coffin and b.unit(2).hp==1 and b.unit(2).death<0 and b.unit(2).shield()>0,"T11 coffin")
	j.s.relics=["R04"]
	j.find(2).cell="D6"
	j.find(1).cell="E7"
	b=A.new(j.battle_data())
	b.unit(1).pos=Grid.cell("B5")
	b.unit(2).pos=Grid.cell("A5")
	b.unit(101).pos=Grid.cell("E7")
	b.tick=200
	b._rewind()
	check(Grid.label(b.unit(2).pos)=="D6" and b.unit(1).pos!=b.unit(2).pos and Grid.dist(b.unit(1).pos,b.unit(1).anchor)==1,"T11 reserve valid anchors")
	print("T11 reactions, cap, healing, lethal and rewind")

func bells() -> void:
	for legacy in [true,false]:
		for late in [false,true]:
			bell_boundary(late,legacy)
	for rules in ["journey-0.3","journey-0.5","journey-0.7"]:
		var input:=setup(2,6).battle_data()
		input.rules=rules
		if rules=="journey-0.3":input.erase("tuning")
		var b:=A.new(input)
		for i in 4:
			var who=b.hazards.bells[i%2]
			b.tick=200+110*i
			lethal(b,b.unit(1),who)
			b._finish()
			check(b.hazards.revivals==i,"T12 stop is not revival")
			b.tick+=100
			b._finish()
			var want:=1260 if rules=="journey-0.3" else 2535 if rules=="journey-0.7" and i>=2 else 5915
			check(who.hp==want and b.hazards.revivals==i+1,"T12 %s recovery #%d"%[rules,i+1])
		check(A.new(input).hazards.revivals==0,"T12 counter resets")
	print("T12 inclusive 300, late 301, shared recovery and resets across three versions")

func bell_boundary(late: bool,legacy: bool) -> void:
	var data:=setup(2,6).battle_data()
	if legacy:
		data.erase("tuning")
	var b:=A.new(data)
	var west=b.hazards.bells[0]
	var east=b.hazards.bells[1]
	b.tick=200
	lethal(b,b.unit(1),west)
	b._finish()
	check(west.stopped==300 and not b.outcome and b.occupied().has(west.pos),"T12 stop")
	b.tick=300
	if late:
		b._finish()
		check(west.hp==(1260 if legacy else 5915) and not west.stopped,"T12 revival")
		b.tick+=1
	lethal(b,b.unit(1),east)
	b._finish()
	check(not b.outcome and b.hazards.closest_miss==1 if late else b.outcome=="win","T12 boundary")

func breath() -> void:
	for test in ["free","blocked","root","rage","two"]:
		var b:=A.new(setup(3,6).battle_data())
		var h=b.hazards
		var unit=b.unit(1)
		var dragon=h.dragon
		if test=="rage":
			dragon.hp=6000
			b._finish()
		b.tick=100
		h.schedule(b,dragon)
		check(h.breath_rows[0]==5 and h.breath_due==136 and h.breath_rows.size()==(2 if test=="rage" else 1),"T13 lock")
		b.unit(2).pos=Grid.cell("F8")
		b.unit(3).pos=Grid.cell("G8")
		var old: int=unit.hp
		if test=="root":
			unit.root_until=140
		if test=="two":
			# Occupied adjacent exits permit an initial horizontal step only.
			var taken:=b.occupied()
			for col in [3,4,5]:
				for row in [4,6]:
					taken[Vector2i(col,row)]=91
			var first: Vector2i=h.avoid(b,unit,taken)
			check(first.y==5 and Grid.dist(first,unit.pos)==1,"T13 first escape step")
			unit.pos=first
			var last: Vector2i=h.avoid(b,unit,taken)
			check(last.y!=5 and Grid.dist(last,unit.pos)==1,"T13 second escape step")
		if test=="blocked":
			for dir in Grid.DIRS:
				b.grid.tiles[unit.pos+dir]="wall"
		for i in 35:
			b.step()
		check(h.breath_rows[0]==5,"T13 no retarget")
		b.step()
		if test in ["root","blocked"]:
			var cause: String="被定身" if test=="root" else "无空格"
			check(unit.hp<old and b.events.any(func(e):return e.dst==1 and cause in e.msg),"T13 "+cause)
		else:
			check(unit.pos.y!=5 and b.events.any(func(e):return e.key=="avoid" and e.src==1),"T13 escaped "+test)
		check(not h.breath_rows and not h.breath_due,"T13 consumed")
	print("T13 fixed row, escape, no opening, immobilize and rage")

# Isolate the economy from battle power. Camp heals a spent fire, no gold is
# chosen and purchases drain the purse before lock so interest is always zero.
func route(extra: bool) -> void:
	var j:=J.new()
	j.begin(17)
	var earned: int=j.s.gold
	var count:=0
	for act in range(1,4):
		var keys:=["N1","N2B" if extra else "N2A","N3","B"]
		if extra:
			keys.insert(3,"X")
		for node in keys:
			if node=="N3":
				check(j.visit("pass"),"T14 event")
			if node=="B":
				if not extra:
					check(j.visit("skip"),"T14 skip")
				j.s.fire-=1
				check(j.visit("heal"),"T14 camp")
			check(j.enter(node),"T14 enter")
			while j.s.gold>=10:
				if not j.reroll():
					check(false,"T14 spend")
					return
			check(j.deploy_lock() and j.s.income==0,"T14 lock")
			var b:=A.new(j.s.locked_battle)
			b.outcome="win"
			var balance: int=j.s.gold
			check(j.settle(b) and not j.settle(b),"T14 unique settlement")
			earned+=j.s.gold-balance
			count+=1
			check(j.dismiss(),"T14 dismiss")
			if act==3 and node=="B":
				check(j.s.phase=="won" and balance==j.s.gold and not j.claim(0),"T14 no final loot")
			else:
				check(j.claim(1 if j.s.candidates[node][0]=="R23" else 0),"T14 reward")
		if act<3:
			check(j.cross(),"T14 region")
	print("T14 battles ",count," gear ",j.s.bag.size()," relics ",j.s.relics.size()," gross ",earned)
	check(count==(15 if extra else 12) and earned==(127 if extra else 106) and j.s.bag.size()==6 and j.s.relics.size()==(8 if extra else 5),"T14 totals")

func offers() -> void:
	var j:=setup(2,2)
	j.s.event="V03"
	j.s.fire=2
	var base:=j.s.duplicate(true)
	check(j.visit("cure") and j.s.fire==3 and j.s.gold==4,"V03 cure")
	j.s=base
	check(j.visit("kit") and "I11" in j.s.bag and j.s.gold==7,"V03 kit")
	j=setup(2,2)
	j.s.event="V04"
	base=j.s.duplicate(true)
	check(j.visit("sacrifice") and j.s.fire==2 and j.s.gold==22,"V04 sacrifice")
	j.s=base
	for i in 8:
		j._add("U02")
	check(not j.event_contract("U01") and j.event_contract("U01","B") and j.find(1).star==2 and j.bench().size()==8 and j.s.gold==5,"V04 direct")
	j=setup(3,2)
	j.s.event="V05"
	j.find(1).gear=["I01"]
	base=j.s.duplicate(true)
	check(j.event_exchange(0,"I19") and j.s.bag==["I19"] and not j.find(1).gear,"V05 replacement")
	j.s=base
	check(j.visit("scrap") and j.s.gold==15,"V05 scrap")
	j=setup(3,2)
	j.s.event="V06"
	j.find(1).gear=["I02"]
	j.s.fire=2
	base=j.s.duplicate(true)
	check(j.visit("beacon",0) and j.recast(0) and j.s.gold==12 and j.find(1).gear[0]!="I02","V06 forge")
	j.s=base
	check(j.event_contract("U03") and j.copies("U03").size()==2 and j.s.gold==2 and j.s.fire==3,"V06 contract")


func coverage() -> void:
	var seen: Dictionary={}
	for n in range(1,31):
		for team in 3:
			var j:=J.new()
			j.begin(n,team)
			for region in range(1,4):
				j.s.act=region
				j._region()
				seen[j.s.event]=true
				for stage in [0,1,3,4,6]:
					j.s.stage=stage
					j._options()
					for node in J.MARCH[stage]:
						for offer in j.s.candidates[node]:
							seen[offer]=true
						j.s.node=node
						j._stock(true)
						for code in j.s.shop:
							seen[code]=true
						var data:=j.battle_data()
						seen[data.map]=true
						var grid:=Grid.new(data.map,data.flipped)
						var cells: Array=[]
						for u in data.army:
							check(u.code in DB.Roster.STATS and grid.valid(Grid.cell(u.cell)) and u.cell not in cells,"setup "+u.code+" "+u.cell)
							cells.append(u.cell)
							if u.code.begins_with("E") or u.code.begins_with("B"):
								seen[u.code]=true
						if node=="N3":
							seen["variant-%d-%s"%[region,data.flipped]]=true
	for group in [["U",12],["E",15],["V",6],["B",3],["M",5],["I",20],["R",25]]:
		for n in range(1,group[1]+1):
			var id: String=group[0]+"%02d"%n
			check(seen.has(id),"unreachable "+id)
	for region in range(1,4):
		for flipped in [true,false]:
			check(seen.has("variant-%d-%s"%[region,flipped]),"mirrored encounter")
	check(seen.has("B02E") and DB.LINKS.size()==11,"content")
	for key in DB.LINKS:
		var pair: Array=DB.LINKS[key][1]
		check(key in DB.links([{"code":pair[0],"cell":"A7"},{"code":pair[1],"cell":"A6"}]),"bond "+key)
	print("Coverage 12 classes, 11 bonds, 15 enemies, 4 boss units, 5 maps, 6 events, 20 items, 25 relics")

func ability(code: String,branch: String="A") -> A:
	var j:=setup()
	j.find(1).code=code
	j.find(1).branch=branch
	j.find(1).star=3
	return A.new(j.battle_data())

func release(b: A,target:=101) -> void:
	var caster=b.unit(1)
	caster.act=caster.code
	caster.target=target
	b._release(caster)

func skills() -> void:
	var b:=ability("U10")
	var caster=b.unit(1)
	caster.hp-=500
	var old: int=caster.hp
	b.unit(101).pos=Grid.cell("D5")
	b.unit(102).pos=Grid.cell("F5")
	release(b)
	b._apply()
	check(caster.hp==old+roundi(caster.max_hp*0.12) and caster.mp==0,"U10 health per hit")
	b=ability("U06")
	caster=b.unit(1)
	caster.hp-=400
	release(b,1)
	b._apply()
	caster.hp-=300
	old=caster.hp
	b.tick=20
	b._refresh()
	b._apply()
	check(caster.hp-old==roundi(caster.atk*0.6),"U06 healing pulse")
	b=ability("U11","B")
	caster=b.unit(1)
	caster.hp-=300
	old=caster.hp
	b._spawn(caster,"S01",caster.pos)
	var deer=b.units.back()
	var target=b.unit(101)
	target.resist=0
	target.armor=100
	var before: int=target.hp
	release(b)
	b._apply()
	check(before-target.hp==roundi(caster.atk*1.2),"U11 magic")
	var bone=b.units.back()
	check(bone.wrath==100 and not deer.wrath,"U11 only bones")
	lethal(b,target,deer)
	check(caster.hp==old,"U11B unrelated death")
	lethal(b,target,bone)
	check(caster.hp>old,"U11B own bone")
	b=ability("U12","B")
	target=b.unit(101)
	target.max_hp=5000
	target.hp=2500
	target.armor=0
	release(b)
	b._apply()
	check(2500-target.hp==roundi(b.unit(1).atk*2.8),"U12 missing health")
	b=ability("U02")
	caster=b.unit(1)
	b.relics=["R25"]
	b.unit(101).pos=Grid.cell("D5")
	b.unit(102).pos=Grid.cell("E5")
	b.unit(103).pos=Grid.cell("F5")
	var power: int=caster.atk
	var cooldown:=b._period(caster)
	release(b)
	b._apply()
	check(caster.atk==roundi(power*1.35) and b._period(caster)==cooldown and caster.mp==15,"R25 power")
	b.tick=80
	b._refresh()
	check(caster.atk==power,"R25 expires")

func archives() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var store:=Archive.new("user://tests/full-store-%s"%OS.get_process_id())
	var j:=setup()
	j.s.fire=1
	check(j.deploy_lock(),"lock")
	var snapshot:=j.s.duplicate(true)
	var b:=A.new(j.s.locked_battle)
	check(store.store(j.s) and j.settle(b,true) and j.dismiss() and store.store(j.s),"loss saved")
	for i in 21:
		j.s.run_id="test-%d"%i
		check(store.remember(j.s) and store.remember(j.s),"idempotent book")
	var records:=store.book()
	check(records.rows.size()==20 and records.rows[0].id=="test-20" and records.rows[-1].id=="test-1","latest twenty")
	for suffix in ["",".records"]:
		var f:=FileAccess.open(store.path+suffix,FileAccess.WRITE)
		f.store_string("partial")
		f.close()
	check(store.restore()==snapshot and store.message!="","campaign backup")
	check(store.book().rows[0].id=="test-19","book backup")
	for suffix in ["",".bak",".records",".records.bak"]:
		DirAccess.remove_absolute(store.path+suffix)
	print("Archive 21 completions, duplicate reports, truncated slot and book restored")

func _init() -> void:
	archives()
	coverage()
	skills()
	stars()
	chains()
	bells()
	breath()
	route(false)
	route(true)
	offers()
	print("Full checks ",checks,", failures ",errors)
	quit(1 if errors else 0)
