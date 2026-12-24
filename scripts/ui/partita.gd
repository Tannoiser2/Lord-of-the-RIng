extends Control
## La partita: mappa (2D o 3D), pannello delle decisioni, dadi, mano di carte, battaglie, diario, salvataggi e replay.

signal risposta(v: int)

const SALVA := "user://partita.json"
const LP := 452.0
const FAMIGLIE := {"compagnia": 0, "nascondi": 0, "separa": 0, "compagni": 0, "servitori": 0, "muovi": 1, "attacca": 1, "personaggio": 2, "recluta": 2, "voce": 2,
	"diplomazia": 3, "abilita": 3, "pesca": 4, "via_palantir": 5, "via_follia": 5, "via_protezione": 5}

var main
var cfg := {}
var m: Motore
var mappa            # vista attuale (2D o 3D)
var mappa2d
var tavolo
var in3d := false
var umani: Array = []
var lato_mano := "pl"
var ritmo := 1.0
var richiesta := {}
var lato_req := ""
var coda: Array = []
var filtro := ""
var sotto := ""
var sei_carte := {}       # carta -> indice o [dadi] per la richiesta in corso
var foto := {}
var ultimo_tocco := false
var carta_scelta := ""
var sessione: SessioneOnline
var chiusa := false
var guida_t                # tutorial, se attivo
var passa_dispositivo := ""
var n_salva := 0
var codice_rete := ""

var pan: PanelContainer
var b_testa: VBoxContainer
var b_stato: HBoxContainer
var b_dadi: VBoxContainer
var b_dec: VBoxContainer
var b_log: VBoxContainer
var b_mano: Control
var b_tavolo: HBoxContainer
var anteprima: TextureRect
var b_batt: PanelContainer
var batt_v: VBoxContainer
var striscia: Label
var barra: HBoxContainer
var suggerimento: PanelContainer
var avviso_rete: Label
var ultimi_tiri := {}


# =================================================================== avvio

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ritmo = float(cfg.get("ritmo", 1.0))
	sessione = cfg.get("online", null)
	for l in ["pl", "om"]:
		if cfg.get(l, "ia") == "persona":
			umani.append(l)
	lato_mano = umani[0] if not umani.is_empty() else "pl"
	var legno := TextureRect.new()
	legno.texture = UI.tex("res://assets/tavolo/legno.webp")
	legno.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	legno.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	legno.modulate = Color(0.55, 0.5, 0.47)
	legno.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	legno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(legno)
	mappa2d = preload("res://scripts/ui/mappa.gd").new()
	mappa2d.vista = self
	add_child(mappa2d)
	mappa = mappa2d
	_costruisci()
	m = Motore.new()
	m.vista = self
	m.prepara(int(cfg.get("seme", 1 + randi() % 2000000000)), cfg.get("opz", {}))
	cfg["seme"] = m.seme
	m.copione = cfg.get("mosse", [])
	codice_rete = cfg.get("codice_rete", "")
	for l in ["pl", "om"]:
		if sessione != null:
			m.controllori[l] = sessione
		elif l in umani:
			m.controllori[l] = ControlloLocale.new()
			m.controllori[l].vista = self
		else:
			m.controllori[l] = ControlloIA.new()
			m.controllori[l].vista = self
			m.controllori[l].ia.livello = int(cfg.get("livello", 2))
	if sessione != null:
		add_child(sessione)
		sessione.vista = self
		sessione.locale = ControlloLocale.new()
		sessione.locale.vista = self
		sessione.battito()
	scatta()
	if cfg.get("tutorial", false):
		guida_t = preload("res://scripts/ui/tutorial.gd").new()
		guida_t.vista = self
		add_child(guida_t)
	await get_tree().process_frame
	_disponi()
	mappa.intera()
	if cfg.get("vista3d", false):
		cambia_vista()
	m.gioca()


func _exit_tree() -> void:
	chiusa = true
	if m != null:
		m.interrotto = true
	if sessione != null:
		sessione.vivo = false


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		ultimo_tocco = true
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION:
		ultimo_tocco = false


func _notification(w: int) -> void:
	if w == NOTIFICATION_RESIZED and pan != null:
		_disponi()


func _costruisci() -> void:
	# barra in alto a sinistra
	barra = UI.riga(8)
	barra.position = Vector2(12, 5)
	add_child(barra)
	for x in [["Menu", _menu_partita], ["Vista 3D", cambia_vista], ["Regole", _apri_guida], ["Diario", _diario], ["Tutta la mappa", func(): mappa.intera()]]:
		var b = UI.bottone(x[0], 18, "neutro")
		b.name = x[0].replace(" ", "_")
		b.pressed.connect(x[1])
		barra.add_child(b)
	striscia = Label.new()
	striscia.add_theme_font_override("font", UI.f_logo)
	striscia.add_theme_font_size_override("font_size", 40)
	striscia.add_theme_color_override("font_color", Color(1, 0.93, 0.7))
	striscia.add_theme_color_override("font_outline_color", Color(0.1, 0.04, 0.02))
	striscia.add_theme_constant_override("outline_size", 14)
	striscia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	striscia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(striscia)
	# mano e tavolo
	b_mano = Control.new()
	b_mano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b_mano)
	b_tavolo = UI.riga(6)
	b_tavolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b_tavolo)
	# pannello a destra
	pan = UI.pannello(lato_mano, 44)
	add_child(pan)
	var v = UI.colonna(6)
	pan.add_child(v)
	b_testa = UI.colonna(0)
	v.add_child(b_testa)
	b_stato = UI.riga(6)
	v.add_child(b_stato)
	b_dadi = UI.colonna(3)
	v.add_child(b_dadi)
	v.add_child(_filetto())
	b_dec = UI.colonna(7)
	b_dec.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(b_dec)
	v.add_child(_filetto())
	b_log = UI.colonna(1)
	b_log.clip_contents = true
	b_log.custom_minimum_size.y = 104
	v.add_child(b_log)
	# battaglia
	b_batt = UI.pannello("neutro", 26)
	b_batt.visible = false
	add_child(b_batt)
	batt_v = UI.colonna(4)
	b_batt.add_child(batt_v)
	# suggerimento sulla regione
	suggerimento = UI.scatola(Color(0.97, 0.93, 0.83, 0.97))
	suggerimento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	suggerimento.visible = false
	add_child(suggerimento)
	# carta ingrandita
	anteprima = UI.immagine(null, 400, 744)
	anteprima.visible = false
	add_child(anteprima)
	avviso_rete = UI.testo("", 19, UI.CREMA, true)
	avviso_rete.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	avviso_rete.add_theme_constant_override("outline_size", 8)
	add_child(avviso_rete)


func _filetto() -> Control:
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, 0.28)
	c.custom_minimum_size.y = 2
	return c


func alt_carta() -> float:
	return clampf(size.y * 0.235, 190.0, 300.0)


func _disponi() -> void:
	pan.position = Vector2(size.x - LP - 6, 6)
	pan.size = Vector2(LP, size.y - 12)
	var hc := alt_carta()
	var z := Rect2(6, 46, size.x - LP - 18, size.y - 52 - hc * 0.80)
	mappa2d.margini = z
	if tavolo != null:
		tavolo.margini = z
	b_mano.position = Vector2(14, size.y - hc - 6)
	b_mano.size = Vector2(size.x - LP - 30, hc)
	striscia.position = Vector2(0, 66)
	striscia.size = Vector2(size.x - LP, 50)
	avviso_rete.position = Vector2(16, 58)
	b_batt.position = Vector2(maxf(10, (size.x - LP - 1000) / 2.0), 62)
	if m != null and not foto.is_empty():
		_aggiorna_mano()
		if mappa2d._prima:
			mappa2d.intera()


func cambia_vista() -> void:
	in3d = not in3d
	if in3d and tavolo == null:
		tavolo = preload("res://scripts/ui/tavolo3d.gd").new()
		tavolo.vista = self
		add_child(tavolo)
		move_child(tavolo, 1)
		_disponi()
		get_tree().process_frame.connect(func(): if is_instance_valid(tavolo): tavolo.intera(), CONNECT_ONE_SHOT)
	mappa = tavolo if in3d else mappa2d
	mappa2d.visible = not in3d
	if tavolo != null:
		tavolo.visible = in3d
	barra.get_node("Vista_3D").text = "Vista 2D" if in3d else "Vista 3D"
	mappa.foto = foto
	mappa.evid = mappa2d.evid if in3d else (tavolo.evid if tavolo != null else {})
	mappa.ridisegna()


# =================================================================== stato

