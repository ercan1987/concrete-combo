extends SceneTree
# Galerie der Sprite-Figur: Zeilen = Zustände, Spalten = Ansichten bzw. Phasen
var cvs := []
func cell(st: Dictionary, n: int, x: int, y: int, skin := 0, board := 0) -> void:
	var cv = load("res://scripts/game/rig_canvas.gd").new()
	root.add_child(cv)
	cv.rig.setup(0, skin, board)
	for i in n: cv.rig.update(1.0/60.0, st)
	cv.rig.show_board = st.st != "bail"
	cv.redraw()
	cvs.append([cv, x, y])
func _initialize() -> void:
	await process_frame
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var page: String = OS.get_cmdline_user_args()[1]
	var y := 0
	if page == "a":
		for s in [{"st":"ground","speed":120.0}, {"st":"ground","speed":120.0,"charge":1.0}, {"st":"air","air_t":0.05,"vz":170.0}, {"st":"air","air_t":0.4,"vz":0.0}, {"st":"ground","speed":100.0,"land_t":0.1}]:
			for i in 8:
				var q: Dictionary = s.duplicate(); q.hd = i*TAU/8; cell(q, 20, i, y)
			y += 1
	elif page == "b":
		for hd in [0.0, PI/4, PI/2, PI, -PI/2]:
			for i in 8:
				cell({"st":"air","hd":hd,"vz":0.0,"air_t":0.3,"flip":{"id":"kickflip","ph":(i+0.5)/8.0}}, 6, i, y)
			y += 1
	elif page == "c":
		for hd in [0.0, PI/4, -PI/2]:
			for i in 8: cell({"st":"ground","hd":hd,"speed":90.0,"pushing":true}, 4+i*6, i, y)
			y += 1
		var g := ["fiftyfifty","boardslide","smith","bluntslide"]
		for i in 4: cell({"st":"grind","hd":0.0,"gid":g[i],"bal":0.1}, 20, i, y)
		cell({"st":"manual","hd":0.0,"nose":false}, 20, 4, y); cell({"st":"lip","hd":-PI/2,"lid":"invert"}, 20, 5, y); cell({"st":"bail","hd":0.0,"bail_t":0.7}, 20, 6, y); cell({"st":"bail","hd":PI,"bail_t":1.15,"bail_hard":true}, 20, 7, y)
		y += 1
		for i in 4: cell({"st":"ground","hd":0.6,"speed":50.0}, 20, i, y, i, i)
		var gr := ["method","indy","rocket","sp_christ"]
		for i in 4: cell({"st":"air","hd":0.0,"grab":{"id":gr[i],"t":0.4}}, 20, 4+i, y)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img := Image.create(8*110, 5*124, false, Image.FORMAT_RGBA8); img.fill(Color("#a2a3b4"))
	for c in cvs:
		var im: Image = c[0].get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
		img.blend_rect(im, Rect2i(9, 0, 110, 124), Vector2i(c[1]*110, c[2]*124))
	img.resize(img.get_width()*2, img.get_height()*2, Image.INTERPOLATE_NEAREST); img.save_png(out); quit()
