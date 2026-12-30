extends SceneTree
# QA only. Render the production models, poses and marks from the journal.
const Portrait=preload("res://src/art/portrait.gd")
const Catalog=preload("res://src/core/chapter.gd")
class Sheet extends "res://src/ui/campaign_pages.gd":
	var cells: Array=[]
	var textures: Dictionary={}
	var heading_text: String
	var cols: int
	var rows: int

	func _draw() -> void:
		rect(0,0,1600,900,DEEP)
		tx("余烬远征",42,57,32,GOLD,210,MID,2)
		tx(heading_text,294,55,26,PAPER)
		tx("0.7.0    /    图鉴核对",1210,55,17,TEAL,342,END)
		rule(42,80,1516,GILT)
		var w:=1516.0/cols
		var h:=780.0/rows
		for i in cells.size():
			var id: String=cells[i]
			var x: float=42+(i%cols)*w
			var y: float=96+floorf(float(i)/cols)*h
			var unit: bool=textures.has(id)
			var variant: bool=id.begins_with("U") and id.length()==4
			var label:=DB.title({"code":id.left(3),"star":2,"branch":id.right(1)}) if variant else DB.name_of(id)
			var color:=GOLD if id.begins_with("B") or id.begins_with("R") else DANGER if id.begins_with("E") else TEAL
			rect(x+2,y+2,w-4,h-4,Color("#1d3441") if variant else Color("#142a35"))
			if unit:
				var r:=minf(h-57,w-34)
				draw_texture_rect(textures[id],Rect2(x+(w-r)*.5,y+3,r,r),false)
				insignia(id,Vector2(x+31,y+32),21,color)
				tx(id,x+16,y+h-32,15,color,61)
				tx(label,x+65,y+h-29,21,PAPER,w-78,MID,1)
				var root_id:=id.left(3) if variant else id
				tx(DB.Roster.STATS[root_id][8],x+65,y+h-9,14,DIM,w-78,MID)
			else:
				insignia(id,Vector2(x+w*.5,y+58),41,color)
				tx(label,x+9,y+h-31,20,PAPER,w-18,MID,1)
				tx(id,x+9,y+h-10,14,color,w-18,MID)

var sheet:=Sheet.new()
var view:=Portrait.new()
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func render(title: String,items: Array,cols: int,rows: int,key: String) -> void:
	sheet.heading_text=title
	sheet.cols=cols
	sheet.rows=rows
	sheet.cells=items
	sheet.queue_redraw()
	await RenderingServer.frame_post_draw
	var path:="res://qa-output/p6/catalog-"+str(root.size.x)+"-"+key+".png"
	if root.get_texture().get_image().save_png(path)!=OK:failures+=1
	print("SHEET ",title," ",items.size())

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output/p6"))
	root.add_child(sheet)
	root.add_child(view)
	var classes: Array=[]
	var foes: Array=[]
	for id in Catalog.POOL:classes.append_array([id,id+"A",id+"B"])
	for i in range(1,16):foes.append("E%02d"%i)
	foes.append_array(["B01","B02","B02E","B03","S01","S02","S03","S04"])
	var digests: Dictionary={}
	for id in classes+foes:
		view.show_model(id)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img:=view.get_texture().get_image()
		var area:=img.get_used_rect()
		if area.size.x<25 or area.size.y<25:
			printerr("FAIL empty portrait ",id)
			failures+=1
		var digest:=hash(img.get_data())
		if digests.has(digest):
			printerr("FAIL duplicate models ",id," ",digests[digest])
			failures+=1
		digests[digest]=id
		sheet.textures[id]=ImageTexture.create_from_image(img)
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	await render("团员与分支    /    守桥人、林间信使",classes.slice(0,18),6,3,"team1")
	await render("团员与分支    /    炉边夜班及援军",classes.slice(18),6,3,"team2")
	await render("敌军、首领与衍生物",foes,6,4,"army")
	await render("装备与遗物",Catalog.ITEMS.keys()+Catalog.RELICS.keys(),9,5,"items")
	print("P6 CATALOG ",digests.size()," unique portraits, ",failures," failures")
	sheet.queue_free()
	view.queue_free()
	await process_frame
	quit(int(failures>0))