static func foto_di(mm: Motore) -> Dictionary:
	var mz := {}
	for k in mm.mazzi:
		mz[k] = mm.mazzi[k].size()
	var rg: Dictionary = mm.reg.duplicate(true)
	if mm.opz["wome"]:
		for f in mm.guerrieri.faz:
			var l := "pl" if f in Guerrieri.PL else "om"
			for r in mm.guerrieri.faz[f]["reg"]:
				if not rg[r][l].has("faz"):
					rg[r][l]["faz"] = {}
				rg[r][l]["faz"][f] = mm.guerrieri.faz[f]["reg"][r]
		if mm.guerrieri.dove_morti() != "":
			rg[mm.guerrieri.dove_morti()]["pl"]["pers"].append_array(mm.guerrieri.faz["morti"]["pers"])
	return {"lome": mm.opz["lome"], "anelli_n": mm.anelli_n.duplicate(), "guida_c": "gandalf_narya" if mm.narya and mm.comp["guida"] == "gandalf" else mm.comp["guida"],
		"balrog": mm.balrog_attivo, "su_carta": mm.guerrieri.su_carta.duplicate(), "reg": rg, "comp": mm.comp.duplicate(true), "pol": mm.pol.duplicate(), "attiva": mm.attiva.duplicate(), "anelli": mm.anelli.duplicate(),
		"caccia": mm.caccia.duplicate(), "mazzi": mz, "pv_om": mm.punti("om"), "pv_pl": mm.punti("pl"), "tavolo": mm.tavolo.duplicate(true), "dadi": mm.dadi.duplicate(true),
		"turno": mm.turno, "fase": mm.fase, "di_turno": mm.di_turno, "mani": {"pl": mm.mano["pl"].size(), "om": mm.mano["om"].size()}}


func scatta(tutto := true) -> void:
	foto = foto_di(m)
	# l'Armata che attacca resta visibile nella sua regione
	if not m.batt.is_empty():
		var b: Dictionary = m.batt
		if not Forza.vuota(b["fa"]):
			Forza.unisci(foto["reg"][b["da"]][b["att"]], b["fa"])
	mappa2d.foto = foto
	mappa.foto = foto
	mappa.ridisegna()
	if tutto:
		_aggiorna_testa()
		_aggiorna_mano()


const FASI := {"pesca": "Dadi e carte", "compagnia": "Fase della Compagnia", "caccia": "Assegnazione alla Caccia", "tiro": "Tiro dei dadi Azione", "azioni": "Azioni", "vittoria": "Controllo della vittoria", "fine": "Fine della partita", "": ""}


func _aggiorna_testa() -> void:
	UI.svuota(b_testa)
	var h = UI.riga(8)
	h.add_child(UI.titolo("Turno %d" % maxi(1, foto["turno"]), 30))
	var f = UI.testo(FASI.get(foto["fase"], ""), 19, UI.SEPPIA)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(f)
	b_testa.add_child(h)
	UI.svuota(b_stato)
	var c: Dictionary = foto["comp"]
	for x in [["pv_om", "%d/10" % foto["pv_om"], "Punti Vittoria dell'Ombra: con 10 vince a fine turno"], ["pv_pl", "%d/4" % foto["pv_pl"], "Punti Vittoria dei Popoli Liberi: con 4 vincono a fine turno"],
			["corruzione", "%d/12" % c["corr"], "Corruzione dei Portatori dell'Anello: con 12 vince l'Ombra"],
			["rivelata" if c["riv"] else "nascosta", ("Mordor %d/5" % c["mordor"]) if c["mordor"] >= 0 else str(c["passi"]), ("La Compagnia è a Mordor, passo %d di 5" % c["mordor"]) if c["mordor"] >= 0 else "Passi della Compagnia da %s (%s)" % ["mare aperto" if c.get("mare", false) else Dati.nome(c["reg"]), "rivelata" if c["riv"] else "nascosta"]]]:
		var r = UI.riga(3)
		r.tooltip_text = x[2]
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(UI.immagine(UI.segno(x[0]), 32, 32))
		r.add_child(UI.testo(x[1], 21, UI.INCHIOSTRO, true))
		b_stato.add_child(r)
	_aggiorna_dadi()


func _aggiorna_dadi(caso := false) -> void:
	UI.svuota(b_dadi)
	for l in ["pl", "om"]:
		var h = UI.riga(4)
		h.custom_minimum_size.y = 40
		var dd: Array = foto["dadi"][l]
		var lab = UI.titolo("Popoli Liberi" if l == "pl" else "Ombra", 19, UI.VERDE_SCURO if l == "pl" else UI.ROSSO_SCURO)
		lab.custom_minimum_size.x = 104
		h.add_child(lab)
		var lt := 38.0 if dd.size() <= 6 else 30.0
		if dd.size() > 8:
			lt = 25.0
		for d in dd:
			var x: String = d
			if caso:
				x = (Dati.DADO_PL if l == "pl" else Dati.DADO_OM)[randi() % 6] if not ":" in x else x.get_slice(":", 0) + ":" + Dati.DADI_SPECIALI[x.get_slice(":", 0)][randi() % 6]
			var t := TextureButton.new()
			t.texture_normal = UI.dado(l, x)
			t.ignore_texture_size = true
			t.stretch_mode = TextureButton.STRETCH_SCALE
			t.custom_minimum_size = Vector2(lt, lt)
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			t.tooltip_text = Dati.nome_dado(x) + (" con la stella" if x.ends_with("x") else "") + ("\nClic: mostra solo le azioni di questo dado" if richiesta.get("ctx", "") == "dado" and l == lato_req else "")
			if filtro != "" and l == lato_req and x != filtro:
				t.modulate = Color(1, 1, 1, 0.4)
			t.pressed.connect(func():
				if richiesta.get("ctx", "") == "dado" and l == lato_req:
					filtro = "" if filtro == x else x
					_aggiorna_dadi()
					_mostra_decisione())
			h.add_child(t)
		if dd.is_empty():
			h.add_child(UI.testo("nessun dado", 17, UI.SEPPIA))
		b_dadi.add_child(h)


# =================================================================== carte in mano e sul tavolo

func _aggiorna_mano() -> void:
	UI.svuota(b_mano)
	UI.svuota(b_tavolo)
	var hc := b_mano.size.y
	var wc := hc * 560.0 / 1042.0
	var cc: Array = m.mano[lato_mano] if not umani.is_empty() and passa_dispositivo == "" else []
	var tav := []
	for l in ["pl", "om"]:
		for c in foto["tavolo"][l]:
			tav.append([l, c])
	var wt := hc * 0.62 * 560.0 / 1042.0
	var spazio_t := tav.size() * (wt + 6) + (10 if tav.size() > 0 else 0)
	var disp := b_mano.size.x - spazio_t - wc
	var passo := minf(wc + 8, disp / maxf(1, cc.size() - 1)) if cc.size() > 1 else 0.0
	for i in cc.size():
		var c: String = cc[i]
		var t := _carta_bottone(c, wc, hc)
		var gioc := sei_carte.has(c)
		t.position = Vector2(i * passo, 0 if gioc else hc * 0.20)
		if not richiesta.is_empty() and not gioc:
			t.modulate = Color(0.72, 0.72, 0.72)
		b_mano.add_child(t)
		if gioc:
			var br := Panel.new()
			var s := StyleBoxFlat.new()
			s.draw_center = false
			s.border_color = Color(1, 0.85, 0.35)
			s.set_border_width_all(4)
			s.set_corner_radius_all(int(hc * 0.035))
			s.shadow_color = Color(1, 0.8, 0.2, 0.5)
			s.shadow_size = 7
			br.add_theme_stylebox_override("panel", s)
			br.size = t.size
			br.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.add_child(br)
			if sei_carte[c] is Array:
				var hd = UI.riga(2)
				hd.position = Vector2(wc - 30, hc - 34)
				var im = UI.immagine(UI.dado(lato_req, sei_carte[c][0]), 26, 26)
				hd.add_child(im)
				t.add_child(hd)
	b_tavolo.position = Vector2(size.x - LP - 16 - spazio_t, size.y - hc * 0.62 - 10)
	for x in tav:
		var t := _carta_bottone(x[1], wt, hc * 0.62)
		t.tooltip_text = "Sul tavolo (%s)" % ["Popoli Liberi", "Ombra"][int(x[0] == "om")]
		if foto["su_carta"].get(x[1], 0) > 0:
			var ln = UI.testo("x%d" % foto["su_carta"][x[1]], 26, UI.CREMA, true)
			ln.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			ln.add_theme_constant_override("outline_size", 8)
			ln.position = Vector2(wt * 0.5, hc * 0.38)
			ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.add_child(ln)
		b_tavolo.add_child(t)


func _carta_bottone(c: String, w: float, h: float) -> TextureButton:
	var t := TextureButton.new()
	t.texture_normal = UI.carta(c)
	t.ignore_texture_size = true
	t.stretch_mode = TextureButton.STRETCH_SCALE
	t.custom_minimum_size = Vector2(w, h)
	t.size = Vector2(w, h)
	t.mouse_entered.connect(func(): mostra_carta(c, t))
	t.mouse_exited.connect(func(): if not ultimo_tocco: nascondi_carta())
	t.pressed.connect(func():
		if ultimo_tocco and carta_scelta != c:
			carta_scelta = c
			mostra_carta(c, t)
			return
		carta_scelta = ""
		nascondi_carta()
		_gioca_carta(c))
	return t


