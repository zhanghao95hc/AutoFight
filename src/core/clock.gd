extends RefCounted

const HZ := 20
var speed := 1.0
var paused := false
var fraction := 0.0

func advance(battle, delta: float, stop_tick := 1500) -> void:
	if paused or battle.outcome != "":
		return
	fraction += delta * HZ * speed
	while fraction >= 1.0 - 0.0000001 and battle.outcome == "" and battle.tick < stop_tick:
		fraction = maxf(0, fraction - 1.0)
		battle.step()
	if battle.tick >= stop_tick or battle.outcome != "":
		fraction = 0.0
