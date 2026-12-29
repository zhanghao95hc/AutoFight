extends RefCounted

const Balance = preload("res://src/core/balance.gd")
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
var branch := ""
var gear := []
var derived := false
var owner := 0
var is_copy := false
var elite := false
var hold := false
var charge_since := -1
var first_hit := true
var silenced := 0
var sunder := 0
var haste := 0
var stationary := 0
var arrow_target := 0
var arrow_hits := 0
var last_focus := 0
var combo_until := 0
var burns := {}
var mark := Vector2i(-1,-1)
var old_pos := Vector2i(-1,-1)
var healed := 0
var controlled_ticks := 0
var saved := false
var star:=1
var root_until:=0
var frost:=0
var slow:=0
var slow_pct:=0
var cracked:=0
var chisel:=0
var cuts:=0
var swings:=0
var walked:=0
var parried:=false
var planted:=false
var first_cast:=true
var tempo_until:=0
var glove_until:=0
var fury_until:=0
var execution_until:=0
var immune_until:=0
var pulse_at:=0
var pulse_left:=0
var pulse_by:=0
var stopped:=0
var revival:=0
var wrath:=0
var leap_backs:=0
var frost_source:=0
var last_thaw:=0
var spell_stamp:=0
var bone_limit:=0
var surge_count:=0
var saved_attack:=0
var base_bonus:=0
var next_formation:=0
var soul_times: Array=[]
var gains: Array=[]
var aim_line: Array=[]
var spell_hits: Dictionary={}
var shield_once:=false
var last_cast_hits: Dictionary={}
var spell_count:=0
var movement_notes:=""

func _init(spec: Dictionary, rate: int, encounter: String = "") -> void:
	id = spec.id
	code = spec.code
	var row: Array = Roster.STATS[code]
	title = row[0]
	enemy = code.begins_with("E") or code.begins_with("B")
	pos = Grid.cell(spec.cell)
	anchor = pos
	cmd = spec.get("cmd", "C00")
	ward = spec.get("ward", 0)
	var region: int=spec.get("region",1)
	branch = spec.get("branch","")
	star=spec.get("star",2 if branch else 1)
	if branch and star<2:
		star=2
	gear = spec.get("gear",[]).duplicate()
	hold = spec.get("hold",false)
	elite = spec.get("elite",false)
	owner = spec.get("owner",0)
	derived = owner!=0
	is_copy = spec.get("copy",false)
	enemy=spec.get("enemy",enemy)
	old_pos = pos
	var mult: int=[0,100,165,265][star]
	max_hp=roundi(row[1]*mult/100.0)
	atk=roundi(row[2]*mult/100.0)
	if encounter and code in Balance.BOSSES:
		max_hp=Balance.BOSSES[code][0]
		atk=Balance.BOSSES[code][1]
	elif code.begins_with("E"):
		var health_rate: int
		var attack_rate: int
		if encounter:
			var scale: Array=Balance.ENEMIES[region-1][encounter]
			health_rate=scale[0]*100
			attack_rate=scale[1]*100
		else:
			# Practice boards and existing recordings retain the original rule set.
			health_rate=rate*[0,100,140,190][region]
			attack_rate=rate*[0,100,125,155][region]
		max_hp=roundi(row[1]*health_rate*(150 if elite else 100)/1000000.0)
		atk=roundi(row[2]*attack_rate*(120 if elite else 100)/1000000.0)
	hp = max_hp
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