func mostra_carta(c: String, da: Control) -> void:
	anteprima.texture = UI.carta(c)
	var h := minf(744.0, size.y - alt_carta() - 40.0)
	anteprima.size = Vector2(h * 560.0 / 1042.0, h)
	var g := da.get_global_rect()
	var x := clampf(g.get_center().x - anteprima.size.x / 2.0, 10, size.x - anteprima.size.x - 10)
	var y := g.position.y - h - 12.0
	if y < 6.0:
		y = maxf(6.0, minf(g.position.y, size.y - h - 10.0))
		x = g.position.x - anteprima.size.x - 14.0 if g.position.x > size.x / 2.0 else g.end.x + 14.0
	anteprima.position = Vector2(x, y)
	anteprima.visible = true
	move_child(anteprima, -1)


func nascondi_carta() -> void:
	anteprima.visible = false


func _gioca_carta(c: String) -> void:
	if not sei_carte.has(c):
		return
	var v = sei_carte[c]
	if v is Array:
		var d: String = filtro if filtro in v else v[0]
		coda = [{"ctx": "azione", "k": "carta", "carta": c}]
		_rispondi(_ind_dado(d))
	else:
		_rispondi(v)


# =================================================================== decisioni

func _rispondi(v: int) -> void:
	if richiesta.is_empty():
		return
	richiesta = {}
	sei_carte = {}
	sotto = ""
	mappa.evid = {}
	nascondi_carta()
	carta_scelta = ""
	risposta.emit(v)


func _ind_dado(d: String) -> int:
	for i in richiesta["opz"].size():
		if richiesta["opz"][i].get("dado", "") == d:
			return i
	return 0


func chiedi_persona(mm: Motore, lato: String, req: Dictionary) -> int:
	# risposte già date con un clic solo (dado + azione + regione)
	if not coda.is_empty():
		var q: Dictionary = coda.pop_front()
		if q["ctx"] == req["ctx"]:
			for i in req["opz"].size():
				var ok := true
				for k in q:
					if k != "ctx" and req["opz"][i].get(k, null) != q[k]:
						ok = false
				if ok:
					_salva_locale()
					return i
		coda.clear()
	if umani.size() > 1 and lato != lato_mano:
		await _passa(lato)
	lato_mano = lato
	pan.add_theme_stylebox_override("panel", UI.stile(lato, 44))
	richiesta = req
	lato_req = lato
	filtro = ""
	sotto = ""
	scatta(false)
	_prepara_carte()
	_aggiorna_testa()
	_aggiorna_mano()
	_mostra_decisione()
	_salva_locale()
	if guida_t != null:
		guida_t.richiesta(lato, req)
	var r: int = await risposta
	UI.svuota(b_dec)
	return r


func _prepara_carte() -> void:
	sei_carte = {}
	var ctx: String = richiesta["ctx"]
	if ctx == "dado":
		for d in _dadi_ordine():
			if d in m.dadi[lato_req]:
				for a in m.azioni_dado(lato_req, d):
					if a["k"] == "carta":
						if not sei_carte.has(a["carta"]):
							sei_carte[a["carta"]] = []
						sei_carte[a["carta"]].append(d)
	else:
		for i in richiesta["opz"].size():
			var o: Dictionary = richiesta["opz"][i]
			if o.has("carta") and o["carta"] in m.mano[lato_req]:
				sei_carte[o["carta"]] = i


## I tipi di dado, prima quelli speciali (si usano solo per certe cose), poi i normali dal meno al più prezioso.
func _dadi_ordine() -> Array:
	var out := []
	for x in m.dadi[lato_req]:
		if ":" in x and not x in out:
			out.append(x)
	return out + ["p", "e", "r", "v", "re", "w"]


func _passa(lato: String) -> void:
	passa_dispositivo = lato
	_aggiorna_mano()
	var f = UI.finestra(self, lato, 640)
	f[1].add_child(UI.titolo("Tocca %s" % ("ai Popoli Liberi" if lato == "pl" else "all'Ombra"), 40))
	f[1].add_child(UI.lungo("Passa il dispositivo all'altro giocatore, poi premi il pulsante per vedere le tue carte.", 520, 22))
	var b = UI.bottone("Sono pronto", 26, lato)
	f[1].add_child(b)
	await b.pressed
	f[0].queue_free()
	passa_dispositivo = ""


func _mostra_decisione() -> void:
	UI.svuota(b_dec)
	if richiesta.is_empty():
		return
	var q := richiesta
	var ctx: String = q["ctx"]
	var ht := UI.riga(6)
	b_dec.add_child(ht)
	ht.add_child(UI.lungo(q["titolo"] if ctx != "dado" else "Scegli un'azione", 200, 25, UI.INCHIOSTRO, true))
	var bc := UI.bottone("Consiglio", 17, "neutro")
	bc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bc.tooltip_text = "Che cosa farebbe il computer al posto tuo"
	bc.pressed.connect(func():
		var l := UI.lungo("Consiglio: " + consiglio(), 350, 19, UI.VERDE_SCURO if lato_req == "pl" else UI.ROSSO_SCURO, true)
		b_dec.add_child(l)
		b_dec.move_child(l, 1)
		bc.disabled = true)
	ht.add_child(bc)
	if ctx == "dado":
		_menu_azioni()
		return
	if q.get("testo", "") != "":
		b_dec.add_child(UI.lungo(q["testo"], 350, 19))
	if q.has("voci"):
		_scelta_truppe()
		return
	var regs := {}
	for i in q["opz"].size():
		var o: Dictionary = q["opz"][i]
		if o.has("reg"):
			regs[o["reg"]] = UI.ORO if sotto == "" or sotto == o["reg"] else Color(0.6, 0.6, 0.6)
	mappa.evid = regs
	mappa.ridisegna()
	var n_reg := regs.size()
	if n_reg > 0 and sotto == "":
		b_dec.add_child(UI.lungo("Clicca una regione illuminata sulla mappa%s" % ("." if n_reg > 7 else ", oppure scegli qui."), 350, 18, UI.ROSSO_SCURO))
	var in_mano := 0
	var cont := 0
	var comp = UI.colonna(6)
	b_dec.add_child(comp)
	var fitto: bool = q["opz"].size() > 9
	for i in q["opz"].size():
		var o: Dictionary = q["opz"][i]
		if sei_carte.has(o.get("carta", "")):
			in_mano += 1
			continue
		if o.has("reg") and ((sotto == "" and n_reg > 7) or (sotto != "" and o["reg"] != sotto)):
			continue
		cont += 1
		comp.add_child(_bottone_opz(o, i, fitto))
	if in_mano > 0:
		var l = UI.lungo("Clicca una carta della tua mano fra quelle illuminate.", 350, 18, UI.ROSSO_SCURO)
		b_dec.add_child(l)
		b_dec.move_child(l, comp.get_index())
	if q.get("annulla", false) or sotto != "":
		var b = UI.bottone("Indietro", 20, "neutro")
		b.pressed.connect(func():
			if sotto != "":
				sotto = ""
				_mostra_decisione()
			else:
				_rispondi(-1))
		b_dec.add_child(b)


## La scelta che farebbe l'IA, in parole.
func consiglio() -> String:
	if richiesta.is_empty():
		return ""
	var ia := IA.new()
	var i := ia.scegli(m, lato_req, richiesta)
	if richiesta.has("voci"):
		return "torna indietro." if i < 0 else Forza.descrivi(Forza.decodifica(richiesta["voci"], i)) + "."
	if i < 0:
		return "torna indietro." if richiesta["ctx"] in ["muovi_a", "attacca"] else "fermati qui."
	if richiesta["ctx"] == "dado":
		var o: Dictionary = richiesta["opz"][i]
		if o["k"] != "dado":
			return {"anello": "usa un Anello Elfico per ottenere %s." % Dati.NOMI_DADO.get(ia.piano.get("anello", "p"), ""), "passa": "passa.", "vilya": "usa l'Anello Vilya per tenere il prossimo dado.", "congeda": ""}[o["k"]]
		var a: Dictionary = ia.piano.get("a", {})
		var t: String = a.get("t", "")
		var via: Dictionary = ia.piano.get("via", {})
		for x in [["muovi_da", "muovi_a", "da %s a %s"], ["attacca", "", "%s"], ["recluta", "", "a %s"]]:
			if via.has(x[0]) and not via[x[0]].is_empty():
				var p = via[x[0]][0]
				var r: String = p if p is String else p.get("reg", "")
				if x[1] != "":
					t += " (%s)" % (x[2] % [Dati.nome(r), Dati.nome(via[x[1]][0])])
				elif r != "":
					t += " (%s)" % (x[2] % Dati.nome(r))
		return "%s, con il dado %s." % [t, Dati.nome_dado(o["dado"])]
	return richiesta["opz"][i]["t"] + "."


