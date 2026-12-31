extends "res://src/main.gd"

const Act=preload("res://src/core/act_battle.gd")
const Journey=preload("res://src/run/journey.gd")
const Archive=preload("res://src/run/archive.gd")
const DB=preload("res://src/core/chapter.gd")
const Voices=preload("res://src/run/voices.gd")
const ActPanel=preload("res://src/ui/campaign.gd")

var run:=Journey.new()
var archive:=Archive.new()
var lease:=preload("res://src/run/session_lock.gd").new()
var campaign_slot: Archive
var practice:=preload("res://src/run/practice.gd").new("memory://practice")
var resume_practice:=false
var page:="title"
var resume_data: Dictionary={}
var seed_text:=""
var inspect_id:=1
var link_mode:=""
var pending:={}
var market_slot:=-1
var troop_slot:=0
var gear_idx:=-1
var drag_trade:=false
var persistence:=preload("res://src/run/persistence.gd").new()
var saved_at:=0
var last_error:=""
var skip_tips:=false
var replay_only:=false
var review_loss:=0
var carry_slot:=-1
var company:=-1
var profile:=preload("res://src/run/profile.gd").new()
var tab_index:=0
var atlas_index:=0
var bind_key:=-1
var modal_return:=""
var report_side:=0
var report_id:=0
var guide_step:=0
var recap: Dictionary={}
var recap_id:=""
var primary_focused:=false

func evidence() -> Dictionary:
	var id: String=run.s.token+"-"+str(sim.get_instance_id())
	if recap_id!=id:
		recap=preload("res://src/run/after_action.gd").inspect(sim)
		recap_id=id
	return recap
var scout_station:=0
var scout_branch:=0
var scout_return:=""
var savings_shown:=false
var details_open:=true
var pinned_id:=0
var slow_active:=false
var preferred_speed:=1.0
var mixer:=preload("res://src/art/mix.gd").new()
var warning_active:=false
var leaving:=false
var visited: Dictionary={}
var drawer:=""
var official: Journey
var review_entry: Dictionary={}
var review_number:=0
var tape:=preload("res://src/run/review_tape.gd").new()
var trial_base: Dictionary={}
var notes: Array=[]
var changes: Array=[]
var trial_token:=""
var note_page:=0
var tactic_view:=0
var trial_outcome: Dictionary={}
var dragging_time:=false
var page_offset:=0
var book: Dictionary={}
var book_index:=0
var relic_index:=0
var finale: Node3D

func _ready() -> void:
	if not OS.is_debug_build() and not lease.acquire(OS.get_user_data_dir()):
		printerr("Storage is in use or not writable")
		OS.alert("本次测试进度正被使用或目录不可写。请先关闭其他游戏窗口，并确认有写入权限。","余烬远征")
		set_process(false)
		set_process_input(false)
		get_tree().quit(2)
		return
	get_window().min_size=Vector2i(960,540)
	get_tree().auto_accept_quit=false
	campaign_slot=archive
	profile.bind(archive)
	var previous:=archive.restore()
	if not archive.protected_slot:persistence.recover_extras(archive,profile,previous)
	last_error=persistence.warning
	skip_tips=not profile.prefs.tips
	add_child(mixer)
	mixer.setup(profile.prefs)
	table.in_campaign=true
	add_child(table)
	apply_quality()
	hud.free()
	hud=ActPanel.new()
	hud.game=self
	add_child(hud)
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout)
	_layout()
	home()

func apply_quality() -> void:
	var low: bool=profile.prefs.low
	table.sun.shadow_enabled=not low
	table.low_detail=low
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X

func resize_window(target: Vector2i) -> void:
	var win:=get_window()
	var area:=DisplayServer.screen_get_usable_rect(win.current_screen)
	var maximum:=area.size-Vector2i(16,48)
	if target.x>maximum.x or target.y>maximum.y:
		profile.warning="窗口超出可用桌面。请选小一档或使用全屏。"
		return
	profile.warning=""
	win.mode=Window.MODE_WINDOWED
	win.size=target
	win.position=area.position+(area.size-target)/2

func _layout() -> void:
	table.margin=(get_viewport().get_visible_rect().size-Vector2(1600,900))*.5
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud.position=table.margin
	hud.size=Vector2(1600,900)
	hud.vignette.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud.vignette.position=-table.margin
	hud.vignette.size=get_viewport().get_visible_rect().size
	table.align_camera()

func _exit_tree() -> void:
	tape.cancel()
	lease.release()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="field" and phase=="battle" and auto_run:
		clock.paused=true
		save_leave()

func shutdown() -> void:
	if leaving or not save_leave():return
	leaving=true
	set_process_input(false)
	auto_run=false
	mixer.queue_free()
	await get_tree().create_timer(.15).timeout
	get_tree().quit()

