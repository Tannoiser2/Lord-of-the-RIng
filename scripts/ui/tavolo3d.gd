extends SubViewportContainer
## Il tavolo in 3D: il tabellone con le miniature del modulo, una per ogni unità, ferme sul tavolo con il loro
## orientamento. Trascina (o un dito) per spostare, tasto destro (o due dita) per ruotare e inclinare, rotellina o
## pizzico per avvicinare. I punti si danno in pixel del tabellone, come nella mappa 2D: 100 pixel sono un'unità.

const S := 0.01
const DX := 40.96
const DZ := 28.15
const MAPPA := preload("res://scripts/ui/mappa.gd")

var vista
var foto := {}
var evid := {}
var fuoco := ""
var margini := Rect2()
var sv: SubViewport
var cam: Camera3D
var perno: Node3D
var pezzi_n: Node3D
var segni_n: Node3D
var evid_n: Node3D
var yaw := 0.0
var incl := 1.0
var dist := 33.0
var _t := 0.0
var _reg_n := {}
var _reg_k := {}
var _segni_k := ""
var _evid_k := ""
var _mesh := {}
var _mat := {}
var _m_evid: StandardMaterial3D
var _tocchi := {}
var _premuto := 0
var _mosso := 0.0
var _comp_k := ""
var _prima := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	sv = SubViewport.new()
	sv.msaa_3d = Viewport.MSAA_4X
	sv.own_world_3d = true
	sv.handle_input_locally = false
	add_child(sv)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.04, 0.035)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.88, 0.82)
	e.ambient_light_energy = 0.42
	we.environment = e
	sv.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation = Vector3(-0.95, -0.55, 0)
	sole.light_energy = 0.42
	sole.light_color = Color(1.0, 0.94, 0.84)
	sole.light_specular = 0.25
	sole.shadow_enabled = true
	sole.shadow_opacity = 0.65
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sole.directional_shadow_max_distance = 70.0
	sv.add_child(sole)
	# una luce in più solo per le miniature (livello 2), così la mappa non schiarisce troppo
	var lume := DirectionalLight3D.new()
	lume.rotation = Vector3(-0.6, 0.5, 0)
	lume.light_energy = 0.2
	lume.light_specular = 0.2
	lume.light_cull_mask = 2
	sv.add_child(lume)
	var tav := MeshInstance3D.new()
	var pt := PlaneMesh.new()
	pt.size = Vector2(110, 90)
	tav.mesh = pt
	tav.position.y = -0.35
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = UI.tex("res://assets/tavolo/legno.webp")
	mt.albedo_color = Color(0.7, 0.62, 0.55)
	mt.uv1_scale = Vector3(1.6, 1.8, 1)
	mt.roughness = 0.8
	tav.material_override = mt
	sv.add_child(tav)
	var bordo := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(DX + 0.25, 0.3, DZ + 0.25)
	bordo.mesh = bb
	bordo.position.y = -0.17
	bordo.material_override = _colore(Color(0.13, 0.1, 0.08))
	sv.add_child(bordo)
	var tb := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(DX, DZ)
	tb.mesh = pm
	var mb := StandardMaterial3D.new()
	mb.albedo_texture = UI.tex("res://assets/mappa/tabellone.webp")
	mb.albedo_color = Color(0.92, 0.92, 0.92)
	mb.roughness = 1.0
	mb.metallic_specular = 0.0
	mb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tb.material_override = mb
	sv.add_child(tb)
	pezzi_n = Node3D.new()
	sv.add_child(pezzi_n)
	segni_n = Node3D.new()
	sv.add_child(segni_n)
	evid_n = Node3D.new()
	sv.add_child(evid_n)
	perno = Node3D.new()
	sv.add_child(perno)
	cam = Camera3D.new()
	cam.fov = 42
	cam.far = 200
	perno.add_child(cam)
	intera()


# ---------- vista ----------