func _bottone_opz(o: Dictionary, i: int, fitto := false) -> Button:
	var b = UI.bottone(o["t"], 19 if fitto else 21, lato_req)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(350, 34 if fitto else 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var ic: Texture2D = null
	if o.get("dado", "") != "":
		ic = UI.dado(lato_req, o["dado"]) if UI.dado(lato_req, o["dado"]) != null else UI.dado("om", o["dado"])
	elif o.get("pers", "") != "":
		ic = UI.pedina(o["pers"])
	elif o.get("naz", "") != "" and o.get("naz", "") is String and UI.segno("naz_" + o["naz"]) != null:
		ic = UI.segno("naz_" + o["naz"])
	if ic != null:
		b.icon = ic
		b.add_theme_constant_override("icon_max_width", 30)
	if o.has("carta") and UI.carta(o["carta"]) != null:
		b.mouse_entered.connect(func(): mostra_carta(o["carta"], b))
		b.mouse_exited.connect(nascondi_carta)
	if o.has("reg"):
		b.mouse_entered.connect(func():
			mappa.fuoco = o["reg"]
			mappa.ridisegna())
	b.pressed.connect(func(): _rispondi(i))
	return b


var pagina_az := 0


## Tutte le azioni dei propri dadi in un solo elenco; accanto, il dado che verrà usato.
func _menu_azioni() -> void:
	var gruppi := {}
	var ordine := []
	var solo_mov := {}
	for d in _dadi_ordine():
		if not d in m.dadi[lato_req] or (filtro != "" and d != filtro):
			continue
		for a in m.azioni_dado(lato_req, d):
			if a["k"] in ["carta", "nulla"]:
				continue
			var k: String = a["t"]
			if not gruppi.has(k):
				gruppi[k] = {"a": a, "d": d}
				ordine.append(k)
	ordine.sort_custom(func(x, y):
		var fx: int = FAMIGLIE.get(gruppi[x]["a"]["k"], 6)
		var fy: int = FAMIGLIE.get(gruppi[y]["a"]["k"], 6)
		return fx < fy)
	if not sei_carte.is_empty():
		b_dec.add_child(UI.lungo("Le carte illuminate si giocano cliccandole.", 350, 18, UI.ROSSO_SCURO))
	b_dec.add_child(UI.lungo("Puoi anche cliccare una tua Armata sulla mappa.", 350, 18, UI.SEPPIA))
	var dip := HFlowContainer.new()
	dip.add_theme_constant_override("h_separation", 5)
	var n := 0
	var lunghe := ordine.filter(func(k): return not gruppi[k]["a"]["k"] in ["diplomazia", "abilita"])
	var piccoli: bool = lunghe.size() > 11
	# se le azioni sono tante si dividono in due pagine, così il pannello non trabocca mai
	var per: int = maxi(6, int((size.y - 690.0) / 46.0))
	var pagine := ceili(lunghe.size() / float(per))
	pagina_az = pagina_az % maxi(1, pagine)
	if pagine > 1:
		var via := lunghe.slice(0, pagina_az * per) + lunghe.slice((pagina_az + 1) * per)
		ordine = ordine.filter(func(k): return not k in via)
	for k in ordine:
		var a: Dictionary = gruppi[k]["a"]
		var d: String = gruppi[k]["d"]
		if a["k"] in ["diplomazia", "abilita"]:
			var b = UI.bottone("", 18, lato_req)
			b.icon = UI.segno("naz_" + a["naz"])
			b.add_theme_constant_override("icon_max_width", 36)
			b.tooltip_text = "%s\n(usa il dado %s)" % [k, Dati.nome_dado(d)]
			b.pressed.connect(_avvia_azione.bind(d, a))
			dip.add_child(b)
			continue
		var b = UI.bottone(k, 18 if piccoli else 20, lato_req)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(350, 34 if piccoli else 40)
		b.icon = UI.dado(lato_req, d)
		b.add_theme_constant_override("icon_max_width", 26 if piccoli else 30)
		b.tooltip_text = "Usa il dado %s" % Dati.nome_dado(d)
		b.pressed.connect(_avvia_azione.bind(d, a))
		b_dec.add_child(b)
		n += 1
	if pagine > 1:
		var bp := UI.bottone("Altre azioni (%d di %d)" % [pagina_az + 1, pagine], 19, "neutro")
		bp.pressed.connect(func():
			pagina_az += 1
			_mostra_decisione())
		b_dec.add_child(bp)
	if dip.get_child_count() > 0:
		b_dec.add_child(UI.testo("Diplomazia: avanza una Nazione", 19, UI.SEPPIA, true))
		b_dec.add_child(dip)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 6)
	h.add_theme_constant_override("v_separation", 5)
	b_dec.add_child(h)
	for i in richiesta["opz"].size():
		var o: Dictionary = richiesta["opz"][i]
		if o["k"] in ["anello", "passa", "vilya", "congeda"]:
			var b = UI.bottone({"anello": "Anello Elfico", "passa": "Passa", "vilya": "Vilya: annulla" if m.vilya_ora else "Vilya", "congeda": "Lascia i Morti"}[o["k"]], 19, "neutro")
			if o["k"] == "vilya":
				b.icon = UI.segno("anello_0")
				b.add_theme_constant_override("icon_max_width", 26)
				b.tooltip_text = "Il prossimo dado usato (non una Volontà dell'Ovest) resta disponibile: l'Anello Vilya passa all'Ombra"
				if m.vilya_ora:
					UI.tingi(b, UI.ORO_SCURO, UI.VERDE_SCURO)
			if o["k"] == "congeda":
				b.tooltip_text = o["t"]
			if o["k"] == "anello":
				b.icon = UI.segno("anello_0" if lato_req == "pl" else "anello_om_0")
				b.add_theme_constant_override("icon_max_width", 26)
				b.tooltip_text = "Cambia il risultato di un tuo dado (uno per turno, ne hai %d)" % m.anelli[lato_req]
			b.pressed.connect(func(): _rispondi(i))
			h.add_child(b)
	var bn = UI.bottone("Scarta un dado", 19, "neutro")
	bn.tooltip_text = "Rinuncia a un dado senza fare nulla"
	bn.pressed.connect(func():
		var d: String = filtro if filtro != "" else m.dadi[lato_req][0]
		coda = [{"ctx": "azione", "k": "nulla"}]
		_rispondi(_ind_dado(d)))
	h.add_child(bn)


func _avvia_azione(d: String, a: Dictionary, reg := "") -> void:
	var q := {"ctx": "azione", "t": a["t"]}
	coda = [q]
	if reg != "":
		if a["k"] == "muovi":
			coda.append({"ctx": "muovi_da", "reg": reg})
	_rispondi(_ind_dado(d))


## Scelta di una parte di un'Armata: un contatore per ogni tipo di pedina.
func _scelta_truppe() -> void:
	var q := richiesta
	var vv: Array = q["voci"]
	var n := []
	var tot0 := 0
	var resto_u: int = q.get("max_u", 99)
	for v in vv:
		var k: int = v[1]
		if v[0].begins_with("u:"):
			k = mini(k, resto_u)
			resto_u -= k
		if q["max"] < 99 or q["ctx"] == "chi_separa":
			k = 0
		n.append(k)
		tot0 += k
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 3)
	b_dec.add_child(g)
	var ok = UI.bottone("Conferma", 24, lato_req)
	var etic := []
	var verifica := func():
		var f := Forza.decodifica(vv, Forza.codifica(vv, n))
		var tot: int = n.reduce(func(a, b): return a + b, 0)
		var v: bool = tot >= int(q["min"]) and tot <= int(q["max"])
		if q.get("unita", false) and Forza.unita(f) == 0:
			v = false
		if q.get("capo", false) and not m.ha_capo(f):
			v = false
		if Forza.unita(f) > int(q.get("max_u", 99)):
			v = false
		ok.disabled = not v
		for i in vv.size():
			etic[i].text = str(n[i])
	for i in vv.size():
		var p: PackedStringArray = vv[i][0].split(":")
		var im := ""
		var nm := ""
		match p[0]:
			"u":
				im = p[1] + ["_r", "_e"][int(p[2])]
				nm = "%s di %s" % [["Regolari", "Scelte"][int(p[2])], Forza.nome_naz(p[1]).replace("Sudroni ed Esterling", "Sudest")]
			"c":
				im = p[1] + "_c"
				nm = "Capitani di " + Forza.nome_naz(p[1])
			"nz":
				im = "nazgul"
				nm = "Nazgûl"
			"p":
				im = p[1]
				nm = Dati.pers(p[1])["nome"]
		g.add_child(UI.immagine(UI.pedina(im), 42, 42))
		var l = UI.lungo(nm, 140, 19)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(l)
		var bm = UI.bottone("-", 22, "neutro")
		bm.custom_minimum_size = Vector2(44, 40)
		g.add_child(bm)
		var ln = UI.testo(str(n[i]), 24, UI.INCHIOSTRO, true)
		ln.custom_minimum_size.x = 28
		ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(ln)
		etic.append(ln)
		var bp = UI.bottone("+", 22, "neutro")
		bp.custom_minimum_size = Vector2(44, 40)
		g.add_child(bp)
		bm.pressed.connect(func():
			n[i] = maxi(0, n[i] - 1)
			verifica.call())
		bp.pressed.connect(func():
			n[i] = mini(vv[i][1], n[i] + 1)
			verifica.call())
	if q.get("capo", false):
		b_dec.add_child(UI.lungo("Con questo dado l'Armata deve avere un capo (Capitano, Compagno, Nazgûl o Servitore).", 350, 17, UI.SEPPIA))
	var h = UI.riga(8)
	b_dec.add_child(h)
	h.add_child(ok)
	var tutti = UI.bottone("Tutti", 20, "neutro")
	tutti.pressed.connect(func():
		for i in vv.size():
			n[i] = mini(vv[i][1], int(q["max"]))
		if q.has("max_u"):
			var ru: int = q["max_u"]
			for i in vv.size():
				if vv[i][0].begins_with("u:"):
					n[i] = mini(n[i], ru)
					ru -= n[i]
		verifica.call())
	h.add_child(tutti)
	if q.get("annulla", false):
		var b = UI.bottone("Indietro", 20, "neutro")
		b.pressed.connect(func(): _rispondi(-1))
		h.add_child(b)
	ok.pressed.connect(func(): _rispondi(Forza.codifica(vv, n)))
	verifica.call()
	if q.get("reg", "") != "":
		mappa.evid = {q["reg"]: UI.ORO}
		if q.get("a", "") != "":
			mappa.evid[q["a"]] = Color(1, 0.4, 0.3)
		mappa.ridisegna()


