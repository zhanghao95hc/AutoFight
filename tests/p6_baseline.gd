extends "res://tests/p5_matrix.gd"

# P5 reference buyer, unmodified. Preserve P5 results for independent comparison.
func _init():
	var args:=OS.get_cmdline_user_args()
	var begin:=int(args[0])
	var end:=int(args[1])
	file=FileAccess.open(preload("res://tests/p6_output.gd").folder()+"release-%03d.jsonl"%begin,FileAccess.WRITE)
	for number in range(begin,end):
		for c in 3:
			for r in 4:play(number,c,r,"base")
		print("SEED ",number," fights=",fights)
	file.close()
	print("P6 BASE ",begin,"..",end," fights=",fights," probes=",variants," failures=",failures)
	quit(int(failures>0))
