extends SceneTree

const J=preload("res://src/run/journey.gd")
const Battle=preload("res://src/core/act_battle.gd")
var errors:=0

func expect(ok: bool,why: String) -> void:
	if not ok:
		errors+=1
		printerr("FAIL ",why)

func execution(rules: String) -> void:
	var j:=J.new()
	j.begin(17,1)
	j.s.act=3
	j.s.stage=3
	j.s.rules=rules
	j.s.content=J.identity(rules)
	j._options()
	expect(j.enter("N3"),"N3")
	var source: Dictionary=j.s.army[0]
	source.code="U05"
	source.star=3
	source.branch="A"
	var b:=Battle.new(j.battle_data())
	var unit=b.unit(source.id)
	var enemy=b.units.filter(func(v):return v.code=="E11").front()
	var before: int=unit.hp
	# Only the execution part of U05, isolated from the regular skill hit.
	b._queue(unit,enemy,100,"execute")
	b._apply()
	var feedback:=b.events.filter(func(e):return e.key=="hit" and e.skill=="reflect")
	expect(b.events.any(func(e):return e.key=="hit" and e.skill=="execute" and e.lost>0),"execute")
	expect(feedback.size()==int(rules==J.RULES) and (unit.hp<before)==(rules==J.RULES),"E11 "+rules)
	print("REFLECT ",rules," hp lost=",before-unit.hp)

func _initialize() -> void:
	var ids:=[J.legacy_id(),J.prior_id(),J.content_id()]
	var expected:=[4209395623,2688260983,3931431094]
	var modified:="modified" in OS.get_cmdline_user_args()
	print("IDS ",ids)
	for i in 3:expect((ids[i]!=expected[i])==modified,"content "+str(i))
	if not modified:
		for rules in [J.LEGACY,J.PRIOR,J.RULES]:execution(rules)
	print("P6 IDENTITY ",errors," failures")
	quit(int(errors>0))
