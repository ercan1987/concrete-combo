class_name SkaterRig
extends RefCounted
## Prozeduraler Pixel-Skater: 3D-Skelett (Beine, Arme, Torso, Kopf, Haare) + 3D-Board.
## Wird aus jeder Richtung korrekt gezeichnet und für jeden Trick anders gepost.
## Koordinaten im "Stance-Raum": f = Richtung Board-Nose, s = Zehenseite, u = oben (Pixel).

const DECK_Z := 5.0
const OUT := Color("#120f24")

var ci := 0
var k := 1.0
var hair_style := "spiky"
var C := {}            ## Farben
var bcol: Color        ## Board-Unterseite
var bcol_d: Color

# Dynamik
var t := 0.0
var push_ph := 0.0
var push_amt := 0.0
var push_state := 0      ## 0 aus · 1 Fuß runter · 2 Fuß am Boden · 3 zurück aufs Board
var push_t := 0.0
var plant := Vector3.ZERO
var lift_from := Vector3.ZERO
var lean_s := 0.0
var crouch_s := 0.3
var pony: Array = []
var pony_v: Array = []
var last_world := Vector3.ZERO
var prev_hd := 0.0
var turn := 0.0
var grab_in := 0.0
var bail_rot := 0.0
var crouch_v := 0.0       ## Feder-Geschwindigkeit der Hocke (Nachfedern nach Landungen)
var idle_time := 0.0
var hf_s = null           ## nachgezogene Handpositionen (Folgebewegung der Arme)
var hb_s = null
var _dt := 0.016

# Ergebnis der Pose (Stance-Raum, vor Drehung)
var J := {}
var board_basis := Basis.IDENTITY
var board_c := Vector3(0, 0, DECK_Z)
var draw_hd := 0.0
var global_basis := Basis.IDENTITY
var global_pivot := Vector3.ZERO
var prims: Array = []
var show_board := true
## Gezeichneter Sprite-Satz (siehe pixel_skater.gd); leer = Figur wird aus Formen gezeichnet
var sheet := ""
## Aussehen aus dem Baukasten (Look); leer = alte Darstellung aus Formen (Passanten, Figuren im Adventure)
var look := {}
var skin := 0
var last_st := {}

const BASE := {
	"hair": [52, 92, 220], "hair_l": [104, 146, 248], "hair_d": [30, 50, 146],
	"skin": [238, 190, 160], "skin_d": [206, 146, 124],
	"shirt": [236, 236, 244], "shirt_d": [192, 192, 210],
	"jacket": [46, 44, 62], "jacket_l": [82, 80, 106], "jacket_d": [30, 28, 42],
	"pants": [78, 66, 88], "pants_l": [114, 100, 126], "pants_d": [48, 36, 52],
	"acc": [214, 54, 64], "acc_d": [158, 34, 48],
}
const HAIR := {"kai": "spiky", "mila": "pony", "theo": "locs", "yuki": "bob", "bruno": "cap"}
const SCALE := {"kai": 1.0, "mila": 1.02, "theo": 1.04, "yuki": 0.93, "bruno": 1.06}

## Charakter-Design: Statur, Kleidung, Schuhe, Extras – macht jede Figur unverwechselbar.
## sh/hip/torso/head/arm/leg = Maße (1.0 = normal)
## top: hoodie · crop · flannel · track · vest · jacket   sleeve: long · rolled · none
## pants: baggy · skinny · shorts · track · cargo · regular   shoe: high · chunky · low
const DESIGN := {
	"kai": {"stance": 0.0, "armw": 1.0, "sh": 1.0, "hip": 1.0, "torso": 1.0, "head": 1.0, "arm": 1.0, "leg": 1.08,
		"top": "hoodie", "sleeve": "long", "pants": "baggy", "shoe": "high",
		"extras": ["headphones"], "iris": [60, 110, 230]},
	"mila": {"stance": -0.04, "armw": 1.1, "sh": 0.9, "hip": 0.94, "torso": 1.04, "head": 0.96, "arm": 0.86, "leg": 0.86,
		"top": "crop", "sleeve": "long", "pants": "skinny", "shoe": "chunky",
		"extras": ["kneepads", "earrings"], "iris": [60, 170, 120]},
	"theo": {"stance": 0.06, "armw": 0.9, "sh": 1.0, "hip": 0.94, "torso": 1.06, "head": 1.0, "arm": 0.95, "leg": 0.94,
		"top": "flannel", "sleeve": "rolled", "pants": "shorts", "shoe": "low",
		"extras": ["headband", "backpack", "socks"], "iris": [96, 62, 38]},
	"yuki": {"stance": 0.14, "armw": 0.8, "sh": 0.86, "hip": 0.9, "torso": 0.94, "head": 1.04, "arm": 0.86, "leg": 0.9,
		"top": "track", "sleeve": "long", "pants": "track", "shoe": "low",
		"extras": ["goggles", "gloves"], "iris": [52, 46, 70]},
	"bruno": {"stance": -0.06, "armw": 1.25, "sh": 1.26, "hip": 1.12, "torso": 1.0, "head": 1.02, "arm": 1.32, "leg": 1.16,
		"top": "vest", "sleeve": "none", "pants": "cargo", "shoe": "chunky",
		"extras": ["beard", "chain", "wristbands"], "iris": [110, 72, 40]},
}
const GENERIC := {"stance": 0.0, "armw": 1.0, "sh": 1.0, "hip": 1.0, "torso": 1.0, "head": 1.0, "arm": 1.0, "leg": 1.0,
	"top": "jacket", "sleeve": "long", "pants": "regular", "shoe": "low", "extras": [], "iris": [60, 80, 160]}
var D: Dictionary = GENERIC


func has_x(x: String) -> bool:
	return (D.extras as Array).has(x)


func setup(char_idx: int, skin_idx: int, board_idx: int) -> void:
	ci = char_idx
	skin = skin_idx
	var ch: Dictionary = Data.char_at(char_idx)
	sheet = ch.id
	# der eigene Skater trägt, was im Baukasten eingestellt ist, die Crew ihre Vorlage
	look = Look.mein() if char_idx >= Data.ME else Look.vorlage(ch.id)
	var sk: Dictionary = ch.skins[skin] if skin < ch.skins.size() else ch.skins[0]
	hair_style = HAIR.get(ch.id, "spiky")
	k = SCALE.get(ch.id, 1.0)
	D = DESIGN.get(ch.id, GENERIC)
	C = {}
	for key in BASE:
		var cat: String = key.split("_")[0]
		var c: Array = BASE[key]
		if sk.c.has(cat):
			var tp: Array = sk.c[cat]
			var hsv := CC.rgb2hsv(c[0], c[1], c[2])
			var sat := 0.0 if float(tp[1]) == 0.0 else minf(1.0, tp[1] * (1.0 if cat == "skin" else maxf(0.5, hsv.y / 0.6)))
			c = CC.hsv2rgb(fmod(tp[0], 360.0), sat, minf(1.0, hsv.z * tp[2]))
		C[key] = CC.rgb(c)
	# eigene Farbpalette des Outfits (kräftige, gestaltete Farben)
	if sk.has("p"):
		for cat in sk.p:
			var col := CC.rgb(sk.p[cat])
			C[cat] = col
			if C.has(cat + "_l"): C[cat + "_l"] = col.lightened(0.25)
			if C.has(cat + "_d"): C[cat + "_d"] = col.darkened(0.3 if cat != "skin" else 0.14)
	var bd: Dictionary = Data.BOARDS[board_idx] if board_idx < Data.BOARDS.size() else Data.BOARDS[0]
	bcol = CC.rgb(CC.hsv2rgb(bd.h, bd.s, minf(1.0, 0.75 * bd.vm)))
	bcol_d = CC.rgb(CC.hsv2rgb(bd.h, bd.s, minf(1.0, 0.45 * bd.vm)))
	pony = []
	pony_v = []


## Passanten: schlichtes, zufällig variiertes Design (damit sie nicht wie die Profis aussehen)
func generic(seed_v: int) -> void:
	sheet = ""
	look = {}
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	D = GENERIC.duplicate()
	D.top = ["jacket", "hoodie", "jacket", "track"][r.randi() % 4]
	D.pants = ["regular", "regular", "shorts", "baggy"][r.randi() % 4]
	D.sh = r.randf_range(0.9, 1.12)
	D.arm = D.sh
	hair_style = ["short", "bob", "long", "cap", "short"][r.randi() % 5]
	pony = []
	pony_v = []


## Eigenes Aussehen für Figuren (NPCs): Farben [r,g,b] pro Teil + Frisur + Größe
func set_look(lk: Dictionary) -> void:
	sheet = ""
	look = {}
	D = GENERIC.duplicate()
	for key in ["top", "sleeve", "pants", "shoe"]:
		if lk.get(key + "_t", null) is String:
			D[key] = lk[key + "_t"]
	if lk.has("extras"):
		D.extras = lk.extras
	for cat in ["hair", "skin", "shirt", "jacket", "pants", "acc"]:
		if lk.has(cat):
			var c := CC.rgb(lk[cat])
			C[cat] = c
			if C.has(cat + "_l"): C[cat + "_l"] = c.lightened(0.28)
			if C.has(cat + "_d"): C[cat + "_d"] = c.darkened(0.3)
	if lk.has("style"):
		hair_style = str(lk.style)
		pony = []
		pony_v = []
	if lk.has("k"):
		k = float(lk.k)


# ---------- Mathe ----------

static func rot(axis: Vector3, deg: float) -> Basis:
	return Basis(axis, deg_to_rad(deg))


static func smooth(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * (3 - 2 * x)


static func ik(a: Vector3, target: Vector3, l1: float, l2: float, hint: Vector3) -> Vector3:
	var d := a.distance_to(target)
	d = clampf(d, 0.01, l1 + l2 - 0.05)
	var dir := (target - a).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2 * d)
	var h := sqrt(maxf(0, l1 * l1 - x * x))
	var bend := (hint - dir * hint.dot(dir))
	if bend.length() < 0.001:
		bend = Vector3(0, 0, 1)
	return a + dir * x + bend.normalized() * h


func bpt(q: Vector3) -> Vector3:
	## Punkt auf dem Board (Board-Koordinaten um die Deckmitte) -> Stance-Raum
	return board_c + board_basis * q


