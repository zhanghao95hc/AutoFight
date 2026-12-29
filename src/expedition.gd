extends "res://src/main.gd"

const Act=preload("res://src/core/act_battle.gd")
const Journey=preload("res://src/run/journey.gd")
const Archive=preload("res://src/run/archive.gd")
const DB=preload("res://src/core/chapter.gd")
const ActPanel=preload("res://src/ui/campaign.gd")

var run:=Journey.new()
var archive:=Archive.new()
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
var saved_at:=0
var last_error:=""
var skip_tips:=false
var replay_only:=false
var review_loss:=0
var carry_slot:=-1
var company:=-1
var official: Journey
var review_entry: Dictionary={}
var trial_base: Dictionary={}
var trial_outcome: Dictionary={}
var dragging_time:=false
var page_offset:=0
var book: Dictionary={}
var book_index:=0
var relic_index:=0
var finale: Node3D

func _ready() -> void:
	get_window().min_size=Vector2i(960,540)
	get_tree().auto_accept_quit=false
	add_child(table)
	hud.free()
	hud=ActPanel.new()
	hud.game=self
	add_child(hud)
	home()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		save_leave()
		get_tree().quit()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="field" and phase=="battle" and auto_run:
		clock.paused=true
		save_leave()

func save_leave() -> void:
	if page=="field" and not replay_only and run.s.get("phase")=="combat":
		run.s.tick=sim.tick
		save_run()

func save_run() -> void:
	if official or replay_only:
		return
	if not archive.store(run.s):
		last_error="未能保存进度，请检查存档目录"
	else:
		last_error=""
		if run.s.phase in ["won","lost"] and not archive.remember(run.s):
			last_error="远征已保存，战绩写入失败"
		saved_at=run.s.tick

func clear_pick() -> void:
	dragging_time=false
	market_slot=-1
	carry_slot=-1
	troop_slot=0
	drag_trade=false
	press_id=0
	drag_id=0
	panning=false

func clear_ui() -> void:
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
	save_leave()
	clear_ui()
	replay_only=false
	page="title"
	resume_data=archive.restore()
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
	run.begin(number,company)
	skip_tips=false
	selected=1
	inspect_id=1
	clock.speed=1.0
	sync_state()

func resume_game() -> void:
	run.s=resume_data.duplicate(true)
	sync_state(false)

func sync_state(save:=true) -> void:
	clear_ui()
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
		else:
			config=run.s.locked_battle.duplicate(true)
			sim=Act.new(config)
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
	if write:
		save_run()
	hud.queue_redraw()

func fight() -> void:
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
	sim=Act.new(config)
	if not sim.alive(selected):
		selected=sim.units[0].id
	table.attach(sim)
	sim_time=0
	save_run()
	super.fight()

func primary() -> void:
	if replay_only:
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
	if page=="drill":
		super.deploy(id,cell)
		return
	if official and cell==Grid.NONE:
		return
	if run.deploy(id,Grid.label(cell) if cell!=Grid.NONE else "!"):
		selected=id
		inspect_id=id
		build_prep()
	else:
		toast("请在第 6～8 行部署，满员后可交换")

func _focus(id: int) -> void:
	inspect_id=id
	if sim.alive(id):
		selected=id

func cancel() -> void:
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
	if run.s.gold<3:
		toast("契约需要 3 金")
		return
	var code: String=run.s.shop[slot]
	if cell=="" and run.bench().size()>=8 and run.copies(code).size()>=2:
		merge_menu(run.copies(code)[0].id,slot)
	elif run.buy(slot,cell):
		var bought: int=run.s.next-1
		if run.copies(code).size()>=3:
			inspect_id=run.copies(code)[0].id
		else:
			inspect_id=bought
		if cell!="":
			selected=bought
		build_prep()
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
			toast("进阶成功 · "+DB.title(run.find(id)))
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
	if not review_entry.has("input"):
		toast("这份旧战报没有兼容的回放")
		return
	sim=Act.new(review_entry.input)
	while sim.tick<review_entry.tick and not sim.outcome:
		sim.step()
	review_loss=-1
	for e in sim.events:
		if e.key=="death" and not sim.unit(e.dst).enemy and not sim.unit(e.dst).derived:
			review_loss=e.tick
			break
	clear_ui()
	replay_only=true
	page="field"
	phase="battle"
	table.framing="battle"
	table.reset_camera()
	seek_review(maxi(0,review_loss-60) if review_loss>=0 and not review_entry.win else 0)
	clock.paused=false

func seek_review(at: int) -> void:
	sim=Act.new(review_entry.input)
	while sim.tick<mini(review_entry.tick,at) and not sim.outcome:
		sim.step()
	if not sim.unit(selected):
		selected=sim.units[0].id
	clock.fraction=0
	clock.paused=true
	sim_time=sim.tick
	table.attach(sim)
	table.update_pose(0,sim_time,true,selected,0,Grid.NONE)
	hud.queue_redraw()

func _review_step(delta: float) -> void:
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
		run=official
		official=null
		sync_state(false)

func _timeline() -> void:
	seek_review(roundi(clampf((cursor.x-236.0)/640.0,0,1)*review_entry.tick))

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
	var args:=action.split(":")
	var key:=args[0]
	var arg:=args[1] if args.size()>1 else ""
	if official and key not in ["trial_back","primary","bag","wear","gear","cmd","choose","hold","close","preview","log","filter","scroll","speed","camera","turn","zoom","help","pause","home","quit","bonds","equipment_page"]:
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
		"same":
			company=run.s.contract if run.s.full else -1
			seed_text=str(run.s.seed)
			resume_data=archive.restore()
			page="contract"
		"new":
			if resume_data and resume_data.phase not in ["lost","won"]:
				ask("start","覆盖当前远征？","确认将用新的委托替换未完成的远征。")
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
			save_leave()
			get_tree().quit()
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
		"review_back":sync_state(false)
		"seek":seek_review(int(arg))
		"jump_loss":seek_review(maxi(0,review_loss-60))
		"jump_end":seek_review(maxi(0,review_entry.tick-100))
		"boss_jump":seek_review(100 if review_entry.act==3 else 80)
		"intro_tip":skip_tips=not skip_tips
		_:
			if _stage_action(key,arg):
				sync_state()
	refresh_hover()
	hud.queue_redraw()

func refresh_hover() -> void:
	super.refresh_hover()
	if page!="drill" and (page!="field" or (phase=="ready" and cursor.y>=641)):
		hover_cell=Grid.NONE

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
	elif page=="field" or e.keycode in [KEY_F1,KEY_F11]:
		super._key(e)

func _input(event: InputEvent) -> void:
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
				_focus(id)
				if prep and run.find(id):
					press_point=cursor
					press_id=id
			elif prep and hover_cell!=Grid.NONE and run.find(inspect_id):
				deploy(inspect_id,hover_cell)
	elif dragging_time:
		dragging_time=false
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
