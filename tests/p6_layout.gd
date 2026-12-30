extends RefCounted
const DB=preload("res://src/core/chapter.gd")
const EXPERIMENTS=["ranks","ranks_hold","ranks_auto","reverse","split","rear","ranged","auto","guards","front"]
const POSTS=["C6","H6","B6","I6","C7","H7","D7","G7"]

static func pressure(u: Dictionary) -> float:
	var stats: Array=DB.Roster.STATS[u.code]
	return float(stats[2])/float(stats[6])*(1.+.55*(u.star-1))*(1.+.1*u.gear.size())

static func layout(team: Array,mode: String) -> Array:
	var cells: Dictionary={}
	var ranked:=team.duplicate()
	ranked.sort_custom(func(a,b):return pressure(a)>pressure(b))
	var west:=0.
	var east:=0.
	var count:=[0,0]
	for i in ranked.size():
		var u: Dictionary=ranked[i]
		var side:=0 if west<=east else 1
		if count[side]>=4:side=1-side
		if side==0:west+=pressure(u)
		else:east+=pressure(u)
		var post: String=POSTS[2*count[side]+side]
		if mode=="reverse":post=POSTS[2*count[side]+1-side]
		cells[u.id]=post
		count[side]+=1
	var plan: Array=[]
	for i in team.size():
		var u: Dictionary=team[i]
		var reach: int=DB.Roster.STATS[u.code][5]
		var cell: String=u.cell
		var cmd: String="C02"
		match mode:
			"ranks","ranks_hold","ranks_auto","reverse":
				cell=cells[u.id]
				if mode=="ranks_hold" and reach>=4:cmd="C01"
				elif mode=="ranks_auto":cmd="C00"
			"split":
				cell=POSTS[i]
				if reach>=4:cmd="C01"
			"rear":cell=POSTS[i][0]+"8" if i>=4 else POSTS[i]
			"front":cell=char(66+i)+"6"
			"auto":cmd="C00"
			"ranged":
				if reach>=4:cmd="C01"
			"guards":
				if reach==1:cmd="C00"
		plan.append([cell,cmd])
	return plan