# ---------- Pose ----------

## st: Zustand vom Spiel (siehe player_view.gd)
func update(dt: float, st: Dictionary) -> void:
	t += dt
	last_st = st
	var hd: float = st.hd
	var dh := CC.norm(hd - prev_hd)
	prev_hd = hd
	turn = lerpf(turn, clampf(dh / maxf(dt, 0.001), -6, 6), minf(1, dt * 8))
	var state: String = st.st
	var spd: float = st.get("speed", 0.0)
	draw_hd = hd
	board_basis = Basis.IDENTITY
	board_c = Vector3(0, 0, DECK_Z)
	global_basis = Basis.IDENTITY
	global_pivot = Vector3.ZERO
	var body_yaw := 0.0
	var torso_yaw := deg_to_rad(-12)
	var lean_f := 0.05
	var lean_b := 0.0
	var crouch := 0.25
	var arms := "relaxed"
	var hand_t := {}       # "f"/"b" -> Ziel im Stance-Raum
	var ff_free = null      # Fußziel, wenn nicht auf dem Board
	var bf_free = null
	var feet_lift := 0.0
	var spread := 0.0
	var bal: float = st.get("bal", 0.0)

	# Carven
	var tl := clampf(turn * spd / 900.0, -0.45, 0.45) if state == "ground" else 0.0
	lean_s = lerpf(lean_s, tl, minf(1, dt * 6))

	match state:
		"idle", "ground":
			crouch = 0.2 + float(D.get("stance", 0.0)) + 0.55 * float(st.get("crouch", 0.0))
			if st.get("land_t", 0.0) > 0:
				crouch += 0.6 * st.land_t / 0.12
			crouch += sin(t * 2.2) * 0.02
			board_basis = rot(Vector3(1, 0, 0), rad_to_deg(lean_s) * 0.35)
			lean_b = lean_s
			# Pushen
			# Pushen: Fuß setzt neben dem Board (Zehenseite, vorne) auf, bleibt am Boden stehen
			# (wandert relativ zum Board mit dessen Tempo nach hinten) und kommt in einem Bogen zurück.
			var pushing: bool = st.get("pushing", false) and spd < 200
			var on_board := bpt(Vector3(-6.0 * k, 0.6, 0))
			if pushing and push_state == 0:
				push_state = 1; push_t = 0.0; lift_from = on_board
			if push_state != 0:
				push_t += dt
				var fp := on_board
				match push_state:
					1:
						var q := smooth(clampf(push_t / 0.17, 0, 1))
						var tgt := Vector3(4.5 * k, 5.2, 0.3)
						fp = lift_from.lerp(tgt, q) + Vector3(0, 0, sin(q * PI) * 3.5)
						if push_t >= 0.17:
							push_state = 2; push_t = 0.0; plant = tgt
					2:
						plant.x -= maxf(spd, 40.0) * dt * 0.9
						fp = plant
						if plant.x < -15.0 * k or push_t > 0.42:
							push_state = 3; push_t = 0.0; lift_from = plant
					3:
						var q2 := smooth(clampf(push_t / 0.22, 0, 1))
						fp = lift_from.lerp(on_board, q2) + Vector3(0, 0, sin(q2 * PI) * 5.0)
						if push_t >= 0.22:
							push_state = 1 if pushing else 0
							push_t = 0.0; lift_from = on_board
				push_amt = move_toward(push_amt, 1.0, dt * 8)
				# Körper dreht nach vorne, Standbein beugt sich während der Fuß am Boden ist
				var dip := 0.25 if push_state == 2 else 0.0
				torso_yaw = lerpf(torso_yaw, deg_to_rad(-58), push_amt)
				crouch = lerpf(crouch, 0.42 + dip, push_amt)
				lean_f = 0.12 * push_amt
				bf_free = fp
				push_ph = fmod(push_ph + dt / 0.8, 1.0)
			else:
				push_amt = move_toward(push_amt, 0.0, dt * 6)
				push_ph = 0.0
			arms = "ride"
			# hohes Tempo: tiefer und nach vorn gelehnt (Abfahrtshocke)
			var tuck := clampf((spd - 240.0) / 90.0, 0.0, 1.0) * (1.0 - push_amt)
			crouch += 0.2 * tuck
			lean_f += 0.09 * tuck
			if spd < 8 and state == "ground":
				arms = "idle"
				idle_time += dt
			else:
				idle_time = 0.0
			if idle_time > 2.5 and float(st.get("cheer", 0.0)) <= 0:
				var g := _fidget(idle_time - 2.5)
				torso_yaw += g.get("yaw", 0.0)
				lean_f += g.get("lean", 0.0)
				crouch += g.get("crouch", 0.0)
				for hk in ["f", "b"]:
					if g.has("h" + hk):
						hand_t[hk] = g["h" + hk]
				if g.has("arms"):
					arms = g.arms
			if float(st.get("cheer", 0.0)) > 0:
				var ch := float(st.cheer)
				var pump := absf(sin(ch * 9.0))
				crouch += 0.25 * pump
				arms = "cheer"
			# Wackelige Landung: Oberkörper rudert, Brett kippelt
			var sk2 := float(st.get("sketch", 0.0))
			if sk2 > 0:
				var w2 := sk2 / 0.55
				lean_b += sin(t * 24.0) * 0.38 * w2
				lean_f += sin(t * 17.0) * 0.12 * w2
				board_basis = rot(Vector3(1, 0, 0), sin(t * 24.0) * 9.0 * w2) * board_basis
				arms = "flail"
			# Ollie aufladen: tiefer in die Knie
			if float(st.get("charge", 0.0)) > 0.04:
				crouch += 0.35 * float(st.charge)
		"air":
			crouch = 0.55
			arms = "air"
			feet_lift = 0.0
			var fl = st.get("flip", null)
			var gb = st.get("grab", null)
			if st.has("wr"):
				# Wallride: Brett kippt Richtung Wand, Körper lehnt sich hinein
				var sd := float(st.wr)
				board_basis = rot(Vector3(1, 0, 0), -62.0 * sd)
				board_c = Vector3(0, 0, DECK_Z + 2.0)
				lean_b = -0.55 * sd
				crouch = 0.6
				arms = "balance"
			elif fl != null:
				var spec: Dictionary = TrickAnims.FLIP.get(fl.id, {"roll": 360})
				var ph: float = clampf(fl.ph, 0, 1)
				var e := smooth(ph)
				var sn := sin(ph * PI)
				feet_lift = sn * 5.0
				spread = sn * 2.5
				crouch = 0.75
				var roll := float(spec.get("roll", 0)) * e
				var yaw := float(spec.get("yaw", 0)) * e
				var pitch := float(spec.get("pitch", 0)) * e + float(spec.get("pitch_arc", 0)) * sn
				roll += float(spec.get("roll_arc", 0)) * sn
				match spec.get("curve", ""):
					"hospital":
						roll = 180.0 * smooth(ph / 0.35) + 180.0 * smooth((ph - 0.65) / 0.35)
						yaw = 360.0 * smooth((ph - 0.3) / 0.4)
					"under":
						roll = 360.0 * smooth(ph / 0.5) - 360.0 * smooth((ph - 0.5) / 0.5)
				var pv := float(spec.get("pivot", 0.0)) * k
				board_basis = rot(Vector3(0, 0, 1), yaw) * rot(Vector3(0, 1, 0), pitch) * rot(Vector3(1, 0, 0), roll)
				board_c = Vector3(0, 0, DECK_Z + sn * 2.0)
				if pv != 0.0:
					board_c += Vector3(pv, 0, 0) - board_basis * Vector3(pv, 0, 0)
				body_yaw = float(spec.get("body_yaw", 0)) * e
				if spec.has("body_pitch"):
					global_basis = rot(Vector3(0, 1, 0), -float(spec.body_pitch) * e)
					global_pivot = Vector3(0, 0, 16 * k)
				if spec.get("front_kick", 0.0) > 0:
					ff_free = Vector3(15 * k, 2, DECK_Z + 3).lerp(Vector3(6 * k, 0.6, DECK_Z), 1.0 - sn)
				if spec.get("back_kick", 0.0) > 0:
					bf_free = Vector3(-15 * k, 2, DECK_Z + 1).lerp(Vector3(-6.5 * k, 0.6, DECK_Z), 1.0 - sn)
				if spec.get("hand", "") != "" and ph < 0.7:
					hand_t[spec.hand] = bpt(Vector3(10 * k, 0, 0))
				arms = "flail"
			elif gb != null:
				var spec2: Dictionary = TrickAnims.GRAB.get(gb.id, {"hand": "b", "pt": 0.0, "side": "toe"})
				grab_in = minf(1.0, float(gb.t) / 0.16)
				var tweak := smooth(clampf((float(gb.t) - 0.35) / 0.5, 0, 1))
				var e2 := smooth(grab_in) * (1.0 + 0.35 * tweak)
				var legs: float = spec2.get("legs", 0.8)
				crouch = lerpf(0.55, 0.45 + legs * 0.55, e2)
				var spin_r := float(spec2.get("spin_roll", 0)) * fmod(float(gb.t) / 0.6, 1.0)
				var spin_y := float(spec2.get("spin_yaw", 0)) * fmod(float(gb.t) / 0.6, 1.0)
				board_basis = rot(Vector3(0, 0, 1), float(spec2.get("yaw", 0)) * e2 + spin_y) * rot(Vector3(0, 1, 0), float(spec2.get("pitch", 0)) * e2) * rot(Vector3(1, 0, 0), (float(spec2.get("roll", 0)) * e2 + spin_r))
				board_c = Vector3(0, 0, DECK_Z + 3.0 * e2 * legs)
				lean_f = float(spec2.get("lean", 0.0)) * 0.45 * e2
				var side := 3.8 if spec2.get("side", "toe") == "toe" else -3.8
				var gp := bpt(Vector3(float(spec2.pt) * 11.5 * k, side, -0.5))
				var hand: String = spec2.get("hand", "b")
				if hand == "both":
					hand_t["f"] = gp + Vector3(0, 1, 0)
					hand_t["b"] = gp - Vector3(0, 1, 0)
				else:
					hand_t[hand] = gp
				if spec2.has("ff"):
					ff_free = Vector3(6 * k, 0.6, DECK_Z).lerp(Vector3(6 * k, 0.6, DECK_Z) + spec2.ff, e2)
				if spec2.has("bf"):
					bf_free = Vector3(-6.5 * k, 0.6, DECK_Z).lerp(Vector3(-6.5 * k, 0.6, DECK_Z) + spec2.bf, e2)
				arms = "christ" if spec2.get("christ", false) else "grab_" + str(spec2.get("free", "up"))
			else:
				grab_in = 0.0
				if float(st.get("cheer", 0.0)) > 0:
					arms = "cheer"
				var vz: float = st.get("vz", 0.0)
				crouch = 0.45 + clampf(-vz / 400.0, -0.2, 0.3)
				# Ollie: Tail schlägt auf (Nose hoch), vorderer Fuß zieht das Brett nach vorn, am Scheitel Beine anziehen
				var at := float(st.get("air_t", 1.0))
				if at < 0.26 and not st.has("wr"):
					var pop := 1.0 - smooth(clampf(at / 0.26, 0, 1))
					var pv2 := -9.0 * k
					board_basis = rot(Vector3(0, 1, 0), -24.0 * pop)
					board_c = Vector3(0, 0, DECK_Z) + Vector3(pv2, 0, 0) - board_basis * Vector3(pv2, 0, 0)
					ff_free = Vector3((6.0 + 4.0 * pop) * k, 0.6, DECK_Z + 2.0 + 4.0 * pop)
					crouch = lerpf(crouch, 0.3, pop)
				var apex := clampf(1.0 - absf(vz) / 160.0, 0, 1)
				crouch = lerpf(crouch, 0.82, apex * 0.7)
				feet_lift = maxf(feet_lift, apex * 2.5)
			# Drehen: Oberkörper führt die Drehung an, Arme öffnen sich
			var sd2 := float(st.get("spin_dir", 0))
			if sd2 != 0 and fl == null:
				torso_yaw = lerpf(torso_yaw, deg_to_rad(28.0) * sd2, 0.7)
				if gb == null:
					arms = "flail"
		"grind":
			var spec3: Dictionary = TrickAnims.GRIND.get(st.get("gid", ""), {})
			draw_hd = hd + deg_to_rad(float(spec3.get("yaw", 0)))
			board_basis = rot(Vector3(0, 1, 0), float(spec3.get("pitch", 0))) * rot(Vector3(1, 0, 0), float(spec3.get("roll", 0)))
			board_c = Vector3(-float(spec3.get("shift", 0.0)) * k, float(spec3.get("lat", 0.0)), DECK_Z - 2.0)
			if spec3.has("shift"):
				board_c += Vector3(float(spec3.shift) * k, 0, 0) - board_basis * Vector3(float(spec3.shift) * k, 0, 0)
			body_yaw = float(spec3.get("body_yaw", 0))
			crouch = 0.45
			lean_b = bal * 0.5
			arms = "balance"
		"manual":
			var nose: bool = st.get("nose", false)
			var piv := Vector3((9.5 if nose else -9.5) * k, 0, -DECK_Z + 1.5)
			board_basis = rot(Vector3(0, 1, 0), 11.0 if nose else -11.0)
			board_c = Vector3(0, 0, DECK_Z) + piv - board_basis * piv
			lean_f = (0.28 if nose else -0.28) + bal * 0.25
			crouch = 0.35
			arms = "balance"
			lean_b = 0.0
		"lip":
			var spec4: Dictionary = TrickAnims.LIP.get(st.get("lid", ""), {})
			draw_hd = hd + deg_to_rad(float(spec4.get("yaw", 0)))
			var sh := float(spec4.get("shift", 0.0)) * k
			board_basis = rot(Vector3(0, 1, 0), float(spec4.get("pitch", 0))) * rot(Vector3(1, 0, 0), float(spec4.get("roll", 0)))
			board_c = Vector3(-sh, 0, DECK_Z) + (Vector3(sh, 0, 0) - board_basis * Vector3(sh, 0, 0))
			crouch = 0.4
			arms = "balance"
			lean_f = bal * 0.25
			if spec4.get("invert", false):
				global_basis = rot(Vector3(1, 0, 0), 180 + bal * 12)
				global_pivot = Vector3(0, 0, 20 * k)
				crouch = float(spec4.get("legs", 0.3))
				arms = "plant"
				if spec4.get("split", false):
					ff_free = Vector3(13 * k, 1, DECK_Z + 4)
					bf_free = Vector3(-13 * k, 1, DECK_Z + 4)
				if spec4.get("onefoot", false):
					bf_free = Vector3(-6 * k, 9, DECK_Z + 2)
		"walk":
			var wp: float = st.get("walk_ph", t * 1.6)
			var wa := sin(wp * TAU)
			torso_yaw = deg_to_rad(-90)
			crouch = 0.12
			board_c = Vector3(0, 0, DECK_Z - 2.5)
			arms = "relaxed"
			ff_free = Vector3(wa * 5 * k, -2.2, 0.4 + maxf(0, cos(wp * TAU)) * 2.5)
			bf_free = Vector3(-wa * 5 * k, 2.2, 0.4 + maxf(0, -cos(wp * TAU)) * 2.5)
			hand_t["f"] = Vector3(-wa * 4 * k, -5.8 * k, 15 * k)
			hand_t["b"] = Vector3(wa * 4 * k, 5.8 * k, 15 * k)
			if st.get("stun", false):
				hand_t["f"] = Vector3(1, -7 * k, 34 * k)
				hand_t["b"] = Vector3(1, 7 * k, 34 * k)
		"bail":
			# Phasen (bt läuft von 1.4 bis 0): Fallen/Überschlag (1.4–1.0), Liegen/Rutschen (1.0–0.45), Aufstehen (0.45–0)
			var bt: float = st.get("bail_t", 0.0)
			var kind := int(st.get("bail_k", 0))
			var hard: bool = st.get("bail_hard", false)
			var axis := Vector3(0, 1, 0) if kind < 2 else Vector3(1, 0, 0)
			var sg := 1.0 if kind % 2 == 0 else -1.0
			var fall := smooth(clampf((1.4 - bt) / 0.4, 0, 1))
			var up := smooth(clampf(bt / 0.45, 0, 1))
			var a := fall * up
			var ang := 84.0 * a * sg
			if hard:
				# Überschlag: eine volle Rolle während des Fallens
				ang += 360.0 * sg * smooth(clampf((1.4 - bt) / 0.45, 0, 1)) * up
			var wob := sin(t * 11) * 6 * a * clampf((bt - 0.45) / 0.55, 0, 1)
			global_basis = rot(axis, ang) * rot(Vector3(0, 0, 1), wob)
			global_pivot = Vector3(0, 0, 9 * k * a)
			crouch = 0.25 + 0.45 * a
			lean_f = -0.2 * a * sg if kind < 2 else 0.0
			arms = "flail" if bt > 1.0 else ("plant" if bt < 0.45 else "relaxed")
			ff_free = Vector3(6 * k, 3 + 4 * a, 0.5 + 3 * a)
			bf_free = Vector3(-6 * k, -2 - 3 * a, 0.5 + 2 * a)

	# Hocke als gedämpfte Feder: Landungen federn sichtbar nach, statt hart einzurasten
	var tgt_c := clampf(crouch, 0, 1)
	var hdt := minf(dt, 0.033)
	crouch_v += ((tgt_c - crouch_s) * 320.0 - crouch_v * 24.0) * hdt
	crouch_s = clampf(crouch_s + crouch_v * hdt, -0.1, 1.15)
	_dt = dt
	_build(torso_yaw, deg_to_rad(body_yaw), lean_f, lean_b, arms, hand_t, ff_free, bf_free, feet_lift, spread, bal, st)