# =================================================================== mappa

func clic_regione(r: String, p := Vector2.ZERO) -> void:
	nascondi_carta()
	carta_scelta = ""
	if r == "":
		suggerimento.visible = false
		return
	if ultimo_tocco:
		passa_regione(r)
	if richiesta.is_empty() or richiesta.has("voci"):
		return
	var ctx: String = richiesta["ctx"]
	if ctx == "dado":
		_menu_armata(r, p)
		return
	var ii := []
	for i in richiesta["opz"].size():
		if richiesta["opz"][i].get("reg", "") == r:
			ii.append(i)
	if ii.size() == 1:
		_rispondi(ii[0])
	elif ii.size() > 1:
		sotto = r
		_mostra_decisione()


## Clic su una propria Armata durante la scelta dell'azione: le azioni possibili da lì.
func _menu_armata(r: String, _p: Vector2) -> void:
	var o := []
	var visti := {}
	for d in _dadi_ordine():
		if not d in m.dadi[lato_req] or (filtro != "" and d != filtro):
			continue
		for a in m.azioni_dado(lato_req, d):
			if visti.has(a["k"]):
				continue
			if a["k"] == "muovi" and r in m.armate_mobili(lato_req, a["capo"]):
				o.append(["Muovi l'Armata da " + Dati.nome(r), d, a, r])
				visti["muovi"] = true
			elif a["k"] == "attacca":
				for x in m.attacchi(lato_req, a["capo"]):
					if x["da"] == r or (x["a"] == r and x["da"] != r):
						o.append([{"campale": "Da %s attacca %s" % [Dati.nome(x["da"]), Dati.nome(x["a"])], "assedio": "Assalto alla Roccaforte", "sortita": "Sortita dalla Roccaforte"}[x["tipo"]], d, a, x])
						visti["attacca"] = true
			elif a["k"] == "compagnia" and r == m.comp["reg"]:
				o.append(["Muovi la Compagnia", d, a, ""])
				visti["compagnia"] = true
	if o.is_empty():
		return
	UI.svuota(b_dec)
	b_dec.add_child(UI.lungo(Dati.nome(r), 350, 26, UI.INCHIOSTRO, true))
	mappa.evid = {r: UI.ORO}
	mappa.ridisegna()
	for x in o:
		var b = UI.bottone(x[0], 20, lato_req)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(350, 42)
		b.icon = UI.dado(lato_req, x[1])
		b.add_theme_constant_override("icon_max_width", 30)
		b.pressed.connect(func():
			coda = [{"ctx": "azione", "t": x[2]["t"]}]
			if x[3] is Dictionary:
				coda.append({"ctx": "attacca", "da": x[3]["da"], "reg": x[3]["a"], "tipo": x[3]["tipo"]})
			elif x[3] != "":
				coda.append({"ctx": "muovi_da", "reg": x[3]})
			_rispondi(_ind_dado(x[1])))
		b_dec.add_child(b)
	var bi = UI.bottone("Tutte le azioni", 20, "neutro")
	bi.pressed.connect(func():
		mappa.evid = {}
		mappa.ridisegna()
		_mostra_decisione())
	b_dec.add_child(bi)


const TIPI := {"citta": "Città", "roccaforte": "Roccaforte", "villaggio": "Villaggio", "fortificazione": "Fortificazione"}


func passa_regione(r: String) -> void:
	if r == "" or foto.is_empty():
		suggerimento.visible = false
		return
	UI.svuota(suggerimento)
	var v = UI.colonna(2)
	suggerimento.add_child(v)
	var d := Dati.reg(r)
	var x: Dictionary = foto["reg"][r]
	var h = UI.riga(8)
	h.add_child(UI.titolo(d["nome"], 25, UI.col_lato(d["lato"]) if d["naz"] != "" else UI.INCHIOSTRO))
	if d["en"] != d["nome"]:
		h.add_child(UI.testo(d["en"], 17, UI.SEPPIA))
	v.add_child(h)
	var s := []
	if TIPI.has(d["ins"]):
		s.append(TIPI[d["ins"]] + (" (%d PV)" % d["pv"] if d["pv"] > 0 else ""))
	if d["naz"] != "":
		s.append(Forza.nome_naz(d["naz"]))
	if x["ctrl"] != d["lato"] and d["ins"] != "":
		s.append("conquistata")
	if x["assedio"] != "":
		s.append("sotto assedio")
	if not s.is_empty():
		v.add_child(UI.testo(", ".join(s), 18, UI.SEPPIA))
	for l in ["pl", "om"]:
		if not Forza.vuota(x[l]):
			var p = UI.lungo(Forza.descrivi(x[l]), 330, 18, UI.VERDE_SCURO if l == "pl" else UI.ROSSO_SCURO, true)
			v.add_child(p)
		if x[l].has("faz"):
			var fs := []
			for z in x[l]["faz"]:
				fs.append("%d %s" % [x[l]["faz"][z], Guerrieri.UNO[z] if x[l]["faz"][z] == 1 else Guerrieri.TANTI[z]])
			v.add_child(UI.lungo("Fazioni: " + ", ".join(fs), 330, 18, UI.VERDE_SCURO if l == "pl" else UI.ROSSO_SCURO, true))
	if "balrog_moria" in x["om"]["pers"]:
		v.add_child(UI.testo("Il Balrog è %s" % ("attivo (Livello 2)" if foto["balrog"] else "inattivo"), 17, UI.ROSSO_SCURO))
	if foto["comp"]["mordor"] < 0:
		if r == foto["comp"]["reg"] and not foto["comp"].get("mare", false):
			v.add_child(UI.lungo("La Compagnia (%d passi da qui, %s)" % [foto["comp"]["passi"], "rivelata" if foto["comp"]["riv"] else "nascosta"], 330, 18, UI.ORO_SCURO, true))
		else:
			v.add_child(UI.testo("Distanza dalla Compagnia: %d" % Dati.dist(foto["comp"]["reg"], r), 17, UI.SEPPIA))
	suggerimento.reset_size()
	suggerimento.visible = true
	suggerimento.position = Vector2(size.x - LP - 14 - maxf(360, suggerimento.get_combined_minimum_size().x), 12)
	(func(): if is_instance_valid(suggerimento): suggerimento.position.x = size.x - LP - 14 - suggerimento.size.x).call_deferred()


# =================================================================== avvisi del motore

func nota(t: String, lato: String) -> void:
	if m.mosse.size() < m.copione.size():
		return
	_riga_log(t, lato)


func _riga_log(t: String, lato: String) -> void:
	var l = UI.lungo(t, 350, 17, {"pl": UI.VERDE_SCURO, "om": UI.ROSSO_SCURO}.get(lato, UI.INCHIOSTRO))
	b_log.add_child(l)
	while b_log.get_child_count() > 4:
		var c := b_log.get_child(0)
		b_log.remove_child(c)
		c.queue_free()


