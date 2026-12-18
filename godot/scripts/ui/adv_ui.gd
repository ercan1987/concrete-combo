extends RefCounted
## Adventure-Oberfläche: Auftrags-Anzeige, Minikarte, Zielpfeil, Gesprächsfenster, Auftragsbuch.

var ui
var main
var _map_tex: ImageTexture
var _map_for := 0
var _map_size := Vector2.ONE


func _init(u) -> void:
	ui = u
	main = u.main


# ---------- Minikarte ----------

func _build_map() -> void:
	var g = main.game
	var lv: SkateLevel = main.level
	if lv == null or g.geo == null:
		return
	if _map_for == lv.get_instance_id() and _map_tex:
		return
	_map_for = lv.get_instance_id()
	var S := 16 if lv.size.x < 6000 else 20
	var w := int(lv.size.x / S)
	var h := int(lv.size.y / S)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.16, 0.17, 0.24, 0.92))
	var mat_col := {"asphalt": Color(0.22, 0.22, 0.27), "pavers": Color(0.33, 0.3, 0.34), "grass": Color(0.2, 0.36, 0.22), "planks": Color(0.42, 0.32, 0.22),
		"carpet": Color(0.42, 0.2, 0.26), "carpetb": Color(0.2, 0.24, 0.42), "ice": Color(0.5, 0.7, 0.85), "convE": Color(0.55, 0.5, 0.25), "convW": Color(0.55, 0.5, 0.25)}
	for z in g.geo.zones:
		if mat_col.has(z.mat):
			img.fill_rect(Rect2i(int(z.x / S), int(z.y / S), maxi(1, int(z.w / S)), maxi(1, int(z.h / S))), mat_col[z.mat])
	for r in g.geo.ramps:
		img.fill_rect(Rect2i(int(r.x / S), int(r.y / S), maxi(1, int(r.w / S)), maxi(1, int(r.h / S))), Color(0.62, 0.5, 0.36))
	mat_col["concrete"] = Color(0.36, 0.37, 0.42)
	mat_col["gravel"] = Color(0.32, 0.3, 0.3)
	mat_col["smooth"] = Color(0.4, 0.42, 0.48)
	mat_col["wood"] = Color(0.48, 0.36, 0.24)
	mat_col["tiles"] = Color(0.3, 0.31, 0.4)
	for b in g.geo.boxes:
		var c := Color(0.72, 0.74, 0.82)
		if b.kind == "glasswall": c = Color(0.5, 0.75, 0.95)
		elif b.kind in ["fuselage", "wing", "tail"]: c = Color(0.92, 0.94, 0.98)
		elif b.kind in ["car", "bus", "tug"]: c = Color(0.85, 0.45, 0.45)
		img.fill_rect(Rect2i(int(b.x / S), int(b.y / S), maxi(1, int(b.w / S)), maxi(1, int(b.h / S))), c)
	_map_tex = ImageTexture.create_from_image(img)
	_map_size = Vector2(lv.size)


var big_map := false
const MAP_S := 16