func _build(torso_yaw: float, body_yaw: float, lean_f: float, lean_b: float, arms: String, hand_t: Dictionary, ff_free, bf_free, feet_lift: float, spread: float, bal: float, st: Dictionary) -> void:
	J = {}
	var by := Basis(Vector3(0, 0, 1), body_yaw)
	var hip_h := DECK_Z + (14.1 - 5.0 * crouch_s) * k
	var hc := by * Vector3(-0.3 - lean_f * 2, -0.6 + lean_b * 2, 0) + Vector3(0, 0, hip_h + board_c.z - DECK_Z)
	# Torso-Richtungen
	var fwd := by * Vector3(-sin(torso_yaw), cos(torso_yaw), 0)       # Brust zeigt hierhin (Zehenseite)
	var lat := by * Vector3(cos(torso_yaw), sin(torso_yaw), 0)        # Schulterachse (zur Nose)
	var up := Vector3(lean_f, lean_b * 0.8, 1).normalized()
	up = up.rotated(Vector3(0, 0, 1), body_yaw) if body_yaw != 0 else up
	var hip_lat := by * Vector3(cos(torso_yaw * 0.4), sin(torso_yaw * 0.4), 0)
	var chest := hc + up * (9.6 * k * float(D.torso))
	var neck := chest + up * (1.4 * k)
	var head := neck + up * (7.2 * k) + Vector3(0, 0, sin(t * 2.2) * 0.3)
	var sh_f := chest + lat * (4.8 * k * float(D.sh))
	var sh_b := chest - lat * (4.8 * k * float(D.sh))
	var hp_f := hc + hip_lat * (2.8 * k * float(D.hip))
	var hp_b := hc - hip_lat * (2.8 * k * float(D.hip))
	# Füße
	var ff0 := bpt(Vector3(6 * k + spread, 0.6, 0)) + Vector3(0, 0, feet_lift)
	var bf0 := bpt(Vector3(-6.5 * k - spread, 0.6, 0)) + Vector3(0, 0, feet_lift)
	if feet_lift > 0:
		ff0 = by * Vector3(6 * k + spread, 0.6, DECK_Z + feet_lift + 2)
		bf0 = by * Vector3(-6.5 * k - spread, 0.6, DECK_Z + feet_lift + 2)
	var ff: Vector3 = ff_free if ff_free != null else ff0
	var bf: Vector3 = bf_free if bf_free != null else bf0
	var lt := 7.2 * k
	var kn_f := ik(hp_f, ff, lt, lt, fwd + lat * 0.35)
	var kn_b := ik(hp_b, bf, lt, lt, fwd - lat * 0.05)
	# Arme
	var la := 6.3 * k
	var hf: Vector3
	var hb: Vector3
	var sw := sin(t * 3.0) * 0.6
	match arms:
		"idle":
			hf = sh_f + lat * 1.5 + fwd * 1.0 - Vector3(0, 0, 11.5 * k)
			hb = sh_b - lat * 1.5 + fwd * 1.0 - Vector3(0, 0, 11.5 * k)
		"ride":
			var aw2 := float(D.get("armw", 1.0))
			hf = sh_f + lat * (5.5 + sw) * aw2 + fwd * 1.5 - Vector3(0, 0, 8 * k)
			hb = sh_b - lat * (4.5 - sw) * aw2 + fwd * 2.0 - Vector3(0, 0, 9 * k)
			if push_amt > 0.1:
				# Arme pendeln gegen den Schritt
				var a := sin(push_ph * TAU) * 4.5 * push_amt
				hf = hf.lerp(sh_f + fwd * (2.0 + a) - Vector3(0, 0, 10 * k), push_amt)
				hb = hb.lerp(sh_b + fwd * (2.0 - a) - Vector3(0, 0, 10 * k), push_amt)
		"air":
			hf = sh_f + lat * 6.5 + fwd * 1.5 - Vector3(0, 0, 3)
			hb = sh_b - lat * 6.0 + fwd * 1.5 - Vector3(0, 0, 4)
		"flail":
			hf = sh_f + lat * 7 + Vector3(0, 0, 6 + sin(t * 18) * 3)
			hb = sh_b - lat * 7 + Vector3(0, 0, 5 + cos(t * 18) * 3)
		"balance":
			var b := bal * 6
			hf = sh_f + lat * 11 + Vector3(0, 0, 1 + b)
			hb = sh_b - lat * 11 + Vector3(0, 0, 1 - b)
		"christ":
			hf = sh_f + lat * 13 + Vector3(0, 0, 1)
			hb = sh_b - lat * 13 + Vector3(0, 0, 1)
		"plant":
			hf = sh_f + lat * 6 + Vector3(0, 0, 6)
			hb = Vector3(0, -1.5, 0.5)
		"cheer":
			var pm := sin(t * 11.0) * 2.0
			hf = sh_f + lat * 3.5 + up * (11.0 * k + pm) + fwd * 1.0
			hb = sh_b - lat * 3.5 + up * (11.0 * k - pm) + fwd * 1.0
		_:
			hf = sh_f + lat * 2 + fwd * 1.5 - Vector3(0, 0, 10.5 * k)
			hb = sh_b - lat * 2 + fwd * 1.5 - Vector3(0, 0, 10.5 * k)
	if arms.begins_with("grab_"):
		var free := arms.substr(5)
		var fa := Vector3.ZERO
		match free:
			"up": fa = Vector3(0, 0, 12) + lat * 3
			"out": fa = lat * 12 + Vector3(0, 0, 2)
			"back": fa = -fwd * 6 + Vector3(0, 0, 8) - lat * 3
			_: fa = lat * 8
		hf = sh_f + fa
		hb = sh_b + Vector3(fa.x * -1, fa.y, fa.z) if free != "" else sh_b - lat * 6
	# Folgebewegung: freie Hände hängen der Zielposition minimal hinterher (Nachschwingen)
	var lag := minf(1.0, _dt * 16.0)
	if hand_t.has("f"):
		hf = hand_t.f
	elif hf_s != null and (hf_s as Vector3).distance_to(hf) < 14.0 * k:
		hf = (hf_s as Vector3).lerp(hf, lag)
	if hand_t.has("b"):
		hb = hand_t.b
	elif hb_s != null and (hb_s as Vector3).distance_to(hb) < 14.0 * k:
		hb = (hb_s as Vector3).lerp(hb, lag)
	hf_s = hf
	hb_s = hb
	var el_hint := -fwd * 0.6 - Vector3(0, 0, 0.5)
	var el_f := ik(sh_f, hf, la, la, el_hint + lat * 0.4)
	var el_b := ik(sh_b, hb, la, la, el_hint - lat * 0.4)
	# Blickrichtung: nach vorne (Board-Nose), bei Grinds/Manual etwas mehr
	var look := (Vector3(1, 0, 0) * 0.8 + fwd * 0.55).normalized()
	if st.get("st", "") == "bail":
		look = fwd
	J = {"hc": hc, "chest": chest, "neck": neck, "head": head, "sh_f": sh_f, "sh_b": sh_b, "hp_f": hp_f, "hp_b": hp_b,
		"kn_f": kn_f, "kn_b": kn_b, "ff": ff, "bf": bf, "el_f": el_f, "el_b": el_b, "hf": hf, "hb": hb,
		"fwd": fwd, "lat": lat, "up": up, "look": look}
	if global_basis != Basis.IDENTITY:
		for key in J:
			if key in ["fwd", "lat", "up", "look"]:
				J[key] = global_basis * J[key]
			else:
				J[key] = global_pivot + global_basis * (J[key] - global_pivot)


