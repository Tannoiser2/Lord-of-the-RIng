extends Control
## La mappa in 2D: il tabellone originale con le pedine, i segnalini sui tracciati stampati, le animazioni e i comandi
## (trascina per spostare, rotellina o pizzico per ingrandire; con due dita si sposta e si ingrandisce insieme).

const BW := 4096.0
const BH := 2815.0
const K := 4096.0 / 1900.0

var vista
var foto := {}
var zoom := 0.4
var pos := Vector2.ZERO
var evid := {}            # regioni scelte: id -> Color
var fuoco := ""           # regione sotto il puntatore
var margini := Rect2()    # parte dello schermo libera dai pannelli (x, y = bordo alto a sinistra; size)
var _volanti := []        # pedine in movimento: {items, da, a, t, dur, via}
var _lampi := []          # {p, t, dur, col, r}
var _t := 0.0
var _tocchi := {}
var _premuto := false
var _mosso := 0.0
var _disegno: Node2D
var _sagome := {}
var _prima := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var s := Sprite2D.new()
	s.texture = UI.tex("res://assets/mappa/tabellone.webp")
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_disegno = Node2D.new()
	_disegno.add_child(s)
	add_child(_disegno)
	var sopra := Node2D.new()
	sopra.name = "Sopra"
	sopra.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sopra.draw.connect(_disegna.bind(sopra))
	_disegno.add_child(sopra)
	for r in Dati.regioni():
		var p := PackedVector2Array()
		for q in Dati.reg(r)["sagoma"]:
			p.append(Vector2(q[0], q[1]))
		_sagome[r] = p
	resized.connect(func(): if _prima: intera() else: _limita())


func ridisegna() -> void:
	_disegno.get_node("Sopra").queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	var vivo := not evid.is_empty()
	for v in _volanti:
		v["t"] += dt
		vivo = true
	_volanti = _volanti.filter(func(v): return v["t"] < v["dur"] or v.get("tieni", false))
	for l in _lampi:
		l["t"] += dt
		vivo = true
	_lampi = _lampi.filter(func(l): return l["t"] < l["dur"])
	if vivo or _premuto:
		ridisegna()


# ---------- vista ----------

func zona() -> Rect2:
	return margini if margini.size.x > 100 else Rect2(Vector2.ZERO, size)


func intera() -> void:
	var z := zona()
	zoom = minf(z.size.x / BW, z.size.y / BH)
	pos = z.position + (z.size - Vector2(BW, BH) * zoom) / 2.0
	_applica()


func _limita() -> void:
	var z := zona()
	var minz := minf(z.size.x / BW, z.size.y / BH) * 0.9
	zoom = clampf(zoom, minz, 1.6)
	var dim := Vector2(BW, BH) * zoom
	for i in 2:
		var lo: float = z.position[i] + z.size[i] - dim[i] - 60.0
		var hi: float = z.position[i] + 60.0
		if lo > hi:
			var c: float = z.position[i] + (z.size[i] - dim[i]) / 2.0
			lo = c - 80.0
			hi = c + 80.0
		pos[i] = clampf(pos[i], lo, hi)
	_applica()


func _applica() -> void:
	_disegno.position = pos
	_disegno.scale = Vector2(zoom, zoom)
	ridisegna()


func ingrandisci(k: float, centro: Vector2) -> void:
	_prima = false
	var b := (centro - pos) / zoom
	zoom *= k
	var z := zona()
	zoom = clampf(zoom, minf(z.size.x / BW, z.size.y / BH) * 0.9, 1.6)
	pos = centro - b * zoom
	_limita()


func vai_a(r: String, z := 0.0) -> void:
	_prima = false
	var c := centro(r)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	var z1 := z if z > 0 else zoom
	var zz := zona()
	var p1 := zz.position + zz.size / 2.0 - c * z1
	t.tween_method(func(k: float):
		_disegno.position = pos.lerp(p1, k)
		_disegno.scale = Vector2.ONE * lerpf(zoom, z1, k), 0.0, 1.0, 0.35)
	t.tween_callback(func():
		zoom = z1
		pos = p1
		_limita())


## Se la regione è fuori dallo schermo (mappa ingrandita) la porta in vista.
func mostra_regione(r: String) -> void:
	var p := pos + centro(r) * zoom
	if not zona().grow(-40).has_point(p):
		vai_a(r)