## Karte zeichnen. view = sichtbarer Weltausschnitt (leer = ganze Karte)
func minimap(x: float, y: float, w: float, h: float, big := false) -> void:
	_build_map()
	if _map_tex == null:
		return
	var lvs := _map_size
	var view := Rect2(Vector2.ZERO, lvs)
	if not big:
		var c := Vector2(main.game.p.x, main.game.p.y)
		var vw := 2600.0
		var vh := vw * h / w
		view = Rect2(c - Vector2(vw, vh) / 2, Vector2(vw, vh))
		view.position = view.position.clamp(Vector2.ZERO, (lvs - view.size).max(Vector2.ZERO))
	var sc := minf(w / view.size.x, h / view.size.y)
	var mw := view.size.x * sc
	var mh := view.size.y * sc
	var ox := x + (w - mw) / 2
	var oy := y + (h - mh) / 2
	ui.R(ox - 2, oy - 2, mw + 4, mh + 4, Color(0.04, 0.03, 0.1, 0.88))
	var Sx: float = _map_tex.get_width() / lvs.x
	ui.img(_map_tex, ox, oy, mw, mh, Rect2(view.position * Sx, view.size * Sx))
	ui.rects.append({"id": "map", "x": ox, "y": oy, "w": mw, "h": mh})
	var P := func(v: Vector2) -> Vector2: return Vector2(ox + (v.x - view.position.x) * sc, oy + (v.y - view.position.y) * sc)
	var inside := func(q: Vector2) -> bool: return q.x >= ox and q.y >= oy and q.x <= ox + mw and q.y <= oy + mh
	for n in Adv.npcs:
		var mk := Adv.marker(n.npc_id)
		if mk == "" and not big:
			continue
		var q: Vector2 = P.call(n.global_position - main.level.global_position)
		if not inside.call(q): continue
		var col := Color("#ffd166") if mk == "!" else (Color("#3ddc97") if mk == "?" else Color(0.7, 0.75, 0.9))
		ui.R(q.x - 1.5, q.y - 1.5, 3, 3, col)
		if big:
			ui.ut((mk + " " if mk != "" else "") + str(n.info().get("name", "")), q.x + 3, q.y - 5, 6, col, "left", 600)
	for po in Adv.portals:
		var r := Rect2(po.global_position - main.level.global_position, Vector2(po.size))
		var q2: Vector2 = P.call(r.get_center())
		if not inside.call(q2): continue
		ui.R(q2.x - 2, q2.y - 2, 4, 4, Color("#b28dff"))
		if big:
			ui.ut(str(po.label).left(30), q2.x + 4, q2.y - 3, 5.5, Color("#d6c6ff"), "left", 600)
	var at = main.level.get_node_or_null("AirTraffic")
	if at:
		for pl in at.planes:
			var q4: Vector2 = P.call(pl.pos)
			if inside.call(q4):
				ui.R(q4.x - 2, q4.y - 2, 4, 4, Color(1, 1, 1, 0.9) if pl.state == "move" else Color(0.8, 0.85, 0.95, 0.6))
	var wp = Adv.waypoint()
	if wp != null:
		var q3: Vector2 = P.call(wp)
		q3 = q3.clamp(Vector2(ox, oy), Vector2(ox + mw, oy + mh))
		var pul := 2.0 + sin(ui.t * 6) * 1.0
		ui.R(q3.x - pul, q3.y - pul, pul * 2, pul * 2, Color("#ff6b81"))
	var pp: Vector2 = P.call(Vector2(main.game.p.x, main.game.p.y))
	ui.R(pp.x - 2, pp.y - 2, 4, 4, Color.WHITE)
	ui.R(pp.x - 1, pp.y - 1, 2, 2, Color("#3c78d8"))


func draw_big_map() -> void:
	var VW: float = ui.VW
	ui.R(0, 0, VW, 270, Color(0.04, 0.03, 0.1, 0.8))
	ui.ut("KARTE · " + AirportData.AREAS[Adv.area].name, 16, 8, 11, Color("#ffd166"))
	ui.ut("N / Tippen: schließen", VW - 16, 10, 7, Color(1, 1, 1, 0.6), "right", 600)
	minimap(16, 26, VW - 32, 236, true)


# ---------- HUD ----------