func save_leave() -> bool:
	if persistence.pending:
		persistence.panel="options"
		hud.queue_redraw()
		return false
	if page=="field" and not replay_only and not official and run.s.get("phase")=="combat":
		run.s.tick=sim.tick
		save_run()
	return persistence.pending.is_empty()

func save_run() -> void:
	if official or replay_only or persistence.pending:return
	if archive==practice:
		if practice.store(run.s):saved_at=run.s.tick
		else:last_error="演练进度无效"
		return
	if not persistence.commit(archive,profile,run.s):
		clear_pick()
		hud.queue_redraw()
		return
	saved_at=run.s.tick
	last_error=persistence.warning

func save_action(action: String) -> void:
	match action:
		"save_again":
			if persistence.commit(archive,profile,run.s):
				saved_at=run.s.tick
				last_error=persistence.warning
		"save_stay":persistence.panel="stay"
		"save_options","save_cancel":persistence.panel="options"
		"save_discard":persistence.panel="confirm"
		"save_confirm":
			if persistence.panel!="confirm":return
			persistence.pending={}
			if page=="beacon" and is_instance_valid(finale):
				finale.queue_free()
				finale=null
			# Never call save_leave on the discarded combat snapshot.
			page="title"
			home()
	hud.queue_redraw()

func clear_pick() -> void:
	primary_focused=false
	dragging_time=false
	tape.cursor=-1
	market_slot=-1
	carry_slot=-1
	troop_slot=0
	drag_trade=false
	press_id=0
	drag_id=0
	panning=false

func clear_ui() -> void:
	table.reviewing=false
	modal_return=""
	bind_key=-1
	pinned_id=0
	drawer=""
	details_open=true
	if slow_active:
		clock.speed=preferred_speed
		slow_active=false
	clear_pick()
	checkpoint=false
	overlay=""
	choosing=false
	link_mode=""
	pending={}
	notice_sec=0.0
	filter=0
	scroll=0
	show_all=false
	preview=false
	gear_idx=-1

func home() -> void:
	if official:
		run=official
		official=null
	if not save_leave():return
	clear_ui()
	replay_only=false
	tape.clear()
	page="title"
	archive=campaign_slot
	resume_data=archive.restore()
	resume_practice=not resume_data and not practice.saved.is_empty()
	if resume_practice:resume_data=practice.restore()
	persistence.last=persistence.location(resume_data)
	book=archive.book()
	phase="ready"
	clock.paused=false
	sim=Battle.new(Roster.setup(1))
	selected=1
	table.framing="title"
	table.reset_camera()
	table.attach(sim)
	hud.queue_redraw()

func new_run(number: int) -> void:
	archive=practice if company<0 else campaign_slot
	run.begin(number,company)
	skip_tips=not profile.prefs.tips
	guide_step=0
	savings_shown=false
	visited.clear()
	selected=1
	inspect_id=1
	clock.speed=1.0
	sync_state()

func resume_game() -> void:
	archive=practice if resume_practice else campaign_slot
	run.s=resume_data.duplicate(true)
	saved_at=run.s.tick
	if archive!=practice:profile.note(run.s)
	sync_state(false)

func sync_state(save:=true) -> void:
	clear_ui()
	tape.clear()
	replay_only=false
	clock.fraction=0
	clock.paused=false
	phase="ready"
	table.lift=0
	if save:
		save_run()
	if run.s.phase in ["prep","combat","report"]:
		page="field"
		table.framing="prep" if run.s.phase=="prep" else "battle"
		table.reset_camera()
		if run.s.phase=="prep":
			selected=run.front()[0].id if run.front() else 101
			inspect_id=selected
			build_prep(false)
			mixer.cue("deal")
			var map_id: String=sim.grid.map_id
			if not visited.has(map_id):
				visited[map_id]=true
				if auto_run and not profile.prefs.calm:table.reveal=1.0
			if run.s.full and run.s.act==1 and run.s.node=="N1" and run.s.contract==0 and not skip_tips and not guide_step and not run.s.roll:
				for u in sim.units:
					if u.code=="E02":
						_focus(u.id)
						break
		else:
			config=run.s.locked_battle.duplicate(true)
			sim=tape.open(config,run.s.token)
			while sim.tick<run.s.tick and sim.outcome=="":
				sim.step()
			phase="done" if run.s.phase=="report" else "battle"
			clock.paused=phase=="battle"
			selected=sim.units[0].id
			sim_time=sim.tick
			inspect_id=selected
			table.attach(sim)
			table.update_pose(1,sim_time,true,selected,0,Grid.NONE)
	else:
		page=run.s.phase
		table.framing="title"
		table.reset_camera()
		if run.s.phase in ["lost","won"]:
			sim=Act.new(run.s.locked_battle)
			while sim.tick<run.s.tick and sim.outcome=="":
				sim.step()
			selected=sim.units[0].id
			table.attach(sim)
		elif run.s.phase=="map":
			sim=Battle.new(Roster.setup(0 if run.s.stage==0 else 1))
			table.attach(sim)
	hud.queue_redraw()

