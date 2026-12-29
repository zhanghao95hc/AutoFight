extends Control

const Grid = preload("res://src/core/grid.gd")
const Roster = preload("res://src/core/roster.gd")
const NIGHT := Color("#101e25")
const DEEP := Color("#0b161b")
const TEAL := Color("#73e2d0")
const GOLD := Color("#f1c47a")
const PAPER := Color("#f4edd8")
const DIM := Color("#a6baba")
const DULL := Color("#658080")
const RULE := Color("#34484d")
const DANGER := Color("#ff886a")
const STORM := Color("#223740")
const SKY := Color("#6cbff1")
const MID := HORIZONTAL_ALIGNMENT_CENTER
const END := HORIZONTAL_ALIGNMENT_RIGHT
var regular := SystemFont.new()
var strong := SystemFont.new()
var serif := SystemFont.new()
var game
var buttons := {}
var max_scroll := 0
var hovered := ""

var ui_percent:=100
var font_percent:=100
var accessible:=false
var vignette: ColorRect
var sheet_scale:=1.0
var sheet_origin:=Vector2.ZERO

func resize_sheet(amount: float) -> void:
	sheet_scale=amount
	sheet_origin=Vector2(800,450)*(1.0-amount)
	draw_set_transform(sheet_origin,0,Vector2.ONE*sheet_scale)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	regular.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","Source Han Sans CN"])
	strong.font_names=regular.font_names
	strong.font_weight=700
	serif.font_names=PackedStringArray(["Noto Serif SC","Source Han Serif SC","SimSun","Microsoft YaHei UI"])
	serif.font_weight=750
	vignette=ColorRect.new()
	var shade := vignette
	add_child(shade)
	shade.show_behind_parent=true
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code="""shader_type canvas_item;
	void fragment() {
		vec2 p=(UV-vec2(0.385,0.51))*vec2(2.28,1.93);
		float v=smoothstep(0.50,1.06,length(p));
		float edge=smoothstep(0.59,0.80,UV.x);
		COLOR=vec4(0.017,0.06,0.08,clamp(v*0.61+0.62*edge,0.025,0.85));
	}"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	shade.material=mat

func tx(s: String,x: float,y: float,pt := 18,c := PAPER,w := -1.0,align := HORIZONTAL_ALIGNMENT_LEFT,style := 0) -> void:
	var font: Font = [regular,strong,serif][style]
	var size_pt:=_size_pt(pt)
	if size_pt>pt and w>0:
		var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x
		if width>w:
			size_pt=maxi(12,floori(size_pt*w/width))
	if accessible:
		if c==DANGER:c=Color("#ffb548")
		elif c==TEAL:c=Color("#73dcff")
	draw_string(font,Vector2(x,y),s,align,w,size_pt,c)

func _size_pt(pt: int) -> int:
	if pt>34:return pt
	return roundi(pt*clampf((font_percent+0.32*(ui_percent-100))/100.0,0.9,1.3))

func wrap_text(s: String,x: float,y: float,w: float,pt := 16,c := DIM,h := 25) -> void:
	var part := ""
	h=maxi(h,_size_pt(pt)+3)
	for i in s.length():
		var ch:=s[i]
		if ch=="\n" or regular.get_string_size(part+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(pt)).x>w:
			tx(part,x,y,pt,c)
			part=""
			y+=h
			if ch=="\n":
				continue
		part+=ch
	tx(part,x,y,pt,c)

func stroked(s: String,p: Vector2,pt: int,c: Color) -> void:
	draw_string_outline(strong,p-Vector2(85,0),s,MID,170,_size_pt(pt),5,Color(Color("#07141b"),c.a*0.8))
	tx(s,p.x-85,p.y,pt,c,170,MID,1)

func rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func rim(r: Rect2,c: Color,w := 1.0) -> void:
	draw_rect(r,c,false,w)

func rule(x: float,y: float,w: float,c := RULE) -> void:
	rect(x,y,w,1,c)

func diamond(x: float,y: float,size: float,c: Color) -> void:
	var p:=Vector2(x,y)
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*size,p+Vector2.RIGHT*size,p+Vector2.DOWN*size,p+Vector2.LEFT*size]),c)

func button(id: String,x: float,y: float,w: float,h: float,s: String,kind := 0,pt := 17,enabled := true) -> void:
	var h1:=minf(h+(3 if h<36 else 6),h*ui_percent/100.0) if sheet_scale==1 else h
	y+=(h-h1)/2
	h=h1
	var r := Rect2(x,y,w,h)
	var hit:=Rect2(sheet_origin+r.position*sheet_scale,r.size*sheet_scale)
	if enabled:
		buttons[id]=hit
	var hot: bool=enabled and hit.has_point(game.cursor)
	var bg: Color=[STORM,Color("#244a4e"),GOLD,Color("#192b31")][kind]
	var edge: Color=[Color("#405860"),TEAL,Color("#ffda98"),RULE][kind]
	var fg: Color=[PAPER,TEAL,DEEP,DIM][kind]
	if not enabled:
		bg=Color("#17262d")
		edge=RULE
		fg=DULL
	elif hot:
		bg=bg.lightened(0.115)
		edge=PAPER
	draw_rect(r,bg)
	rim(r,edge)
	if kind==2:
		rim(r.grow(-4),Color("#9a713d"))
		diamond(x+18,y+h/2,4,Color("#775327"))
		diamond(x+w-18,y+h/2,4,Color("#775327"))
	if kind==1:
		rect(x+1,y+h-3,w-2,2,TEAL)
	tx(s,x,y+h/2+_size_pt(pt)*0.365,pt,fg,w,MID,1 if kind in [1,2] else 0)

func action_at(p: Vector2) -> String:
	for id in buttons:
		if buttons[id].has_point(p):
			return id
	return ""

func emblem(p: Vector2,r: float,side := GOLD) -> void:
	var hull := PackedVector2Array()
	for v in [Vector2(-0.8,-0.56),Vector2(0,-0.92),Vector2(0.8,-0.56),Vector2(0.68,0.42),Vector2(0,1.0),Vector2(-0.68,0.42)]:
		hull.append(p+r*v)
	draw_colored_polygon(hull,Color("#213840"))
	hull.append(hull[0])
	draw_polyline(hull,side,2.2,true)
	diamond(p.x,p.y+1,r*0.43,side)
	diamond(p.x,p.y+1,r*0.19,DEEP)

func flame(x: float,y: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x,y+19),Vector2(x-16,y+7),Vector2(x-16,y-11),Vector2(x-9,y-4),Vector2(x+1,y-26),Vector2(x+5,y-9),Vector2(x+13,y-16),Vector2(x+17,y+6)]),GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y+13),Vector2(x-7,y+4),Vector2(x,y-9),Vector2(x+7,y+4)]),Color("#b3542f"))
	draw_line(Vector2(x-17,y+20),Vector2(x,y+26),GOLD,2.0,true)
	draw_line(Vector2(x+17,y+20),Vector2(x,y+26),GOLD,2.0,true)

func meter(x: float,y: float,w: float,h: float,ratio: float,c: Color) -> void:
	rect(x,y,w,h,Color("#060e13"))
	rect(x+1,y+1,(w-2)*clampf(ratio,0.0,1.0),h-2,c)

func arrow(p: Vector2,q: Vector2,c: Color,dotted := false) -> void:
	if p.distance_to(q)<7:
		return
	var d:=(q-p).normalized()
	var end:=q-12*d
	if dotted:
		draw_dashed_line(p,end,Color("#0c222384"),4,7)
		draw_dashed_line(p,end,c,2,7)
	else:
		draw_line(p,end,Color("#0c22238e"),5,true)
		draw_line(p,end,c,2.5,true)
	draw_colored_polygon(PackedVector2Array([q,end+d.orthogonal()*5,end-d.orthogonal()*5]),c)