func attendi(s: float) -> void:
	if s * ritmo > 0.0 and is_inside_tree():
		await get_tree().create_timer(s * ritmo).timeout


func pensa(lato: String, req: Dictionary) -> void:
	if m.mosse.size() < m.copione.size():
		return
	if richiesta.is_empty():
		UI.svuota(b_dec)
		b_dec.add_child(UI.lungo("%s: tocca al computer" % ("Popoli Liberi" if lato == "pl" else "Ombra"), 350, 22, UI.col_lato(lato), true))
	if req["ctx"] == "dado":
		await attendi(0.45)
	else:
		await get_tree().process_frame


func annuncia(t: String, dur := 1.0) -> void:
	striscia.text = t
	striscia.modulate.a = 1.0
	var tw := striscia.create_tween()
	tw.tween_interval(maxf(0.3, dur * ritmo))
	tw.tween_property(striscia, "modulate:a", 0.0, 0.5)


func mostra(tipo: String, d: Dictionary) -> void:
	if chiusa:
		return
	if guida_t != null:
		await guida_t.avviso(tipo, d)
	match tipo:
		"inizio", "aggiorna", "passo", "nascosta", "corruzione", "politica", "anello", "mordor", "rivelata":
			scatta()
			if tipo in ["corruzione", "mordor", "rivelata", "passo", "nascosta"] and ritmo > 0:
				var p: Vector2 = mappa2d.pos_compagnia() if tipo in ["mordor", "rivelata"] else mappa2d.tracciato_comp(clampi(m.comp["corr"] if tipo == "corruzione" else m.comp["passi"], 0, 12))
				mappa.lampo(p, Color(1, 0.3, 0.1) if tipo in ["corruzione", "rivelata"] else UI.ORO)
				await attendi(0.45)
			elif tipo == "politica":
				await attendi(0.35)
		"turno":
			scatta()
			annuncia("Turno %d" % d["n"], 1.2)
			await attendi(0.8)
		"fase":
			scatta()
			if d["f"] in ["compagnia", "caccia"]:
				annuncia(FASI[d["f"]], 0.7)
		"tiro":
			scatta()
			for i in int(8 * minf(1.0, ritmo)):
				_aggiorna_dadi(true)
				await attendi(0.07)
			_aggiorna_dadi()
			await attendi(0.5)
		"di_turno":
			_aggiorna_testa()
		"pesca":
			_aggiorna_mano()
			if d["lato"] in umani and d["lato"] == lato_mano:
				await attendi(0.2)
		"carta":
			scatta()
			await _mostra_grande(UI.carta(d["carta"]), 1.0 if d["lato"] in umani else 2.0)
		"recluta":
			scatta(false)
			mappa.lampo(mappa.punto_regione(d["reg"]), UI.col_lato(d["lato"]), 0.6)
			await attendi(0.25)
		"conquista":
			scatta()
			mappa.lampo(mappa.punto_regione(d["reg"]), Color(1, 0.8, 0.2), 1.1, 260.0)
			annuncia("%s è %s" % [Dati.nome(d["reg"]), "conquistata" if d["lato"] != Dati.reg(d["reg"])["lato"] else "riconquistata"], 1.2)
			await attendi(0.7)
		"armata":
			await _sposta(mappa2d.pezzi(d["g"]), [d["da"], d["a"]], d["g"], d["lato"])
		"volo":
			var lv := "om"
			if d["g"].has("faz") and d["g"]["faz"].keys()[0] in Guerrieri.PL:
				lv = "pl"
			await _sposta(mappa2d.pezzi(d["g"]), [d["da"], d["a"]], d["g"], lv, 150.0 if not d["g"].has("faz") or d["g"]["faz"].has("aquile_f") else 40.0)
		"fazione":
			scatta()
			mappa.mostra_regione(d["reg"])
			mappa.lampo(mappa.punto_regione(d["reg"]), UI.ORO, 0.9, 220.0)
			annuncia("%s: %s" % [Dati.nome(d["reg"]), Guerrieri.NOMI[d["faz"]]], 0.9)
			await attendi(0.5)
		"personaggi":
			var g := Forza.nuova()
			g["pers"] = d["pers"].duplicate()
			await _sposta(mappa2d.pezzi(g), [d["da"], d["a"]], g, Dati.pers(d["pers"][0])["lato"])
		"personaggio":
			scatta()
			mappa.lampo(mappa.punto_regione(d["reg"]), UI.ORO, 1.0, 240.0)
			await _mostra_grande(UI.carta("gandalf_narya" if d["pers"] == "gandalf" and m.narya else d["pers"]), 1.8)
		"perdita":
			scatta()
			annuncia("%s è perduto" % Dati.pers(d["pers"])["nome"], 1.4)
			await _mostra_grande(UI.carta(d["pers"]), 1.4)
		"compagnia":
			await _muovi_compagnia(d)
		"tiro_caccia":
			await _mostra_tiro_caccia(d)
		"tessera":
			scatta()
			await _mostra_tessera([d["t"]])
		"tessere":
			await _mostra_tessera(d["tt"])
		"tiri_carta":
			await _mostra_tiri(d.get("titolo", ""), d["tiri"], d["sg"], d["lato"], d["colpi"])
		"battaglia":
			ultimi_tiri = {}
			scatta(false)
			mappa.mostra_regione(m.batt["a"])
			mappa.evid = {m.batt["a"]: Color(1, 0.35, 0.2), m.batt["da"]: Color(1, 0.6, 0.2)}
			_battaglia({"pl": "", "om": ""})
			await attendi(1.0)
		"carte_battaglia":
			ultimi_tiri = {}
			_battaglia(d)
			await attendi(1.5)
		"tiri":
			ultimi_tiri = d["T"]
			_battaglia(_cb)
			await attendi(1.8)
		"tiri_extra":
			await _mostra_tiri("Attacco aggiuntivo", d["tiri"], d["sg"], d["lato"], d["colpi"])
		"colpo":
			scatta(false)
			if not m.batt.is_empty():
				_battaglia(_cb)
			mappa.lampo(mappa.punto_regione(d["reg"]), Color(1, 0.25, 0.1), 0.5)
			await attendi(0.35)
		"fine_battaglia":
			b_batt.visible = false
			mappa.evid = {}
			scatta()
		"fine":
			scatta()
			_fine(d)


func _sposta(pz: Array, rr: Array, g: Dictionary, lato: String, alto := 40.0) -> void:
	if ritmo <= 0.0 or pz.is_empty():
		scatta(false)
		return
	# le pedine lasciano la regione di partenza, volano, poi compaiono in quella d'arrivo
	scatta(false)
	Forza.togli(foto["reg"][rr[-1]][lato], g)
	if g.has("faz"):
		for z in g["faz"]:
			var fd: Dictionary = foto["reg"][rr[-1]][lato].get("faz", {})
			fd[z] = maxi(0, fd.get(z, 0) - g["faz"][z])
	_pulisci(foto["reg"][rr[-1]][lato])
	mappa.mostra_regione(rr[-1])
	mappa.ridisegna()
	var n := clampi(Dati.dist(rr[0], rr[-1]), 1, 9)
	await mappa.vola(pz, rr.map(func(r): return mappa.punto_regione(r)), clampf(0.55 + 0.12 * n, 0.5, 1.5) * ritmo, {"alto": alto, "g": g})
	if not chiusa:
		scatta(false)


func _pulisci(f: Dictionary) -> void:
	for n in f["u"].keys():
		if f["u"][n][0] <= 0 and f["u"][n][1] <= 0:
			f["u"].erase(n)
	f["nz"] = maxi(0, f["nz"])


func _muovi_compagnia(d: Dictionary) -> void:
	var via: Array = d["via"]
	if via.size() > 1 and ritmo > 0:
		var g := Forza.nuova()
		mappa.mostra_regione(via[-1])
		await mappa.vola([["compagnia", 1, Color(0.95, 0.78, 0.2)]], via.map(func(r): return mappa.punto_regione(r)), (0.4 + 0.35 * via.size()) * ritmo, {"alto": 10.0, "g": g, "comp": true})
	scatta()
	if d["riv"]:
		annuncia("La Compagnia è rivelata!", 1.2)
		mappa.lampo(mappa.punto_regione("mare" if m.comp["mare"] else m.comp["reg"]), Color(1, 0.2, 0.05), 1.0, 260.0)
		await attendi(0.7)


var _grande: Control


