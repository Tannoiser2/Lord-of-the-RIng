extends Control
## Menu iniziale: chi gioca ogni parte, livello del computer, vista, partita salvata, codice, online, tutorial.

var main
var chi := {"pl": "persona", "om": "ia"}
var livello := 2
var ritmo := 1.0
var vista3d := false
var espansioni := {"lome": false, "wome": false}
var _box: Dictionary = {}
var _msg: Label
var _velo: Control
var _stato: Label
var _nome: LineEdit
var _cod: LineEdit
var _avvia_b: Button
var _parte := "pl"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var st: Dictionary = main.scelte
	chi = st.get("chi", chi)
	livello = st.get("livello", 2)
	ritmo = st.get("ritmo", 1.0)
	vista3d = st.get("vista3d", false)
	espansioni = st.get("esp", espansioni)
	_costruisci()
	if not main.stanza.is_empty():
		_online.call_deferred()


func _ricorda() -> void:
	main.scelte = {"chi": chi, "livello": livello, "ritmo": ritmo, "vista3d": vista3d, "esp": espansioni}


func _costruisci() -> void:
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 36)
	add_child(mc)
	var v := UI.colonna(10)
	mc.add_child(v)
	var lg := UI.logo("La Guerra dell'Anello", 104)
	lg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lg)
	var st := UI.testo("dal gioco da tavolo di Roberto Di Meglio, Marco Maggi e Francesco Nepitello, seconda edizione", 22, UI.CREMA)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	st.add_theme_constant_override("outline_size", 6)
	v.add_child(st)
	v.add_child(UI.molla())
	var h := UI.riga(26)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for l in ["pl", "om"]:
		h.add_child(_riquadro(l))
	v.add_child(UI.molla())
	var p := UI.pannello("neutro", 30)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(p)
	var pv := UI.colonna(12)
	p.add_child(pv)
	var o := UI.riga(14)
	pv.add_child(o)
	o.add_child(UI.testo("Computer:", 21, UI.INCHIOSTRO, true))
	o.add_child(_scelta([["Facile", 1], ["Esperto", 2]], livello, func(x): livello = x))
	o.add_child(UI.testo("Velocità:", 21, UI.INCHIOSTRO, true))
	o.add_child(_scelta([["Lenta", 1.7], ["Normale", 1.0], ["Veloce", 0.45], ["Subito", 0.0]], ritmo, func(x): ritmo = x))
	o.add_child(UI.testo("Tavolo:", 21, UI.INCHIOSTRO, true))
	o.add_child(_scelta([["2D", false], ["3D con miniature", true]], vista3d, func(x): vista3d = x))
	var e := UI.riga(14)
	pv.add_child(e)
	e.add_child(UI.testo("Espansioni:", 21, UI.INCHIOSTRO, true))
	for x in [["lome", "I Signori della Terra di Mezzo", "Elrond, Galadriel, Sméagol, il Balrog, Gothmog, dadi speciali e 13 carte"], ["wome", "I Guerrieri della Terra di Mezzo", "Sei Fazioni (Ent, Aquile, Morti, Corsari, Dunlandiani, Ragni), un terzo mazzo e i dadi Fazione"]]:
		var bx := UI.bottone("", 20, "neutro")
		bx.tooltip_text = x[2]
		var dip := func():
			bx.text = "%s: %s" % [x[1], "sì" if espansioni[x[0]] else "no"]
			UI.tingi(bx, UI.VERDE if espansioni[x[0]] else UI.SEPPIA, UI.VERDE_SCURO)
		bx.pressed.connect(func():
			espansioni[x[0]] = not espansioni[x[0]]
			dip.call())
		dip.call()
		e.add_child(bx)
	var b := UI.riga(12)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(b)
	var bi := UI.bottone("Nuova partita", 32, "om")
	bi.pressed.connect(_inizia)
	b.add_child(bi)
	var sv := preload("res://scripts/ui/partita.gd").salvataggio()
	if not sv.is_empty():
		var bc := UI.bottone("Continua (turno %d)" % int(sv.get("turno", 1)), 26)
		bc.pressed.connect(func(): _riprendi(sv))
		b.add_child(bc)
	for x in [["Tutorial", _tutorial], ["Regole e strategie", func(): main.guida()], ["Gioca online", _online], ["Riprendi con un codice", _codice]]:
		var bb := UI.bottone(x[0], 26)
		bb.pressed.connect(func():
			_ricorda()
			x[1].call())
		b.add_child(bb)
	_msg = UI.testo("", 20, UI.ROSSO_SCURO)
	_aggiorna()


