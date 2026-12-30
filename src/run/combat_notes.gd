extends RefCounted
const Grid=preload("res://src/core/grid.gd")

static func windows(b) -> Array:
	var entries: Array=[]
	for start in b.events:
		if not start.has("stop_hp") or start.stop_hp<=0:continue
		var stats:={"at":start.tick,"peer":start.peer,"hp":start.stop_hp,"shield":start.stop_shield,"damage":0,"west":0,"east":0,"walk":0,"delay":-1,"revived":false,"revival_hp":0}
		var active:=false
		for e in b.events:
			if is_same(start,e):
				active=true
				continue
			if not active or e.tick>start.tick+100:continue
			if e.get("revived",false) and e.src==start.src:
				stats.revived=true
				stats.revival_hp=e.get("restored",roundi(b.unit(start.src).max_hp*.35))
			if e.key=="hit" and e.dst==start.peer:
				stats.damage+=e.lost
				if e.get("from",Grid.NONE).x<5:stats.west+=e.lost
				else:stats.east+=e.lost
				if stats.delay<0 and e.lost>0:stats.delay=e.tick-start.tick
			if e.key=="move" and not b.unit(e.src).enemy and not b.unit(e.src).derived:
				stats.walk+=mini(start.tick+100,e.until)-e.tick
		entries.append(stats)
	return entries

static func breaths(b) -> Array:
	var result: Array=[]
	for warning in b.hazards.sprays:
		var r: Dictionary=warning.duplicate(true)
		r.merge({"hit":0,"pet":0,"absorb":0,"lost":0,"walk":0,"reasons":[],"steps":[]})
		for e in b.events:
			if e.tick<r.start or e.tick>(r.due if r.due else b.tick):continue
			if e.key=="move" and e.src in r.exposed:
				r.walk+=mini(e.until,r.due if r.due else b.tick)-e.tick
				r.steps.append([e.src,Grid.label(e.to),e.tick,e.until])
			if e.skill!="breath" or not e.dst:continue
			if e.key=="alert" and not b.unit(e.dst).derived:r.reasons.append(e.msg)
			if e.key!="hit":continue
			if b.unit(e.dst).derived:r.pet+=1
			else:
				r.hit+=1
				r.absorb+=e.absorbed
				r.lost+=e.lost
		result.append(r)
	return result

static func lines(b) -> Array:
	var rows: Array=[]
	if b.boss_id:
		var cell: Vector2i=b.front_cells.find_key(b.front_cells.values().max()) if b.front_cells else Grid.NONE
		var worst: String="损失最多 "+Grid.label(cell) if cell!=Grid.NONE else "未损失正面伤害"
		var t:=-1
		for e in b.events:
			if e.key=="hit" and e.dst==b.boss_id and e.get("from",Grid.NONE).y in range(3) and e.src and not b.unit(e.src).derived:
				t=e.tick
				break
		rows.append([maxi(0,t-30),"正面抵消 %d   ·   %s   ·   "%[b.front_loss,worst]+("首次侧击 %.2f 秒"%(t*.05) if t>=0 else "未从侧后方命中"),
			"前排留住随从，给一名输出手下突袭，或让射手靠近 D3、G3。"])
	for w in windows(b):
		var title: String="追击%s   ·   剩 %d 生命 + %d 盾   ·   "%[b.unit(w.peer).title,w.hp,w.shield]+("复苏 +%d"%w.revival_hp if w.revived else "双停钟" if b.outcome=="win" else "战斗结束")
		var detail: String="实扣 %d（西 %d / 东 %d）   ·   "%[w.damage,w.west,w.east]+("首次伤害 +%.2f 秒"%(w.delay*.05) if w.delay>=0 else "无伤害")+"   ·   移动 %.2f 人秒"%(w.walk*.05)
		rows.append([w.at,title,detail])
	for r in breaths(b):
		var title: String="锁行 %s   ·   预警覆盖 %d 人   ·   "%["、".join(r.rows.map(func(y):return str(y+1))),r.exposed.size()]
		if not r.due:
			rows.append([r.start,title+"战斗已结束，未喷吐","预警未计入实际命中。"])
			continue
		title+="撤出 %d   ·   命中 %d 人和 %d 衍生物"%[r.safe.size(),r.hit,r.pet]
		var detail: String="移动 %.2f 人秒   ·   盾吸收 %d   ·   损血 %d"%[r.walk*.05,r.absorb,r.lost]
		if r.reasons:detail+="   /   "+r.reasons[0]
		elif r.shared:detail+="   /   预警时可能争用 "+ "、".join(r.shared.slice(0,3))
		rows.append([r.start,title,detail])
	return rows
