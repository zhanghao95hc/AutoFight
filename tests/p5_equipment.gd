extends SceneTree

# In the last camp compare legal alternatives on a single wearer. The other
# equipment slots stay empty. All branches consume the same camp opportunity.
const Cases=preload("res://tests/p5_common.gd")
var tested:={}
var output: FileAccess
var fights:=0

func measure(campaign) -> void:
	var state: Dictionary=campaign.s
	if state.phase!="map" or state.stage!=5 or state.act!=3:return
	var p:=Cases.Bot.new()
	var j:=p.j
	j.s=state
	var inventory:=j.equipment()
	for index in inventory.size():
		var src: Dictionary=inventory[index]
		var item: String=src.item
		if tested.has(item):continue
		var other: String=""
		for e in inventory:
			if e.item!=item:
				other=e.item
				break
		assert(other)
		var row:={"item":item,"seed":state.seed,"spare":other}
		var reference: Dictionary={}
		var recipient:=0
		for mode in ["empty","worn","swap","reforged"]:
			j.s=state.duplicate(true)
			assert(j.forge(index))
			row.new_item=j.s.forge[0]
			assert(j.recast(0 if mode=="reforged" else -1))
			assert(j.enter("B"))
			p.prepare()
			if not recipient:
				recipient=src.id if src.id and j.find(src.id).cell else j.front()[0].id
				row.wearer=j.find(recipient).code
				row.cell=j.find(recipient).cell
				row.gold=j.s.gold
			assert(j.find(recipient).cell and row.gold==j.s.gold)
			for u in j.s.army:
				while u.gear:assert(j.strip(u.id,0))
			if not reference:reference=j.battle_data()
			assert(reference==j.battle_data())
			var target: String={"empty":"","worn":item,"swap":other,"reforged":row.new_item}[mode]
			if target:assert(j.equip(recipient,j.s.bag.find(target)))
			assert(j.deploy_lock())
			var b=Cases.finish(j.s.locked_battle)
			fights+=1
			row[mode]={"won":b.outcome=="win","ticks":b.tick,"dead":b.units.filter(func(u):return not u.enemy and not u.derived and not u.hp).size()}
		tested[item]=true
		output.store_line(JSON.stringify(row))

func _init() -> void:
	output=FileAccess.open("res://qa-output/p5/equipment.jsonl",FileAccess.WRITE)
	for number in [1,2,3,4,6,12,13,15,17,21]:
		var state:=Cases.campaign(number,0,false,measure)
		assert(state and state.phase=="won")
		print("EQUIPMENT ",number," tested=",tested.size())
	output.close()
	var errors:=int(tested.size()!=20 or fights!=80)
	print("P5 EQUIPMENT items=",tested.size()," probes=",fights," failures=",errors)
	quit(errors)
