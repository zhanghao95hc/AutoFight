extends RefCounted
const DB=preload("res://src/core/chapter.gd")
const Grid=preload("res://src/core/grid.gd")
const POSTS=["C6","H6","B6","I6","C7","H7","D7","G7"]

# No simulated battle, seed, future reward or random draw. Estimate distribution
# by starting files. Keep an existing crossfire unless the unit mix needs space.
static func wings(team: Array) -> Array:
	var lanes:=[0,0]
	for u in team:lanes[int(Grid.cell(u.cell).x>=5)]+=1
	return lanes

static func spread(team: Array) -> bool:
	var lanes:=wings(team)
	return mini(lanes[0],lanes[1])==0 or team.any(func(u):return u.code=="U05") and team.any(func(u):return u.code=="U04")

static func layout(team: Array,alternate:=false) -> Array:
	var plan: Array=[]
	var move:=alternate or spread(team)
	for i in team.size():
		var u: Dictionary=team[i]
		var hold: bool=DB.Roster.STATS[u.code][5]>=4 and not alternate
		plan.append([POSTS[i] if move else u.cell,"C01" if hold else "C02"])
	return plan

static func note(team: Array) -> String:
	var lanes:=wings(team)
	var line:="起阵西 %d、东 %d。"%lanes
	if not team:return "上阵后可查看两翼分布。"
	if not mini(lanes[0],lanes[1]):return line+"一侧空缺，分一名长射手过去。"
	if spread(team):return line+"猎刃会离位，拉开两翼，林哨坚守。"
	return line+"先保留两翼，让长射手坚守。若一侧先停钟，调一名输出到另一侧。"