func intera() -> void:
	yaw = 0.0
	incl = 1.2
	var asp := size.x / maxf(1.0, size.y)
	dist = 42.5 if asp > 1.6 else 42.5 * 1.6 / asp
	perno.position = Vector3(6.4, 0, 3.0)
	_camera()
	if margini.size.x < 100 or asp > 1.6:
		return
	# finestre più quadrate (iPad): il tabellone intero deve stare a sinistra del pannello
	for k in 40:
		var x0 := INF
		var x1 := -INF
		for a in [-1, 1]:
			for b in [-1, 1]:
				var q := cam.unproject_position(Vector3(a * DX / 2.0, 0, b * DZ / 2.0))
				x0 = minf(x0, q.x)
				x1 = maxf(x1, q.x)
		var fuori := (x1 - x0) / margini.size.x
		perno.position.x += ((x0 + x1) / 2.0 - margini.get_center().x) * 2.0 * dist * tan(deg_to_rad(cam.fov / 2.0)) / maxf(1.0, size.y)
		dist *= clampf(fuori, 0.97, 1.03)
		_camera()


func _camera() -> void:
	incl = clampf(incl, 0.32, 1.5)
	dist = clampf(dist, 6.0, 70.0)
	perno.position.x = clampf(perno.position.x, -DX / 2.0, DX / 2.0 + 6.0)
	perno.position.z = clampf(perno.position.z, -DZ / 2.0, DZ / 2.0 + 4.0)
	perno.rotation = Vector3(0, yaw, 0)
	cam.position = Vector3(0, sin(incl), cos(incl)) * dist
	cam.rotation = Vector3(-incl, 0, 0)


func _sposta(d: Vector2) -> void:
	var k := 2.0 * dist * tan(deg_to_rad(cam.fov / 2.0)) / maxf(1.0, size.y)
	var v := Vector3(-d.x * k, 0, -d.y * k / maxf(0.35, sin(incl)))
	perno.position += v.rotated(Vector3.UP, yaw)
	_camera()


func vai_a(r: String, z := 0.0) -> void:
	var p := _p3(MAPPA.centro(r)) + Vector3(dist * 0.08, 0, dist * 0.07)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	t.tween_property(perno, "position", p, 0.35)
	if z > 0.0:
		t.tween_method(func(x: float):
			dist = x
			_camera(), dist, 15.0, 0.35)


func mostra_regione(r: String) -> void:
	var p := cam.unproject_position(_p3(MAPPA.centro(r)))
	if cam.is_position_behind(_p3(MAPPA.centro(r))) or (margini.size.x > 10 and not margini.grow(-30).has_point(p)):
		vai_a(r)


func punto_regione(r: String) -> Vector2:
	return MAPPA.centro(r)


static func _p3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x * S - DX / 2.0, y, p.y * S - DZ / 2.0)


# ---------- comandi ----------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
		else:
			_tocchi.erase(ev.index)
		if _tocchi.size() >= 2:
			_premuto = 0
			_mosso = 99.0
		accept_event()
	elif ev is InputEventScreenDrag:
		if _tocchi.size() >= 2 and _tocchi.has(ev.index):
			var altro: int = _tocchi.keys().filter(func(i): return i != ev.index)[0]
			var o: Vector2 = _tocchi[altro]
			var p0: Vector2 = _tocchi[ev.index]
			var p1: Vector2 = ev.position
			var a := p0 - o
			var b := p1 - o
			if a.length() > 12.0 and b.length() > 12.0:
				yaw += a.angle_to(b)
				dist *= a.length() / b.length()
			# le due dita che scorrono insieme in verticale inclinano la mappa
			incl += (p1.y - p0.y) * 0.5 * 0.0055
			_camera()
		if _tocchi.has(ev.index):
			_tocchi[ev.index] = ev.position
		accept_event()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			dist *= 0.9
			_camera()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			dist /= 0.9
			_camera()
		elif ev.pressed and _tocchi.size() < 2:
			_premuto = ev.button_index
			_mosso = 0.0
		elif not ev.pressed:
			if _premuto == MOUSE_BUTTON_LEFT and _mosso < 9.0:
				vista.clic_regione(regione_a(ev.position), ev.position)
			_premuto = 0
		accept_event()
	elif ev is InputEventMouseMotion:
		if _premuto != 0 and _tocchi.size() < 2:
			_mosso += ev.relative.length()
			if _mosso >= 9.0:
				if _premuto == MOUSE_BUTTON_LEFT:
					_sposta(ev.relative)
				else:
					yaw -= ev.relative.x * 0.005
					incl += ev.relative.y * 0.005
					_camera()
		elif _premuto == 0 and _tocchi.is_empty():
			var r := regione_a(ev.position)
			if r != fuoco:
				fuoco = r
				vista.passa_regione(r)
				_evidenzia()
	elif ev is InputEventMagnifyGesture:
		dist /= ev.factor
		_camera()
	elif ev is InputEventPanGesture:
		_sposta(-ev.delta * 12.0)


