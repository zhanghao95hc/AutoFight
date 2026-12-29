extends SceneTree

# Optional, local GDD 18.2 observation session. Normal launches never load this.
const Game=preload("res://src/expedition.gd")
const Archive=preload("res://src/run/archive.gd")
var game: Game
var log_file: FileAccess
var current: Dictionary={}
var times: Dictionary={}
var previous:=""
var previous_ms:=0
var run_id:=""
var rounds:=0
var selecting:=false
var selection_start:=0
var testing:=false
var breakdown: Dictionary={}
var segment:=""
var last_node:=""
var last_overlay:=""
var peeks:=0
var counts: Dictionary={}
var previous_phase:=""
var old_lock:=false
var last_bounty:=""

func _initialize() -> void:
	call_deferred("boot")

func boot() -> void:
	testing="--self-test" in OS.get_cmdline_user_args()
	var key:="%d-%d"%[int(Time.get_unix_time_from_system()*1000),OS.get_process_id()]
	var name:=("probe-" if testing else "playtest-")+key
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	log_file=FileAccess.open("res://qa-output/"+name+".jsonl",FileAccess.WRITE)
	if not log_file:
		printerr("Cannot create playtest log")
		quit(1)
		return
	game=Game.new()
	game.archive=Archive.new("user://tests/"+name)
	root.add_child(game)
	print("Local observation ",log_file.get_path())
	if testing:
		game.auto_run=false
		await self_test()
	else:
		process_frame.connect(observe)

func record(event: String) -> void:
	var line:=current.duplicate()
	line.event=event
	line.version=ProjectSettings.get_setting("application/config/version")
	line.segments_ms=breakdown.duplicate()
	line.station=last_node
	line.scout_visits=peeks
	line.interactions=counts.duplicate()
	line.session_ms=times.play+times.pause+times.review+times.trial
	line.pause_ms=times.pause
	line.review_ms=times.review
	line.trial_ms=times.trial
	line.title_ms=times.title
	log_file.store_line(JSON.stringify(line))
	log_file.flush()

func observe() -> void:
	observe_at(Time.get_ticks_msec())

func observe_at(now: int) -> void:
	if previous:times[previous]+=now-previous_ms
	if previous=="play" and segment:breakdown[segment]+=now-previous_ms
	previous_ms=now
	if game.leaving:
		if run_id:record("exit")
		run_id=""
		previous=""
		return
	if game.page=="contract":
		if not selecting:
			selecting=true
			if run_id:record("return_to_menu")
			previous="title" if run_id else ""
			# Contract choice is part of first deployment, even before the run exists.
			selection_start=now
		return
	if game.page in ["title","drill"]:
		if run_id and previous!="title":record("home")
		previous="title" if run_id else ""
		selecting=false
		return
	var s: Dictionary=game.run.s
	if not s.get("full",false):return
	if s.run_id!=run_id:
		if s.phase in ["won","lost"]:return
		run_id=s.run_id
		rounds+=1
		current={"attempt":rounds,"seed":s.seed,"contract":s.contract,"first_start_ms":null,
			"early_build":null,"losses":0}
		peeks=0
		counts={"lock":0,"bounty_change":0,"forge":0,"open_forge":0,"preview":0,"event":0,"visit_event":0}
		previous_phase=""
		last_bounty=s.bounty
		old_lock=false
		last_overlay=""
		last_node=""
		breakdown={"contract":now-selection_start if selecting else 0,"prep":0,"combat":0,"report":0,"route":0,"event":0,"transition":0,"reward":0,"other":0}
		times={"play":now-selection_start if selecting else 0,"title":0,"review":0,"trial":0,"pause":0}
		record("start")
	selecting=false
	if game.replay_only:
		previous="review"
	elif game.official:
		previous="trial"
	elif game.overlay=="pause" or (game.phase=="battle" and game.clock.paused):
		previous="pause"
	else:
		previous="play"
	if game.official or game.replay_only:return
	segment={"map":"route","prep":"prep","report":"report","combat":"combat","reward":"reward","forge":"reward"}.get(s.phase,"other")
	if game.page=="beacon" or s.phase=="cross":segment="transition"
	elif s.phase=="map" and s.stage==2:segment="event"
	if s.locked and not old_lock:counts.lock+=1
	if s.bounty and s.bounty!=last_bounty:counts.bounty_change+=1
	old_lock=s.locked
	last_bounty=s.bounty
	if game.overlay!=last_overlay:
		match game.overlay:
			"scout":peeks+=1
			"tactics":counts.preview+=1
			"forge_list","beacon_list":counts.open_forge+=1
	var here: String="event" if segment=="event" else s.phase
	if previous_phase!=here:
		if s.phase=="forge":counts.forge+=1
		if segment=="event":counts.visit_event+=1
		if previous_phase=="event" and s.phase!="forge":counts.event+=1
	previous_phase=here
	last_overlay=game.overlay
	last_node=str(s.act)+"-"+str(s.node)
	if s.phase=="combat":
		if current.first_start_ms==null:
			current.first_start_ms=times.play+times.pause+times.review+times.trial
			record("first_battle")
		if s.act==1 and s.node=="B" and current.early_build==null:
			current.early_build=game.run.front().any(func(u):return u.star>=2) and not game.run.links().is_empty()
			record("first_boss")
	if s.phase=="report" and not s.last.win:
		var count: int=s.history.filter(func(e):return not e.win).size()
		if count>current.losses:
			current.losses=count
			record("loss")
	if game.page in ["won","lost"]:
		record(s.phase)
		run_id=""
		previous=""

# Feed a controlled wall clock through real game transitions, never a participant file.
func self_test() -> void:
	await process_frame
	var ok:=game.resume_data.is_empty()
	game.do_action("begin")
	observe_at(1000)
	game.new_run(17)
	observe_at(3500)
	game.do_action("enter:N1")
	game.do_action("lock")
	observe_at(7000)
	game.do_action("scout:1:0")
	observe_at(8000)
	game.do_action("close")
	game.fight()
	observe_at(9000)
	ok=ok and current.first_start_ms==8000 and counts.lock==1 and peeks==1
	game.advance(1.1)
	game.clock.paused=true
	observe_at(10000)
	game.clock.paused=false
	observe_at(13000)
	game.advance(76.0)
	observe_at(14000)
	game.start_review()
	observe_at(15000)
	game.do_action("review_back")
	observe_at(19000)
	game.start_trial()
	observe_at(20000)
	game.end_trial()
	observe_at(22000)
	game.home()
	observe_at(23000)
	game.resume_game()
	observe_at(29000)
	record("test")
	ok=ok and rounds==1 and times=={"play":13000,"title":6000,"review":4000,"trial":2000,"pause":3000}
	var total:=0
	for value in breakdown.values():total+=value
	ok=ok and total==times.play
	print("CLOCK ",times," segments=",breakdown," passed=",ok)
	var path:=game.archive.path
	for suffix in ["",".bak",".atlas",".atlas.bak",".options",".options.bak"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	game.queue_free()
	await create_timer(.2).timeout
	quit(0 if ok else 1)