## Leerlauf-Gesten je Crew-Mitglied (nach 2,5 s Stillstand, wechseln alle ~3 s)
func _fidget(it: float) -> Dictionary:
	var cyc := 3.4
	var idx := int(it / cyc) % 2
	var ph := fmod(it, cyc) / cyc
	var env := sin(clampf(ph / 0.85, 0, 1) * PI)   # weich rein und raus
	var g := {}
	match hair_style:
		"spiky":   # Kai: nickt zur Musik / dehnt den Nacken
			if idx == 0:
				g.lean = sin(it * TAU * 2.0) * 0.07 * env
				g.crouch = absf(sin(it * TAU * 2.0)) * 0.06 * env
			else:
				g.yaw = sin(ph * TAU) * 0.5 * env
		"pony":    # Mila: richtet den Zopf / schaut sich um
			if idx == 0:
				g.hb = Vector3(-1.0 * k, 1.5, 33.0 * k) * env + Vector3(-3.0 * k, 5.0 * k, 9.0 * k) * (1.0 - env)
				g.arms = "relaxed"
			else:
				g.yaw = sin(ph * TAU) * 0.6 * env
		"locs":    # Theo: schaut sich lässig um / wippt
			if idx == 0:
				g.yaw = sin(ph * TAU) * 0.75 * env
			else:
				g.crouch = sin(it * TAU * 1.5) * 0.05 * env
		"bob":     # Yuki: hüpft auf den Zehen / streckt sich
			if idx == 0:
				g.crouch = absf(sin(it * TAU * 2.6)) * 0.12 * env
			else:
				g.hf = Vector3(1.0 * k, -2.0, 40.0 * k) * env + Vector3(2.0 * k, -5.0 * k, 9.0 * k) * (1.0 - env)
				g.hb = Vector3(-1.0 * k, 2.0, 40.0 * k) * env + Vector3(-2.0 * k, 5.0 * k, 9.0 * k) * (1.0 - env)
		"cap":     # Bruno: verschränkt die Arme / dreht die Schultern
			if idx == 0:
				g.hf = Vector3(2.0 * k, -1.0 * k, 23.0 * k)
				g.hb = Vector3(-2.0 * k, 1.0 * k, 23.5 * k)
				g.crouch = -0.05
			else:
				g.yaw = sin(ph * TAU * 2.0) * 0.35 * env
		_:
			g.yaw = sin(ph * TAU) * 0.4 * env
	return g


## Welt-Offset (Pixel) eines Stance-Punkts nach Drehung um den Board-Kurs
func world(v: Vector3) -> Vector3:
	var c := cos(draw_hd)
	var s := sin(draw_hd)
	return Vector3(v.x * c - v.y * s, v.x * s + v.y * c, v.z)


func wdir(v: Vector3) -> Vector3:
	return world(v)


func board_world(q: Vector3) -> Vector3:
	var p := bpt(q)
	if global_basis != Basis.IDENTITY:
		p = global_pivot + global_basis * (p - global_pivot)
	return world(p)


# ---------- Pferdeschwanz / lange Haare ----------

func update_hair(dt: float, world_origin: Vector3) -> void:
	if J.is_empty():
		return
	var lk: Vector3 = J.look
	var anchor := world_origin + world(J.head - lk * 5.0 * k + Vector3(0, 0, 2.5 * k))
	if hair_style == "pony":
		anchor = world_origin + world(J.head - lk * 5.5 * k + Vector3(0, 0, 6.0 * k))
	var n := 4 if hair_style == "spiky" else (5 if hair_style == "long" else (6 if hair_style == "pony" else 0))
	if n == 0:
		return
	if pony.size() != n:
		pony = []
		pony_v = []
		for i in n:
			pony.append(anchor - Vector3(0, 0, 3.0 * i))
			pony_v.append(Vector3.ZERO)
	var seg := 3.4 * k
	pony[0] = anchor
	for i in range(1, n):
		var v: Vector3 = pony_v[i]
		v.z -= 140 * dt
		v *= pow(0.02, dt)
		pony[i] += v * dt
		var d: Vector3 = pony[i] - pony[i - 1]
		var l := d.length()
		var target: Vector3 = pony[i - 1] + (d / maxf(l, 0.001)) * seg
		pony_v[i] = v + (target - pony[i]) / maxf(dt, 0.001) * 0.5
		pony[i] = target
	last_world = world_origin


# ---------- Zeichnen ----------

func _p(o: Vector2, w: Vector3) -> Vector2:
	return (o + Vector2(w.x, w.y - w.z)).round()