func regione_a(p: Vector2) -> String:
	var q := p * Vector2(sv.size) / size
	var h = Plane(Vector3.UP, 0.0).intersects_ray(cam.project_ray_origin(q), cam.project_ray_normal(q))
	if h == null:
		return ""
	var b := Vector2((h.x + DX / 2.0) / S, (h.z + DZ / 2.0) / S)
	for r in vista.mappa2d._sagome:
		if Geometry2D.is_point_in_polygon(b, vista.mappa2d._sagome[r]):
			return r
	return ""


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	if _m_evid != null:
		_m_evid.albedo_color.a = 0.24 + 0.14 * sin(_t * 4.0)


# ---------- materiali e miniature ----------

func _colore(c: Color, rug := 0.7) -> StandardMaterial3D:
	var k := c.to_html() + str(rug)
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rug
		_mat[k] = m
	return _mat[k]


func _mat_tex(t: Texture2D) -> StandardMaterial3D:
	if not _mat.has(t):
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.roughness = 0.9
		m.metallic_specular = 0.1
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat[t] = m
	return _mat[t]


## Le parti di una miniatura: [[mesh, trasformazione], …]
func _parti(id: String) -> Array:
	if _mesh.has(id):
		return _mesh[id]
	var out := []
	var p := "res://assets/modelli/%s.glb" % UI.figura(id)
	if ResourceLoader.exists(p):
		var n: Node = load(p).instantiate()
		_raccogli(n, Transform3D.IDENTITY, out)
		n.free()
	_mesh[id] = out
	return out


func _raccogli(n: Node, t: Transform3D, out: Array) -> void:
	var tt := t
	if n is Node3D:
		tt = t * n.transform
	if n is MeshInstance3D and n.mesh != null:
		out.append([n.mesh, tt])
	for c in n.get_children():
		_raccogli(c, tt, out)


## Larghezza in unità di ogni miniatura sul tavolo (la base compresa).
const LARGHE := {"_r": 0.62, "_e": 0.80, "_c": 0.72, "nazgul": 1.25, "re_stregone": 1.35, "saruman": 0.85, "bocca": 0.9, "compagnia": 0.95, "balrog": 1.7, "re_angmar": 1.0, "barbalbero": 1.0, "sudest_e": 0.95, "balrog_moria": 1.7, "numenoreano": 0.9, "gothmog": 0.9, "aquile_f": 1.05, "ent": 1.05, "ragni": 0.95, "corsari": 1.1, "smeagol": 0.6}


func _larga(id: String) -> float:
	return LARGHE.get(id, LARGHE.get(id.right(2), 0.78))


func _miniatura(id: String, col: Color) -> Node3D:
	var n := Node3D.new()
	var lar := _larga(id)
	var pp := [] if id in ["gondor_c", "rohan_c", "elfi_c"] else _parti(id)
	if pp.is_empty():
		# nel modulo è una sagoma piatta: la figura dipinta, in piedi e ferma sulla sua base
		var base := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = lar * 0.46
		cm.bottom_radius = lar * 0.5
		cm.height = 0.06
		cm.radial_segments = 28
		cm.rings = 1
		base.mesh = cm
		base.position.y = 0.03
		base.material_override = _colore(col)
		n.add_child(base)
		var t := UI.pedina(id)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var h := lar * 1.45
		qm.size = Vector2(h * t.get_width() / float(t.get_height()), h)
		q.mesh = qm
		q.position.y = h / 2.0 + 0.04
		var k := "sagoma" + id
		if not _mat.has(k):
			var m: StandardMaterial3D = _mat_tex(t).duplicate()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mat[k] = m
		q.material_override = _mat[k]
		n.add_child(q)
		return n
	var bb := AABB()
	for i in pp.size():
		var x: AABB = pp[i][1] * pp[i][0].get_aabb()
		bb = x if i == 0 else bb.merge(x)
	var f := Node3D.new()
	f.scale = Vector3.ONE * lar / maxf(0.01, bb.size.x)
	n.add_child(f)
	for x in pp:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.transform = x[1]
		mi.layers = 3
		f.add_child(mi)
	return n