func su_schermo(r: String) -> Vector2:
	return pos + centro(r) * zoom


# ---------- comandi ----------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
		else:
			_tocchi.erase(ev.index)
		if _tocchi.size() >= 2:
			_mosso = 99.0
			_premuto = false
		accept_event()
	elif ev is InputEventScreenDrag:
		if _tocchi.size() >= 2 and _tocchi.has(ev.index):
			var altri := _tocchi.keys().filter(func(i): return i != ev.index)
			var o: Vector2 = _tocchi[altri[0]]
			var p0: Vector2 = _tocchi[ev.index]
			var p1: Vector2 = ev.position
			var d0 := p0.distance_to(o)
			var d1 := p1.distance_to(o)
			_prima = false
			pos += (p1 - p0) / 2.0
			if d0 > 10.0 and d1 > 10.0:
				ingrandisci(d1 / d0, (p1 + o) / 2.0)
			else:
				_limita()
		if _tocchi.has(ev.index):
			_tocchi[ev.index] = ev.position
		accept_event()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			ingrandisci(1.12, ev.position)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			ingrandisci(1.0 / 1.12, ev.position)
		elif ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if ev.pressed:
				if _tocchi.size() < 2:
					_premuto = true
					_mosso = 0.0
			else:
				if _premuto and _mosso < 9.0 and ev.button_index == MOUSE_BUTTON_LEFT:
					var r := regione_a(ev.position)
					vista.clic_regione(r, ev.position)
				_premuto = false
		accept_event()
	elif ev is InputEventMouseMotion:
		if _premuto and _tocchi.size() < 2:
			_mosso += ev.relative.length()
			if _mosso >= 9.0:
				_prima = false
				pos += ev.relative
				_limita()
		elif not _premuto and _tocchi.is_empty():
			var r := regione_a(ev.position)
			if r != fuoco:
				fuoco = r
				vista.passa_regione(r)
				ridisegna()
	elif ev is InputEventMagnifyGesture:
		ingrandisci(ev.factor, ev.position)
	elif ev is InputEventPanGesture:
		_prima = false
		pos -= ev.delta * 12.0
		_limita()


func regione_a(p: Vector2) -> String:
	var b := (p - pos) / zoom
	for r in _sagome:
		if Geometry2D.is_point_in_polygon(b, _sagome[r]):
			return r
	return ""


# ---------- posizioni ----------

static func centro(r: String) -> Vector2:
	var c: Array = Dati.reg(r)["c"]
	return Vector2(c[0], c[1])


static func p19(x: float, y: float) -> Vector2:
	return Vector2(x, y) * K


static func tracciato_comp(i: int) -> Vector2:
	return p19(1094.0 + 40.85 * i, 50.0)


static func tracciato_pv(i: int) -> Vector2:
	return p19(405.0 + 40.9 * (i - 1), 1262.0) if i > 0 else p19(303.0, 1262.0)


static func passo_mordor(i: int) -> Vector2:
	return [p19(1545, 893), p19(1568, 931), p19(1607, 943), p19(1652, 935), p19(1645, 891), p19(1603, 888)][clampi(i, 0, 5)]


static func casella_politica(passi: int, k: int) -> Vector2:
	var y: float = [828.0, 737.0, 643.0, 549.0][passi]
	return p19(1843.0 + (k % 3 - 1) * 25.0, y + (floori(k / 3.0) - 1) * 24.0 + 1.0)


func pos_compagnia() -> Vector2:
	if foto["comp"]["mordor"] >= 0:
		return passo_mordor(foto["comp"]["mordor"])
	if foto["comp"].get("mare", false):
		return centro("mare")
	return centro(foto["comp"]["reg"])


# ---------- disegno ----------

## Elenco delle pedine di una forza: [immagine, numero, colore]
static func pezzi(f: Dictionary) -> Array:
	var o := []
	for n in f["u"]:
		for t in 2:
			if f["u"][n][t] > 0:
				o.append([n + ["_r", "_e"][t], f["u"][n][t], UI.COL_NAZ[n]])
	for n in f["cap"]:
		if f["cap"][n] > 0:
			o.append([n + "_c", f["cap"][n], UI.COL_NAZ[n]])
	if f["nz"] > 0:
		o.append(["nazgul", f["nz"], Color(0.12, 0.10, 0.14)])
	for p in f["pers"]:
		o.append([p, 1, Color(0.75, 0.60, 0.2) if Dati.pers(p)["lato"] == "pl" else Color(0.35, 0.05, 0.12)])
	for z in f.get("faz", {}):
		if f["faz"][z] > 0:
			o.append([z, f["faz"][z], COL_FAZ[z]])
	return o


