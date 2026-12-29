extends RefCounted

# GDD 8, 12. Durations in simulation ticks, distances in cells.
const STATS = {
	#          Name     HP    ATK ARM RES RNG PERIOD MP  Ability
	"U01": ["盾卫",   1080, 51, 48, 24, 1, 28, 50, "架盾", "获得 204 护盾，嘲讽相邻敌人 1.5 秒。"],
	"U02": ["剑士",    820, 78, 28, 15, 1, 21, 50, "横斩", "挥剑扫过相邻敌人，造成 160% 物理伤害。"],
	"U03": ["弩手",    540, 94, 12, 12, 4, 29, 50, "贯甲矢", "主目标受到 220% 伤害。\n穿透后方两格，各造成 120% 伤害。"],
	"U04": ["林哨",    510, 62, 10, 18, 4, 19, 60, "分羽", "向射程内最多 3 名敌人各射一支 140% 箭。"],
	"E01": ["灰卒",    680, 54, 18,  8, 1, 26,  0, "近战", "追击最容易接近的目标，举刀时锁定攻击。"],
	"E02": ["哨弩",    420, 72,  8,  8, 4, 32,  0, "狙击", "第 5 秒起每 7 秒瞄准生命比例最低者，弩箭造成 170% 伤害。"],
	"E03": ["关门兵", 1050, 52, 45, 16, 1, 30,  0, "固守", "第 3 秒起每 9 秒架盾一次，4 秒内减伤 40%。"],
	"E04": ["刃鸦",    460, 86, 12, 10, 1, 22,  0, "突刺", "2 秒锁定最后排，3 秒落地。\n3.4 秒突刺 240%，护卫可打断。"],
}
const COMMANDS = {"C00":"自主", "C01":"坚守", "C05":"护卫"}
const SCENES = [
	{"id":"1-N1", "map":"M01", "name":"风口驿道", "tag":"前哨", "rate":90,
	 "team":["E6", "F6", "B7", "I7"], "foes":["E01:E3", "E01:F3", "E02:E1"],
	 "tip":"两翼高地使远程普攻射程 +1，草丛可短暂隐蔽。"},
	{"id":"1-N2A", "map":"M02", "name":"灰栈桥", "tag":"渡口", "rate":100,
	 "team":["F7","E6","G8","D7"], "foes":["E01:E3","E03:F3","E02:E1","E04:F1"],
	 "tip":"刃鸦会扑向最后排。让盾卫护卫弩手，剑士独守桥头。"},
	{"id":"1-N3", "map":"M02", "name":"桥头夹击", "tag":"腹地", "rate":110,
	 "team":["E6","F6","G8","D7"], "foes":["E03:E3","E01:F3","E01:D3","E04:E1","E02:F1"],
	 "tip":"五敌压境。桥面比河流快一倍，注意保护后排。"},
	{"id":"T03", "map":"M02", "name":"第三秒", "tag":"演练", "rate":100,
	 "team":["F7","E6","G8"], "foes":["E01:E5","E04:H2"],
	 "tip":"固定阵型。切换坚守与护卫，比较 3.40 秒弩手的生命。"},
]

static func setup(index: int) -> Dictionary:
	var scene: Dictionary = SCENES[index]
	var army := []
	for i in scene.team.size():
		var cmd := "C00"
		if index == 3 and i == 0:
			cmd = "C01"
		army.append({"id": i+1, "code":"U%02d" % (i+1), "cell":scene.team[i], "cmd":cmd, "ward":0})
	for i in scene.foes.size():
		var pair = scene.foes[i].split(":")
		army.append({"id": 11+i, "code":pair[0], "cell":pair[1], "cmd":"C00", "ward":0})
	return {"map":scene.map, "rate":scene.rate, "drill":index==3, "army":army}
