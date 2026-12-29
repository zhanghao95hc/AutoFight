extends Node

const Battle = preload("res://src/core/battle.gd")
const Clock = preload("res://src/core/clock.gd")
const Grid = preload("res://src/core/grid.gd")
const Roster = preload("res://src/core/roster.gd")
const Table = preload("res://src/art/table.gd")
const Interface = preload("res://src/ui/interface.gd")
const SPEEDS = [0.5,1.0,2.0,4.0]
const BOARD := Rect2(0,80,1226,734)

var table := Table.new()
var hud := Interface.new()
var sim: Battle
var clock := Clock.new()
var scenario := 1
var config: Dictionary
var selected := 1
var preview := false
var show_all := false
var phase := "ready"
var intro := 0.0
var choosing := false
var overlay := ""
var scroll := 0
var filter := 0
var cursor := Vector2(-50,-50)
var hover_cell := Grid.NONE
var drag_id := 0
var press_id := 0
var press_point := Vector2.ZERO
var panning := false
var notice := ""
var notice_sec := 0.0
var checkpoint := false
var comparison := {}
var plans := {}
var last_command := ""
var sim_time := 0.0
var auto_run := true

func _ready() -> void:
	get_window().min_size=Vector2i(960,540)
	add_child(table)
	hud.game=self
	add_child(hud)
	load_stage(1)

func load_stage(index: int) -> void:
	scenario = index
	selected = 1
	config = Roster.setup(index)
	table.reset_camera()
	preview=false
	comparison.clear()
	clock.speed=0.5 if index==3 else 1.0
	prepare()

func prepare() -> void:
	phase="ready"
	press_id=0
	drag_id=0
	choosing=false
	checkpoint=false
	clock.paused=false
	clock.fraction=0
	notice_sec=0
	scroll=0
	sim = Battle.new(config)
	table.attach(sim)
	sim_time=sim.tick
	plans.clear()
	if not sim.drill:
		var taken := sim.occupied()
		for u in sim.units:
			plans[u.id]=sim.plan(u,taken)
	refresh_hover()
	hud.queue_redraw()

func toast(msg: String) -> void:
	notice=msg
	notice_sec=2.4

func command(cmd: String, ward := 0) -> void:
	if sim.drill and phase=="ready":
		selected=1
	if phase!="ready" or not sim.alive(selected) or sim.unit(selected).enemy:
		return
	if sim.drill and (selected!=1 or cmd=="C00"):
		return
	if cmd=="C05":
		if sim.drill:
			ward=3
		elif not ward:
			choosing=true
			return
		if ward==selected or not sim.alive(ward) or sim.unit(ward).enemy:
			toast("请选择另一名己方团员")
			return
	for spec in config.army:
		if spec.id==selected:
			spec.cmd=cmd
			spec.ward=ward if cmd=="C05" else 0
	prepare()

func deploy(id: int, cell: Vector2i) -> void:
	if phase!="ready" or sim.drill or sim.unit(id).enemy:
		return
	if not sim.grid.valid(cell) or cell.y<5:
		toast("己方只能部署在第 6 至 8 行")
		return
	var old := Grid.label(sim.unit(id).pos)
	var new_cell := Grid.label(cell)
	if old==new_cell:
		return
	for spec in config.army:
		if spec.id==id:
			spec.cell=new_cell
		elif spec.cell==new_cell:
			spec.cell=old
	prepare()

func fight() -> void:
	if phase!="ready":
		return
	if choosing:
		toast("先指定护卫对象，或右键取消")
		return
	press_id=0
	drag_id=0
	notice_sec=0
	phase="intro"
	intro=1.0
	preview=false
	last_command=sim.unit(1).cmd if sim.unit(1) else "C00"
	clock.paused=false

func resume_battle() -> void:
	checkpoint=false
	clock.paused=false

func primary() -> void:
	match phase:
		"ready":
			fight()
		"intro":
			intro=0.0
		"battle":
			if clock.paused:
				resume_battle()
			else:
				clock.paused=true
		"done":
			prepare()

func open_panel(name: String) -> void:
	drag_id=0
	press_id=0
	panning=false
	overlay=name
	filter=0
	scroll=0

func do_action(action: String) -> void:
	var args:=action.split(":")
	var arg:=args[1] if args.size()>1 else ""
	match args[0]:
		"close": open_panel("")
		"help","log": open_panel(action)
		"filter":
			filter=int(arg)
			scroll=0
		"scroll": scroll=clampi(scroll+int(arg),0,hud.max_scroll)
		"speed": clock.speed=SPEEDS[int(arg)]
		"primary": primary()
		"compare":
			selected=1
			prepare()
			command("C05" if last_command=="C01" else "C01")
			fight()
		"back": prepare()
		"reset":
			config=Roster.setup(scenario)
			selected=1
			prepare()
		"stage":
			if phase in ["ready","done"]:
				load_stage(int(arg))
			else:
				toast("先返回布阵，再切换战场")
		"select":
			selected=int(arg)
			choosing=false
		"cmd":
			if choosing and arg=="C05":
				choosing=false
			else:
				command(arg)
		"ward": command("C05",int(arg))
		"preview": preview=not preview
		"camera": table.reset_camera()
		"turn":
			table.rotation_index=(table.rotation_index+int(arg)+4)%4
			table.align_camera()
		"zoom":
			table.zoom=clampf(table.zoom+float(arg),0.76,1.5)
			table.align_camera()
	refresh_hover()

