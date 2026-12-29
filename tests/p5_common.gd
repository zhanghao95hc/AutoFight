extends RefCounted
const Bot=preload("res://tests/route_strategy.gd")
const Act=preload("res://src/core/act_battle.gd")

static func finish(cfg: Dictionary):
	var b:=Act.new(cfg)
	while b.tick<1500 and not b.outcome:b.step()
	assert(b.outcome and not b.broken_chain)
	return b

static func campaign(number: int,company: int,extra: bool,observe:=Callable()) -> Dictionary:
	var p:=Bot.new()
	p.start(number,company,extra)
	var j=p.j
	for i in 160:
		if observe.is_valid():observe.call(j)
		match j.s.phase:
			"map":assert(p.route())
			"cross":assert(j.cross())
			"reward":assert(j.claim(p.prize()))
			"prep":
				p.prepare()
				assert(j.deploy_lock())
				if observe.is_valid():observe.call(j)
				assert(j.settle(finish(j.s.locked_battle)))
			"report":assert(j.dismiss())
			"won","lost":return j.s
			_:break
	return {}

static func timeout_input() -> Dictionary:
	var state:=campaign(7,2,true)
	for e in state.history:
		if e.node=="B" and e.act==1:
			var data: Dictionary=e.input.duplicate(true)
			for spec in data.army:
				if spec.code.begins_with("U"):spec.cmd="C00"
			return data
	return {}