func update_items() -> void:
	if run.s.phase=="prep":
		build_prep()
	else:
		save_run()
		hud.queue_redraw()

func build_prep(write:=true) -> void:
	clear_pick()
	choosing=false
	link_mode=""
	config=run.battle_data()
	sim=Act.new(config)
	sim_time=0
	if not sim.alive(selected) or sim.unit(selected).derived:
		selected=sim.units[0].id
	if not run.find(inspect_id) and not sim.alive(inspect_id):
		inspect_id=selected
	table.attach(sim)
	plans.clear()
	var taken:=sim.occupied()
	for u in sim.units:
		plans[u.id]=sim.plan(u,taken)
	if not official and not savings_shown and not skip_tips and run.s.gold>20 and run.front().size()<run.cap() and run.encounter()[4]:
		savings_shown=true
		toast("利息最多 2 金。尚有空位，可招募或刷新寻找同名团员。")
	if write:
		save_run()
	hud.queue_redraw()

func fight() -> void:
	if persistence.pending:return
	if page=="drill":
		super.fight()
		return
	if run.s.broken:
		_focus(run.s.broken[0])
		toast("指令目标已离队，请重新下令或点自主确认")
		return
	if run.s.phase!="prep" or choosing or not run.deploy_lock():
		toast("请至少上阵一名团员，并完成指令选择")
		return
	clear_ui()
	table.framing="battle"
	table.reset_camera()
	config=run.s.locked_battle.duplicate(true)
	sim=tape.open(config,run.s.token)
	if not sim.alive(selected):
		selected=sim.units[0].id
	table.attach(sim)
	sim_time=0
	save_run()
	super.fight()

func primary() -> void:
	if persistence.pending:return
	if replay_only:
		if tape.working:
			clock.paused=not clock.paused
			return
		if sim.tick>=review_entry.tick:
			seek_review(0)
			clock.paused=false
		else:
			clock.paused=not clock.paused
	elif page=="drill":
		super.primary()
	elif page=="field":
		if phase=="done":
			if official:
				run.s.phase="prep"
				sync_state(false)
			elif run.s.phase=="report" and run.dismiss():
				sync_state()
				if page=="won" and run.s.full:
					page="beacon"
					table.framing="beacon"
					table.finale_time=0
					finale=preload("res://src/art/beacon.gd").new()
					table.add_child(finale)
		else:
			super.primary()

func command(cmd: String, ward:=0) -> void:
	if page=="drill":
		super.command(cmd,ward)
		return
	if cmd in ["C05","C06"] and ward==0:
		choosing=true
		link_mode=cmd
	elif run.order(inspect_id,cmd,ward):
		build_prep()
	else:
		toast("请选择另一名上阵团员，不能相互集火跟随")

func deploy(id: int,cell: Vector2i) -> void:
	pinned_id=0
	if page=="drill":
		super.deploy(id,cell)
		return
	if official and cell==Grid.NONE:
		return
	if run.deploy(id,Grid.label(cell) if cell!=Grid.NONE else "!"):
		guide_step=1
		details_open=true
		selected=id
		inspect_id=id
		build_prep()
	else:
		toast("请在第 6～8 行部署，满员后可交换")

func _focus(id: int) -> void:
	details_open=true
	inspect_id=id
	drawer=""
	if sim.alive(id):
		selected=id

func cancel() -> void:
	if overlay=="atlas" and hud.showing_action:
		hud.showing_action=false
		hud.queue_redraw()
		return
	if overlay=="scout":
		overlay=scout_return
		scout_return=""
		hud.queue_redraw()
		return
	if overlay in ["settings","atlas","manual","stats","prize_info"]:
		bind_key=-1
		overlay=modal_return
		modal_return=""
		return
	page_offset=0
	clear_pick()
	choosing=false
	link_mode=""
	overlay=""
	gear_idx=-1
	pending={}
	notice_sec=0

func ask(action: String, title: String, message: String) -> void:
	pending={"action":action,"title":title,"message":message}
	open_panel("ask")

func shop_buy(slot: int,cell: String="") -> void:
	pinned_id=0
	drawer=""
	details_open=true
	guide_step=1
	if run.s.gold<3:
		toast("契约需要 3 金")
		return
	var code: String=run.s.shop[slot]
	if cell=="" and run.bench().size()>=8 and run.copies(code).size()>=2:
		merge_menu(run.copies(code)[0].id,slot)
	elif run.buy(slot,cell):
		mixer.cue("coin")
		var bought: int=run.s.next-1
		if run.copies(code).size()>=3:
			inspect_id=run.copies(code)[0].id
		else:
			inspect_id=bought
		if cell!="":
			selected=bought
		build_prep()
		if not persistence.pending:toast(DB.name_of(code)+"  "+Voices.line(code))
	else:
		toast("待命区已满或落点不可用")

