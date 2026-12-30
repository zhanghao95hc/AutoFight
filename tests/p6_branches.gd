extends "res://tests/p5_lab.gd"
# Reuse V08's controlled team trials without overwriting the P5 evidence.
func _init():
	var index:=int(OS.get_cmdline_user_args()[0])
	output=FileAccess.open(preload("res://tests/p6_output.gd").folder()+"branches-%d.jsonl"%index,FileAccess.WRITE)
	for n in [index+1,index+31]:
		for company in 3:
			for extra in [false,true]:
				run(n,company,extra,"control")
				run(n,company,extra,"pivot")
		run(n,0,true,"star")
	output.close()
	print("P6 BRANCH ",index," fights=",total," errors=",errors)
	quit(int(errors>0))
