extends "res://tests/act_play.gd"

const Cases=preload("res://tests/p5_common.gd")
const Journey=preload("res://src/run/journey.gd")
const Advice=preload("res://src/run/advice.gd")
const Notes=preload("res://src/run/combat_notes.gd")
var bosses: Dictionary={}

func capture(j) -> void:
	if j.s.phase=="report" and j.s.node=="B":bosses[j.s.act]=j.s.duplicate(true)

func limits(older: bool,extra: bool) -> void:
	var p:=Cases.Bot.new()
	p.start(4,0,extra)
	var j:=p.j
	if older:
		j.s.rules=Journey.LEGACY
		j.s.content=Journey.legacy_id()
	var covered: Array=[]
	for n in 110:
		match j.s.phase:
			"map":verify(p.route(),"route")
			"cross":verify(j.cross(),"next")
			"reward":verify(j.claim(p.prize()),"reward")
			"prep":
				p.prepare()
				var id:=str(j.s.act)+"-"+str(j.s.node)
				var check:=id in ["2-N3","2-X","3-N1","3-N2A","3-N2B"]
				if check:
					covered.append(id)
					var cap: int=7 if j.s.act==2 else 8
					verify(j.cap()==cap and j.front().size()==cap and Journey.encounter_for(Journey.CAP_TRIAL,j.s.act,j.s.node)[3]==cap-1,"caps "+id)
					verify(g.archive.store(j.s) and g.archive.restore()==j.s,"restore prep "+id)
				verify(j.deploy_lock(),"lock")
				if check:verify(g.archive.store(j.s) and g.archive.restore()==j.s,"restore lock "+id)
				verify(j.settle(Cases.finish(j.s.locked_battle)),"report")
				if check:
					verify(g.archive.store(j.s),"saved")
					g.run.s=g.archive.restore()
					g.sync_state(false)
					g.start_review()
					g.seek_review(j.s.tick)
					verify(g.sim.outcome=="win" and g.sim.tick==j.s.tick,"review old")
					g.do_action("review_back")
					g.start_trial()
					verify(g.run.front().size()==j.cap(),"trial cap")
					g.end_trial()
					verify(j.s==g.archive.restore(),"no mutation")
			"report":verify(j.dismiss(),"dismiss")
			"won","lost":break
	verify(covered.size()==(4 if extra else 3),"all applicable nodes")
	print("CAP ",j.s.rules," ",covered)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p5/tactics-"
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/tactics-"+str(OS.get_process_id()))
	root.add_child(g)
	Cases.campaign(4,0,false,capture)
	await frame()
	for act in [1,2,3]:
		var original: Dictionary=bosses[act].duplicate(true)
		g.run.s=original.duplicate(true)
		g.sync_state(false)
		await frame()
		await press("notes")
		await photo("boss"+str(act))
		verify(g.notes.size()>0,"encounter review")
		if act==2:verify(Notes.windows(g.sim).filter(func(w):return w.revived).size()==3,"three missed windows")
		if act==3:
			var marks:=Notes.breaths(g.sim)
			verify(marks.size()>0 and marks[0].due==136,"lock vs actual")
		var tick: int=g.notes[0][0]
		await press("revisit:"+str(tick))
		verify(g.replay_only and g.sim.tick==tick,"event seek")
		await press("review_back")
		await press("trial")
		await press("tactics:0")
		await photo("plan"+str(act))
		await press("tactics:1")
		await press("close")
		var u: Dictionary=g.run.front()[0]
		g.run.order(u.id,"C01")
		g.build_prep(false)
		if act==3:
			var rows: Array=g.sim.hazards.target_rows(g.sim)
			for hero in g.sim.units:
				if not hero.enemy and not hero.derived and hero.pos.y in rows:
					g._focus(hero.id)
					break
			g.preview=true
			await photo("exits")
			g.preview=false
		await press("trial_back")
		await press("adjustments")
		verify(not g.changes.is_empty(),"trial changes visible")
		await press("close")
		verify(g.run.s==original,"trial read only")
	for old in [false,true]:
		for extra in [false,true]:limits(old,extra)
	print("P5 TACTICS ",checks," checks, ",failed," failures")
	await finish_checks()