func merge_menu(id: int,slot:=-1,gift:="") -> void:
	pending={"id":id,"slot":slot,"gift":gift}
	open_panel("merge")

func _merge(branch: String) -> void:
	var id: int=pending.id
	var gift: String=pending.gift
	var ok:=run.event_contract(gift,branch) if gift else run.merge(id,branch,pending.slot)
	if ok:
		cancel()
		inspect_id=id
		if gift:
			sync_state()
		else:
			if run.find(id).cell:
				selected=id
			build_prep()
			mixer.cue("upgrade")
		var advanced:=run.find(id)
		if not persistence.pending:toast(DB.title(advanced)+"  "+Voices.line(advanced.code,advanced.branch))
	else:
		toast("当前材料不足")

func _bench(id: int) -> void:
	if run.deploy(id,""):
		build_prep()
	else:
		toast("待命区没有空位")

func _add_to_front(id: int) -> void:
	if run.front().size()>=run.cap():
		toast("上阵已满，拖到场上可换人")
		return
	var ranged: bool=Roster.STATS[run.find(id).code][5]>=3
	var list:=["I7","D8","G8","F7","C7","H7"] if ranged else ["E6","F6","D6","G6","C6"]
	for x in 10:
		for y in range(5,8):
			list.append(Grid.label(Vector2i(x,y)))
	for p in list:
		if not run.front().any(func(u):return u.cell==p):
			deploy(id,Grid.cell(p))
			return

func _stage_action(action: String, arg: String) -> bool:
	match action:
		"enter":
			if arg=="X":
				ask("commit_x","接受悬赏？","进入悬赏战后须击败精英才能前往营地。胜利获得 7 金及一件额外遗物。")
				return false
			return run.enter(arg)
		"commit_x":return run.enter("X")
		"claim":return run.claim(int(arg))
		"cross":return run.cross()
		"beacon":return run.visit("beacon",int(arg))
		"commission":
			var count:=2 if run.s.event=="V04" else 1
			if run.bench().size()+count>8 and run.offer(arg,count):
				merge_menu(run.copies(arg)[0].id,-1,arg)
				return false
			return run.event_contract(arg)
		"exchange":return run.event_exchange(pending.index,arg)
		"forge":return run.forge(int(arg))
		"recast":return run.recast(int(arg))
		"visit":
			if arg in ["U01","U02"] and run.bench().size()==8 and run.copies(arg).size()>=2:
				merge_menu(run.copies(arg)[0].id,-1,arg)
				return false
			return run.visit(arg)
		"crate","trade":return run.visit(action,int(arg))
	return false

# Rebuild from the same immutable input. No settlement, write, or shop transition here.
func start_review(index:=-1) -> void:
	if not run.s.history:
		return
	review_entry=run.s.history[index]
	review_number=index+1 if index>=0 else run.s.history.size()+index+1
	if not review_entry.has("input"):
		toast("这份旧战报没有兼容的回放")
		return
	sim=tape.open(review_entry.input,review_entry.token)
	review_loss=tape.first_loss(review_entry,sim)
	clear_ui()
	replay_only=true
	table.reviewing=true
	page="field"
	phase="battle"
	table.framing="battle"
	table.reset_camera()
	request_seek((maxi(0,review_loss-60) if review_loss>=0 else maxi(0,review_entry.tick-100)) if not review_entry.win else 0)
	clock.paused=false

func request_seek(at: int) -> void:
	if not replay_only:return
	at=clampi(at,0,review_entry.tick)
	clock.paused=true
	if not tape.request(sim,at):
		seek_review(at)
	else:
		tape.cursor=at
		hud.queue_redraw()

func seek_review(at: int) -> void:
	tape.cancel()
	tape.seek(sim,clampi(at,0,review_entry.tick))
	_install_frame()

func _install_frame() -> void:
	tape.cursor=-1
	if not sim.unit(selected):
		selected=sim.units[0].id
	mixer.attach(sim)
	clock.fraction=0
	clock.paused=true
	sim_time=sim.tick
	table.attach(sim)
	table.update_pose(0,sim_time,true,selected,0,Grid.NONE)
	hud.queue_redraw()

func _review_step(delta: float) -> void:
	if tape.working:
		var ready=tape.slice_until(7500)
		if ready:
			var play_on_arrival:=not clock.paused
			sim=ready
			_install_frame()
			clock.paused=not play_on_arrival or sim.tick>=review_entry.tick
		hud.queue_redraw()
		return
	if not overlay:
		clock.advance(sim,delta,review_entry.tick)
		if sim.tick>=review_entry.tick:
			clock.paused=true
	sim_time=sim.tick+clock.fraction
	table.update_pose(0.0 if overlay or clock.paused else delta,sim_time,true,selected,0,Grid.NONE)
	hud.queue_redraw()

