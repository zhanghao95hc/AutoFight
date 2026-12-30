extends SceneTree

# Run twice in separate Godot processes, first -- --write and then -- --continue.
const Game=preload("res://src/expedition.gd")
const Archive=preload("res://src/run/archive.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var slot:=Archive.new("user://tests/checkpoint.save")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var g:=Game.new()
	g.archive=slot
	g.auto_run=false
	root.add_child(g)
	var args:=OS.get_cmdline_user_args()
	var ok:=false
	if "--write" in args:
		# This fixture is a persisted P1 campaign. New practice sessions
		# now run in memory, so restore the legacy slot through Continue.
		g.run.begin(17,-1)
		if not slot.store(g.run.s):
			quit(1)
			return
		g.home()
		g.resume_game()
		g.do_action("enter:N1")
		g.shop_buy(0)
		g.shop_buy(1)
		g.merge_menu(1)
		g.do_action("branch:A")
		g.shop_buy(2,"I7")
		g.fight()
		g.advance(1.0)
		g.advance(2.85)
		g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		ok=g.sim.tick==57 and slot.restore().get("tick")==57 and not g.last_error
		print("Close at step ",g.sim.tick," saved=",ok)
	elif "--continue" in args and g.resume_data.get("phase")=="combat":
		g.resume_game()
		ok=g.phase=="battle" and g.sim.tick==57 and g.clock.paused
		g.primary()
		g.advance(75.0)
		ok=ok and g.sim.tick==141 and g.sim.outcome=="win" and g.run.s.gold==9
		g.home()
		g.resume_game()
		ok=ok and g.phase=="done" and g.run.s.fire==3 and g.run.s.gold==9
		print("Resume at step 57, report at ",g.sim.tick,", gold=",g.run.s.gold,", fire=",g.run.s.fire,", verified=",ok)
		if ok:
			for path in [slot.path,slot.path+".bak"]:
				if FileAccess.file_exists(path):
					DirAccess.remove_absolute(path)
	if not ok:
		printerr("FAIL checkpoint ",args)
	quit(0 if ok else 1)
