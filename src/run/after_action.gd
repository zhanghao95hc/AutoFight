extends RefCounted
const Grid=preload("res://src/core/grid.gd")

# Every observation carries a real event tick. Do not infer a hypothetical miss
# from a high-ground start, or credit the last attacker for environmental damage.
static func inspect(b) -> Dictionary:
	var report:={"kill":"","kill_tick":-1,"position":"","at":-1,"lost":-1,"cause":"","facts":[]}
	var opening: Dictionary={}
	var high: Dictionary={}
	var ranged:=0
	var reflect:=0
	var first_long:=-1
	var first_return:=-1
	var first_barrel:=-1
	var barrel_hits:=0
	var rescue: Array=[]
	var silence:=-1
	var first_fallen:=-1
	for e in b.events:
		var src=b.unit(e.src) if e.src else null
		var dst=b.unit(e.dst) if e.dst else null
		if e.key=="guard" and src and dst and not rescue:
			rescue=[e.tick,src.title+"拦截"+dst.title]
		if e.key=="death" and dst:
			if dst.enemy and not dst.derived and report.kill_tick<0:
				report.kill_tick=e.tick
				report.kill="%.2f 秒  "%(e.tick*.05)+(src.title+"击倒" if src and not src.enemy else "首个敌军阵亡  ")+dst.title
			elif not dst.enemy and not dst.derived and report.lost<0:
				report.lost=e.tick
				report.cause=(src.title if src else "环境伤害")+" → "+e.msg
			elif not dst.enemy and dst.derived and first_fallen<0:first_fallen=e.tick
		if e.key=="hit" and dst:
			if e.skill=="barrel" and e.lost:
				if first_barrel<0:first_barrel=e.tick
				barrel_hits+=1
			if src and not src.enemy and dst.enemy and e.lost:
				if e.skill=="reflect":
					reflect+=e.lost
					if first_return<0:first_return=e.tick
				if e.get("from",Grid.NONE)!=Grid.NONE and e.has("to") and Grid.dist(e.from,e.to)>=4:
					ranged+=e.lost
					if first_long<0:first_long=e.tick
				if e.skill=="attack" and not src.derived and e.get("from",Grid.NONE)!=Grid.NONE:
					if not opening:opening=e
					if not high and b.grid.at(e.from)=="hill" and src.reach>=3:high=e
		if src and src.code=="E06" and e.key=="cast" and silence<0:silence=e.tick
	var shot:=high if high else opening
	if shot:
		report.at=shot.tick
		report.position="%.2f 秒，%s从 %s%s 普攻%s，实扣 %d 生命。"%[shot.tick*.05,b.unit(shot.src).title,Grid.label(shot.from)," 高地" if high else "",b.unit(shot.dst).title,shot.lost]
	if high and high.has("to") and Grid.dist(high.from,high.to)>b.unit(high.src).reach:
		report.position="%.2f 秒，%s从 %s 高地命中 %s，距离超过基础射程。"%[high.tick*.05,b.unit(high.src).title,Grid.label(high.from),Grid.label(high.to)]
	if rescue:report.facts.append(rescue)
	if reflect:report.facts.append([first_return,"反伤实扣 %d 点生命"%reflect])
	if ranged:report.facts.append([first_long,"至少四格命中实扣 %d 点生命"%ranged])
	if first_fallen>=0 and b.contract_count:report.facts.append([first_fallen,"衍生物阵亡，本场亡者契约转化 %d 次"%b.contract_count])
	if first_barrel>=0:report.facts.append([first_barrel,"油桶爆炸造成 %d 次有效伤害"%barrel_hits])
	if silence>=0:report.facts.append([silence,"缄默修士开始施法，检查友军间距"])
	if report.kill_tick>=0:report.facts.append([report.kill_tick,report.kill])
	return report