func draw(cv: CanvasItem, o: Vector2, world_origin: Vector3, alpha := 1.0, aura := Color(0, 0, 0, 0)) -> void:
	if J.is_empty():
		return
	prims = []
	var W := func(key: String) -> Vector3: return world(J[key])
	var lk := wdir(J.look)
	var fw := wdir(J.fwd)
	# Board
	if show_board:
		_board_prims(o)
	# Beine
	var pants: String = D.pants
	var lw := 6.0 * k * float(D.leg)
	if pants == "baggy": lw *= 1.22
	elif pants == "skinny": lw *= 0.86
	elif pants == "cargo": lw *= 1.12
	for side in ["b", "f"]:
		var hp: Vector3 = W.call("hp_" + side)
		var kn: Vector3 = W.call("kn_" + side)
		var ft: Vector3 = W.call(side + "f")
		var dthigh := (hp.y + kn.y) / 2
		var dshin := (kn.y + ft.y) / 2
		var ank := ft + Vector3(0, 0, 2.2)
		if pants == "shorts":
			# Shorts bis übers Knie, darunter Haut und hohe Socken
			var kn2 := hp.lerp(kn, 1.08)
			prims.append({"k": "seg", "a": hp, "b": kn2, "w": lw * 1.18, "c": C.pants, "l": C.pants_l, "d": dthigh, "pocket": true})
			prims.append({"k": "seg", "a": kn, "b": ank, "w": lw * 0.62, "c": C.skin, "l": C.skin, "d": dshin - 0.01})
			prims.append({"k": "seg", "a": kn.lerp(ank, 0.5), "b": ank, "w": lw * 0.7, "c": C.shirt, "l": C.shirt, "socks": true, "d": dshin})
		else:
			var th := {"k": "seg", "a": hp, "b": kn, "w": lw * 1.06, "c": C.pants, "l": C.pants_l, "d": dthigh}
			var sh := {"k": "seg", "a": kn, "b": ank, "w": lw, "c": C.pants, "l": C.pants_l, "cuff": pants in ["baggy", "regular", "cargo"], "d": dshin}
			if pants == "track":
				th.stripe = true; sh.stripe = true
			if pants == "cargo":
				th.pocket = true
			if pants == "skinny":
				th.rips = true
			prims.append(th)
			prims.append(sh)
		if has_x("kneepads"):
			prims.append({"k": "pad", "a": kn, "d": kn.y + 0.3})
		var sdir: Vector3 = wdir(J.fwd)
		if side == "b" and push_state != 0:
			sdir = world(Vector3(1, 0.25, 0)).normalized()   # Schubfuß zeigt in Fahrtrichtung
		var heel := ft - sdir * 1.2 * k
		var toe := ft + sdir * 2.8 * k
		prims.append({"k": "shoe", "a": heel, "b": toe, "top": ank, "d": ft.y + 0.4})
	# Rucksack (hinter dem Rücken)
	var hc: Vector3 = W.call("hc")
	var ch: Vector3 = W.call("chest")
	if has_x("backpack"):
		prims.append({"k": "pack", "c": ch.lerp(hc, 0.4) - fw * 3.6 * k, "lat": wdir(J.lat), "fw": fw, "d": (hc.y + ch.y) / 2 - fw.y * 3.0})
	# Torso
	prims.append({"k": "torso", "hc": hc, "ch": ch, "lat": wdir(J.lat), "fw": fw, "neck": W.call("neck"), "d": (hc.y + ch.y) / 2})
	# Arme
	var sleeve: String = D.sleeve
	var aw := 4.0 * k * float(D.arm)
	for side in ["b", "f"]:
		var sh2: Vector3 = W.call("sh_" + side)
		var el: Vector3 = W.call("el_" + side)
		var hd: Vector3 = W.call("h" + side)
		var up_c: Color = C.skin if sleeve == "none" else C.jacket
		var up_l: Color = C.skin.lightened(0.15) if sleeve == "none" else C.jacket_l
		var lo_c: Color = C.jacket if sleeve == "long" else C.skin
		var lo_l: Color = C.jacket_l if sleeve == "long" else C.skin.lightened(0.15)
		var upper := {"k": "seg", "a": sh2, "b": el, "w": aw, "c": up_c, "l": up_l, "d": (sh2.y + el.y) / 2 + 0.2}
		var lower := {"k": "seg", "a": el, "b": hd, "w": aw * 0.86, "c": lo_c, "l": lo_l, "d": (el.y + hd.y) / 2 + 0.2}
		if D.top == "track":
			upper.stripe2 = true; lower.stripe2 = true
		elif D.top in ["hoodie", "jacket"]:
			upper.stripe = true
		if sleeve == "rolled":
			lower.roll = true
		if sleeve == "none":
			upper.shade = true
		prims.append(upper)
		prims.append(lower)
		prims.append({"k": "hand", "a": hd, "dir": (hd - el).normalized(), "d": hd.y + 0.25})
	# Kopf
	var hdp: Vector3 = W.call("head")
	prims.append({"k": "head", "a": hdp, "look": lk, "d": hdp.y + 0.5})
	if pony.size() > 0:
		var pts := []
		for q in pony:
			pts.append(q - world_origin)
		prims.append({"k": "pony", "pts": pts, "d": hdp.y - lk.y * 3 + 0.4})
	prims.sort_custom(func(a, b): return a.d < b.d)
	if aura.a > 0:
		for pr in prims:
			_draw_prim(cv, o, pr, aura, 2.0)
	for pr in prims:
		_draw_prim(cv, o, pr, OUT, 1.0)
		_draw_prim(cv, o, pr, Color(0, 0, 0, 0), 0.0)
	if alpha < 1.0:
		pass


func _board_prims(o: Vector2) -> void:
	var L := 13.0 * k
	var Wd := 3.5
	var pts := [Vector3(-L, -2.2, 1.1), Vector3(-L + 3, -Wd, 0), Vector3(L - 3, -Wd, 0), Vector3(L, -2.2, 1.1),
		Vector3(L, 2.2, 1.1), Vector3(L - 3, Wd, 0), Vector3(-L + 3, Wd, 0), Vector3(-L, 2.2, 1.1)]
	var wp := []
	var sy := 0.0
	for q in pts:
		var w := board_world(q)
		wp.append(w)
		sy += w.y
	var n := board_world(Vector3(0, 0, 1)) - board_world(Vector3.ZERO)
	var top := n.y + n.z > 0
	var wheels := []
	for q in [Vector3(8.5 * k, -2.6, -2.6), Vector3(8.5 * k, 2.6, -2.6), Vector3(-8.5 * k, -2.6, -2.6), Vector3(-8.5 * k, 2.6, -2.6)]:
		wheels.append(board_world(q))
	var trucks := [board_world(Vector3(8.5 * k, 0, -1.6)), board_world(Vector3(-8.5 * k, 0, -1.6))]
	prims.append({"k": "board", "pts": wp, "top": top, "wheels": wheels, "trucks": trucks, "n": n, "d": sy / pts.size() - 1.0})