func _riquadro_centrale(c: Control, durata: float) -> void:
	if ritmo <= 0.0:
		return
	if _grande != null and is_instance_valid(_grande):
		_grande.queue_free()
	var cc := CenterContainer.new()
	cc.position = Vector2(0, 40)
	cc.size = Vector2(size.x - LP, size.y - alt_carta() - 40)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	add_child(cc)
	_grande = cc
	cc.pivot_offset = cc.size / 2.0
	cc.scale = Vector2(0.7, 0.7)
	cc.modulate.a = 0.0
	var t := cc.create_tween().set_parallel()
	t.tween_property(cc, "scale", Vector2.ONE, 0.18 * ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(cc, "modulate:a", 1.0, 0.12)
	await attendi(durata)
	if is_instance_valid(cc):
		var t2 := cc.create_tween()
		t2.tween_property(cc, "modulate:a", 0.0, 0.2)
		t2.tween_callback(cc.queue_free)


func _mostra_grande(t: Texture2D, durata: float) -> void:
	var h := minf(660.0, size.y - alt_carta() - 60)
	await _riquadro_centrale(UI.immagine(t, h * 0.537, h), durata)


func _mostra_tiro_caccia(d: Dictionary) -> void:
	var p = UI.pannello("om", 50)
	var v = UI.colonna(8)
	p.add_child(v)
	v.add_child(UI.titolo("La Caccia all'Anello", 34))
	var h = UI.riga(8)
	v.add_child(h)
	for x in d["tiri"]:
		h.add_child(Dado6.nuovo(x, 64, "om", x != 1 and x + d["mod"] >= 6))
	if not d["ritiri"].is_empty():
		h.add_child(UI.testo("ritiri", 20))
		for x in d["ritiri"]:
			h.add_child(Dado6.nuovo(x, 52, "om", x != 1 and x + d["mod"] >= 6))
	v.add_child(UI.lungo("Serve 6%s. %s" % [" (+%d ai dadi)" % d["mod"] if d["mod"] > 0 else "", "Nessun successo: la Compagnia passa inosservata." if d["succ"] == 0 else ("Un successo" if d["succ"] == 1 else "%d successi" % d["succ"]) + ": si pesca una tessera."], 440, 22))
	await _riquadro_centrale(p, 1.7)


func _mostra_tessera(tt: Array) -> void:
	var h = UI.riga(14)
	for t in tt:
		h.add_child(UI.immagine(UI.segno("t_" + t), 220 if tt.size() == 1 else 130, 220 if tt.size() == 1 else 130))
	await _riquadro_centrale(h, 1.4)


func _mostra_tiri(tit: String, tiri: Array, sg: int, lato: String, colpi: int) -> void:
	var p = UI.pannello(lato, 50)
	var v = UI.colonna(8)
	p.add_child(v)
	v.add_child(UI.titolo(tit, 30))
	var h = UI.riga(8)
	v.add_child(h)
	for x in tiri:
		h.add_child(Dado6.nuovo(x, 60, lato, x == 6 or (x != 1 and x >= sg)))
	v.add_child(UI.testo("Colpi: %d" % colpi, 22, UI.INCHIOSTRO, true))
	await _riquadro_centrale(p, 1.5)


# =================================================================== battaglia

var _cb := {"pl": "", "om": ""}


func _battaglia(cb: Dictionary) -> void:
	if m.batt.is_empty():
		return
	_cb = cb.duplicate()
	b_batt.visible = true
	UI.svuota(batt_v)
	var b: Dictionary = m.batt
	var nm: String = {"campale": "Battaglia: %s attacca %s" % [Dati.nome(b["da"]), Dati.nome(b["a"])], "assedio": "Assalto a %s" % Dati.nome(b["a"]), "sortita": "Sortita da %s" % Dati.nome(b["a"])}[b["tipo"]]
	var t = UI.titolo("%s%s" % [nm, ", round %d" % b["round"] if b["round"] > 0 else ""], 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	batt_v.add_child(t)
	var h = UI.riga(18)
	batt_v.add_child(h)
	for l in [b["att"], Dati.altro(b["att"])]:
		var p = UI.scatola(Color(0.62, 0.71, 0.73) if l == "pl" else Color(0.76, 0.54, 0.40), UI.col_lato(l), 8)
		p.custom_minimum_size = Vector2(456, 0)
		h.add_child(p)
		var v = UI.colonna(5)
		p.add_child(v)
		var f: Dictionary = b["fa"] if l == b["att"] else b["fd"]
		v.add_child(UI.titolo("%s (%s)" % ["Popoli Liberi" if l == "pl" else "Ombra", "attacca" if l == b["att"] else "difende"], 21))
		var fl := HFlowContainer.new()
		fl.custom_minimum_size = Vector2(430, 74)
		fl.add_theme_constant_override("h_separation", 10)
		v.add_child(fl)
		for x in mappa2d.pezzi(f):
			var hh = UI.riga(1)
			hh.add_child(UI.immagine(UI.pedina(x[0]), 60, 66))
			if x[1] > 1 or not Dati._pers.has(x[0]):
				hh.add_child(UI.testo("x%d" % x[1], 21, UI.INCHIOSTRO, true))
			fl.add_child(hh)
		if ultimi_tiri.has(l):
			var T: Dictionary = ultimi_tiri[l]
			for k in [["c", "mc", "Combattimento"], ["r", "mr", "Comando"]]:
				if T[k[0]].is_empty():
					continue
				var hd = UI.riga(5)
				var le = UI.testo(k[2], 18)
				le.custom_minimum_size.x = 122
				hd.add_child(le)
				for x in T[k[0]]:
					hd.add_child(Dado6.nuovo(x, 40, l, x == 6 or (x != 1 and x + T[k[1]] >= T["sg"])))
				if T[k[1]] > 0:
					hd.add_child(UI.testo("+%d" % T[k[1]], 20, UI.INCHIOSTRO, true))
				v.add_child(hd)
			v.add_child(UI.testo("Serve %d: colpi %d" % [T["sg"], T["colpi"] + T["colpi_r"] + T["conv"]], 20, UI.INCHIOSTRO, true))
		if cb.get(l, "") != "":
			var hc = UI.riga(8)
			var c: String = cb[l]
			var im := _carta_bottone(c, 60, 112)
			hc.add_child(im)
			var e := Dati.combat(Dati.carta(c)["cb"])
			hc.add_child(UI.ricco("[b]%s[/b] (iniziativa %d)\n%s" % [e["nome"], e["ini"], e["testo"]], 350, 17))
			v.add_child(hc)
	b_batt.reset_size()
	b_batt.position = Vector2(maxf(10, (size.x - LP - 1000) / 2.0), 62)


# =================================================================== salvataggi

static func salvataggio() -> Dictionary:
	if not FileAccess.file_exists(SALVA):
		return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(SALVA))
	return j if j is Dictionary and j.has("seme") else {}


func _dati_salvataggio() -> Dictionary:
	return {"seme": m.seme, "mosse": m.mosse, "pl": cfg.get("pl", "ia"), "om": cfg.get("om", "ia"), "livello": cfg.get("livello", 2), "turno": m.turno, "codice_rete": codice_rete, "opz": cfg.get("opz", {})}


func _salva_locale() -> void:
	if sessione != null or cfg.get("tutorial", false):
		return
	var f := FileAccess.open(SALVA, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_dati_salvataggio()))
		f.close()
	n_salva += 1
	if codice_rete != "" and n_salva % 12 == 0:
		_salva_rete()


func _salva_rete() -> bool:
	var rete: Net = main.dai_rete()
	var c = await rete.salva_partita(codice_rete, _dati_salvataggio())
	if c == "":
		return false
	codice_rete = c
	return true


# =================================================================== finestre

func _menu_partita() -> void:
	var f = UI.finestra(self, "neutro", 620)
	var v: VBoxContainer = f[1]
	v.add_child(UI.titolo("La partita", 38))
	var sv = UI.lungo("Il gioco si salva da solo su questo dispositivo a ogni decisione." if sessione == null else "Partita online, stanza %s: puoi uscire e rientrare con lo stesso codice." % sessione.codice, 540, 20)
	v.add_child(sv)
	if sessione == null and not cfg.get("tutorial", false):
		var bs = UI.bottone("Salva online e dammi il codice" if codice_rete == "" else "Aggiorna il salvataggio online %s" % codice_rete, 22)
		bs.pressed.connect(func():
			bs.disabled = true
			sv.text = "Salvo online…"
			if await _salva_rete():
				sv.text = "Partita salvata online. Codice: %s\nDal menu iniziale, su qualsiasi dispositivo, scrivi il codice in «Riprendi con un codice»." % codice_rete
				bs.text = "Aggiorna il salvataggio online %s" % codice_rete
				_salva_locale()
			else:
				sv.text = "Non riesco a salvare online: %s" % main.dai_rete().last_error
			bs.disabled = false)
		v.add_child(bs)
	var hr = UI.riga(8)
	v.add_child(hr)
	hr.add_child(UI.testo("Velocità del computer:", 20))
	for x in [["Lenta", 1.7], ["Normale", 1.0], ["Veloce", 0.45], ["Subito", 0.0]]:
		var b = UI.bottone(x[0], 18, "pl" if is_equal_approx(ritmo, x[1]) else "neutro")
		b.pressed.connect(func():
			ritmo = x[1]
			f[0].queue_free())
		hr.add_child(b)
	var h = UI.riga(12)
	v.add_child(h)
	var b1 = UI.bottone("Torna alla partita", 24)
	b1.pressed.connect(func(): f[0].queue_free())
	h.add_child(b1)
	var b2 = UI.bottone("Esci al menu", 24, "om")
	b2.pressed.connect(func(): main.menu())
	h.add_child(b2)


