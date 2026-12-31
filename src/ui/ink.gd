extends Control

const Grid = preload("res://src/core/grid.gd")
const Roster = preload("res://src/core/roster.gd")
const Pixels=preload("res://src/art/field_kit.gd")
const Folio=preload("res://src/art/folio.gd")
const NIGHT := Color("#181c33")
const DEEP := Color("#0c0d20")
const TEAL := Color("#76efd9")
const GOLD := Color("#ffd184")
const PAPER := Color("#fff1d9")
const DIM := Color("#c3c9df")
const DULL := Color("#989eb9")
const RULE := Color("#464c6b")
const DANGER := Color("#ff906e")
const STORM := Color("#2b3459")
const SKY := Color("#83cffa")
const MID := HORIZONTAL_ALIGNMENT_CENTER
const END := HORIZONTAL_ALIGNMENT_RIGHT
enum Mark { OUTPOST, FORK, LETTER, BATTLE, BOUNTY, CAMP, KEEP, PARTY, LOCK, UNLOCK, ROLL, CHEST }
var regular := SystemFont.new()
var strong := SystemFont.new()
var serif := SystemFont.new()
var game
var buttons := {}
var max_scroll := 0
var hovered := ""
var focus_time:=0.0
var motion_time:=0.0
var last_focus:=""
var ui_percent:=100
var font_percent:=100
var accessible:=false
var vignette: ColorRect
var sheet_scale:=1.0
var sheet_origin:=Vector2.ZERO

func update_motion(dt: float,calm: bool) -> void:
	if last_focus!=hovered:
		focus_time=0
		last_focus=hovered
	focus_time=1.0 if calm else minf(1.0,focus_time+dt*7.0)
	motion_time=0.0 if calm else motion_time+dt

func focus(id: String) -> float:
	if id!=hovered:return 0.0
	return 1.0-pow(1.0-focus_time,3)

func wash(r: Rect2,a: Color,b: Color,horizontal:=false) -> void:
	var p:=r.position
	var q:=r.end
	var ends:=PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
	draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),ends)

func glyph(index:int,p:Vector2,r:float,tint:=Color.WHITE) -> void:
	var region:=Rect2(32*(index%9),32*floori(index/9.),32,32)
	draw_texture_rect_region(Pixels.sheet("icons"),Rect2((p-Vector2.ONE*r).round(),Vector2.ONE*roundf(r*2)),region,tint)

func mark(index:int,p:Vector2,r:float,tint:=Color.WHITE) -> void:
	var region:=Rect2(24*(index%6),24*floori(index/6.),24,24)
	draw_texture_rect_region(Pixels.sheet("waymarks"),Rect2((p-Vector2.ONE*r).round(),Vector2.ONE*roundf(r*2)),region,tint)

# Custom-painted controls and standard buttons share the same pointer space.
func register_hit(id:String,r:Rect2) -> bool:
	var hit:=Rect2(sheet_origin+r.position*sheet_scale,r.size*sheet_scale)
	buttons[id]=hit
	return hit.has_point(game.cursor)

func coin(p: Vector2,r: float,c:=GOLD) -> void:
	glyph(45,p,r*1.26,Color.WHITE if c==GOLD else c)

func chip(r:Rect2,c:Color,cut:=4.) -> void:
	var a:=r.position.round()
	var b:=r.end.round()
	var k:=minf(cut,floorf(minf(r.size.x,r.size.y)*.24))
	rect(a.x+k,a.y,b.x-a.x-k*2,k,c)
	rect(a.x,a.y+k,b.x-a.x,b.y-a.y-k*2,c)
	rect(a.x+k,b.y-k,b.x-a.x-k*2,k,c)

func resize_sheet(amount: float) -> void:
	sheet_scale=amount
	sheet_origin=Vector2(800,450)*(1.0-amount)
	draw_set_transform(sheet_origin,0,Vector2.ONE*sheet_scale)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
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
	if w>0 and not s.is_empty():
		var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x
		if width>w:
			size_pt=maxi(12,floori(size_pt*(w-2)/width))
			while size_pt>12 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x>w-1:
				size_pt-=1
	if accessible:
		if c==DANGER:c=Color("#ffb548")
		elif c==TEAL:c=Color("#73dcff")
	draw_string(font,Vector2(x,y),s,align,w,size_pt,c)

func _size_pt(pt: int) -> int:
	if pt>34:return pt
	return roundi(pt*clampf((font_percent+0.32*(ui_percent-100))/100.0,0.9,1.3))

func _wrap_lines(s: String,w: float,pt: int) -> PackedStringArray:
	var lines:=PackedStringArray()
	var part := ""
	var i:=0
	while i<s.length():
		var ch:=s[i]
		i+=1
		# Treat numeric effects (e.g. 170%, 3.4) as one token.
		if ch in "0123456789":
			while i<s.length() and s[i] in "0123456789.%":
				ch+=s[i]
				i+=1
			if i+1<s.length() and s[i]==" " and s[i+1] in "秒格层次份颗":
				ch+=s.substr(i,2)
				i+=2
		if i<s.length() and s[i] in "。！？，；、」）" and ch!="\n":
			ch+=s[i]
			i+=1
		if ch=="\n" or (part and regular.get_string_size(part+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(pt)).x>w):
			lines.append(part)
			part=""
			if ch=="\n" or ch==" ":continue
		part+=ch
	# Keep a final measure or a stranded character with its clause on narrow cards.
	var short_tail:=part.length()<=2 or (part.length()<=6 and part.get_slice(" ",0).is_valid_float())
	if short_tail and part and not lines.is_empty() and lines[-1].length()>7 and not s.contains("\n"):
		var last:=lines[-1]
		var cut:=maxi(maxi(last.rfind("，"),last.rfind("。"))+1,last.rfind("并"))
		if cut>3 and cut<last.length():
			var tail:=last.substr(cut)+part
			if regular.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(pt)).x<=w:
				lines[-1]=last.left(cut)
				part=tail
	lines.append(part)
	return lines

