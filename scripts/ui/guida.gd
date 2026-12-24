extends Control
## Regolamento e strategie: indice a sinistra, pagine a due colonne (senza barre di scorrimento).

var main
var finestra := false
var sezione := 0
var pagina := 0
var _sez: Array = []
var _bott: Array = []
var _col: Array = []
var _tit: Label
var _num: Label
var _misura := 21
var _testo: Control
var _griglia: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Dati.carte()
	_sez = TestiGuida.sezioni() + TestiEspansioni.sezioni()
	for x in _sez:
		if x.has("carte"):
			x["p"] = TestiGuida.pagine_carte(x["carte"])
	if finestra:
		var velo := ColorRect.new()
		velo.color = Color(0, 0, 0, 0.6)
		velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(velo)
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 18)
	add_child(mc)
	var h := UI.riga(14)
	mc.add_child(h)
	var ind := UI.pannello("pl", 48)
	h.add_child(ind)
	var iv := UI.colonna(6)
	ind.add_child(iv)
	iv.add_child(UI.titolo("Regole", 38))
	for i in _sez.size():
		var b := UI.bottone(_sez[i]["t"], 20, "neutro")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(300, 34)
		b.pressed.connect(func(): vai(i, 0))
		iv.add_child(b)
		_bott.append(b)
	iv.add_child(UI.molla())
	var bx := UI.bottone("Torna alla partita" if finestra else "Torna al menu", 24, "om")
	bx.pressed.connect(func(): if finestra: queue_free() else: main.menu())
	iv.add_child(bx)
	var p := UI.pannello("neutro", 34)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(p)
	var v := UI.colonna(8)
	p.add_child(v)
	var ht := UI.riga(12)
	v.add_child(ht)
	_tit = UI.titolo("", 38)
	ht.add_child(_tit)
	ht.add_child(UI.molla())
	var a := UI.bottone("Indietro", 21)
	a.pressed.connect(func(): _passo(-1))
	ht.add_child(a)
	_num = UI.testo("", 21, UI.SEPPIA)
	ht.add_child(_num)
	var d := UI.bottone("Avanti", 21)
	d.pressed.connect(func(): _passo(1))
	ht.add_child(d)
	var hc := UI.riga(36)
	hc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(hc)
	_testo = hc
	_griglia = Control.new()
	_griglia.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_griglia)
	for k in 2:
		var r := UI.ricco("", 300, _misura)
		r.fit_content = false
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		r.clip_contents = true
		hc.add_child(r)
		_col.append(r)
	vai(sezione, 0)
	resized.connect(func(): vai(sezione, pagina))


func _passo(k: int) -> void:
	var p := pagina + k
	var s := sezione
	if p < 0:
		s = posmod(s - 1, _sez.size())
		p = _sez[s]["p"].size() - 1
	elif p >= _sez[s]["p"].size():
		s = (s + 1) % _sez.size()
		p = 0
	vai(s, p)


func vai(s: int, p: int) -> void:
	sezione = s
	pagina = p
	for i in _bott.size():
		UI.tingi(_bott[i], UI.VERDE if i == s else UI.SEPPIA, UI.VERDE_SCURO)
	_tit.text = _sez[s]["t"]
	_num.text = "%d di %d" % [p + 1, _sez[s]["p"].size()]
	var carte: bool = _sez[s].has("carte")
	_testo.visible = not carte
	_griglia.visible = carte
	UI.svuota(_griglia)
	if carte:
		_mostra_carte.call_deferred(_sez[s]["p"][p])
		return
	var parti: PackedStringArray = _sez[s]["p"][p].split("||")
	for k in 2:
		_col[k].text = _elenchi(parti[k].strip_edges()) if k < parti.size() else ""
	_adatta.call_deferred()


## Le righe che cominciano in minuscolo sono voci di un elenco: prendono un pallino.
func _elenchi(t: String) -> String:
	var rr := []
	for r in t.split("\n"):
		var c := r.replace("[b]", "").replace("[i]", "").left(1)
		rr.append("• " + r if c != "" and c != c.to_upper() else r)
	return "\n".join(rr)


func _mostra_carte(cc: Array) -> void:
	UI.svuota(_griglia)
	var per := 6
	var g := 8.0
	var h := (_griglia.size.y - g) / 2.0
	var w := h * 560.0 / 1042.0
	if w * per + g * (per - 1) > _griglia.size.x:
		w = (_griglia.size.x - g * (per - 1)) / per
		h = w * 1042.0 / 560.0
	var x0 := (_griglia.size.x - per * w - g * (per - 1)) / 2.0
	for i in cc.size():
		var t := UI.immagine(UI.carta(cc[i]), w, h)
		t.position = Vector2(x0 + (i % per) * (w + g), floori(i / float(per)) * (h + g))
		t.size = Vector2(w, h)
		_griglia.add_child(t)


## Il carattere si riduce quanto serve perché tutta la pagina stia nella finestra.
func _adatta() -> void:
	var m := 24
	while m > 13:
		var ok := true
		for r in _col:
			for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
				r.add_theme_font_size_override(k, m)
			if r.get_content_height() > r.size.y:
				ok = false
		if ok:
			break
		m -= 1
	_misura = m