func refresh_hover() -> void:
	if BOARD.has_point(cursor) and overlay=="":
		hover_cell=table.cell_at(cursor)
	else:
		hover_cell=Grid.NONE

func _key(e: InputEventKey) -> void:
	if e.keycode==KEY_TAB:
		show_all=e.pressed
	if not e.pressed or e.echo:
		return
	if e.keycode==KEY_ESCAPE:
		if overlay!="":
			open_panel("")
		elif choosing or press_id or preview:
			choosing=false
			drag_id=0
			press_id=0
			preview=false
		elif phase=="battle":
			primary()
		else:
			open_panel("help")
		return
	if overlay!="":
		if overlay=="log" and e.keycode in [KEY_UP,KEY_DOWN]:
			do_action("scroll:1" if e.keycode==KEY_UP else "scroll:-1")
		return
	match e.keycode:
		KEY_SPACE:
			if phase=="ready":
				preview=not preview
			else:
				primary()
		KEY_ENTER,KEY_KP_ENTER: primary()
		KEY_1,KEY_2,KEY_3,KEY_4: do_action("speed:"+str(e.keycode-KEY_1))
		KEY_R: do_action("camera")
		KEY_Q: do_action("turn:-1")
		KEY_E: do_action("turn:1")
		KEY_L: open_panel("log")
		KEY_F1: open_panel("help")
		KEY_F11:
			var window := get_window()
			window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_key(event)
		return
	if not event is InputEventMouse:
		return
	cursor=event.position
	refresh_hover()
	if event is InputEventMouseMotion:
		if press_id and cursor.distance_to(press_point)>7.0:
			drag_id=press_id
		if panning:
			table.pan=(table.pan+event.relative).clamp(Vector2(-320,-235),Vector2(320,235))
			table.align_camera()
			refresh_hover()
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		open_panel("")
		choosing=false
		preview=false
	elif event.button_index==MOUSE_BUTTON_MIDDLE:
		panning=event.pressed and BOARD.has_point(cursor) and overlay==""
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
		var up: bool=event.button_index==MOUSE_BUTTON_WHEEL_UP
		if overlay=="log":
			do_action("scroll:3" if up else "scroll:-3")
		elif overlay=="" and BOARD.has_point(cursor):
			do_action("zoom:0.08" if up else "zoom:-0.08")
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var hit: String=hud.action_at(cursor)
			if hit!="":
				do_action(hit)
			elif overlay=="" and BOARD.has_point(cursor):
				var id := table.pick(cursor,choosing)
				if choosing:
					command("C05",id)
				elif id:
					selected=id
					if phase=="ready" and not sim.drill and not sim.unit(id).enemy:
						press_point=cursor
						press_id=id
				elif phase=="ready" and hover_cell!=Grid.NONE and not sim.unit(selected).enemy:
					deploy(selected,hover_cell)
		else:
			if drag_id:
				deploy(drag_id,hover_cell)
			drag_id=0
			press_id=0
	hud.queue_redraw()

func _process(delta: float) -> void:
	if auto_run:
		advance(delta)

func advance(delta: float) -> void:
	var freeze := overlay!="" or clock.paused
	if not freeze:
		notice_sec=maxf(0,notice_sec-delta)
		if phase=="intro":
			intro=maxf(0,intro-delta)
			if intro<=0:
				phase="battle"
		elif phase=="battle":
			var stop_at := 68 if sim.drill and sim.tick<68 else 1500
			clock.advance(sim,delta,stop_at)
			if sim.drill and sim.tick==68 and stop_at==68:
				clock.paused=true
				checkpoint=true
				comparison[last_command] = [sim.unit(3).hp,sim.unit(3).shield()]
				selected=3
			if sim.outcome!="":
				phase="done"
	sim_time=sim.tick+clock.fraction
	if phase=="done" and not freeze:
		sim_time=sim.tick+minf(15.0,table.lift+delta*20.0)
		table.lift=sim_time-sim.tick
	elif phase=="done":
		sim_time=sim.tick+table.lift
	else:
		table.lift=0
	var flight := (1.0-intro) if sim.drill and phase=="intro" else -1.0
	table.update_pose(0.0 if freeze else delta,sim_time,phase!="ready",selected,drag_id,hover_cell,flight)
	hud.queue_redraw()
