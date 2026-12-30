extends "res://src/run/archive.gd"

# Never rotate expedition.v2 or journal progress to the player's profile.
var saved: Dictionary={}

func store(d: Dictionary) -> bool:
	if not valid(d) or d.full:return false
	saved=d.duplicate(true)
	return true

func restore() -> Dictionary:
	return saved.duplicate(true)