func hud() -> void:
	var g = main.game
	var VW: float = ui.VW
	var right := 44.0 if ui.is_touch else 6.0
	var mw := 112.0
	if big_map:
		draw_big_map()
		return
	_health(VW)
	minimap(VW - right - mw, 6, mw, 74)
	ui.ut(AirportData.AREAS[Adv.area].name.split(" · ")[1] if " · " in AirportData.AREAS[Adv.area].name else "", VW - right - mw / 2, 82, 6.5, Color(1, 1, 1, 0.7), "center", 600)
	ui.ut("Bordkarten %d/%d" % [Adv.S().found.size(), AirportData.COLLECTIBLES.size()], VW - right - mw / 2, 91, 6.5, Color("#ffd166"), "center", 600)
	# Auftrag
	var o := Adv.objective()
	var y := 58.0
	if not o.is_empty():
		var w := maxf(ui.tw(o.text, 7, 600), ui.tw(o.name, 8)) + 16
		ui.R(8, y, w, 30 if o.extra != "" else 21, Color(0.04, 0.03, 0.1, 0.62))
		ui.R(8, y, 2, 30 if o.extra != "" else 21, Color("#ffd166"))
		ui.ut(o.name, 14, y + 2, 8, Color("#ffd166"))
		ui.ut(o.text, 14, y + 12, 7, Color.WHITE, "left", 600)
		if o.extra != "":
			ui.ut(o.extra, 14, y + 21, 7, Color("#7cf3ff"), "left", 600)
	elif Adv.done_count() == 0:
		ui.ut("Sprich Leute mit „!“ an (Enter / E)", 10, y, 7, Color(1, 1, 1, 0.75), "left", 600)
	_waypoint()
	# Durchsage
	if Adv.announce_t > 0:
		var a2 := clampf(Adv.announce_t, 0, 1) * clampf((7.0 - Adv.announce_t) * 3, 0, 1)
		var lines: Array = ui._wrap("DURCHSAGE: " + Adv.announce, minf(360.0, VW - 140), 7)
		var bh := 8.0 + lines.size() * 10
		ui.R(VW / 2 - 186, 236 - bh, 372, bh, Color(0.04, 0.03, 0.1, 0.7 * a2))
		for i in lines.size():
			ui.ut(lines[i], VW / 2, 240 - bh + i * 10, 7, Color(1, 0.86, 0.5, a2), "center", 600)
	# Bereichsname
	if Adv.banner_t > 0:
		var a := clampf(Adv.banner_t, 0, 1)
		ui.ut(Adv.banner, VW / 2, 110, 14, Color(1, 0.82, 0.4, a), "center")
	# Ansprechen
	if Adv.near_npc != null and Adv.dialog.is_empty():
		var info: Dictionary = Adv.near_npc.info()
		var txt := ("Reden: " if ui.is_touch else "Enter / E: ") + "mit %s sprechen" % info.get("name", "")
		var tw: float = ui.tw(txt, 8) + 16
		ui.R(VW / 2 - tw / 2, 196, tw, 16, Color(0.04, 0.03, 0.1, 0.8))
		ui.ut(txt, VW / 2, 199, 8, Color("#7cf3ff"), "center")
		if ui.is_touch:
			ui.btn("talk", "Reden", VW / 2 - 30, 214, 60, 18, true)