func _apri_guida() -> void:
	var g = preload("res://scripts/ui/guida.gd").new()
	g.main = main
	g.finestra = true
	add_child(g)


func _diario() -> void:
	var f = UI.finestra(self, "neutro", 980)
	var v: VBoxContainer = f[1]
	v.add_child(UI.titolo("Diario della partita", 36))
	var tn := [maxi(1, m.turno)]
	var corpo = UI.colonna(1)
	corpo.custom_minimum_size = Vector2(900, minf(700, size.y - 330))
	corpo.clip_contents = true
	var h = UI.riga(10)
	var et = UI.titolo("", 26)
	var pag := [0]
	var riempi := func():
		UI.svuota(corpo)
		et.text = "Turno %d" % tn[0]
		var rr := m.diario.filter(func(x): return x["n"] == tn[0])
		var per := int((corpo.custom_minimum_size.y) / 29.0) * 2
		pag[0] = clampi(pag[0], 0, maxi(0, ceili(rr.size() / float(per)) - 1))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 24)
		corpo.add_child(g)
		@warning_ignore("integer_division")
		var meta: int = per / 2
		var pp: Array = rr.slice(pag[0] * per, pag[0] * per + per)
		for i in mini(meta, pp.size()):
			for k in [i, i + meta]:
				var l = UI.testo(pp[k]["t"] if k < pp.size() else "", 17, {"pl": UI.VERDE_SCURO, "om": UI.ROSSO_SCURO}.get(pp[k]["l"] if k < pp.size() else "", UI.INCHIOSTRO))
				l.clip_text = true
				l.custom_minimum_size.x = 438
				l.tooltip_text = l.text
				l.mouse_filter = Control.MOUSE_FILTER_PASS
				g.add_child(l)
		et.text += "" if rr.size() <= per else " (pagina %d di %d)" % [pag[0] + 1, ceili(rr.size() / float(per))]
	var bp = UI.bottone("Turno prima", 20, "neutro")
	bp.pressed.connect(func():
		tn[0] = maxi(1, tn[0] - 1)
		pag[0] = 0
		riempi.call())
	var bd = UI.bottone("Turno dopo", 20, "neutro")
	bd.pressed.connect(func():
		tn[0] = mini(m.turno, tn[0] + 1)
		pag[0] = 0
		riempi.call())
	var ba = UI.bottone("Altra pagina", 20, "neutro")
	ba.pressed.connect(func():
		var o: int = pag[0]
		pag[0] += 1
		riempi.call()
		if pag[0] == o:
			pag[0] = 0
			riempi.call())
	for x in [bp, et, bd, ba]:
		h.add_child(x)
	h.add_child(UI.molla())
	var bc = UI.bottone("Chiudi", 20)
	bc.pressed.connect(func(): f[0].queue_free())
	h.add_child(bc)
	v.add_child(h)
	v.add_child(corpo)
	riempi.call()


# =================================================================== fine e replay

func _fine(d: Dictionary) -> void:
	if sessione != null:
		sessione.chiudi()
	if FileAccess.file_exists(SALVA) and sessione == null and not cfg.get("tutorial", false):
		DirAccess.remove_absolute(SALVA)
	_finestra_fine(d)


func _finestra_fine(d: Dictionary) -> void:
	var f = UI.finestra(self, d["lato"], 860)
	var v: VBoxContainer = f[1]
	v.add_child(UI.titolo("Vincono i Popoli Liberi" if d["lato"] == "pl" else "Vince l'Ombra", 50))
	v.add_child(UI.lungo(d["motivo"], 740, 26))
	v.add_child(UI.lungo("Turni: %d. Punti Vittoria dell'Ombra: %d su 10. Punti dei Popoli Liberi: %d su 4. Corruzione: %d su 12.%s" % [m.turno, m.punti("om"), m.punti("pl"), m.comp["corr"], " La Compagnia era a Mordor, passo %d." % m.comp["mordor"] if m.in_mordor() else ""], 740, 21))
	var h = UI.riga(12)
	v.add_child(h)
	var b = UI.bottone("Rivedi la partita", 24, d["lato"])
	b.pressed.connect(func():
		f[0].queue_free()
		await _replay()
		if not chiusa:
			_finestra_fine(d))
	h.add_child(b)
	var b1 = UI.bottone("Guarda la mappa", 24, "neutro")
	b1.pressed.connect(func(): f[0].queue_free())
	h.add_child(b1)
	var b2 = UI.bottone("Torna al menu", 24, "neutro")
	b2.pressed.connect(func(): main.menu())
	h.add_child(b2)


var _ferma_replay := false


## Il replay ripercorre tutta la partita senza pause: le Armate continuano a muoversi mentre si combatte.
func _replay() -> void:
	_ferma_replay = false
	var ev := []
	var mm := Motore.new()
	mm.prepara(m.seme, m.opz)
	mm.copione = m.mosse.duplicate()
	mm.controllori = {"pl": IA.new(), "om": IA.new()}
	mm.osserva = func(tipo: String, d: Dictionary):
		if tipo in ["armata", "volo", "personaggi", "compagnia", "conquista", "recluta", "fazione", "colpo", "turno", "mordor", "corruzione", "personaggio", "fine", "battaglia"]:
			var fo := foto_di(mm)
			if not mm.batt.is_empty() and not Forza.vuota(mm.batt["fa"]):
				Forza.unisci(fo["reg"][mm.batt["da"]][mm.batt["att"]], mm.batt["fa"])
			ev.append([tipo, d.duplicate(true), var_to_bytes(fo).compress(FileAccess.COMPRESSION_ZSTD), mm.batt.get("a", "")])
	await mm.gioca()
	mappa.intera()
	var b = UI.bottone("Ferma il replay", 24, "om")
	b.position = Vector2(size.x / 2.0 - LP / 2.0 - 90, size.y - alt_carta() - 70)
	b.pressed.connect(func(): _ferma_replay = true)
	add_child(b)
	var nmax: int = var_to_bytes(foto).size() * 4 + 200000
	var passo := clampf(75.0 / maxf(1, ev.size()), 0.05, 0.22)
	for e in ev:
		if _ferma_replay or chiusa:
			break
		var d: Dictionary = e[1]
		foto = bytes_to_var(e[2].decompress(nmax, FileAccess.COMPRESSION_ZSTD))
		var dur := passo * 5.0
		match e[0]:
			"armata", "volo", "personaggi":
				var g: Dictionary = d.get("g", {})
				if g.is_empty():
					g = Forza.nuova()
					g["pers"] = d["pers"]
				mappa.vola(mappa2d.pezzi(g), [mappa.punto_regione(d["da"]), mappa.punto_regione(d["a"])], dur, {"alto": 150.0 if e[0] == "volo" else 40.0, "g": g})
			"compagnia":
				if d["via"].size() > 1:
					mappa.vola([["compagnia", 1, Color(0.95, 0.78, 0.2)]], d["via"].map(func(r): return mappa.punto_regione(r)), dur, {"alto": 10.0, "comp": true, "g": Forza.nuova()})
			"conquista":
				mappa.lampo(mappa.punto_regione(d["reg"]), Color(1, 0.8, 0.2), 0.9, 260.0)
			"recluta", "personaggio", "fazione":
				mappa.lampo(mappa.punto_regione(d["reg"]), UI.ORO, 0.5, 120.0)
			"colpo", "battaglia":
				var r: String = d.get("reg", e[3])
				if r != "":
					mappa.lampo(mappa.punto_regione(r), Color(1, 0.25, 0.1), 0.5)
			"turno":
				striscia.text = "Turno %d" % d["n"]
				striscia.modulate.a = 1.0
		mappa2d.foto = foto
		mappa.foto = foto
		mappa.ridisegna()
		_aggiorna_testa()
		await get_tree().create_timer(passo).timeout
	if chiusa:
		return
	striscia.text = ""
	b.queue_free()
	await get_tree().create_timer(0.8).timeout
	scatta()


# =================================================================== online

func rete_stato(t: String) -> void:
	avviso_rete.text = t
	var tw := avviso_rete.create_tween()
	avviso_rete.modulate.a = 1.0
	tw.tween_interval(6.0)
	tw.tween_property(avviso_rete, "modulate:a", 0.0, 1.0)


func rete_attesa(lato: String) -> void:
	if richiesta.is_empty():
		UI.svuota(b_dec)
		if lato != "":
			b_dec.add_child(UI.lungo("Aspetto %s…" % cfg.get("nome_" + lato, "l'altro giocatore"), 350, 22, UI.col_lato(lato), true))