const COL_FAZ := {"morti": Color(0.45, 0.62, 0.58), "aquile_f": Color(0.62, 0.45, 0.22), "ent": Color(0.30, 0.42, 0.16), "corsari": Color(0.10, 0.14, 0.22), "dunlandiani": Color(0.48, 0.32, 0.18), "ragni": Color(0.20, 0.08, 0.22)}
const NOMI_ANELLI := ["vilya", "nenya", "narya"]


## Posizione degli Anelli: quali sono dei Popoli Liberi e quali dell'Ombra (con l'espansione ognuno ha il suo nome).
static func anelli_di(f: Dictionary, l: String) -> Array:
	if f.get("lome", false):
		return range(3).filter(func(i): return f["anelli_n"][NOMI_ANELLI[i]] == l)
	return range(f["anelli"][l])


func _figura(n: Node2D, im: String, p: Vector2, h: float, col: Color, num: int, alfa := 1.0) -> void:
	n.draw_set_transform(p, 0.0, Vector2(1.0, 0.42))
	n.draw_circle(Vector2(0, 0), h * 0.36, Color(0, 0, 0, 0.45 * alfa))
	n.draw_circle(Vector2(0, -h * 0.05), h * 0.33, Color(col, alfa))
	n.draw_arc(Vector2(0, -h * 0.05), h * 0.33, 0, TAU, 28, Color(1, 0.95, 0.8, 0.8 * alfa), 3.0)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var t = UI.pedina(im)
	if t != null:
		var s = t.get_size()
		var k := minf(h / s.y, h * 1.05 / s.x)
		n.draw_texture_rect(t, Rect2(p + Vector2(-s.x * k / 2.0, -s.y * k + h * 0.04), s * k), false, Color(1.12, 1.12, 1.12, alfa))
	if num > 1:
		_numero(n, p + Vector2(h * 0.30, -h * 0.02), num, h * 0.22, col, alfa)


func _numero(n: Node2D, p: Vector2, num: int, r: float, col: Color, alfa := 1.0) -> void:
	n.draw_circle(p, r + 3.0, Color(1, 0.93, 0.72, alfa))
	n.draw_circle(p, r, Color(col.darkened(0.25), alfa))
	var fs := int(r * 1.6)
	var s := str(num)
	var w = UI.f_titolo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	n.draw_string(UI.f_titolo, p + Vector2(-w / 2.0, fs * 0.33), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, alfa))


## Dispone una lista di pedine attorno a un punto.
func _gruppo(n: Node2D, pz: Array, c: Vector2, h: float, alfa := 1.0) -> void:
	if pz.is_empty():
		return
	var per := 4 if pz.size() > 6 else 3
	if pz.size() == 4:
		per = 2
	if pz.size() <= 3:
		per = 3
	var righe := ceili(pz.size() / float(per))
	for i in pz.size():
		var ri := floori(i / float(per))
		var nr := mini(per, pz.size() - ri * per)
		var x := (i % per - (nr - 1) / 2.0) * h * 0.72
		var y := (ri - (righe - 1) / 2.0) * h * 0.62 + h * 0.35
		_figura(n, pz[i][0], c + Vector2(x, y), h, pz[i][2], pz[i][1], alfa)


