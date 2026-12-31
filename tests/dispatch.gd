extends "res://tests/act_play.gd"

# UI-only fixtures. Run with a real renderer, e.g. --resolution 1280x720
# --script res://tests/dispatch.gd -- large. No writes to the normal slot.
const DB=preload("res://src/core/chapter.gd")

func view(label:String,point:=Vector2(3,3)) -> void:
	motion(point)
	for i in 3:await frame(.08)
	await photo(label)
	for id in g.hud.buttons:
		var r:Rect2=g.hud.buttons[id]
		verify(Rect2(0,0,1600,900).encloses(r) and g.hud.action_at(r.get_center())==id,label+" "+id)

func contracts() -> void:
	await view("title")
	await press("chapter")
	await view("practice")
	verify(not g.hud.buttons.has("company:1") and g.company<0,"practice locked to first roster")
	await press("home")
	await press("begin")
	g.seed_text="17"
	for team in [1,2,0]:
		await press("company:"+str(team))
		await view("company"+str(team))
		verify(g.company==team and g.seed_text=="17","preserve seed")
		for code in DB.STARTERS[team]:
			verify(g.hud.recruits.has(code),"starter "+code)
	verify(g.hud.paintings.contracts.get_size().x>1000,"panoramas")
	await press("new")
	await view("outpost")
	var detail:Rect2=g.hud.buttons["scout:0:0"]
	await click(detail.position+detail.size*Vector2(.95,.22))
	verify(g.overlay=="scout" and g.run.s.stage==0,"reward caption opens scout")
	await press("close")
	await press("enter:N1")

func recruiting() -> void:
	var initial:=g.run.s.duplicate(true)
	var member:=g.inspect_id
	await view("offer",g.hud.buttons["buy:0"].get_center())
	verify(g.hud._hover_offer()==0 and g.inspect_id==member,"hover leaves selection intact")
	await view("shop")
	verify(g.hud._hover_offer()==-1 and g.run.s==initial,"hover is free")
	await press("buy:0")
	await view("pair")
	verify(g.hud.buttons.has("reserve:4") and g.run.copies("U01").size()==2,"new reserve")
	await press("buy:1")
	await press("merge")
	await press("branch:A")
	var start:Vector2=g.hud.buttons["buy:2"].get_center()
	var dest:Vector2=g.table.screen(Grid.cell("I7"))
	motion(start)
	mouse(start,true)
	await view("drag",dest)
	verify(g.drag_trade and g.hover_cell==Grid.cell("I7") and g.hud._hover_offer()==-1,"drop preview")
	mouse(dest,false)
	await view("deployed")
	verify(g.run.find(1).branch=="A" and g.run.find(6).cell=="I7" and g.run.s.gold==1,"upgrade and recruit")
	await view("cost",g.hud.buttons["buy:3"].get_center())
	await press("buy:3")
	verify(g.run.s.gold==1 and g.run.s.shop[3]=="U07","low balance cannot spend")
	await press("pause")
	await press("home")
	await view("continue")
	await press("continue")
	verify(g.run.find(6).cell=="I7","resumed formation")
	g.run.s.gold=4
	var recruit:int=g.run.s.next
	verify(g.run.buy(3),"bench recruit")
	g.sync_state(false)
	await frame()
	var bench:Vector2=g.hud.buttons["reserve:"+str(recruit)].get_center()
	var occupied:Vector2=g.table.screen(Grid.cell("I7"))
	motion(bench)
	mouse(bench,true)
	await view("swap",occupied)
	verify(g.troop_slot==recruit and g.run.find(6).cell=="I7","swap preview")
	mouse(occupied,false)
	await view("swapped")
	verify(g.run.find(6).cell=="" and g.run.find(recruit).cell=="I7","swap completed")