## Lebensleiste, Warnhinweis, Bildschirm-Tönung, Aufzug-Anzeige, Rettungsdienst
func _health(VW: float) -> void:
	var VH: float = ui.VH
	var hp: float = Adv.hp()
	var f := hp / Adv.HP_MAX
	var t: float = ui.t
	var low := f < 0.3
	var x := 8.0
	var y := 46.0
	var w := 98.0
	ui.RR(x - 2, y - 2, w + 20, 12, Color(0.04, 0.03, 0.1, 0.62), 2)
	var beat := 1.0 + (0.25 * maxf(0, sin(t * 9)) if low else 0.0)
	ui.ut("❤", x + 1, y - 1.5 - (beat - 1) * 2, 8 * beat, Color("#ff6b81"))
	ui.R(x + 13, y + 1, w, 6, Color(0.1, 0.06, 0.16, 1))
	var c1 := Color("#3ddc97").lerp(Color("#ffd166"), clampf((0.6 - f) / 0.3, 0, 1)).lerp(Color("#ff4d6d"), clampf((0.32 - f) / 0.2, 0, 1))
	if low and int(t * 6) % 2 == 0:
		c1 = c1.lightened(0.3)
	ui.R(x + 13, y + 1, w * f, 6, c1)
	ui.R(x + 13, y + 1, w * f, 2, c1.lightened(0.35))
	for i in range(1, 4):
		ui.R(x + 13 + w * i / 4.0, y + 1, 1, 6, Color(0, 0, 0, 0.35))
	if low and Adv.ko.is_empty():
		ui.ut("Schwer verletzt – such Essen, Getränke oder Verbandszeug!", VW / 2, 160, 8, Color(1, 0.45, 0.5, 0.6 + 0.4 * sin(t * 6)), "center", 600)
	# Tönung: rot bei Treffer / niedriger Gesundheit, grün beim Heilen
	var red := maxf(Adv.hurt_flash * 0.5, (0.18 + 0.1 * sin(t * 5)) if low else 0.0)
	if red > 0.01:
		for i in 6:
			var k := (6 - i) / 6.0
			var bw := 6.0 + i * 7.0
			var col := Color(0.9, 0.05, 0.15, red * k * 0.35)
			ui.R(0, 0, bw, VH, col); ui.R(VW - bw, 0, bw, VH, col)
			ui.R(0, 0, VW, bw * 0.6, col); ui.R(0, VH - bw * 0.6, VW, bw * 0.6, col)
	if Adv.heal_flash > 0:
		ui.R(0, 0, VW, VH, Color(0.2, 0.9, 0.5, Adv.heal_flash * 0.12))
	# Aufzug: Türen öffnen sich
	if Adv.elev_portal != null:
		var pr := clampf(Adv.elev_t / 0.75, 0, 1)
		var lbl: String = Adv.elev_portal.label
		var tw: float = ui.tw(lbl, 8) + 20
		ui.R(VW / 2 - tw / 2, 176, tw, 18, Color(0.04, 0.03, 0.1, 0.8))
		ui.ut(lbl, VW / 2, 178, 8, Color("#ffd166"), "center")
		ui.R(VW / 2 - tw / 2 + 4, 190, (tw - 8) * pr, 2, Color("#ffd166"))
	# Rettungsdienst
	if not Adv.ko.is_empty():
		var kt: float = Adv.ko.t
		ui.R(0, 0, VW, 22, Color(0, 0, 0, 0.55))
		ui.R(0, VH - 22, VW, 22, Color(0, 0, 0, 0.55))
		var on := int(kt * 4) % 2 == 0
		ui.ut("RETTUNGSDIENST", VW / 2, 5, 11, Color("#ff6b81") if on else Color("#7cc4ff"), "center")
		ui.ut("Behandlung: -1.000 $", VW / 2, VH - 17, 8, Color.WHITE, "center", 600)
		if kt > Adv.KO_LEN - 1.4:
			ui.R(0, 0, VW, VH, Color(0, 0, 0, clampf((kt - (Adv.KO_LEN - 1.4)) / 1.2, 0, 1)))


func _waypoint() -> void:
	var wp = Adv.waypoint()
	if wp == null:
		return
	var xf: Transform2D = ui.get_viewport().get_canvas_transform()
	var sp: Vector2 = (xf * (Vector2(wp) + main.level.global_position)) / ui.s - Vector2(ui.ox, 0)
	var VW: float = ui.VW
	var VH: float = ui.VH
	var gp = main.game.p
	var dist := Vector2(gp.x, gp.y).distance_to(Vector2(wp))
	var col := Color("#ff6b81")
	if sp.x > 20 and sp.x < VW - 20 and sp.y > 30 and sp.y < VH - 20:
		var b := sin(ui.t * 5) * 3
		var tip := sp + Vector2(0, -30 + b)
		var pts := PackedVector2Array([(tip + Vector2(0, 6) + Vector2(ui.ox, 0)) * ui.s, (tip + Vector2(-5, -2) + Vector2(ui.ox, 0)) * ui.s, (tip + Vector2(5, -2) + Vector2(ui.ox, 0)) * ui.s])
		ui.draw_colored_polygon(pts, col)
		return
	var c := Vector2(VW / 2, VH / 2)
	var dv := sp - c
	var k := minf((VW / 2 - 16) / maxf(0.01, absf(dv.x)), (VH / 2 - 18) / maxf(0.01, absf(dv.y)))
	var ep := c + dv * k
	var dn := dv.normalized()
	var pts2 := PackedVector2Array([(ep + dn * 8 + Vector2(ui.ox, 0)) * ui.s, (ep - dn * 4 + dn.orthogonal() * 6 + Vector2(ui.ox, 0)) * ui.s, (ep - dn * 4 - dn.orthogonal() * 6 + Vector2(ui.ox, 0)) * ui.s])
	ui.draw_colored_polygon(pts2, col)
	var lp := ep - dn * 16
	ui.ut("%d m" % int(dist / 16.0), lp.x, lp.y - 4, 6.5, col, "center", 600)