func _seg(n: Node2D, id: String, p: Vector2, lato: float, rot := 0.0) -> void:
	var t = UI.segno(id)
	n.draw_set_transform(p, rot, Vector2.ONE)
	n.draw_rect(Rect2(-lato / 2.0 + 3, -lato / 2.0 + 4, lato, lato), Color(0, 0, 0, 0.35))
	n.draw_texture_rect(t, Rect2(-lato / 2.0, -lato / 2.0, lato, lato), false)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _disegna(n: Node2D) -> void:
	if foto.is_empty():
		return
	# regioni fra cui scegliere
	var bat := 0.5 + 0.5 * sin(_t * 4.0)
	for r in evid:
		var s: PackedVector2Array = _sagome[r]
		n.draw_colored_polygon(s, Color(evid[r], 0.16 + 0.14 * bat))
		var ch := s.duplicate()
		ch.append(s[0])
		n.draw_polyline(ch, Color(1, 1, 0.85, 0.9), 11.0, true)
		n.draw_polyline(ch, evid[r], 6.0, true)
	if fuoco != "" and _sagome.has(fuoco):
		var ch: PackedVector2Array = _sagome[fuoco].duplicate()
		ch.append(ch[0])
		n.draw_polyline(ch, Color(1, 1, 1, 0.55), 5.0, true)
	# Insediamenti conquistati
	for r in foto["reg"]:
		var x: Dictionary = foto["reg"][r]
		var d := Dati.reg(r)
		if x["ctrl"] != d["lato"] and d["ins"] in ["citta", "roccaforte", "villaggio"]:
			var ic: Array = d["icona"]
			var p := Vector2(ic[0], ic[1]) if ic.size() >= 2 else centro(r) - Vector2(0, 90)
			if ic.size() >= 4:
				p += Vector2(ic[2], ic[3]) / 2.0
			_seg(n, "capo_" + x["ctrl"], p, 78.0)
	# tracciati
	_tracciati(n)
	# pedine
	var h := 122.0
	var fr: String = foto["comp"]["reg"] if foto["comp"]["mordor"] < 0 and not foto["comp"].get("mare", false) else ""
	if foto["comp"].get("mare", false) and foto["comp"]["mordor"] < 0:
		_figura(n, "compagnia", centro("mare"), 150.0, Color(0.85, 0.68, 0.2), 1)
	for r in foto["reg"]:
		var x: Dictionary = foto["reg"][r]
		var a := pezzi(x["pl"])
		var b := pezzi(x["om"])
		var c := centro(r)
		if r == fr:
			a = [["compagnia", 1, Color(0.95, 0.78, 0.2)]] + a
		if x["assedio"] != "":
			var cc := c + Vector2(0, -h * 0.55 if x["assedio"] == "pl" else h * 0.55)
			n.draw_set_transform(cc, 0, Vector2(1, 0.62))
			n.draw_arc(Vector2.ZERO, h * 1.05, 0, TAU, 40, Color(0.25, 0.2, 0.16, 0.9), 16.0)
			for k in 12:
				var an := TAU * k / 12.0
				n.draw_rect(Rect2(Vector2(cos(an), sin(an)) * h * 1.05 - Vector2(11, 13), Vector2(22, 26)), Color(0.72, 0.68, 0.6))
			n.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if a.is_empty() or b.is_empty():
			_gruppo(n, a if b.is_empty() else b, c, h)
		else:
			_gruppo(n, a, c + Vector2(0, -h * 0.55), h * 0.94)
			_gruppo(n, b, c + Vector2(0, h * 0.62), h * 0.94)
	if foto["comp"]["mordor"] >= 0 and not _volanti.any(func(v): return v.get("comp", false)):
		_figura(n, "compagnia", pos_compagnia() + Vector2(0, 30), h, Color(0.95, 0.78, 0.2), 1)
	# in movimento
	for v in _volanti:
		var k: float = clampf(v["t"] / v["dur"], 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var pts: Array = v["via"]
		var f: float = k * (pts.size() - 1)
		var i := mini(int(f), pts.size() - 2)
		var p: Vector2 = pts[i].lerp(pts[i + 1], f - i)
		p.y -= sin(k * PI) * v.get("alto", 40.0)
		_gruppo(n, v["pz"], p, h * 1.1)
	for l in _lampi:
		var k: float = clampf(l["t"] / l["dur"], 0.0, 1.0)
		n.draw_arc(l["p"], l["r"] * (0.4 + k), 0, TAU, 48, Color(l["col"], 1.0 - k), 16.0 * (1.0 - k) + 3.0, true)


func _tracciati(n: Node2D) -> void:
	var c: Dictionary = foto["comp"]
	# Compagnia e Corruzione
	var pc := tracciato_comp(clampi(c["corr"], 0, 12))
	var pp := tracciato_comp(clampi(c["passi"], 0, 12))
	var uguali: bool = pc == pp
	_seg(n, "corruzione", pc + Vector2(0, 24 if uguali else 0), 62.0)
	if c["mordor"] < 0:
		_seg(n, "rivelata" if c["riv"] else "nascosta", pp + Vector2(0, -24 if uguali else 0), 62.0)
	else:
		_seg(n, "rivelata" if c["riv"] else "nascosta", p19(1520, 850), 62.0)
	# punti vittoria
	var a := tracciato_pv(mini(10, foto["pv_om"]))
	var b := tracciato_pv(mini(10, foto["pv_pl"]))
	_seg(n, "pv_om", a + Vector2(0, 26 if a == b else 0), 60.0)
	_seg(n, "pv_pl", b + Vector2(0, -26 if a == b else 0), 60.0)
	# politica
	var occ := [0, 0, 0, 0]
	for nz in Dati.NAZ_PL + Dati.NAZ_OM:
		var ps: int = foto["pol"][nz]
		_seg(n, "naz_" + nz + ("" if foto["attiva"][nz] else "_pass"), casella_politica(ps, occ[ps]), 52.0)
		occ[ps] += 1
	# Anelli Elfici
	for i in anelli_di(foto, "pl"):
		_seg(n, "anello_%d" % i, p19([430.0, 470.0, 511.0][i], 50.0), 74.0)
	for i in anelli_di(foto, "om"):
		_seg(n, "anello_om_%d" % i, p19([1487.0, 1527.0, 1568.0][i], 1262.0), 74.0)
	# riquadro della Caccia
	var tot: int = foto["caccia"]["om"] + foto["caccia"]["pl"]
	for i in tot:
		var l := "om_o" if i < foto["caccia"]["om"] else "pl_p"
		var q := p19(50.0 + 44.0 * (i % 5), 1165.0 + 60.0 * floori(i / 5.0))
		n.draw_texture_rect(UI.tex("res://assets/dadi/%s.webp" % l), Rect2(q - Vector2(42, 42), Vector2(84, 84)), false)
	# mazzi
	for x in [["pl_p", 78.0, 128.0], ["pl_s", 222.0, 128.0], ["om_p", 1679.0, 1184.0], ["om_s", 1822.0, 1184.0]]:
		var q := p19(x[1], x[2])
		var nn: int = foto["mazzi"][x[0]]
		if nn > 0:
			n.draw_texture_rect(UI.dorso(x[0]), Rect2(q - Vector2(118, 219), Vector2(236, 438)), false)
			_numero(n, q + Vector2(80, 180), nn, 30.0, UI.VERDE if x[0].begins_with("pl") else UI.ROSSO)
	for x in ([["pl_f", 150.0, 262.0], ["om_f", 1750.0, 1050.0]] if foto["mazzi"].has("pl_f") else []):
		var q := p19(x[1], x[2])
		if foto["mazzi"][x[0]] > 0:
			n.draw_set_transform(q, PI / 2.0, Vector2.ONE)
			n.draw_texture_rect(UI.dorso(x[0]), Rect2(Vector2(-64, -119), Vector2(128, 238)), false)
			n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_numero(n, q + Vector2(92, 36), foto["mazzi"][x[0]], 24.0, UI.VERDE if x[0].begins_with("pl") else UI.ROSSO)
	# Guida e Compagni
	n.draw_texture_rect(UI.carta(foto.get("guida_c", c["guida"])), Rect2(p19(1810, 141) - Vector2(135, 251), Vector2(270, 502)), false)
	var cc: Array = c["comp"]
	for i in cc.size():
		_figura(n, cc[i], p19(1657.0 + 35.0 * (i % 2), 88.0 + 47.0 * floori(i / 2.0)), 88.0, Color(0.75, 0.60, 0.2), 1)


# ---------- animazioni ----------

func vola(pz: Array, via: Array, dur: float, extra := {}) -> void:
	if dur <= 0.0 or via.size() < 2:
		return
	var v := {"pz": pz, "via": via, "t": 0.0, "dur": dur}
	v.merge(extra)
	_volanti.append(v)
	await get_tree().create_timer(dur).timeout


func lampo(p: Vector2, col: Color, dur := 0.7, r := 170.0) -> void:
	_lampi.append({"p": p, "t": 0.0, "dur": dur, "col": col, "r": r})
	ridisegna()


func punto_regione(r: String) -> Vector2:
	return centro(r)
