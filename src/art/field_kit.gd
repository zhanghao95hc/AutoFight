extends "res://src/art/roles.gd"

# Shared by the board, journal and the UI. Also works before the first editor import.
static var sheets:Dictionary={}

static func sheet(id:String) -> Texture2D:
	if not sheets.has(id):
		var path:="res://assets/pixels/"+id+".png"
		if FileAccess.file_exists(path):
			var image:=Image.new()
			var err:=image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
			assert(err==OK,path)
			sheets[id]=ImageTexture.create_from_image(image)
		else:
			sheets[id]=load(path)
	return sheets[id]

# World sizes are independent of deployment cells and input hit targets.
static func ratio(u) -> float:
	if u.code.begins_with("B"):return .94
	if u.derived or u.code.begins_with("S"):return .765
	return .85 if u.code=="E15" else .88