## Una miniatura per ogni unità, in file attorno al punto: le truppe davanti, i capi dietro.
func _schiera(pz: Array, scala := 1.0) -> Node3D:
	var n := Node3D.new()
	var tt := []
	for x in pz:
		for i in x[1]:
			tt.append(x)
	var tot := 0.0
	for x in tt:
		tot += _larga(x[0])
	var nr := 1 if tot < 2.0 else (2 if tot < 4.6 else 3)
	var lim := tot / nr * 1.08 + 0.1
	var righe := [[]]
	var w := 0.0
	for x in tt:
		if w + _larga(x[0]) > lim and not righe[-1].is_empty() and righe.size() < nr:
			righe.append([])
			w = 0.0
		righe[-1].append(x)
		w += _larga(x[0])
	for ri in righe.size():
		var lt := 0.0
		for x in righe[ri]:
			lt += _larga(x[0])
		var px := -lt / 2.0
		for x in righe[ri]:
			var l := _larga(x[0])
			var f := _miniatura(x[0], x[2])
			f.scale *= scala
			f.position = Vector3((px + l / 2.0) * scala, 0.01, ((righe.size() - 1) / 2.0 - ri) * 0.74 * scala)
			px += l
			n.add_child(f)
	return n


var _mare_n: Node3D


func ridisegna() -> void:
	if foto.is_empty() or sv == null:
		return
	var fr: String = foto["comp"]["reg"] if foto["comp"]["mordor"] < 0 and not foto["comp"].get("mare", false) else ""
	if _mare_n != null:
		_mare_n.queue_free()
		_mare_n = null
	if foto["comp"].get("mare", false) and foto["comp"]["mordor"] < 0:
		_mare_n = _miniatura("compagnia", Color(0.85, 0.68, 0.2))
		_mare_n.position = _p3(MAPPA.centro("mare"))
		pezzi_n.add_child(_mare_n)
	for r in foto["reg"]:
		var x: Dictionary = foto["reg"][r]
		var a := MAPPA.pezzi(x["pl"])
		var b := MAPPA.pezzi(x["om"])
		if r == fr:
			a = [["compagnia", 1, Color(0.85, 0.68, 0.2)]] + a
		var k = str(a.map(func(q): return [q[0], q[1]])) + str(b.map(func(q): return [q[0], q[1]])) + x["assedio"]
		if _reg_k.get(r, "[][]") == k:
			continue
		_reg_k[r] = k
		if _reg_n.has(r):
			_reg_n[r].queue_free()
			_reg_n.erase(r)
		if a.is_empty() and b.is_empty():
			continue
		var n := Node3D.new()
		n.position = _p3(MAPPA.centro(r))
		pezzi_n.add_child(n)
		_reg_n[r] = n
		if a.is_empty() or b.is_empty():
			n.add_child(_schiera(a if b.is_empty() else b))
		else:
			var na := _schiera(a, 0.85)
			var nb := _schiera(b, 0.85)
			na.position.z = -0.75
			nb.position.z = 0.75
			n.add_child(na)
			n.add_child(nb)
		if x["assedio"] != "":
			for i in 16:
				var w := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.32, 0.34 if i % 2 == 0 else 0.24, 0.12)
				w.mesh = bm
				var an := TAU * i / 16.0
				w.position = Vector3(cos(an) * 1.3, bm.size.y / 2.0, (-0.75 if x["assedio"] == "pl" else 0.75) + sin(an) * 0.78)
				w.rotation.y = -an + PI / 2.0
				w.material_override = _colore(Color(0.55, 0.52, 0.47), 0.95)
				n.add_child(w)
	_segnalini()
	_evidenzia()


# ---------- segnalini sui tracciati stampati ----------

func _tessera(t: Texture2D, p: Vector2, lato: float, y := 0.0) -> void:
	var sp := 0.07
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(lato * S * 0.96, sp, lato * S * 0.96)
	b.mesh = bm
	b.position = _p3(p, y + sp / 2.0)
	b.material_override = _colore(Color(0.3, 0.24, 0.2))
	segni_n.add_child(b)
	_piano(t, p, Vector2(lato, lato), y + sp + 0.005)