func result_of(b,win: bool) -> Dictionary:
	var first:=-1
	for e in b.events:
		if e.key=="death" and not b.unit(e.dst).enemy and not b.unit(e.dst).derived:
			first=e.tick
			break
	var survivors: int=b.units.filter(func(u):return not u.enemy and not u.derived and u.hp>0).size()
	return {"win":win,"tick":b.tick,"first":first,"alive":survivors}

func start_trial() -> void:
	if official or replay_only or run.s.phase!="report":
		return
	trial_base=result_of(sim,run.s.last.win)
	trial_token=run.s.token
	official=run
	run=Journey.new()
	run.s=official.s.duplicate(true)
	run.s.phase="prep"
	run.s.army=run.front()
	run.s.bag=[]
	run.s.tick=0
	sync_state(false)

func end_trial() -> void:
	if official:
		changes.clear()
		for u in run.front():
			var old:=official.find(u.id)
			if old.cell!=u.cell or old.cmd!=u.cmd or old.ward!=u.ward or old.gear!=u.gear:
				var order: String=Roster.COMMANDS[u.cmd]
				if u.ward and run.find(u.ward):order+=" → "+DB.title(run.find(u.ward))
				var gear: String="、".join(u.gear.map(func(k):return DB.name_of(k))) if u.gear else "无装备"
				changes.append([-1,DB.title(u)+"   ·   "+old.cell+" → "+u.cell+"   ·   "+order,"试摆装备   /   "+gear])
		run=official
		official=null
		sync_state(false)

func _timeline() -> void:
	clock.paused=true
	tape.cursor=roundi(clampf((cursor.x-236.0)/640.0,0,1)*review_entry.tick)
	hud.queue_redraw()

func fit_gear(id: int,slot: int) -> void:
	var u:=run.find(id)
	if not u or slot not in range(run.s.bag.size()):
		toast("请选择一名正式团员")
		return
	if run.s.bag[slot] in u.gear:
		toast("同一名团员不能穿戴重复装备")
		return
	_focus(id)
	if u.gear.size()>=2:
		gear_idx=slot
		open_panel("bag")
	elif run.equip(id,slot):
		update_items()

