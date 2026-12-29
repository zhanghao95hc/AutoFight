extends SubViewport

# The journal and the advancement comparison render the same miniature as the board.
const Piece=preload("res://src/art/piece.gd")
const Unit=preload("res://src/core/fighter.gd")
var code:=""
var figure: Piece
var model: Unit
var lens:=Camera3D.new()
var time:=0.0

func _ready() -> void:
	size=Vector2i(300,300)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_2X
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
	if figure:figure.free()
	code=id
	var branch: String=id.right(1) if id.begins_with("U") and id.length()==4 else ""
	model=Unit.new({"id":1,"cell":"A1","code":id.left(3) if branch else id,"branch":branch},100)
	figure=Piece.new()
	figure.build(model)
	add_child(figure)
	lens.size=3.38 if id=="B03" else 2.62 if id.begins_with("B") else 2.03
	var target:=Vector3.UP*(1.1 if id.begins_with("B") else .75)
	lens.position=target+Vector3(2.2,2.0,4)
	lens.look_at(target)
	time=0
	pose(0.)

func pose(dt: float) -> void:
	if not figure or render_target_update_mode==SubViewport.UPDATE_DISABLED:return
	time+=dt
	figure.facing=0
	figure.pose(model,0,Vector3.ZERO,time,1.,false,false)
	figure.rotation.y=.16+sin(time*.83)*.52