func _piano(t: Texture2D, p: Vector2, dim: Vector2, y: float) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = dim * S
	m.mesh = pm
	m.position = _p3(p, y)
	m.material_override = _mat_tex(t)
	segni_n.add_child(m)


func _segnalini() -> void:
	var c: Dictionary = foto["comp"]
	var conq := []
	for r in foto["reg"]:
		if Dati.e_insediamento(r) and foto["reg"][r]["ctrl"] != Dati.reg(r)["lato"]:
			conq.append(r + foto["reg"][r]["ctrl"])
	var k := str([c["corr"], c["passi"], c["riv"], c["mordor"], c["comp"], c["guida"], foto["pv_om"], foto["pv_pl"], foto["pol"], foto["attiva"], foto["anelli"], foto.get("anelli_n", {}), foto["caccia"], foto["mazzi"], conq])
	if k == _segni_k:
		return
	_segni_k = k
	for n in segni_n.get_children():
		n.queue_free()
	for q in conq:
		var r: String = q.substr(0, q.length() - 2)
		var ic: Array = Dati.reg(r)["icona"]
		_tessera(UI.segno("capo_" + q.right(2)), Vector2(ic[0] + ic[2] / 2.0, ic[1] + ic[3] / 2.0), 82.0)
	var pc: Vector2 = MAPPA.tracciato_comp(clampi(c["corr"], 0, 12))
	var pp: Vector2 = MAPPA.tracciato_comp(clampi(c["passi"], 0, 12)) if c["mordor"] < 0 else MAPPA.p19(1520, 850)
	_tessera(UI.segno("corruzione"), pc, 70.0)
	_tessera(UI.segno("rivelata" if c["riv"] else "nascosta"), pp, 70.0, 0.075 if pc == pp else 0.0)
	var a: Vector2 = MAPPA.tracciato_pv(mini(10, foto["pv_om"]))
	var b: Vector2 = MAPPA.tracciato_pv(mini(10, foto["pv_pl"]))
	_tessera(UI.segno("pv_om"), a, 68.0)
	_tessera(UI.segno("pv_pl"), b, 68.0, 0.075 if a == b else 0.0)
	var occ := [0, 0, 0, 0]
	for nz in Dati.NAZ_PL + Dati.NAZ_OM:
		var ps: int = foto["pol"][nz]
		_tessera(UI.segno("naz_" + nz + ("" if foto["attiva"][nz] else "_pass")), MAPPA.casella_politica(ps, occ[ps]), 50.0)
		occ[ps] += 1
	for i in MAPPA.anelli_di(foto, "pl"):
		_tessera(UI.segno("anello_%d" % i), MAPPA.p19([430.0, 470.0, 511.0][i], 50.0), 76.0)
	for i in MAPPA.anelli_di(foto, "om"):
		_tessera(UI.segno("anello_om_%d" % i), MAPPA.p19([1487.0, 1527.0, 1568.0][i], 1262.0), 76.0)
	for i in foto["caccia"]["om"] + foto["caccia"]["pl"]:
		var om: bool = i < foto["caccia"]["om"]
		var q: Vector2 = MAPPA.p19(50.0 + 44.0 * (i % 5), 1165.0 + 60.0 * floori(i / 5.0))
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.62, 0.62)
		d.mesh = bm
		d.position = _p3(q, 0.31)
		d.material_override = _colore(Color(0.5, 0.04, 0.03) if om else Color(0.05, 0.2, 0.75), 0.35)
		segni_n.add_child(d)
		_piano(UI.dado("om", "o") if om else UI.dado("pl", "p"), q, Vector2(62, 62), 0.625)
	for x in [["pl_p", 78.0, 128.0], ["pl_s", 222.0, 128.0], ["om_p", 1679.0, 1184.0], ["om_s", 1822.0, 1184.0]]:
		var nn: int = foto["mazzi"][x[0]]
		if nn > 0:
			var q: Vector2 = MAPPA.p19(x[1], x[2])
			var h := 0.03 * nn
			var d := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.3, h, 4.3)
			d.mesh = bm
			d.position = _p3(q, h / 2.0)
			d.material_override = _colore(Color(0.86, 0.83, 0.76))
			segni_n.add_child(d)
			_piano(UI.dorso(x[0]), q, Vector2(236, 438), h + 0.01)
	for x in ([["pl_f", 150.0, 262.0], ["om_f", 1750.0, 1050.0]] if foto["mazzi"].has("pl_f") else []):
		if foto["mazzi"][x[0]] > 0:
			var q: Vector2 = MAPPA.p19(x[1], x[2])
			var h: float = 0.03 * foto["mazzi"][x[0]]
			var d := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(238 * S * 0.97, h, 128 * S * 0.97)
			d.mesh = bm
			d.position = _p3(q, h / 2.0)
			d.material_override = _colore(Color(0.86, 0.83, 0.76))
			segni_n.add_child(d)
			_piano(UI.dorso(x[0]), q, Vector2(128, 238), h + 0.01)
			segni_n.get_child(-1).rotation.y = -PI / 2.0
	_piano(UI.carta(foto.get("guida_c", c["guida"])), MAPPA.p19(1810, 141), Vector2(270, 502), 0.03)
	for i in c["comp"].size():
		var f := _miniatura(c["comp"][i], Color(0.7, 0.56, 0.2))
		f.scale *= 0.72
		f.position = _p3(MAPPA.p19(1657.0 + 35.0 * (i % 2), 42.0 + 52.0 * floori(i / 2.0)), 0.01)
		segni_n.add_child(f)
	if c["mordor"] >= 0:
		var f := _miniatura("compagnia", Color(0.85, 0.68, 0.2))
		f.position = _p3(MAPPA.passo_mordor(c["mordor"]), 0.01)
		segni_n.add_child(f)