func prizes() -> void:
	var j=g.run
	j.begin(17)
	j.s.stage=1
	j._options()
	verify(j.enter("N2A"),"relic destination")
	j.s.phase="reward"
	j.s.last={"coins":8}
	j.s.relics=["R01","R03","R07","R09","R24"]
	j.s.candidates["N2A"]=["R04","R11","R25"]
	g.sync_state(false)
	await view("relics")
	var before:Dictionary=j.s.duplicate(true)
	await press("prize_info:0")
	await view("compare")
	await press("equipment_page:1")
	await view("compare2")
	verify(g.page_offset==1,"second page of owned relics")
	await press("equipment_page:0")
	await press("close")
	verify(j.s==before,"comparison preserves rewards")
	j.begin(17)
	j.s.stage=5
	j._options()
	j.s.bag=["I01"]
	verify(j.forge(0),"forge preview")
	g.sync_state(false)
	await view("forge")
	verify(g.hud.buttons.has("recast:-1") and g.hud.buttons.has("recast:2"),"keep or recast")
	await press("prize_info:1")
	await view("equipment")
	await press("close")
	verify(j.s.bag==["I01"] and j.s.phase=="forge","compare leaves original intact")

func scouting() -> void:
	var j=g.run
	for act in [1,2,3]:
		j.begin(17,act-1)
		j.s.act=act
		j._region()
		for station in 7:
			j.s.stage=station
			j.s.flip=true
			j._options()
			g.sync_state(false)
			var state:Dictionary=j.s.duplicate(true)
			var name:="%d-%d"%[act,station]
			await view("map"+name)
			if station in [2,5]:
				await press("scout:"+str(station))
				await view("rest"+name)
				await press("close")
				verify(j.s==state,"read-only camp or event")
			for branch in j.MARCH[station].size():
				var key:String=j.MARCH[station][branch]
				await press("scout:%d:%d"%[station,branch])
				var foes:=DB.foes(key,true,act)
				verify(g.overlay=="scout" and g.scout_station==station and (station!=1 or g.scout_branch==branch),"right station")
				var ratio:=minf(1.,g.profile.prefs.scale*.01)
				var origin:=Vector2(800,450)*(1.-ratio)
				for n in foes.size():
					var row:Rect2=g.hud._foe_row(n)
					var cell:=Grid.cell(foes[n].cell)
					var square:Vector2=g.hud.SCOUT_AREA.position+(Vector2(cell)+Vector2(.5,.5))*g.hud.SCOUT_TILE
					for point in [row.get_center(),square]:
						motion(origin+point*ratio)
						await frame()
						verify(g.hud.scouted_cell==cell,"linked "+key+" "+foes[n].cell)
				if station==1 or (station==4 and act==3):
					await photo("scout"+name+"-"+str(branch))
				if act==1 and station==1 and not branch:
					await view("bridge",origin+Vector2(763,411)*ratio)
					var p:Vector2=origin+Vector2(770,560)*ratio
					await click(p)
					verify(g.overlay=="scout" and g.hud.buttons.has("close"),"preview click is inert")
				await press("close")
				verify(j.s==state,"scouting must not consume a route or rewards")
		if act==3:
			j.s.stage=1
			j._options()
			verify(j.enter("N2B"),"fork chosen")
			g.sync_state(false)
			await frame()
			await press("map")
			await press("scout:1")
			await press("scout:1:0")
			await view("skipped")
			await press("close")
			await press("close")
			verify(j.s.node=="N2B" and j.s.journey==["N2B"],"alternate branch is preview only")

func run() -> void:
	var flags:=OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output/dispatch"))
	out="res://qa-output/dispatch/"+str(root.size.x)+("-large-" if "large" in flags else "-small-" if "small" in flags else "-")
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/dispatch-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(g)
	if "large" in flags:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.colors=true
		g.profile.prefs.calm=true
		g.profile.prefs.numbers=false
	if "small" in flags:g.profile.prefs.scale=90
	await contracts()
	await recruiting()
	await prizes()
	await scouting()
	print("DISPATCH ",checks," checks, ",failed," failures")
	await finish_checks()