func do_action(action: String) -> void:
	if persistence.pending:
		save_action(action)
		return
	if action=="save_extras":
		persistence.retry_extras(campaign_slot,profile)
		last_error=persistence.warning
		book=campaign_slot.book()
		hud.queue_redraw()
		return
	var args:=action.split(":")
	var key:=args[0]
	if key not in ["turn","zoom","camera","all","preview"]:pinned_id=0
	var arg:=args[1] if args.size()>1 else ""
	if key not in ["seek","zoom","scroll","branch","buy"]:
		mixer.cue("tap",0.54)
	if _extra_action(key,arg,args):
		hud.queue_redraw()
		return
	if official and key not in ["trial_back","tactics","primary","bag","wear","gear","cmd","choose","hold","close","preview","log","filter","scroll","speed","camera","turn","zoom","help","pause","home","quit","bonds","equipment_page"]:
		return
	if key=="home":
		home()
		return
	if page=="drill":
		super.do_action(action)
		return
	match key:
		"begin","chapter":
			company=0 if key=="begin" else -1
			seed_text=str(randi_range(1000,999999))
			page="contract"
		"company":company=int(arg)
		"continue":resume_game()
		"practice_continue":
			resume_practice=true
			resume_data=practice.restore()
			resume_game()
		"finish":
			finale.queue_free()
			finale=null
			page="won"
			table.framing="title"
			table.reset_camera()
		"book":
			book_index=0
			open_panel("book")
		"past":book_index=int(arg)
		"relic":relic_index=int(arg)
		"latest":
			if archive.valid(book.latest):
				run.s=book.latest.duplicate(true)
				sync_state(false)
		"tactics":
			tactic_view=int(arg)
			open_panel("tactics")
		"trial":start_trial()
		"trial_back":end_trial()
		"equipment_page":page_offset=int(arg)
		"records","beacon_list","exchange_list":
			page_offset=0
			open_panel(key)
		"choose_item":
			pending={"index":int(arg)}
			open_panel("replacement")
		"playback":start_review(int(arg))
		"moment":
			start_review(int(arg))
			if replay_only:request_seek(maxi(0,review_entry.moment[0]-60))
		"same":
			company=run.s.contract if run.s.full else -1
			seed_text=str(run.s.seed)
			resume_data=campaign_slot.restore()
			resume_practice=false
			page="contract"
		"new":
			if company>=0 and campaign_slot.protected_slot:
				home()
				return
			if company>=0 and not resume_practice and resume_data and resume_data.phase not in ["lost","won"]:
				ask("start","覆盖当前远征？","%s · 第 %d 幕 %s · %d 火种。确认后将替换这支队伍。"%[DB.CONTRACTS[resume_data.contract],resume_data.act,resume_data.node if resume_data.node else "选路",resume_data.fire])
			else:
				do_action("start")
		"start":new_run(maxi(1,int(seed_text)))
		"random":seed_text=str(randi_range(1000,999999))
		"drill":
			clear_ui()
			page="drill"
			table.framing="battle"
			load_stage(3)
		"quit":
			shutdown()
		"close":cancel()
		"yes":
			var confirmed: String=pending.action
			cancel()
			do_action(confirmed)
		"map","bag","bonds","pause","party","forge_list","event","trade_list":
			page_offset=0
			relic_index=0
			open_panel(key)
		"preview","primary","camera","turn","speed","zoom","scroll","filter","log","help":
			super.do_action(action)
		"quit_battle":
			ask("yield_battle","认输并撤退？","本次将失去 1 颗火种。剩余 %d 颗，耗尽后本次远征结束。也可以保存回标题。" % run.s.fire)
		"yield_battle":
			if run.settle(sim,true):
				sync_state()
		"cmd":command(arg)
		"choose":command(link_mode,int(arg))
		"reserve":_focus(int(arg))
		"deploy":_add_to_front(inspect_id)
		"bench":_bench(inspect_id)
		"merge":merge_menu(inspect_id)
		"branch":_merge(arg)
		"sell":
			var u:=run.find(inspect_id)
			ask("release:"+str(u.id),"解约 · "+DB.title(u),"返还 %d 金，装备全部入库。该团员将永久离开本次远征。"%([0,2,6,18][u.star]))
		"release":
			if run.sell(int(arg)):
				build_prep()
			else:
				toast("不能解约最后一名团员")
		"bounty":
			run.s.bounty=run.find(inspect_id).code
			save_run()
			toast("下次免费新店保底 · "+DB.name_of(run.s.bounty))
		"mirror":
			run.s.mirror=inspect_id
			build_prep()
		"hold":
			var u:=run.find(inspect_id)
			u.hold=not u.hold
			build_prep()
		"lock":
			if run.lock_shop():
				save_run()
			else:
				toast("空商店无法锁定")
		"roll":
			if run.s.locked:
				ask("refresh","取消锁店并刷新？","将立即更换余货，本次刷新扣除 %d 金。"%(0 if run.s.free else 2))
			else:
				do_action("refresh")
		"refresh":
			if run.reroll():
				mixer.cue("deal")
				save_run()
			else:
				toast("刷新需要 2 金")
		"buy":shop_buy(int(arg))
		"outfit":
			inspect_id=int(arg)
			gear_idx=-1
			open_panel("bag")
		"wear":fit_gear(inspect_id,int(arg))
		"gear":
			if gear_idx>=0:
				run.equip(inspect_id,gear_idx,int(arg))
			else:
				run.strip(inspect_id,int(arg))
			gear_idx=-1
			update_items()
		"review":start_review()
		"cue":
			start_review()
			if replay_only:request_seek(int(arg.get_slice("-",0)))
		"review_back":sync_state(false)
		"seek":request_seek(int(arg))
		"jump_loss":request_seek(maxi(0,review_loss-60))
		"jump_end":request_seek(maxi(0,review_entry.tick-100))
		"boss_jump":
			var marks: Array=review_entry.get("alerts",[])
			request_seek(marks[0] if marks else (100 if review_entry.act==3 else 80))
		"intro_tip":
			skip_tips=not skip_tips
			profile.prefs.tips=not skip_tips
			profile.save_options()
		_:
			if _stage_action(key,arg):
				sync_state()
				if not persistence.pending and key in ["visit","commission"] and arg in DB.POOL:
					toast(DB.name_of(arg)+"  "+Voices.line(arg))
	refresh_hover()
	hud.queue_redraw()

func refresh_hover() -> void:
	super.refresh_hover()
	if page!="drill" and (page!="field" or (phase=="ready" and cursor.y>=641)):
		hover_cell=Grid.NONE