func _scelta(voci: Array, ora, f: Callable) -> HBoxContainer:
	var h := UI.riga(4)
	var bb := []
	for x in voci:
		var b := UI.bottone(x[0], 20, "pl" if x[1] == ora else "neutro")
		bb.append([b, x[1]])
		b.pressed.connect(func():
			f.call(x[1])
			for y in bb:
				var s: bool = y[1] == x[1]
				UI.tingi(y[0], UI.VERDE if s else UI.SEPPIA, UI.VERDE_SCURO))
		h.add_child(b)
	return h


func _riquadro(l: String) -> Control:
	var p := UI.pannello(l, 52)
	p.custom_minimum_size = Vector2(720, 400)
	var v := UI.colonna(10)
	p.add_child(v)
	v.add_child(UI.titolo("I Popoli Liberi" if l == "pl" else "Le forze dell'Ombra", 40))
	v.add_child(UI.lungo("Pochi e divisi, devono guadagnare tempo: portano l'Unico Anello alla Voragine del Fato passo dopo passo, svegliano le Nazioni e difendono le Roccaforti." if l == "pl" else "Armate senza fine e i Nazgûl in cielo: conquistano la Terra di Mezzo (10 punti) oppure danno la Caccia alla Compagnia finché i Portatori non cedono all'Anello.", 600, 21))
	var fig := UI.riga(6)
	fig.alignment = BoxContainer.ALIGNMENT_CENTER
	for x in (["gandalf", "grampasso", "compagnia", "legolas", "gimli", "boromir"] if l == "pl" else ["saruman", "re_stregone", "nazgul", "bocca", "sauron_e", "sudest_e"]):
		fig.add_child(UI.immagine(UI.pedina(x), 94, 118))
	v.add_child(fig)
	var h := UI.riga(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	_box[l] = []
	for x in [["Persona", "persona"], ["Computer", "ia"]]:
		var b := UI.bottone(x[0], 25)
		b.custom_minimum_size.x = 180
		b.pressed.connect(func():
			chi[l] = x[1]
			_aggiorna())
		h.add_child(b)
		_box[l].append([b, x[1]])
	return p


func _aggiorna() -> void:
	for l in _box:
		for x in _box[l]:
			var s: bool = chi[l] == x[1]
			UI.tingi(x[0], UI.col_lato(l) if s else Color(0.5, 0.47, 0.42), UI.SEPPIA)


func _cfg() -> Dictionary:
	return {"pl": chi["pl"], "om": chi["om"], "livello": livello, "ritmo": ritmo, "vista3d": vista3d, "opz": espansioni.duplicate()}


func _inizia() -> void:
	_ricorda()
	main.gioca(_cfg())


func _riprendi(sv: Dictionary) -> void:
	_ricorda()
	var c := _cfg()
	for k in ["pl", "om", "opz", "codice_rete"]:
		if sv.has(k):
			c[k] = sv[k]
	c["livello"] = int(sv.get("livello", livello))
	c["seme"] = int(sv["seme"])
	c["mosse"] = sv["mosse"].map(func(x): return int(x))
	main.gioca(c)


func _tutorial() -> void:
	main.gioca({"pl": "persona", "om": "ia", "livello": 1, "ritmo": 1.0, "vista3d": false, "tutorial": true, "seme": 77, "opz": espansioni.duplicate()})


func _codice() -> void:
	var f := UI.finestra(self, "neutro", 640)
	var v: VBoxContainer = f[1]
	v.add_child(UI.titolo("Riprendi con un codice", 36))
	v.add_child(UI.lungo("Scrivi il codice di sei lettere che hai avuto salvando online: la partita riprende da dove l'avevi lasciata, su qualsiasi dispositivo.", 560, 20))
	var e := LineEdit.new()
	e.placeholder_text = "Codice di sei lettere"
	e.max_length = 6
	e.add_theme_font_size_override("font_size", 28)
	v.add_child(e)
	var s := UI.lungo("", 560, 20, UI.ROSSO_SCURO)
	var h := UI.riga(10)
	v.add_child(h)
	v.add_child(s)
	var b := UI.bottone("Riprendi", 24)
	b.pressed.connect(func():
		var c := e.text.strip_edges().to_upper()
		if c.length() != 6:
			s.text = "Il codice ha sei lettere."
			return
		s.text = "Cerco la partita…"
		var d: Dictionary = await main.dai_rete().leggi_partita(c)
		if d.is_empty():
			s.text = "Non trovo la partita %s. %s" % [c, main.dai_rete().last_error]
			return
		d["codice_rete"] = c
		_riprendi(d))
	h.add_child(b)
	var bc := UI.bottone("Chiudi", 24, "neutro")
	bc.pressed.connect(func(): f[0].queue_free())
	h.add_child(bc)


# =================================================================== online

func _online() -> void:
	if _velo != null and is_instance_valid(_velo):
		_velo.queue_free()
	var f := UI.finestra(self, "neutro", 820)
	_velo = f[0]
	var v: VBoxContainer = f[1]
	v.add_child(UI.titolo("Gioca online", 40))
	v.add_child(UI.lungo("Chi crea la stanza sceglie la propria parte e dà all'altro il codice di quattro lettere. Se uno dei due si allontana, il computer gioca al suo posto finché non rientra con lo stesso codice.", 740, 20))
	var rete: Net = main.dai_rete()
	var ses := rete.load_session()
	var hn := UI.riga(10)
	v.add_child(hn)
	hn.add_child(UI.testo("Il tuo nome:", 22, UI.INCHIOSTRO, true))
	_nome = LineEdit.new()
	_nome.placeholder_text = "Il tuo nome"
	_nome.max_length = 20
	_nome.custom_minimum_size.x = 300
	_nome.text = String(ses.get("name", ""))
	hn.add_child(_nome)
	var hp := UI.riga(10)
	v.add_child(hp)
	hp.add_child(UI.testo("Creo la stanza e guido:", 22, UI.INCHIOSTRO, true))
	hp.add_child(_scelta([["i Popoli Liberi", "pl"], ["l'Ombra", "om"]], _parte, func(x): _parte = x))
	var bc := UI.bottone("Crea la stanza", 24, "om")
	bc.pressed.connect(_crea)
	hp.add_child(bc)
	var he := UI.riga(10)
	v.add_child(he)
	he.add_child(UI.testo("Ho già un codice:", 22, UI.INCHIOSTRO, true))
	_cod = LineEdit.new()
	_cod.placeholder_text = "Codice"
	_cod.max_length = 4
	_cod.custom_minimum_size.x = 140
	he.add_child(_cod)
	var be := UI.bottone("Entra", 24)
	be.pressed.connect(_entra)
	he.add_child(be)
	_stato = UI.lungo("", 740, 22, UI.ROSSO_SCURO, true)
	_stato.custom_minimum_size.y = 90
	v.add_child(_stato)
	var hb := UI.riga(10)
	v.add_child(hb)
	_avvia_b = UI.bottone("Inizia la partita", 26, "om")
	_avvia_b.visible = false
	_avvia_b.pressed.connect(_avvia_host)
	hb.add_child(_avvia_b)
	var bx := UI.bottone("Chiudi", 24, "neutro")
	bx.pressed.connect(func():
		main.stanza = {}
		_velo.queue_free()
		_velo = null)
	hb.add_child(bx)
	if not main.stanza.is_empty():
		_cod.text = main.stanza["codice"]
		_attesa(main.stanza["codice"])
	elif String(ses.get("room", "")) != "":
		_cod.text = ses["room"]
		_di("Eri nella stanza %s: premi Entra per rientrare." % ses["room"])


func _di(t: String) -> void:
	if _velo != null and is_instance_valid(_stato):
		_stato.text = t


func _crea() -> void:
	var nm := _nome.text.strip_edges()
	if nm == "":
		_di("Scrivi il tuo nome.")
		return
	_ricorda()
	_di("Creo la stanza…")
	var rete: Net = main.dai_rete()
	var posti := [0, 1] if _parte == "pl" else [1, 0]
	var c := await rete.create_room(nm, posti)
	if c == "":
		_di("Non riesco a creare la stanza. %s" % rete.last_error)
		return
	main.stanza = {"ruolo": "host", "codice": c, "posto": posti[0]}
	rete.remember_room(c, posti[0])
	rete._save({"name": nm})
	_cod.text = c
	_attesa(c)


func _entra() -> void:
	var c := _cod.text.strip_edges().to_upper()
	var nm := _nome.text.strip_edges()
	if c.length() != 4 or nm == "":
		_di("Scrivi il tuo nome e il codice di quattro lettere.")
		return
	var rete: Net = main.dai_rete()
	_di("Entro nella stanza %s…" % c)
	var p := await rete.join_room(c, nm)
	if p < 0:
		_di("La stanza %s non esiste, è piena o la partita è già iniziata. %s" % [c, rete.last_error])
		return
	var st: Dictionary = rete.last_room
	main.stanza = {"ruolo": "host" if st.get("host", "") == rete.uid else "ospite", "codice": c, "posto": p}
	rete.remember_room(c, p)
	rete._save({"name": nm})
	if st.get("status", "") == "playing" and st.has("game"):
		_avvia(st["game"], true)
		return
	_attesa(c)


func _attesa(c: String) -> void:
	var rete: Net = main.dai_rete()
	while is_inside_tree() and main.stanza.get("codice", "") == c:
		var st := await rete.room(c)
		if not is_inside_tree() or main.stanza.get("codice", "") != c:
			return
		var ss := Net._as_dict(st.get("seats", {}))
		var nomi := []
		for k in ss:
			nomi.append("%s (%s)" % [ss[k].get("name", "?"), "Popoli Liberi" if k == "0" else "Ombra"])
		if main.stanza["ruolo"] == "host":
			_di("Stanza %s: dai questo codice all'altro giocatore.\nPresenti: %s." % [c, ", ".join(nomi)])
			if is_instance_valid(_avvia_b):
				_avvia_b.visible = ss.size() > 1
		else:
			if st.get("status", "") == "playing" and st.has("game"):
				_avvia(st["game"], false)
				return
			_di("Sei nella stanza %s. Presenti: %s.\nAspetta che l'altro giocatore inizi la partita." % [c, ", ".join(nomi)])
		await get_tree().create_timer(2.0).timeout


func _avvia_host() -> void:
	var c: String = main.stanza["codice"]
	var rete: Net = main.dai_rete()
	var st := await rete.room(c)
	var ss := Net._as_dict(st.get("seats", {}))
	var g := {"cfg": var_to_str({"seme": 1 + randi() % 2000000000, "nome_pl": str(ss.get("0", {}).get("name", "")), "nome_om": str(ss.get("1", {}).get("name", "")), "opz": espansioni.duplicate()})}
	if not await rete.start_room(c, g):
		_di("Non riesco ad avviare la partita. %s" % rete.last_error)
		return
	_avvia(g, false)


func _avvia(g: Dictionary, rientro: bool) -> void:
	var rete: Net = main.dai_rete()
	var s: Dictionary = main.stanza
	var arr := []
	if rientro:
		arr = await rete.get_acts(s["codice"])
		await rete.set_away(s["codice"], int(s["posto"]), false)
	var c = str_to_var(str(g.get("cfg", "")))
	if not (c is Dictionary):
		_di("La configurazione della partita non è valida.")
		return
	var mio := "pl" if int(s["posto"]) == 0 else "om"
	var ses := SessioneOnline.new()
	ses.prepara(rete, s["codice"], mio, s["ruolo"], arr)
	c["pl"] = "persona" if mio == "pl" else "rete"
	c["om"] = "persona" if mio == "om" else "rete"
	c["online"] = ses
	c["ritmo"] = ritmo
	c["vista3d"] = vista3d
	c["mosse"] = arr.map(func(x): return int(x.get("v", 0)))
	ses.n = arr.size()
	main.stanza = {}
	main.gioca(c)
