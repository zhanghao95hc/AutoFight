extends RefCounted

const Roster = preload("res://src/core/roster.gd")
const Grid = preload("res://src/core/grid.gd")

var id: int
var code: String
var title: String
var enemy: bool
var pos: Vector2i
var anchor: Vector2i
var cmd: String
var ward: int
var hp: int
var max_hp: int
var atk: int
var armor: int
var resist: int
var reach: int
var period: int
var cap: int
var mp := 0
var shields := []
var hidden := false
var focus := 0
var act := ""
var target := 0
var start := 0
var due := 0
var dest := Vector2i(-1, -1)
var next_attack := 0
var next_skill := 0
var next_gain := 0
var next_ai := 0
var free_at := 0
var stun := 0
var guard_ready := 0
var taunt_id := 0
var taunt_end := 0
var fortify := 0
var blocked := 0
var damage := 0
var kills := 0
var death := -1
var parent_event := 0

func _init(spec: Dictionary, rate: int) -> void:
	id = spec.id
	code = spec.code
	var row: Array = Roster.STATS[code]
	title = row[0]
	enemy = code.begins_with("E")
	pos = Grid.cell(spec.cell)
	anchor = pos
	cmd = spec.get("cmd", "C00")
	ward = spec.get("ward", 0)
	var factor := rate if enemy else 100
	max_hp = roundi(row[1] * factor / 100.0)
	hp = max_hp
	atk = roundi(row[2] * factor / 100.0)
	armor = row[3]
	resist = row[4]
	reach = row[5]
	period = row[6]
	cap = row[7]

func shield() -> int:
	var amount := 0
	for s in shields:
		amount += s.amount
	return amount

func grant(source: String, amount: int, expires: int) -> void:
	for s in shields:
		if s.source == source:
			amount = maxi(s.amount, amount)
			shields.erase(s)
			break
	shields.append({"source":source,"amount":amount,"expires":expires})
	shields.sort_custom(func(a, b): return a.expires < b.expires)

func absorb(amount: int) -> int:
	while amount > 0 and not shields.is_empty():
		var s = shields[0]
		var part := mini(amount, s.amount)
		s.amount -= part
		amount -= part
		if s.amount == 0:
			shields.pop_front()
	return amount

func mana(n: int) -> void:
	mp = clampi(n + mp, 0, cap)