# ---------- regioni illuminate ----------

func _evidenzia() -> void:
	var k := str(evid.keys()) + str(evid.values()) + fuoco
	if k == _evid_k:
		return
	_evid_k = k
	for n in evid_n.get_children():
		n.queue_free()
	if _m_evid == null:
		_m_evid = StandardMaterial3D.new()
		_m_evid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_m_evid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_m_evid.vertex_color_use_as_albedo = true
	for r in evid:
		_area(r, evid[r])
		_contorno(r, evid[r], 0.09)
	if fuoco != "":
		_contorno(fuoco, Color(1, 1, 1), 0.05)


func _area(r: String, col: Color) -> void:
	var s: PackedVector2Array = vista.mappa2d._sagome[r]
	var idx := Geometry2D.triangulate_polygon(s)
	if idx.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_color(col)
		st.add_vertex(_p3(s[i], 0.02))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	_m_evid.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = _m_evid
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	evid_n.add_child(m)


func _contorno(r: String, col: Color, w: float) -> void:
	var s: PackedVector2Array = vista.mappa2d._sagome[r]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in s.size():
		var a := _p3(s[i], 0.03)
		var b := _p3(s[(i + 1) % s.size()], 0.03)
		var d := (b - a).normalized()
		var o := Vector3(-d.z, 0, d.x) * w / 2.0
		a -= d * w * 0.3
		b += d * w * 0.3
		for v in [a - o, b - o, b + o, a - o, b + o, a + o]:
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var k := "c" + col.to_html()
	if not _mat.has(k):
		var mm := StandardMaterial3D.new()
		mm.albedo_color = col
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat[k] = mm
	m.material_override = _mat[k]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	evid_n.add_child(m)


# ---------- animazioni ----------

func vola(pz: Array, via: Array, dur: float, extra := {}) -> void:
	if dur <= 0.0 or via.size() < 2 or pz.is_empty():
		return
	var n := _schiera(pz)
	pezzi_n.add_child(n)
	var alto: float = extra.get("alto", 40.0) * S * 1.6
	var passo := func(k: float):
		if not is_instance_valid(n):
			return
		var f := k * (via.size() - 1)
		var i := mini(int(f), via.size() - 2)
		n.position = _p3(via[i].lerp(via[i + 1], f - i), sin(k * PI) * alto)
	passo.call(0.0)
	var t := n.create_tween()
	t.tween_method(passo, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(n.queue_free)
	await get_tree().create_timer(dur).timeout


func lampo(p: Vector2, col: Color, dur := 0.7, r := 170.0) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	m.mesh = tm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = col
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = _p3(p, 0.12)
	m.scale = Vector3.ONE * r * S * 0.4
	sv.add_child(m)
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * r * S * 1.4, dur)
	t.tween_property(mt, "albedo_color:a", 0.0, dur)
	t.chain().tween_callback(m.queue_free)
