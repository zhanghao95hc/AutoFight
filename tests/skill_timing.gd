extends SceneTree
# Tests of the presentation clock independent of the expedition simulation.
const Portrait=preload("res://src/art/portrait.gd")
const Skill=preload("res://src/art/skills.gd")
const Effects=preload("res://src/art/board_fx.gd")
const Book=preload("res://src/art/folio.gd")
const Kit=preload("res://src/art/field_kit.gd")
const HUD=preload("res://src/ui/interface.gd")
const Schedule=preload("res://src/core/encounters.gd")
var checks:=0
var failed:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,why:String) -> void:
	checks+=1
	if ok:return
	failed+=1
	printerr("FAIL ",why)

func probe(v,at:float) -> Array:
	var p=v.figure
	p.pose(v.model,at,Vector3.BACK,0.,0.,true,false)
	return [p.frame_index,p.launch_point(),p.sprite.transform,p.wind,p.release_age,p.drawing]

func timeline(v,id:String) -> void:
	v.show_model(id)
	var u=v.model
	var p=v.figure
	var duration:int=Schedule.ACTIONS[u.code][2] if u.code in Schedule.ACTIONS else 12 if u.enemy else 8
	var at:=100+duration
	u.start=100
	u.due=at
	u.act="attack"
	probe(v,at-3.)
	check(p.wind<0. and p.release_age<0. and p.lean==0.,id+" basic signature")
	u.act=u.code
	var event:={"key":"cast","tick":100,"skill":u.code,"src":1,"dst":2}
	p.observe(event,u)
	var middle:=probe(v,100.+.5*duration)
	check(middle[0]==19 and is_equal_approx(p.wind,.5),id+" unique wind")
	check(middle==probe(v,100.+.5*duration),id+" pause")
	u.act=""
	p.observe({"key":"interrupt","tick":at-1,"skill":u.code},u)
	probe(v,at+1.)
	check(p.wind<0. and p.release_age<0. and p.frame_index in [0,1,2],id+" cancel before release")
	# Rebuild after a seek: the fighter now describes a later action.
	u.start=at+6
	u.due=at+12
	p.observe(event,u)
	check(p.cast_due==at,id+" cold seek on non-damaging spell")
	var contact:=probe(v,at)
	check(p.frame_index==20 and p.release_age==0.,id+" matching due time")
	probe(v,at+2.95)
	check(p.frame_index==20,id+" 150 ms hold")
	probe(v,at+5.)
	check(p.frame_index==11,id+" recovery")
	check(contact==probe(v,at),id+" backwards")
	u.stun=at+5
	probe(v,at+3.)
	check(p.frame_index==13 and p.release_age<0.,id+" stun wins")
	u.stun=0
	u.act="attack"
	probe(v,at+6.)
	check(p.frame_index==7 and p.release_age<0.,id+" new action wins")
	if id=="U03B":
		p.observe({"key":"hit","skill":"U03","tick":at+6},u)
		check(p.last_swing<at,"second bolt must not restart the animation")
	for tag in ["reflect","follow","burn","ricochet","pool","extra","thaw"]:
		p.observe({"key":"hit","skill":tag,"tick":at+8},u)
		check(p.last_swing<at,id+" secondary swing "+tag)
	u.act=""
	probe(v,at+14.)
	check(p.wind<0. and p.release_age<0. and p.lean==0.,id+" settled")

func run() -> void:
	var v:=Portrait.new()
	root.add_child(v)
	var actors:=0
	for id in Book.BOOK:
		if id.begins_with("U") or id in Schedule.ACTIONS or id in ["E02","E03","E05"]:
			timeline(v,id)
			actors+=1
	var image:=Kit.sheet("skills").get_image()
	var basic:=Kit.sheet("sparks").get_image()
	check(image.get_size()==Vector2i(Skill.CELL*Skill.FRAMES,Skill.CELL*Skill.ROWS),"spell sheet")
	check(basic.get_size()==Vector2i(64*6,64*Effects.Spark.size()),"basic sheet")
	check(Effects.Spark.size()==Skill.BASE,"neither overlap nor holes between sheets")
	var masks:={}
	for row in Skill.ROWS+Skill.BASE:
		var spell:=row<Skill.ROWS
		var source:=image if spell else basic
		var y0:=row if spell else row-Skill.ROWS
		var cell:=Skill.CELL if spell else 64
		var poses:={}
		for i in (Skill.FRAMES if spell else 6):
			var frame:=source.get_region(Rect2i(i*cell,y0*cell,cell,cell))
			var bounds:=frame.get_used_rect()
			check(bounds.has_area(),"missing art "+str([i,row]))
			check(Rect2i(1,1,cell-2,cell-2).encloses(bounds),"cell gutter "+str([i,row]))
			poses[hash(frame.get_data())]=true
			if spell and i==4:
				var shape:=PackedByteArray()
				for y in cell:
					for x in cell:shape.append(int(frame.get_pixel(x,y).a>.5))
				var key:=hash(shape)
				check(key not in masks,"reused silhouette "+str(row))
				masks[key]=row
		check(poses.size()>=(10 if spell else 5),"missing animation "+str(row))
	check(Skill.life(true,"attack",false)==4. and Skill.life(true,"attack",true)==3.5 and Skill.life(true,"reflect",false)==2.5,"normal and reaction length")
	check(Skill.life(false,"U09",false)==13. and Skill.life(false,"U09",true)==11.,"primary length")
	var stream:=[{"tick":6,"key":"hit","amount":20,"skill":"U04","src":3,"parent":2}]
	for amount in [32,53,39]:stream.append({"tick":7,"key":"hit","amount":amount,"skill":"U04","src":3,"parent":2})
	var copy:=stream.duplicate(true)
	check(HUD.volley(stream,3)==Vector2i(3,124) and copy==stream,"grouped numbers match raw events")
	stream[2].src=4
	check(HUD.volley(stream,3)==Vector2i(1,39),"separate casters")
	print("SKILL TIMING ",actors," active variants, ",masks.size()," unique silhouettes, ",checks," checks, ",failed," failures")
	v.queue_free()
	await process_frame
	quit(int(failed!=0))