## Polygon nur zeichnen, wenn es eine echte Fläche hat (sonst Konvexhülle bzw. Linie)
func _poly(cv: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var a := 0.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	if absf(a) < 1.0:
		if pts.size() >= 2:
			cv.draw_polyline(pts, col, 1.0)
		return
	var hull := Geometry2D.convex_hull(pts)
	if pts.size() > 3 and Geometry2D.triangulate_polygon(pts).is_empty():
		pts = hull
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	cv.draw_colored_polygon(pts, col)


func _seg(cv: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	cv.draw_line(a, b, col, w, false)
	cv.draw_circle(a, w / 2.0, col, true, -1, false)
	cv.draw_circle(b, w / 2.0, col, true, -1, false)


func _draw_prim(cv: CanvasItem, o: Vector2, pr: Dictionary, out: Color, grow: float) -> void:
	var outline := grow > 0
	match pr.k:
		"seg":
			var a := _p(o, pr.a)
			var b := _p(o, pr.b)
			if outline:
				_seg(cv, a, b, pr.w + grow * 2, out)
			else:
				_seg(cv, a, b, pr.w, pr.c)
				var dv := (b - a)
				if dv.length() > 2:
					var nrm := Vector2(-dv.y, dv.x).normalized()
					if nrm.y > 0: nrm = -nrm
					var off: Vector2 = nrm * (float(pr.w) / 2.0 - 1.0)
					cv.draw_line((a + off + dv * 0.15).round(), (b + off - dv * 0.2).round(), pr.l, 1.0, false)
					if pr.get("stripe", false):
						cv.draw_line((a - off * 0.2).round(), (b - off * 0.2).round(), Color(1, 1, 1, 0.85), 1.0, false)
					if pr.get("stripe2", false):
						cv.draw_line((a - off * 0.1).round(), (b - off * 0.1).round(), Color(1, 1, 1, 0.9), 1.0, false)
						cv.draw_line((a - off * 0.6).round(), (b - off * 0.6).round(), C.acc, 1.0, false)
					if pr.get("shade", false):
						# Muskeln: Schatten auf der Unterseite
						cv.draw_line((a - off * 0.7).round(), (b - off * 0.7).round(), C.skin_d, 1.0, false)
					if pr.get("pocket", false):
						var pm := a.lerp(b, 0.55) - off * 0.2
						cv.draw_rect(Rect2((pm - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), pr.c.darkened(0.25))
						cv.draw_rect(Rect2((pm - Vector2(1.5, 1.5)).round(), Vector2(3, 1)), pr.l)
					if pr.get("rips", false):
						var rp := a.lerp(b, 0.5)
						cv.draw_rect(Rect2(rp.round(), Vector2(2, 1)), C.skin)
						cv.draw_rect(Rect2((rp + Vector2(-1, 2)).round(), Vector2(1, 1)), C.skin)
					if pr.get("roll", false):
						# hochgekrempelter Ärmel am Ellbogen
						var nn := Vector2(-dv.normalized().y, dv.normalized().x) * (float(pr.w) / 2.0 + 0.6)
						cv.draw_line((a + dv.normalized() * 1.0 + nn).round(), (a + dv.normalized() * 1.0 - nn).round(), C.jacket, 2.0, false)
					if pr.get("socks", false):
						var nn2 := Vector2(-dv.normalized().y, dv.normalized().x) * (float(pr.w) / 2.0)
						var s0 := a.lerp(b, 0.3)
						cv.draw_line((s0 + nn2).round(), (s0 - nn2).round(), C.acc, 1.0, false)
						cv.draw_line((s0 + dv * 0.15 + nn2).round(), (s0 + dv * 0.15 - nn2).round(), C.acc, 1.0, false)
					if pr.get("cuff", false):
						# umgekrempelter Hosensaum
						var cdir := dv.normalized()
						var c0 := (b - cdir * 2.0).round()
						cv.draw_line(c0 - nrm.orthogonal() * 0 - Vector2(-cdir.y, cdir.x) * (float(pr.w) / 2.0), c0 + Vector2(-cdir.y, cdir.x) * (float(pr.w) / 2.0), pr.l, 2.0, false)
		"shoe":
			var a2 := _p(o, pr.a)
			var b2 := _p(o, pr.b)
			var shoe: String = D.shoe
			var sw := 4.6 * k * (1.15 if shoe == "chunky" else 1.0)
			if shoe == "high" and pr.has("top"):
				var tp := _p(o, pr.top)
				if outline: _seg(cv, a2, tp, 4.8 * k + grow * 2, out)
				else:
					_seg(cv, a2, tp, 4.8 * k, C.acc)
					cv.draw_line(tp + Vector2(-2, 0), tp + Vector2(2, 0), Color("#f2eee8"), 1.0, false)
			if outline:
				_seg(cv, a2, b2, sw + grow * 2, out)
			else:
				_seg(cv, a2, b2, sw, C.acc)
				var sole := 1.2 if shoe != "chunky" else 1.8
				_seg(cv, a2 + Vector2(0, sole), b2 + Vector2(0, sole), 2.2 if shoe != "chunky" else 3.0, Color("#f2eee8"))
				cv.draw_circle(b2 + Vector2(0, -0.2), 1.4 * k, C.acc_d, true, -1, false)
				cv.draw_line(a2 + Vector2(0, -1.4), a2.lerp(b2, 0.6) + Vector2(0, -1.4), Color(1, 1, 1, 0.55), 1.0, false)
				if shoe == "low":
					cv.draw_line(a2.lerp(b2, 0.3) + Vector2(0, -0.6), a2.lerp(b2, 0.7) + Vector2(0, -0.6), C.acc_d, 1.0, false)
		"pad":
			var pp := _p(o, pr.a)
			if outline:
				cv.draw_circle(pp, 3.4 * k + grow, out, true, -1, false)
			else:
				cv.draw_circle(pp, 3.4 * k, Color("#2b2838"), true, -1, false)
				cv.draw_circle(pp + Vector2(-0.8, -0.8), 1.8 * k, Color("#4a4660"), true, -1, false)
				cv.draw_line(pp + Vector2(-2.5, 1.5), pp + Vector2(2.5, 1.5), C.acc, 1.0, false)
		"pack":
			_pack(cv, o, pr, out, grow)
		"hand":
			var a3 := _p(o, pr.a)
			if outline:
				cv.draw_circle(a3, 2.2 * k + grow, out, true, -1, false)
			else:
				var hand_c: Color = Color("#2b2838") if has_x("gloves") else C.skin
				cv.draw_circle(a3, 2.2 * k, hand_c, true, -1, false)
				cv.draw_circle(a3 + Vector2(0.6, 0.6), 1.2 * k, hand_c.darkened(0.2) if has_x("gloves") else C.skin_d, true, -1, false)
				if has_x("gloves"):
					cv.draw_rect(Rect2(a3 + Vector2(-1, -1), Vector2(1, 1)), C.skin)
				var wb := (a3 - Vector2(pr.dir.x, pr.dir.y - pr.dir.z) * 2.0).round()
				if has_x("wristbands"):
					cv.draw_line(wb + Vector2(-2, 0), wb + Vector2(2, 0), Color("#f2eee8"), 3.0, false)
					cv.draw_line(wb + Vector2(-2, 0), wb + Vector2(2, 0), C.acc, 1.0, false)
				elif D.sleeve != "none":
					cv.draw_line(wb + Vector2(-1.5, 0), wb + Vector2(1.5, 0), C.acc, 2.0, false)
		"torso":
			_torso(cv, o, pr, out, grow)
		"head":
			_head(cv, o, pr, out, grow)
		"pony":
			var pts: Array = pr.pts
			for i in range(pts.size() - 1):
				var w := (4.2 - i * 0.7) * k if hair_style == "spiky" else ((4.6 - i * 0.45) * k if hair_style == "pony" else (5.5 - i * 0.6) * k)
				var a4 := _p(o, pts[i])
				var b4 := _p(o, pts[i + 1])
				if outline: _seg(cv, a4, b4, w + grow * 2, out)
				else:
					_seg(cv, a4, b4, w, C.hair)
					cv.draw_line(a4 + Vector2(-0.5, -0.5), b4 + Vector2(-0.5, -0.5), C.hair_l, 1.0, false)
		"board":
			_board(cv, o, pr, out, grow)


func _torso(cv: CanvasItem, o: Vector2, pr: Dictionary, out: Color, grow: float) -> void:
	var lat: Vector3 = pr.lat
	var hc: Vector3 = pr.hc
	var ch: Vector3 = pr.ch
	var top: String = D.top
	var cw := 5.2 * k * float(D.sh)
	var hw := 4.2 * k * float(D.hip)
	if top == "crop": hw *= 0.9
	var poly := PackedVector2Array([_p(o, hc + lat * hw), _p(o, ch + lat * cw), _p(o, ch - lat * cw), _p(o, hc - lat * hw)])
	var cr := 5.0 * k * lerpf(1.0, float(D.sh), 0.6)
	if grow > 0:
		var cen := Vector2.ZERO
		for q in poly: cen += q
		cen /= 4.0
		var big := PackedVector2Array()
		for q in poly:
			big.append(q + (q - cen).normalized() * grow * 1.2)
		_poly(cv, big, out)
		cv.draw_circle(_p(o, ch), cr + grow, out, true, -1, false)
		return
	var fw: Vector3 = pr.fw
	var front := fw.y > -0.25
	var sx := Vector2(fw.x, fw.y) * 1.2
	# Grundform
	var body_c: Color = C.jacket
	if top == "vest":
		# ärmelloses Shirt unter der Weste
		_poly(cv, poly, C.shirt)
		cv.draw_circle(_p(o, ch), cr, C.shirt, true, -1, false)
		var vin := 0.28
		var lpoly := PackedVector2Array([_p(o, hc + lat * hw), _p(o, ch + lat * cw), _p(o, ch + lat * cw * vin), _p(o, hc + lat * hw * vin)])
		var rpoly := PackedVector2Array([_p(o, hc - lat * hw), _p(o, ch - lat * cw), _p(o, ch - lat * cw * vin), _p(o, hc - lat * hw * vin)])
		if front:
			_poly(cv, lpoly, C.jacket); _poly(cv, rpoly, C.jacket)
			# Puffer-Steppnähte
			for f in [0.3, 0.6]:
				var a := _p(o, hc.lerp(ch, f) + lat * hw * 0.95)
				var b := _p(o, hc.lerp(ch, f) + lat * hw * 0.5)
				cv.draw_line(a, b, C.jacket_d, 1.0, false)
				var a2 := _p(o, hc.lerp(ch, f) - lat * hw * 0.95)
				var b2 := _p(o, hc.lerp(ch, f) - lat * hw * 0.5)
				cv.draw_line(a2, b2, C.jacket_d, 1.0, false)
		else:
			_poly(cv, poly, C.jacket)
			cv.draw_circle(_p(o, ch), cr - 0.5, C.jacket, true, -1, false)
			for f in [0.3, 0.6]:
				cv.draw_line(_p(o, hc.lerp(ch, f) + lat * hw), _p(o, hc.lerp(ch, f) - lat * hw), C.jacket_d, 1.0, false)
		_neckwear(cv, o, pr, front)
		return
	if top == "crop":
		# kurze Jacke, darunter Top in Shirtfarbe
		_poly(cv, poly, C.shirt)
		var mid := hc.lerp(ch, 0.42)
		var mw := lerpf(hw, cw, 0.42)
		var jp := PackedVector2Array([_p(o, mid + lat * mw), _p(o, ch + lat * cw), _p(o, ch - lat * cw), _p(o, mid - lat * mw)])
		_poly(cv, jp, C.jacket)
		cv.draw_circle(_p(o, ch), cr, C.jacket, true, -1, false)
		# Farbblock quer über die Brust
		cv.draw_line(_p(o, ch.lerp(mid, 0.35) + lat * cw), _p(o, ch.lerp(mid, 0.6) - lat * cw), C.acc, 2.0, false)
		cv.draw_line(_p(o, mid + lat * mw) + Vector2(0, -1), _p(o, mid - lat * mw) + Vector2(0, -1), C.jacket_d, 1.0, false)
		if front:
			var tt := _p(o, ch + Vector3(0, 0, 3.0 * k)) + sx
			cv.draw_rect(Rect2(tt + Vector2(-1.5, 0), Vector2(3, 3)), C.shirt)
		_neckwear(cv, o, pr, front)
		return
	_poly(cv, poly, body_c)
	cv.draw_circle(_p(o, ch), cr, body_c, true, -1, false)
	if top == "flannel":
		# Karomuster
		for f in [0.25, 0.55, 0.85]:
			cv.draw_line(_p(o, hc.lerp(ch, f) + lat * lerpf(hw, cw, f)), _p(o, hc.lerp(ch, f) - lat * lerpf(hw, cw, f)), C.jacket_d, 1.0, false)
		for g in [-0.55, 0.0, 0.55]:
			cv.draw_line(_p(o, hc + lat * hw * g), _p(o, ch + lat * cw * g), C.jacket_d.lerp(C.acc, 0.35), 1.0, false)
	if front:
		var top_p := _p(o, ch + Vector3(0, 0, 3.2 * k)) + sx
		var bot := _p(o, hc) + sx
		var wv := 1.6 + 1.2 * clampf(fw.y, 0, 1)
		match top:
			"flannel":
				# offenes Hemd über weißem Shirt
				wv += 1.6
				_poly(cv, PackedVector2Array([top_p + Vector2(-wv, 0), top_p + Vector2(wv, 0), bot + Vector2(wv * 0.9, 0), bot + Vector2(-wv * 0.9, 0)]), C.shirt)
				cv.draw_line(top_p + Vector2(-wv, 0), bot + Vector2(-wv * 0.9, 0), C.jacket_l, 1.0, false)
				cv.draw_line(top_p + Vector2(wv, 0), bot + Vector2(wv * 0.9, 0), C.jacket_l, 1.0, false)
			"track":
				# Reißverschluss, hoher Kragen, Streifen über die Brust
				cv.draw_line(top_p, bot, C.jacket_l, 1.0, false)
				cv.draw_rect(Rect2(top_p + Vector2(-2.5, -1.5), Vector2(5, 2)), C.jacket_l)
				var y0 := _p(o, ch.lerp(hc, 0.25) + lat * cw * 0.95)
				var y1 := _p(o, ch.lerp(hc, 0.25) - lat * cw * 0.95)
				cv.draw_line(y0, y1, Color(1, 1, 1, 0.85), 1.0, false)
				cv.draw_line(y0 + Vector2(0, 2), y1 + Vector2(0, 2), C.acc, 1.0, false)
			"hoodie":
				# Kängurutasche und Kordeln
				var pk0 := _p(o, hc.lerp(ch, 0.12)) + sx
				var pk1 := _p(o, hc.lerp(ch, 0.42)) + sx
				_poly(cv, PackedVector2Array([pk1 + Vector2(-2.5, 0), pk1 + Vector2(2.5, 0), pk0 + Vector2(3.8, 0), pk0 + Vector2(-3.8, 0)]), C.jacket_d)
				cv.draw_line(pk1 + Vector2(-2.5, 0), pk1 + Vector2(2.5, 0), C.jacket_l, 1.0, false)
				cv.draw_line(top_p + Vector2(-1, 0), top_p + Vector2(-1, 3), Color("#f2eee8"), 1.0, false)
				cv.draw_line(top_p + Vector2(1, 0), top_p + Vector2(1, 3), Color("#f2eee8"), 1.0, false)
				# Kapuze liegt um den Hals
				cv.draw_line(top_p + Vector2(-3.5, -1), top_p + Vector2(3.5, -1), C.jacket_d, 2.0, false)
			_:
				_poly(cv, PackedVector2Array([top_p + Vector2(-wv, 0), top_p + Vector2(wv, 0), bot + Vector2(wv * 0.8, 0), bot + Vector2(-wv * 0.8, 0)]), C.shirt)
	else:
		if top == "hoodie" or top == "jacket":
			# Kapuze am Rücken
			cv.draw_circle(_p(o, ch + Vector3(0, 0, 3)) - Vector2(fw.x, fw.y) * 1.0, 3.0 * k, C.jacket_d, true, -1, false)
			cv.draw_circle(_p(o, ch + Vector3(0, 0, 3.4)) - Vector2(fw.x, fw.y) * 1.0, 1.6 * k, C.jacket_d.darkened(0.3), true, -1, false)
		elif top == "track":
			cv.draw_line(_p(o, ch.lerp(hc, 0.3) + lat * cw), _p(o, ch.lerp(hc, 0.3) - lat * cw), Color(1, 1, 1, 0.8), 1.0, false)
	cv.draw_line(_p(o, hc + lat * hw * 0.8) + Vector2(0, -1), _p(o, hc - lat * hw * 0.8) + Vector2(0, -1), C.jacket_d, 1.0, false)
	cv.draw_line(_p(o, ch + lat * cw * 0.85) + Vector2(0, -2), _p(o, ch - lat * cw * 0.85) + Vector2(0, -2), C.jacket_l, 1.0, false)
	_neckwear(cv, o, pr, front)


## Kopfhörer um den Hals, Kette
func _neckwear(cv: CanvasItem, o: Vector2, pr: Dictionary, front: bool) -> void:
	var lat: Vector3 = pr.lat
	var nk: Vector3 = pr.neck
	if has_x("headphones"):
		var a := _p(o, nk + lat * 3.6 * k + Vector3(0, 0, -0.5))
		var b := _p(o, nk - lat * 3.6 * k + Vector3(0, 0, -0.5))
		var mid := (a + b) / 2 + Vector2(0, 2.5 if front else -1.5)
		cv.draw_polyline(PackedVector2Array([a, mid, b]), Color("#2b2838"), 2.0)
		for q in [a, b]:
			cv.draw_circle(q, 2.4 * k, Color("#2b2838"), true, -1, false)
			cv.draw_circle(q, 1.5 * k, C.acc, true, -1, false)
	if has_x("chain") and front:
		var c0 := _p(o, nk + lat * 2.6 * k)
		var c1 := _p(o, nk - lat * 2.6 * k)
		var cm := (c0 + c1) / 2 + Vector2(0, 4)
		var gold := Color("#f4c430")
		for i in 7:
			var f := i / 6.0
			var q := c0.lerp(cm, f * 2) if f < 0.5 else cm.lerp(c1, (f - 0.5) * 2)
			cv.draw_rect(Rect2(q.round(), Vector2(1, 1)), gold)
		cv.draw_rect(Rect2((cm + Vector2(-1, 0)).round(), Vector2(2, 2)), gold)


## Rucksack: Kasten am Rücken mit Trägern
func _pack(cv: CanvasItem, o: Vector2, pr: Dictionary, out: Color, grow: float) -> void:
	var c: Vector3 = pr.c
	var lat: Vector3 = pr.lat
	var up := Vector3(0, 0, 1)
	var w := 3.6 * k
	var h := 5.0 * k
	var poly := PackedVector2Array([_p(o, c + lat * w + up * h), _p(o, c - lat * w + up * h), _p(o, c - lat * w - up * h), _p(o, c + lat * w - up * h)])
	if grow > 0:
		_poly(cv, _grow_tri(poly, grow), out)
		return
	var pc := Color("#d9822b")
	_poly(cv, poly, pc)
	var flap := PackedVector2Array([poly[0], poly[1], poly[1].lerp(poly[2], 0.4), poly[0].lerp(poly[3], 0.4)])
	_poly(cv, flap, pc.darkened(0.2))
	cv.draw_line(poly[0].lerp(poly[3], 0.4), poly[1].lerp(poly[2], 0.4), pc.lightened(0.3), 1.0, false)


func _head(cv: CanvasItem, o: Vector2, pr: Dictionary, out: Color, grow: float) -> void:
	var hc := _p(o, pr.a)
	var lk: Vector3 = pr.look
	var l2 := Vector2(lk.x, lk.y)
	var hk := k * float(D.head)
	var R := 7.3 * hk
	var hair_c := hc - l2 * 2.0 + Vector2(0, -3.0)
	var HR := 7.6 * hk
	match hair_style:
		"bob": HR = 8.2 * hk
		"short", "locs": HR = 7.2 * hk
		"pony": HR = 7.4 * hk
	var face := lk.y > -0.2
	if grow > 0:
		cv.draw_circle(hc, R + grow, out, true, -1, false)
		cv.draw_circle(hair_c, HR + grow, out, true, -1, false)
		match hair_style:
			"spiky":
				for sp in _spikes(hair_c, l2):
					_poly(cv, _grow_tri(sp, grow), out)
			"long":
				_poly(cv, _grow_tri(_long_hair(hair_c, l2), grow), out)
			"cap":
				_poly(cv, _grow_tri(_brim(hc, -l2 if l2.length() > 0.1 else Vector2(-1, 0)), grow), out)
			"locs":
				for st in _locs(hair_c, l2, HR):
					_seg(cv, st[0], st[1], 2.6 + grow * 2, out)
			"bob":
				_poly(cv, _grow_tri(_bob(hair_c, l2, HR), grow), out)
		return
	# Haare hinten, wenn das Gesicht sichtbar ist
	if hair_style == "long":
		_poly(cv, _long_hair(hair_c, l2), C.hair_d)
	if hair_style == "bob":
		_poly(cv, _bob(hair_c, l2, HR), C.hair_d)
	if hair_style == "locs" and face:
		for st in _locs(hair_c, l2, HR):
			_seg(cv, st[0], st[1], 2.6, C.hair_d)
	cv.draw_circle(hc, R, C.skin, true, -1, false)
	cv.draw_circle(hc + Vector2(1.2, 1.4), R - 1.6, C.skin_d, true, -1, false)
	cv.draw_circle(hc + Vector2(-0.6, -0.4), R - 1.4, C.skin, true, -1, false)
	if hair_style == "cap":
		# Kappe verkehrt herum: Schirm zeigt nach hinten
		cv.draw_circle(hair_c + Vector2(0, -0.8), HR - 0.6, C.acc, true, -1, false)
		cv.draw_circle(hair_c + Vector2(-1.5, -2.2), HR - 3.4, CC.rgb([255, 255, 255], 0.25), true, -1, false)
		var back := -l2 if l2.length() > 0.1 else Vector2(-1, 0)
		_poly(cv, _brim(hc, back), C.acc_d)
		if face:
			# Verschluss-Öffnung vorne sichtbar
			cv.draw_rect(Rect2((hair_c + l2 * 3.0 + Vector2(-1.5, 0.5)).round(), Vector2(3, 2)), C.hair)
	else:
		cv.draw_circle(hair_c, HR, C.hair, true, -1, false)
		cv.draw_circle(hair_c + Vector2(-1.6, -1.8), HR - 2.8, C.hair_l, true, -1, false)
		cv.draw_circle(hair_c + Vector2(1.6, 1.6), HR - 3.0, C.hair_d, true, -1, false)
		cv.draw_circle(hair_c + Vector2(-0.6, -0.6), HR - 2.2, C.hair, true, -1, false)
		match hair_style:
			"spiky":
				for sp in _spikes(hair_c, l2):
					_poly(cv, sp, C.hair)
			"short":
				cv.draw_line(hc + Vector2(-R, -1.5), hc + Vector2(R, -1.5), C.acc, 2.0, false)
			"pony":
				# Zopfgummi oben am Hinterkopf
				var tie := hair_c - l2 * 4.5 + Vector2(0, -3.5)
				cv.draw_circle(tie, 1.6 * hk, C.acc, true, -1, false)
			"locs":
				# Locs oben gebündelt, hinten herunterhängend
				for i in 5:
					var a := -PI + i * PI / 4.0
					var q := hair_c + Vector2(cos(a), sin(a) * 0.6) * (HR - 1.5)
					cv.draw_circle(q, 1.6, C.hair_l, true, -1, false)
				if not face:
					for st in _locs(hair_c, l2, HR):
						_seg(cv, st[0], st[1], 2.6, C.hair)
						cv.draw_line(st[0], st[1], C.hair_l, 1.0, false)
		if has_x("headband"):
			var hb0 := hair_c + Vector2(-HR + 0.5, 2.5)
			var hb1 := hair_c + Vector2(HR - 0.5, 2.5)
			cv.draw_line(hb0.round(), hb1.round(), C.acc, 2.0, false)
	if has_x("goggles"):
		# Skibrille auf der Stirn
		var gb := hair_c + Vector2(0, 1.5)
		cv.draw_line((gb + Vector2(-HR + 0.5, 0)).round(), (gb + Vector2(HR - 0.5, 0)).round(), Color("#2b2838"), 2.0, false)
		if face:
			var gc := (hc + l2 * 2.4 + Vector2(0, -4.6)).round()
			cv.draw_rect(Rect2(gc + Vector2(-5, -2), Vector2(10, 4)), Color("#2b2838"))
			cv.draw_rect(Rect2(gc + Vector2(-4, -1), Vector2(8, 2)), C.acc)
			cv.draw_rect(Rect2(gc + Vector2(-4, -1), Vector2(2, 1)), Color(1, 1, 1, 0.9))
	# Gesicht freilegen: unteren vorderen Teil wieder mit Haut füllen
	if face:
		var fc := hc + l2 * 1.7 + Vector2(0, 1.6)
		cv.draw_circle(fc, R - 2.0, C.skin, true, -1, false)
		cv.draw_circle(fc + Vector2(1.8, 1.8), R - 3.8, C.skin_d, true, -1, false)
		cv.draw_circle(fc + Vector2(-0.4, -0.2), R - 2.8, C.skin, true, -1, false)
		match hair_style:
			"spiky":
				for i in 3:
					var bx := fc + Vector2(-3 + i * 3, -4.4) + l2 * 1.2
					_poly(cv, PackedVector2Array([bx + Vector2(-1.8, -1.5), bx + Vector2(1.8, -1.5), bx + Vector2(l2.x * 1.5, 2.4)]), C.hair)
			"bob":
				# gerader Pony
				var bb := fc + Vector2(0, -4.2) + l2 * 1.0
				cv.draw_rect(Rect2((bb + Vector2(-5, -2)).round(), Vector2(10, 3)), C.hair)
				cv.draw_line((bb + Vector2(-5, 1)).round(), (bb + Vector2(5, 1)).round(), C.hair_d, 1.0, false)
			"pony":
				# seitlich gescheitelte Strähne
				var sb := fc + Vector2(-2, -4.6) + l2 * 1.0
				_poly(cv, PackedVector2Array([sb + Vector2(-3, -1.5), sb + Vector2(4, -1.8), sb + Vector2(-2.5, 2.8)]), C.hair)
		if has_x("beard"):
			# Vollbart unten im Gesicht
			var bc := fc + Vector2(0, 3.6)
			cv.draw_circle(bc, R - 4.4, C.hair_d, true, -1, false)
			cv.draw_rect(Rect2((fc + Vector2(-R + 2.5, 0.5)).round(), Vector2(2, 3)), C.hair_d)
			cv.draw_rect(Rect2((fc + Vector2(R - 4.5, 0.5)).round(), Vector2(2, 3)), C.hair_d)
			cv.draw_rect(Rect2((fc + Vector2(-1.5, 2.6) + l2).round(), Vector2(3, 1)), C.skin_d.darkened(0.3))
		_eyes(cv, fc, lk)
		if has_x("earrings"):
			for sd in [-1.0, 1.0]:
				var ep := hc + Vector2(sd * (R - 0.5) - l2.x * 1.5, 2.5)
				if absf(l2.x) < 0.35 or signf(l2.x) != sd:
					cv.draw_circle(ep.round(), 1.0, Color("#f4c430"), true, -1, false)


func _bob(hcn: Vector2, l2: Vector2, HR: float) -> PackedVector2Array:
	var b := -l2 * 2.0
	return PackedVector2Array([(hcn + Vector2(-HR, -1)).round(), (hcn + Vector2(HR, -1)).round(), (hcn + b + Vector2(HR - 0.5, 8)).round(), (hcn + b + Vector2(-HR + 0.5, 8)).round()])


## Locs: Strähnen am Hinterkopf, schwingen leicht
func _locs(hcn: Vector2, l2: Vector2, HR: float) -> Array:
	var out := []
	var back := -l2 * 2.5
	for i in 6:
		var x := -HR + 1.5 + i * (2 * HR - 3) / 5.0
		var a := (hcn + Vector2(x, 1) + back * 0.4).round()
		var sway := sin(t * 2.4 + i) * 0.8
		var b := (a + back * 0.5 + Vector2(sway + x * 0.15, 9 + (i % 3) * 2)).round()
		out.append([a, b])
	return out


func _eyes(cv: CanvasItem, fc: Vector2, lk: Vector3) -> void:
	var ink := Color("#1a1530")
	var iris: Color = CC.rgb(D.iris)
	var ex := lk.x * 2.0
	if lk.y > 0.3:
		var sep := 1.2 + lk.y * 2.2
		for sx in [-sep, sep]:
			var p := (fc + Vector2(ex + sx - 1.0, -1.2)).round()
			cv.draw_rect(Rect2(p + Vector2(0, -1), Vector2(3, 1)), ink)          # Lid
			cv.draw_rect(Rect2(p, Vector2(2, 4)), ink)
			cv.draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 3)), iris)
			cv.draw_rect(Rect2(p + Vector2(0, 3), Vector2(2, 1)), iris.lightened(0.35))
			cv.draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.95))
		cv.draw_rect(Rect2((fc + Vector2(ex - 1, 3.6)).round(), Vector2(2, 1)), C.skin_d.darkened(0.15))
	elif absf(lk.x) > 0.35:
		var p2 := (fc + Vector2(ex * 1.3 - 0.5, -1.2)).round()
		cv.draw_rect(Rect2(p2 + Vector2(-0.5 if lk.x > 0 else 0, -1), Vector2(3, 1)), ink)
		cv.draw_rect(Rect2(p2, Vector2(2, 4)), ink)
		cv.draw_rect(Rect2(p2 + Vector2(0, 1), Vector2(2, 3)), iris)
		cv.draw_rect(Rect2(p2, Vector2(1, 1)), Color(1, 1, 1, 0.95))
		cv.draw_rect(Rect2((fc + Vector2(ex * 1.6, 3.6)).round(), Vector2(1, 1)), C.skin_d.darkened(0.15))


