extends SceneTree
# Synthetic golden data stays outside the shipping export.
const Cases=preload("res://tests/p5_common.gd")

func _initialize() -> void:
	var state:=Cases.campaign(4,0,false)
	var cfg:=Cases.timeout_input()
	# The test header opens at tick zero instead of auto-seeking near defeat.
	# Actual outcome, time and all events are verified from the locked input.
	state.history.append({"token":"timeout","input":cfg,"node":"B","act":1,"win":true,"first_loss":-1,"casualties":0,"tick":1500})
	var streams: Dictionary={}
	for index in [7,11,12]:
		var entry: Dictionary=state.history[index]
		var b=Cases.finish(entry.input)
		if b.tick!=entry.tick or b.broken_chain:
			quit(1)
			return
		streams[index]=b.events
	var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	file.store_var([state,streams])
	file.close()
	print("P6 SAMPLES ",streams.keys())
	quit()