# ---------- Gespräch ----------

func draw_dialog() -> void:
	var d: Dictionary = Adv.dialog
	var VW: float = ui.VW
	var x := 30.0
	var w := VW - 60.0
	var y := 176.0
	ui.R(0, 0, VW, 270, Color(0.04, 0.03, 0.1, 0.25))
	ui.panel(x, y, w, 88, 0.95, Color(1, 0.82, 0.4, 0.6))
	ui.ut(str(d.who), x + 10, y + 6, 10, Color("#ffd166"))
	if str(d.role) != "":
		ui.ut(str(d.role), x + 14 + ui.tw(str(d.who), 10), y + 9, 7, Color("#7cc4ff"), "left", 600)
	var line: String = d.lines[int(d.i)]
	var lines: Array = ui._wrap(line, w - 24, 8)
	for i in lines.size():
		ui.ut(lines[i], x + 10, y + 22 + i * 11, 8, Color.WHITE, "left", 600)
	var last: bool = int(d.i) >= d.lines.size() - 1
	if last and not d.choices.is_empty():
		var bw := minf(150.0, (w - 20) / d.choices.size() - 6)
		for i in d.choices.size():
			ui.btn(i, str(d.choices[i]), x + 10 + i * (bw + 6), y + 64, bw, 18, int(d.sel) == i)
	else:
		var hint := "Tippen" if ui.is_touch else "Enter"
		ui.ut(("weiter ▶ " if not last else "Ende ▶ ") + "(" + hint + ")", x + w - 10, y + 72, 7, Color(1, 1, 1, 0.6) if int(ui.t * 2) % 2 else Color(1, 0.82, 0.4, 0.9), "right", 600)
		ui.rects.append({"id": "dlg_next", "x": x, "y": y, "w": w, "h": 88})


func dialog_event(nav: String, ok: bool, back: bool, tap) -> void:
	if tap is int:
		Adv.dialog_input(int(tap))
	elif tap is String and tap == "dlg_next":
		Adv.dialog_input("next")
	elif nav == "tap":
		Adv.dialog_input("next")
	elif nav == "up" or nav == "left":
		Adv.dialog_input("up")
	elif nav == "down" or nav == "right":
		Adv.dialog_input("down")
	elif ok:
		Adv.dialog_input("next")
	elif back:
		Adv.dialog_input("close")


# ---------- Auftragsbuch (Pause) ----------

func quest_panel(x: float, y: float) -> void:
	ui.ut("AUFTRÄGE", x, y, 10, Color("#ffd166"))
	ui.ut("%d erledigt · Bordkarten %d/%d" % [Adv.done_count(), Adv.S().found.size(), AirportData.COLLECTIBLES.size()], x + 76, y + 2, 7, Color(1, 1, 1, 0.7), "left", 600)
	var yy := y + 16
	var tr := Adv.tracked()
	for id in Adv.active_ids():
		var qd: Dictionary = AirportData.QUESTS[id]
		ui.ut(("» " if id == tr else "· ") + qd.name, x, yy, 8, Color("#7cf3ff") if id == tr else Color.WHITE)
		ui.ut(str(Adv.step(id).get("text", "")), x + 10, yy + 10, 6.5, Color(1, 1, 1, 0.7), "left", 600)
		yy += 22
		if yy > y + 110:
			break
	var avail := []
	for id in AirportData.QUESTS:
		if Adv.available(id):
			avail.append(AirportData.NPCS[AirportData.QUESTS[id].giver].name)
	if not avail.is_empty() and yy < y + 120:
		ui.ut("Neue Aufträge bei: " + ", ".join(avail.slice(0, 4)), x, yy + 2, 6.5, Color("#ffd166"), "left", 600)
	if Adv.active_ids().is_empty() and avail.is_empty():
		ui.ut("Alles erledigt – du bist eine Legende!", x, yy, 8, Color("#3ddc97"))


func cycle_track() -> void:
	var a := Adv.active_ids()
	if a.is_empty():
		return
	var i := a.find(Adv.tracked())
	Adv.S().track = a[(i + 1) % a.size()]
	Audio.play("ui")