func _extra_action(key: String,arg: String,args: PackedStringArray) -> bool:
	match key:
		"notes","adjustments":
			notes=preload("res://src/run/combat_notes.gd").lines(sim) if key=="notes" else changes
			note_page=0
			open_panel("notes")
		"note_page":note_page=int(arg)
		"revisit":
			start_review()
			request_seek(int(arg))
		"scout":
			if overlay!="scout":scout_return=overlay
			scout_station=clampi(int(arg),0,6)
			scout_branch=int(args[2]) if args.size()>2 else int(scout_station==1 and "N2B" in run.s.journey)
			open_panel("scout")
		"settings","atlas","stats","prize_info":
			modal_return=overlay
			page_offset=0
			tab_index=0
			atlas_index=0
			report_side=0
			report_id=int(arg) if arg else selected
			open_panel(key)
		"atlas_tab","settings_tab":
			bind_key=-1
			tab_index=int(arg)
			atlas_index=0
		"atlas_id":atlas_index=int(arg)
		"actor":hud.actor_action(arg)
		"toggle":
			profile.prefs[arg]=not profile.prefs[arg]
			skip_tips=not profile.prefs.tips
			profile.save_options()
		"adjust":
			var factor:=arg in ["font","scale"]
			profile.prefs[arg]=clampi(profile.prefs[arg]+int(args[2]),90 if factor else 0,130 if factor else 100)
			profile.save_options()
		"defaults":
			profile.prefs=profile.DEFAULTS.duplicate()
			profile.keys=profile.BINDINGS.duplicate()
			apply_quality()
			profile.save_options()
			skip_tips=false
		"bind":bind_key=int(arg)
		"quality":
			profile.prefs.low=not profile.prefs.low
			apply_quality()
			profile.save_options()
		"resolution":resize_window([Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)][int(arg)])
		"fullscreen":
			var window:=get_window()
			window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"guide":
			skip_tips=false
			guide_step=0
			profile.prefs.tips=true
			profile.save_options()
			open_panel("help")
		"report_side":
			page_offset=0
			report_side=int(arg)
		"report_unit":
			selected=int(arg)
			cancel()
			open_panel("log")
			filter=2
		"zoom":
			if page=="drill":return false
			table.zoom=clampf(table.zoom+float(arg),0.76,1.09)
			table.align_camera()
		"all":show_all=not show_all
		"drawer":drawer="" if drawer==arg else arg
		"panel":
			drawer=""
			details_open=true
		"speed":
			preferred_speed=SPEEDS[int(arg)]
			slow_active=false
			return false
		_:return false
	return true

func _key(e: InputEventKey) -> void:
	if page=="drill":
		super._key(e)
		return
	if not e.pressed or e.echo:
		if e.keycode==KEY_TAB:
			show_all=false
		return
	if page=="beacon":
		if e.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER]:
			do_action("finish")
		return
	if e.keycode==KEY_ESCAPE:
		if primary_focused:
			primary_focused=false
			return
		if not overlay and drawer:
			drawer=""
			return
		if pinned_id and not overlay and not choosing and not preview and not drag_id and gear_idx<0:
			pinned_id=0
			details_open=false
			return
		if overlay or choosing or preview or drag_id or gear_idx>=0:
			cancel()
			preview=false
		elif page=="contract":
			home()
		elif page!="title":
			open_panel("pause")
		else:
			open_panel("help")
		return
	if page=="contract" and not overlay:
		if e.keycode==KEY_BACKSPACE:
			seed_text=seed_text.left(-1)
		elif e.unicode>=48 and e.unicode<=57 and seed_text.length()<9:
			seed_text+=char(e.unicode)
		elif e.keycode==KEY_ENTER:
			do_action("new")
	elif page=="field" and e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not overlay:
		if choosing or drag_id or gear_idx>=0 or drag_trade:return
		if phase=="ready" and not primary_focused and hud.action_at(cursor)!="primary":
			primary_focused=true
			toast("已选中开战。再按一次确认，Esc 取消。")
			hud.queue_redraw()
			return
		primary_focused=false
		if phase!="done":primary()
	elif page=="field" or e.keycode in [KEY_F1,KEY_F11]:
		super._key(e)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:primary_focused=false
	if event is InputEventMouse and table.margin!=Vector2.ZERO:
		event=event.duplicate()
		event.position-=table.margin
	if persistence.pending:
		if event is InputEventMouse:cursor=event.position
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			save_action(hud.action_at(cursor))
		elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			save_action("save_options")
		return
	if event is InputEventKey:
		if bind_key>=0:
			if event.pressed and not event.echo:
				if event.keycode==KEY_ESCAPE:
					bind_key=-1
				elif profile.remap(bind_key,event.keycode):
					bind_key=-1
					profile.warning=""
				else:
					profile.warning="请按一个非修饰键"
				hud.queue_redraw()
			return
		if page!="contract" or overlay:
			var input: InputEventKey=event.duplicate()
			input.keycode=profile.logical(event.keycode)
			event=input
	if page=="field" and event is InputEventMouseButton and event.pressed:
		table.reveal=0.0
	if page=="drill":
		super._input(event)
		return
	if event is InputEventKey:
		_key(event)
		return
	if not event is InputEventMouse:
		return
	cursor=event.position
	refresh_hover()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		if not overlay and not choosing and not preview and not drag_id and gear_idx<0 and page=="field":
			if pinned_id or drawer:
				pinned_id=0
				drawer=""
				details_open=false
				return
			open_panel("pause")
			return
		cancel()
		preview=false
		return
	var prep: bool=page=="field" and phase=="ready"
	if event is InputEventMouseMotion:
		if dragging_time:
			_timeline()
			return
		if (market_slot>=0 or troop_slot or carry_slot>=0) and cursor.distance_to(press_point)>7:
			drag_trade=true
		if page=="field":
			super._input(event)
		return
	if not (event is InputEventMouseButton):
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:
		if page=="field" or overlay=="log":
			super._input(event)
		return
	if event.pressed:
		var hit:=hud.action_at(cursor)
		if replay_only and hit=="timeline":
			tape.cancel()
			dragging_time=true
			_timeline()
		elif hit:
			if prep and not overlay:
				gear_idx=-1
			if prep and not overlay and (hit.begins_with("buy:") or hit.begins_with("reserve:") or hit.begins_with("carry:")):
				clear_pick()
				press_point=cursor
				if hit.begins_with("buy:"):
					market_slot=int(hit.split(":")[1])
				elif hit.begins_with("carry:"):
					carry_slot=int(hit.split(":")[1])
				else:
					troop_slot=int(hit.split(":")[1])
			else:
				do_action(hit)
		elif not overlay and page=="field" and BOARD.has_point(cursor) and (not prep or cursor.y<641):
			var id:=table.pick(cursor,choosing)
			if prep and gear_idx>=0:
				var index:=gear_idx
				gear_idx=-1
				fit_gear(id,index)
			elif choosing:
				if id:
					command(link_mode,id)
			elif id:
				var drop: bool=prep and id==pinned_id and not drawer
				_focus(id)
				pinned_id=id if prep and not drop else 0
				details_open=not drop
				guide_step=1
				if prep and run.find(id):
					press_point=cursor
					press_id=id
			elif prep and details_open and hover_cell!=Grid.NONE and run.find(inspect_id):
				deploy(inspect_id,hover_cell)
	elif dragging_time:
		_timeline()
		dragging_time=false
		request_seek(tape.cursor)
	elif prep:
		if carry_slot>=0:
			choosing=false
			if drag_trade:
				fit_gear(table.pick(cursor,true),carry_slot)
			else:
				gear_idx=carry_slot
		elif market_slot>=0:
			if not drag_trade:
				shop_buy(market_slot)
			elif hover_cell!=Grid.NONE:
				shop_buy(market_slot,Grid.label(hover_cell))
		elif troop_slot:
			if drag_trade:
				deploy(troop_slot,hover_cell)
			else:
				choosing=false
				_focus(troop_slot)
		elif drag_id:
			if not official and Rect2(20,655,1192,56).has_point(cursor):
				_bench(drag_id)
			else:
				deploy(drag_id,hover_cell)
		clear_pick()
	hud.queue_redraw()

