extends SubViewport

# The journal and the advancement comparison render the same miniature as the board.
const Piece=preload("res://src/art/piece.gd")
const Unit=preload("res://src/core/fighter.gd")
const Cast=preload("res://src/art/cast_fx.gd")
const FX=preload("res://src/art/board_fx.gd")
var effects:FX
var code:=""
var figure: Piece
var model: Unit
var lens:=Camera3D.new()
var time:=0.0
var framing:=1.32
var previewing:=false
const DURATIONS=[72.,20.,20.,26.,16.,14.]

func _ready() -> void:
	size=Vector2i(300,300)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_DISABLED
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d6e8ff")
	env.ambient_light_energy=.66
	lens.environment=env
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	add_child(lens)
	lens.current=true
	for d in [-1,1]:
		var light:=DirectionalLight3D.new()
		light.light_energy=1.28 if d<0 else .48
		light.rotation_degrees=Vector3(-33,38 if d<0 else -138,0)
		light.light_color=Color("#ffe5c7") if d<0 else Color("#77d8ff")
		add_child(light)

func show_model(id: String) -> void:
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if id==code:return
	if effects:effects.reset()
	if figure:figure.free()
	code=id
	var branch: String=id.right(1) if id.begins_with("U") and id.length()==4 else ""
	model=Unit.new({"id":1,"cell":"A1","code":id.left(3) if branch else id,"branch":branch},100)
	figure=Piece.new()
	figure.build(model)
	add_child(figure)
	framing=1.67 if id.begins_with("B") else 1.32
	previewing=false
	lens.size=framing
	var target:=Vector3.UP*(.63 if id.begins_with("B") else .48)
	lens.position=target+Vector3(0,1.65,5)
	lens.look_at(target)
	time=0
	pose(0.)

func pose(dt: float) -> void:
	if not figure or render_target_update_mode==SubViewport.UPDATE_DISABLED:return
	if previewing:
		previewing=false
		lens.size=framing
		lens.position.x=0.
		if effects:effects.reset()
		_clear_action()
	time+=dt
	figure.facing=0
	figure.pose(model,0,Vector3.ZERO,time,1.,false,false)

func _clear_action() -> void:
	model.start=0
	model.due=0
	model.death=-1
	model.act=""
	figure.last_swing=-100
	figure.last_hit=-100
	figure.cast_due=-100
	figure.swing_type=""

# Preview only. Feed a short, repeatable cue to the real piece. This unit
# belongs to the portrait and has never been attached to the simulation.
func preview(action:int,tick:float,assist:=false) -> void:
	_clear_action()
	previewing=true
	var attacking:=action in [2,3]
	lens.position.x=.36 if attacking else 0.
	lens.size=maxf(2.27,framing*1.49) if attacking else framing*1.26
	match action:
		1:
			if not code.begins_with("B"):
				model.start=floori(tick/10.)*10
				model.due=model.start+10
				model.act="walk"
		2,3:
			var move:String="attack" if action==2 else model.code
			model.due=8 if action==2 else 10
			if tick<model.due:model.act=move
			else:
				figure.last_swing=model.due
				figure.swing_type=move
		4:figure.last_hit=2
		5:model.death=3
	figure.pose(model,tick,Vector3.RIGHT,0.,0.,true,false)
	if attacking:
		if not effects:
			effects=FX.new()
			add_child(effects)
		effects.begin(lens.global_basis,assist,figure.calm)
		Cast.demonstrate(effects,model,figure,action==3,tick)
		effects.flush(null)
	elif effects:effects.reset()