func _spikes(hcn: Vector2, l2: Vector2) -> Array:
	var out := []
	var back := -l2
	var base_ang := -PI / 2 + back.x * 0.6
	for i in 6:
		var a := base_ang + (i - 2.5) * 0.42
		var dir := Vector2(cos(a), sin(a))
		dir = (dir + back * 0.7).normalized()
		var r := 6.2 * k
		var p0 := hcn + Vector2(cos(a - 0.3), sin(a - 0.3)) * r
		var p1 := hcn + Vector2(cos(a + 0.3), sin(a + 0.3)) * r
		var tip := hcn + Vector2(cos(a), sin(a)) * r + dir * (4.4 + (i % 2) * 1.8) * k
		out.append(PackedVector2Array([p0.round(), tip.round(), p1.round()]))
	return out


func _long_hair(hcn: Vector2, l2: Vector2) -> PackedVector2Array:
	var b := -l2 * 3.0
	var sway := sin(t * 3) * 1.0
	return PackedVector2Array([(hcn + Vector2(-7, 0)).round(), (hcn + Vector2(7, 0)).round(), (hcn + b + Vector2(6 + sway, 14)).round(), (hcn + b + Vector2(-6 + sway, 14)).round()])


func _brim(hc: Vector2, l2: Vector2) -> PackedVector2Array:
	var f := l2 if l2.length() > 0.1 else Vector2(1, 0)
	var c := hc + Vector2(0, -2.5)
	var pr := Vector2(-f.y, f.x) * 3.5
	return PackedVector2Array([(c + pr).round(), (c - pr).round(), (c - pr * 0.8 + f * 5.5).round(), (c + pr * 0.8 + f * 5.5).round()])


