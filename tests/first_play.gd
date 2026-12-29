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
	game.fight()
	observe_at(9000)
	ok=ok and current.first_start_ms==8000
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
	print("CLOCK ",times," passed=",ok)
	var path:=game.archive.path
	for suffix in ["",".bak",".atlas",".atlas.bak",".options",".options.bak"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	game.queue_free()
	await create_timer(.2).timeout
	quit(0 if ok else 1)
