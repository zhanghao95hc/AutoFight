extends Node3D

# The beacon is only attached after the last report has been saved. The
# surviving pieces stay on their actual cells and remain owned by the table.
const Forms=preload("res://src/art/forms.gd")
const BRONZE=Color("#b86827")
const TRIM=Color("#ffd073")
const SLATE=Color("#302735")
var lamps: Array[Node3D]=[]
var elapsed:=0.0

func _ready() -> void:
	var f:=Forms.new()
	var main:=Vector3(-0.5,0,-2.5)
	var ferry:=Vector3(-2.95,0.8,-4.67)
	var tower:=Vector3(2.95,0.8,-4.67)
	for i in 4:
		f.post(main+Vector3.UP*(0.11+i*0.2),Vector3(1.32-0.14*i,0.21,1.32-0.14*i),BRONZE if i%2 else SLATE)
	f.taper(main+Vector3.UP*0.97,Vector3(1.29,0.49,1.29),BRONZE,Vector3(180,0,0))
	f.post(main+Vector3.UP*1.19,Vector3(1.37,0.082,1.37),TRIM)
	for i in 8:
		var angle:=TAU*i/8.0
		f.point(main+Vector3(0.57*cos(angle),1.38,0.57*sin(angle)),Vector3(0.16,0.59,0.16),TRIM)
	# River lamp and a small belfry frame the two distant answering lights.
	f.box(ferry,Vector3(1.76,0.22,0.8),SLATE)
	for d in [-1,1]:
		f.box(ferry+Vector3(0.89*d,0.17,0),Vector3(0.57,0.17,0.78),BRONZE,Vector3(0,0,37*d))
		f.post(tower+Vector3(0.6*d,0.66,0),Vector3(0.16,1.54,0.18),BRONZE)
	f.post(ferry+Vector3.UP*0.51,Vector3(0.09,1.11,0.09),TRIM)
	f.box(ferry+Vector3.UP*1.12,Vector3(0.57,0.12,0.54),SLATE)
	f.point(tower+Vector3.UP*1.77,Vector3(2.22,1.06,2.22),SLATE)
	f.taper(tower+Vector3.UP*0.94,Vector3(0.78,0.87,0.78),TRIM)
	f.bake(self)
	for pos in [main+Vector3.UP*1.23,ferry+Vector3.UP*1.22,tower+Vector3.UP*0.13]:
		var lamp:=Node3D.new()
		add_child(lamp)
		lamps.append(lamp)
		lamp.position=pos
		for i in 9:
			var a:=i*TAU/9
			f.point(Vector3(cos(a)*0.23,0.5,sin(a)*0.23),Vector3(0.53,1.25+0.26*sin(3*a),0.52),Color("#ff6415") if i%2 else TRIM,Vector3(4,0,16*cos(a)))
		f.point(Vector3.UP*0.83,Vector3(0.64,1.9,0.64),Color("#ffed96"))
		f.bake(lamp,false,true)
		var light:=OmniLight3D.new()
		light.position=Vector3.UP*0.55
		light.light_color=Color("#ff8722")
		light.omni_range=5.7
		lamp.add_child(light)
	advance(0.0)

func advance(delta: float) -> void:
	elapsed+=delta
	for i in lamps.size():
		var t:=elapsed-0.9*i
		lamps[i].visible=t>0
		if t<=0:
			continue
		var intensity:=smoothstep(0.0,0.65,t)*(1.0 if i==0 else 0.44)
		lamps[i].scale=Vector3(1.0,1.0+sin(t*11.2)*0.11,1.0)*maxf(0.01,intensity)
		lamps[i].rotation.y=t*1.4
		lamps[i].get_child(-1).light_energy=(3.0+sin(t*7.0))*intensity