func advance(delta: float) -> void:
	if persistence.pending:
		hud.queue_redraw()
		return
	_advance_scene(delta)
	warning_active=false
	if page=="field" and phase=="battle":
		warning_active=sim.smash_due>0 or not sim.hazards.warnings(sim).is_empty()
		if not warning_active:
			for u in sim.units:
				if u.hp>0 and u.act in ["leap","E05"]:
					warning_active=true
					break
	if profile.prefs.slow and warning_active and clock.speed>1:
		preferred_speed=clock.speed
		slow_active=true
		clock.speed=1.0
	elif slow_active and (not profile.prefs.slow or not warning_active):
		clock.speed=preferred_speed
		slow_active=false
	mixer.advance(self,delta)
	hud.update_gallery(delta)

func _advance_scene(delta: float) -> void:
	if replay_only:
		_review_step(delta)
		return
	if page=="drill":
		super.advance(delta)
		return
	if page=="beacon":
		finale.advance(delta)
		table.finale_time=finale.elapsed
		table.align_camera()
		table.update_pose(delta,sim.tick+18.0,false,0,0,Grid.NONE)
		for unit in sim.units:
			if unit.enemy or unit.derived:
				table.pieces[unit.id].visible=false
		if finale.elapsed>=5.0:
			do_action("finish")
		hud.queue_redraw()
		return
	if page!="field":
		table.ambient+=delta
		table.align_camera()
		table.update_pose(0.0,sim.tick+15.0,false,0,0,Grid.NONE)
		notice_sec=maxf(0.0,notice_sec-delta)
		hud.queue_redraw()
		return
	super.advance(delta)
	if official:
		if phase=="done" and run.s.phase=="combat":
			run.s.phase="report"
			trial_outcome=result_of(sim,sim.outcome=="win")
		return
	if phase=="done" and run.s.phase=="combat":
		if run.settle(sim):
			save_run()
	elif phase=="battle" and sim.tick>=saved_at+100:
		run.s.tick=sim.tick
		save_run()
