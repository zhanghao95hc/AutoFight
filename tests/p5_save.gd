extends "res://tests/act_play.gd"

class Reject extends "res://src/run/archive.gd":
	var fail:=false
	var auxiliary:=false
	func store(state: Dictionary) -> bool:
		return false if fail else super.store(state)
	func _replace(file: String,d: Dictionary,read: Callable) -> bool:
		return false if auxiliary and file.ends_with(".atlas") else super._replace(file,d,read)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p5/save-"
	var slot:=Reject.new("user://tests/fault-"+str(OS.get_process_id()))
	g=Game.new()
	g.auto_run=false
	g.archive=slot
	root.add_child(g)
	await frame()
	await press("begin")
	g.seed_text="17"
	await press("new")
	await press("enter:N1")
	await press("buy:0")
	await press("buy:1")
	await press("merge")
	await press("branch:A")
	verify(slot.restore().gold==4,"known checkpoint")
	slot.fail=true
	await press("roll")
	await photo("failed")
	var due: Dictionary=g.run.s.duplicate(true)
	g.do_action("primary")
	g.home()
	await frame(77)
	verify(g.page=="field" and g.run.s==due and slot.restore().gold==4,"failed write blocks progress")
	if failed:
		await finish_checks()
		return
	await press("save_again")
	verify(g.run.s==due and slot.restore().gold==4,"still blocked")
	await press("save_stay")
	await key(KEY_ENTER)
	verify(g.run.s==due,"cannot bypass via keyboard")
	await press("save_options")
	slot.fail=false
	await press("save_again")
	verify(slot.restore()==due and due.gold==2,"retry writes exactly once")
	slot.fail=true
	await press("primary")
	await frame(77)
	verify(g.sim.tick==0 and slot.restore()==due,"lock failure freezes fight")
	slot.fail=false
	await press("save_again")
	await frame(1.2)
	slot.fail=true
	await frame(6.0)
	var tick:int=g.sim.tick
	await frame(8)
	verify(tick>=100 and g.sim.tick==tick and slot.restore().phase=="combat","failed checkpoint pauses")
	slot.fail=false
	await press("save_again")
	if g.clock.paused:await key(KEY_SPACE)
	slot.fail=true
	await frame(77)
	var result: Dictionary=g.run.s.duplicate(true)
	verify(result.phase=="report" and slot.restore().phase=="combat","settled once and not yet stored")
	slot.fail=false
	await press("save_again")
	verify(slot.restore()==result and result.history.size()==1 and result.gold==10,"settlement retry")
	await press("primary")
	slot.fail=true
	await press("claim:0")
	g.shutdown()
	await frame()
	verify(not g.leaving and slot.restore().phase=="reward","close refused on failure")
	await press("save_discard")
	await press("save_cancel")
	await press("save_discard")
	await press("save_confirm")
	verify(g.page=="title" and g.resume_data.phase=="reward","explicit rollback")
	slot.fail=false
	await press("continue")
	await press("claim:0")
	verify(slot.restore().bag.size()==1,"post rollback reward once")
	print("P5 SAVE ",checks," checks, ",failed," failures")
	await finish_checks()
