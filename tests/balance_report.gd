extends SceneTree

# Aggregate the two matching seed_batch runs. The default step is a single
# file per ruleset. Pass 30 for six shards of 30 routes each.
const Journey=preload("res://src/run/journey.gd")
const BUILDS=[["U02B","U04B","R10"],["U11A","U12B","R01"],["U01A","U10B","R13"]]
var failed:=false

func check(ok: bool,message: String) -> void:
	if not ok:
		if not failed:printerr("FAIL ",message)
		failed=true

func median(values: Array) -> float:
	values.sort()
	var middle:=floori(values.size()/2.0)
	return (values[middle]+values[values.size()-1-middle])/40.0

func report(prefix: String,stride: int) -> Dictionary:
	var rows: Array=[]
	for start in range(0,180,stride):
		var path:="res://qa-output/%s-%03d.jsonl"%[prefix,start]
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f:
			check(false,"missing "+path)
			return {}
		while not f.eof_reached():
			var line:=f.get_line().strip_edges()
			if not line:continue
			var r=JSON.parse_string(line)
			if not r is Dictionary:
				check(false,"malformed "+path)
				return {}
			rows.append(r)
	if rows.size()!=180:
		check(false,"expected 180 routes")
		return {}
	var fingerprint:=Journey.legacy_id() if prefix=="legacy" else Journey.content_id()
	var stats:={"content":fingerprint,"runs":rows.size(),"won":0,"early":0,"gaps":0,"unaffordable":0,"retries":0,"boss_retries":0,
		"timeouts":0,"battles":0,"defeats":[],"builds":[0,0,0],"groups":{},"contracts":[0,0,0]}
	var seconds:={"ordinary":[],"1-B":[],"2-B":[],"3-B":[]}
	var total:=[[],[]]
	for i in rows.size():
		var row: Dictionary=rows[i]
		check(row.seed==1+floori(i/6.0) and row.contract==floori(i/2.0)%3 and row.extra==(i%2==1),"route identity")
		check(row.get("content")==fingerprint,"stale campaign data")
		check(row.rules==(Journey.LEGACY if prefix=="legacy" else Journey.RULES),"wrong ruleset")
		check(row.result in ["won","lost"],"missing result")
		var ticks:=0
		var wins:=0
		for b in row.battles:
			check(b.tick>0 and b.tick<=1500 and not b.chain_limit and b.fire>=0 and b.fire<=3 and b.fire==int(b.fire),"battle termination")
			check(b.result in ["win","loss"] and b.fire_before-b.fire==int(b.result=="loss"),"fire accounting")
			var boss: bool=b.node.ends_with("-B")
			seconds[b.node if boss else "ordinary"].append(b.tick)
			stats.battles+=1
			stats.timeouts+=int(b.tick==1500)
			stats.retries+=int(b.attempt>1)
			stats.boss_retries+=int(boss and b.attempt>1)
			stats.gaps+=int(b.gaps>0)
			stats.unaffordable+=int(b.unaffordable)
			wins+=int(b.result=="win")
			ticks+=int(b.tick)
		stats.early+=int(row.get("early",false))
		if row.result=="lost":
			check(row.battles.back().fire==0,"unexplained loss")
			stats.defeats.append([row.seed,row.contract,row.extra,row.battles.back().node])
			continue
		check(wins==(15 if row.extra else 12),"incomplete campaign")
		stats.won+=1
		stats.contracts[int(row.contract)]+=1
		total[int(row.extra)].append(ticks)
		var build: Array=row.relics.duplicate()
		for u in row.team:
			if u.cell:build.append(u.code+u.branch)
		for idx in BUILDS.size():
			if BUILDS[idx].all(func(code):return code in build):stats.builds[idx]+=1
	for key in seconds:
		var list: Array=seconds[key]
		if not list:
			check(false,"missing group "+key)
			continue
		var lo:=300 if key=="ordinary" else 700
		var hi:=700 if key=="ordinary" else 1300
		var short_count:=list.filter(func(t):return t<lo).size()
		var long_count:=list.filter(func(t):return t>hi).size()
		stats.groups[key]={"n":list.size(),"median":median(list),"min":list.min()/20.0,"max":list.max()/20.0,
			"short":short_count,"within":list.size()-short_count-long_count,"long":long_count,
			"ember":list.filter(func(t):return t>=1200).size()}
		if prefix!="legacy":
			check(stats.groups[key].median*20>=lo and stats.groups[key].median*20<=hi,"median "+key)
	if total[0] and total[1]:stats.combat_seconds=[median(total[0]),median(total[1])]
	check(stats.builds.min()>0,"missing a build")
	return stats

func _init() -> void:
	var args:=OS.get_cmdline_user_args()
	var stride:=clampi(int(args[0]),1,180) if args else 180
	var result:={"legacy":report("legacy",stride),"current":report("p4-seeds",stride)}
	if not failed:
		var f:=FileAccess.open("res://qa-output/balance-report.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(result,"  "))
		f.close()
		print(JSON.stringify(result))
		print("BALANCE verified both 180-route matrices")
	quit(1 if failed else 0)