func wrap_text(s: String,x: float,y: float,w: float,pt:=16,c:=DIM,h:=25,rows:=0) -> void:
	var lines:=_wrap_lines(s,w,pt)
	while rows and lines.size()>rows and _size_pt(pt)>13:
		pt-=1
		lines=_wrap_lines(s,w,pt)
	h=maxi(h,_size_pt(pt)+3)
	for line in lines:
		tx(line,x,y,pt,c)
		y+=h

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

func button(id: String,x: float,y: float,w: float,h: float,s: String,kind := 0,pt := 17,enabled := true,icon := -1) -> void:
	var h1:=minf(h+(3 if h<36 else 6),h*ui_percent/100.0) if sheet_scale==1 else h
	y+=(h-h1)/2
	h=h1
	var r := Rect2(x,y,w,h)
	var hot: bool=enabled and register_hit(id,r)
	var bg: Color=[STORM,Color("#1c4854"),GOLD,Color("#1e253f")][kind]
	var edge: Color=[Color("#6c7898"),TEAL,Color("#ffe4a5"),RULE][kind]
	var fg: Color=[PAPER,TEAL,DEEP,DIM][kind]
	if not enabled:
		bg=Color("#1d2136")
		edge=RULE
		fg=DULL
	elif hot:
		bg=bg.lightened(.06+.08*focus(id))
		edge=PAPER
	var action:=kind==2 and enabled
	var lit:=kind==1 and enabled
	var cut:=5. if action else 3.
	chip(r.grow(1.),Color("#090b19"),cut)
	chip(r,edge,cut)
	chip(r.grow(-2.),bg,cut-1.)
	var upper:=Color("#fff2b9") if action else bg.lightened(.12 if enabled else .04)
	var lower:=Color("#bf652f") if action else bg.darkened(.38)
	rect(x+cut,y+2,w-cut*2,3 if action else 2,upper)
	rect(x+cut,y+h-6,w-cut*2,4,lower)
	if action:
		rect(x+3,y+h-10,w-6,4,Color("#f2a44c"))
		if icon<0 and w>148 and w-55>_size_pt(pt)*s.length():
			for side in [-1,1]:
				var cx:float=x+w/2+side*(w/2-18-3*focus(id))
				for k in 3:
					rect(cx+side*3*k,y+h*.5-6+2*k,3,12-4*k,Color("#723832"))
	elif lit or hot:
		var length:=w-12 if lit else (w-12)*focus(id)
		rect(x+(w-length)/2,y+h-5,length,3,TEAL if lit else GOLD)
	var offset:=0.
	if icon>=0:
		var radius:=minf(16.,h*.32)
		offset=radius*2+10
		mark(icon,Vector2(x+radius+10,y+h*.5-1),radius,Color.WHITE if enabled else DULL)
	tx(s,x+5+offset,y+h/2+_size_pt(pt)*.365,pt,fg,w-10-offset,MID,1 if kind in [1,2] else 0)

func action_at(p: Vector2) -> String:
	for id in buttons:
		if buttons[id].has_point(p):
			return id
	return ""

func emblem(p: Vector2,r: float,side := GOLD) -> void:
	glyph(50,p,r*1.2,side.lightened(.6))

func flame(x: float,y: float) -> void:
	glyph(46,Vector2(x,y-2),27)
	rect(x-10,y+21,20,3,GOLD)
	rect(x-6,y+24,12,2,Color("#aa5836"))

func meter(x: float,y: float,w: float,h: float,ratio: float,c: Color) -> void:
	rect(x,y,w,h,Color("#090a13"))
	var length:=(w-2)*clampf(ratio,0.0,1.0)
	rect(x+1,y+1,length,h-2,c)
	if h>6:
		rect(x+1,y+1,length,2,c.lightened(.36))
		rect(x+1,y+h-3,length,2,c.darkened(.3))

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
# All compact character portraits use the board illustration, even before
# a SubViewport is ready. Trim transparent margins around the neutral pose.
func faceplate(id:String,p:Vector2,r:float) -> void:
	var entry:Dictionary=Folio.BOOK[id]
	var rest:Array=entry.rest
	var start:=Vector2(Folio.cell(entry.row)*Folio.CELL)
	var area:=Rect2(start+Vector2(Folio.FOOT)+Vector2(rest[0],-rest[1]),Vector2(rest[2]-rest[0]+1,rest[3]+rest[1]+1))
	var half:=area.size*r/maxf(area.size.x,area.size.y)
	draw_texture_rect_region(Pixels.sheet("company"),Rect2((p-half).round(),(half*2).round()),area)
