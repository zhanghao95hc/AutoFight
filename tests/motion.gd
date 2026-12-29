extends "res://tests/act_play.gd"

# Let the normal process loop drive the clock and the audio mixer throughout.
const MAPS=[[1,1,"N2B",80],[1,1,"N2A",40],[2,6,"B",80],[1,4,"X",40],[3,6,"B",100]]
var captured:=AudioEffectCapture.new()
var frames:=0
var steps:=0

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	g=Game.new()
	g.archive=Archive.new("user://tests/p3-time-%s-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(g)
	captured.buffer_length=1.0
	AudioServer.add_bus_effect(0,captured)
	await create_timer(.65).timeout
	for spec in MAPS:
		await observe(spec)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	print("MOTION frames ",frames," moving samples ",steps," checks ",checks," failures ",failed)
	await finish_checks()

func observe(spec: Array) -> void:
	var j=g.run
	j.begin(55)
	j.s.act=spec[0]
	j._region()
	j.s.stage=spec[1]
	j._options()
	j.enter(spec[2])
	for hero in j.s.army:
		hero.star=2
		hero.branch="A"
	g.sync_state(false)
	var scene: String=g.sim.grid.map_id
	await create_timer(.9).timeout
	verify(is_zero_approx(g.table.reveal),"settled camera "+scene)
	var point: Vector2=g.hud.buttons.primary.get_center()
	motion(point)
	mouse(point,true)
	mouse(point,false)
	var mark: int=spec[3]
	var shots: Array=[]
	var next: Array=[8,mark,mark+10,mark+20,mark+36]
	var deadline:=Time.get_ticks_msec()+15000
	var heard:=g.mixer.heard
	var peak:=0.
	var previous:=0
	var bad:=0
	while g.sim.tick<mark+39 and Time.get_ticks_msec()<deadline:
		await RenderingServer.frame_post_draw
		frames+=1
		if g.clock.paused and g.phase=="battle":g.resume_battle()
		if g.phase=="done":break
		if g.mixer.heard>heard:
			verify(g.mixer.last_tick>=previous and g.mixer.last_tick<=g.sim.tick,"current sound "+scene)
			heard=g.mixer.heard
		previous=g.sim.tick
		for u in g.sim.units:
			if not u.hp:continue
			var actor=g.table.pieces[u.id]
			if u.act=="walk":
				var ratio:=clampf((g.sim_time-u.start)/maxf(1,u.due-u.start),0.,1.)
				var base:=g.table.pos(u.pos).lerp(g.table.pos(u.dest),ratio)
				if absf(actor.position.x-base.x)>.002 or absf(actor.position.z-base.z)>.002 or actor.position.y<base.y-.001 or actor.position.y>base.y+.051:bad+=1
				steps+=1
			elif u.act!="leap" and actor.position.distance_to(g.table.pos(u.pos))>.002:bad+=1
		if next and g.sim.tick>=next[0]:
			if next[0]==mark:verify(g.warning_active,"onscreen alert "+scene)
			next.pop_front()
			shots.append(root.get_texture().get_image())
		var available:=captured.get_frames_available()
		if available>0:
			var samples:=captured.get_buffer(available)
			for i in range(0,samples.size(),16):peak=maxf(peak,samples[i].length())
	verify(bad==0,"off board "+scene)
	verify(shots.size()==5 and peak>.0001,scene+" timed samples")
	print("SEQUENCE ",scene," frames ",shots.size()," peak ",peak," misplaced ",bad," at ",g.sim.tick)
	for i in shots.size():
		shots[i].save_png("res://qa-output/p3-motion-%s-%d.png"%[scene,i])
	g.home()
	await RenderingServer.frame_post_draw