func _grow_tri(poly: PackedVector2Array, g: float) -> PackedVector2Array:
	var cen := Vector2.ZERO
	for q in poly: cen += q
	cen /= poly.size()
	var o := PackedVector2Array()
	for q in poly:
		o.append(q + (q - cen).normalized() * g * 1.3)
	return o


func _board(cv: CanvasItem, o: Vector2, pr: Dictionary, out: Color, grow: float) -> void:
	var poly := PackedVector2Array()
	for w in pr.pts:
		poly.append(_p(o, w))
	var top: bool = pr.top
	if grow > 0:
		_poly(cv, _grow_tri(poly, grow), out)
		if not top:
			for w in pr.wheels:
				cv.draw_circle(_p(o, w), 2.2, out, true, -1, false)
		return
	if top:
		for w in pr.wheels:
			cv.draw_rect(Rect2(_p(o, w) - Vector2(1, 0), Vector2(2, 2)), Color("#efe6d6"))
	# Kante (Dicke)
	var edge := PackedVector2Array()
	for q in poly: edge.append(q + Vector2(0, 1))
	_poly(cv, edge, bcol_d)
	var edge2 := PackedVector2Array()
	for q in poly: edge2.append(q + Vector2(0, 2))
	_poly(cv, edge2, bcol_d.darkened(0.3))
	_poly(cv, edge, bcol_d)
	if top:
		_poly(cv, poly, Color("#2b2838"))
		cv.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3]]), Color("#4a4660"), 1.0)
	else:
		_poly(cv, poly, bcol)
		var c0 := (poly[1] + poly[6]) / 2
		var c1 := (poly[2] + poly[5]) / 2
		cv.draw_line(c0.lerp(c1, 0.25), c0.lerp(c1, 0.75), bcol.lightened(0.35), 1.0, false)
		for tr in pr.trucks:
			cv.draw_rect(Rect2(_p(o, tr) - Vector2(2, 0), Vector2(4, 1)), Color("#9aa0b4"))
		for w in pr.wheels:
			cv.draw_circle(_p(o, w), 1.4, Color("#efe6d6"), true, -1, false)


## Einzelnes Board (z. B. beim Sturz weggeflogen)
func draw_loose_board(cv: CanvasItem, o: Vector2, roll_deg: float, yaw: float) -> void:
	var keep_b := board_basis
	var keep_c := board_c
	var keep_g := global_basis
	var keep_h := draw_hd
	board_basis = rot(Vector3(1, 0, 0), roll_deg)
	board_c = Vector3(0, 0, 3)
	global_basis = Basis.IDENTITY
	draw_hd = yaw
	prims = []
	_board_prims(o)
	for pr in prims:
		_draw_prim(cv, o, pr, OUT, 1.0)
		_draw_prim(cv, o, pr, Color(0, 0, 0, 0), 0.0)
	board_basis = keep_b; board_c = keep_c; global_basis = keep_g; draw_hd = keep_h
