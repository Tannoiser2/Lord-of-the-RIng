class_name UI
## Tema dell'interfaccia: le cornici di foglie verdazzurre dei Popoli Liberi, quelle di roccia rovente dell'Ombra e i
## riquadri di pergamena del tabellone, con caratteri vicini a quelli delle carte originali.

const INCHIOSTRO := Color(0.09, 0.08, 0.09)
const SEPPIA := Color(0.33, 0.24, 0.16)
const ORO := Color(0.93, 0.78, 0.38)
const ORO_SCURO := Color(0.55, 0.41, 0.16)
const CREMA := Color(0.96, 0.92, 0.82)
const VERDE := Color(0.05, 0.36, 0.40)
const VERDE_SCURO := Color(0.03, 0.21, 0.25)
const ROSSO := Color(0.66, 0.20, 0.06)
const ROSSO_SCURO := Color(0.36, 0.11, 0.04)
const NOTTE := Color(0.06, 0.06, 0.08)
const COL_NAZ := {"gondor": Color(0.16, 0.24, 0.52), "rohan": Color(0.10, 0.42, 0.20), "elfi": Color(0.20, 0.62, 0.30), "nani": Color(0.45, 0.27, 0.15),
	"nord": Color(0.25, 0.55, 0.78), "sauron": Color(0.68, 0.10, 0.07), "isengard": Color(0.80, 0.66, 0.12), "sudest": Color(0.85, 0.45, 0.10)}

static var f_titolo: Font
static var f_medio: Font
static var f_testo: Font
static var f_grassetto: Font
static var f_corsivo: Font
static var f_logo: Font
static var _tex := {}


static func carica_font() -> void:
	if f_testo != null:
		return
	f_titolo = load("res://assets/font/AlegreyaSansSC-Black.ttf")
	f_medio = load("res://assets/font/AlegreyaSansSC-Medium.ttf")
	f_testo = load("res://assets/font/Cardo-Regular.ttf")
	f_grassetto = load("res://assets/font/Cardo-Bold.ttf")
	f_corsivo = load("res://assets/font/Cardo-Italic.ttf")
	f_logo = load("res://assets/font/UncialAntiqua-Regular.ttf")


static func tex(p: String) -> Texture2D:
	if not _tex.has(p):
		_tex[p] = load(p) if ResourceLoader.exists(p) else null
	return _tex[p]


static func carta(id: String) -> Texture2D:
	return tex("res://assets/carte/%s.webp" % id)


## Nome del file della figura di un personaggio.
static func figura(id: String) -> String:
	return {"balrog_moria": "balrog"}.get(id, id)


static func pedina(id: String) -> Texture2D:
	return tex("res://assets/pedine/%s.webp" % figura(id))


static func segno(id: String) -> Texture2D:
	return tex("res://assets/segnalini/%s.webp" % id)


static func dado(lato: String, d: String) -> Texture2D:
	if ":" in d:
		return tex("res://assets/dadi/%s.webp" % d.replace(":", "_"))
	return tex("res://assets/dadi/%s_%s.webp" % [lato, d])


static func dorso(m: String) -> Texture2D:
	return tex("res://assets/dorsi/%s.webp" % m)


static func col_lato(l: String) -> Color:
	return VERDE if l == "pl" else (ROSSO if l == "om" else SEPPIA)


static func _btn(bg: Color, bordo: Color, luce := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg.lightened(luce)
	s.border_color = bordo
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 5
	s.content_margin_bottom = 7
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s


static func tema() -> Theme:
	carica_font()
	var t := Theme.new()
	t.default_font = f_testo
	t.default_font_size = 20
	t.set_color("font_color", "Label", INCHIOSTRO)
	t.set_color("default_color", "RichTextLabel", INCHIOSTRO)
	t.set_font("normal_font", "RichTextLabel", f_testo)
	t.set_font("bold_font", "RichTextLabel", f_grassetto)
	t.set_font("italics_font", "RichTextLabel", f_corsivo)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, _btn(VERDE, ORO_SCURO))
		t.set_stylebox("hover", c, _btn(VERDE, ORO, 0.12))
		t.set_stylebox("pressed", c, _btn(VERDE_SCURO, ORO))
		t.set_stylebox("disabled", c, _btn(Color(0.42, 0.43, 0.42), Color(0.55, 0.55, 0.52)))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
		t.set_font("font", c, f_titolo)
		t.set_font_size("font_size", c, 22)
		t.set_color("font_color", c, CREMA)
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, ORO)
		t.set_color("font_focus_color", c, CREMA)
		t.set_color("font_disabled_color", c, Color(0.8, 0.8, 0.77))
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0.98, 0.95, 0.87)
	le.border_color = ORO_SCURO
	le.set_border_width_all(2)
	le.set_corner_radius_all(5)
	le.set_content_margin_all(7)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le)
	t.set_color("font_color", "LineEdit", INCHIOSTRO)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.45, 0.4, 0.35))
	t.set_color("caret_color", "LineEdit", INCHIOSTRO)
	var pm := le.duplicate()
	t.set_stylebox("panel", "PopupMenu", pm)
	var hv := StyleBoxFlat.new()
	hv.bg_color = VERDE
	t.set_stylebox("hover", "PopupMenu", hv)
	t.set_color("font_color", "PopupMenu", INCHIOSTRO)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_font("font", "PopupMenu", f_testo)
	t.set_font_size("font_size", "PopupMenu", 21)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, "CheckBox", INCHIOSTRO)
	t.set_font("font", "CheckBox", f_testo)
	t.set_stylebox("focus", "CheckBox", StyleBoxEmpty.new())
	var tt := le.duplicate()
	tt.shadow_color = Color(0, 0, 0, 0.4)
	tt.shadow_size = 5
	t.set_stylebox("panel", "TooltipPanel", tt)
	t.set_color("font_color", "TooltipLabel", INCHIOSTRO)
	t.set_font("font", "TooltipLabel", f_testo)
	t.set_font_size("font_size", "TooltipLabel", 19)
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(VERDE, 0.75)
	gr.set_corner_radius_all(5)
	gr.content_margin_left = 6
	gr.content_margin_right = 6
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(0, 0, 0, 0.12)
	gs.set_corner_radius_all(5)
	gs.content_margin_left = 6
	gs.content_margin_right = 6
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", gr)
	t.set_stylebox("scroll", "VScrollBar", gs)
	return t


## Riquadro con la cornice originale: "pl" foglie, "om" roccia, "neutro" pergamena.
static func stile(tipo := "neutro", margine := 0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex("res://assets/ui/pan_%s.webp" % tipo)
	var b := 26.0 if tipo == "neutro" else 46.0
	s.set_texture_margin_all(b)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var m := float(margine) if margine > 0 else (28.0 if tipo == "neutro" else 50.0)
	s.set_content_margin_all(m)
	return s


static func pannello(tipo := "neutro", margine := 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stile(tipo, margine))
	return p


## Riquadro semplice, per gli elementi piccoli.
static func scatola(bg := Color(0.93, 0.88, 0.77), bordo := ORO_SCURO, marg := 8, raggio := 6) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(2)
	s.set_corner_radius_all(raggio)
	s.set_content_margin_all(marg)
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 4
	p.add_theme_stylebox_override("panel", s)
	return p


static func titolo(t: String, size := 34, col := INCHIOSTRO) -> Label:
	carica_font()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f_titolo)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func logo(t: String, size := 80) -> Label:
	carica_font()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f_logo)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.97, 0.88, 0.62))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 5)
	return l


static func testo(t: String, size := 20, col := INCHIOSTRO, grassetto := false) -> Label:
	carica_font()
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if grassetto:
		l.add_theme_font_override("font", f_grassetto)
	return l


## Testo che va a capo: ha sempre una larghezza minima, così non si schiaccia mai in una colonna di lettere.
static func lungo(t: String, larghezza: float, size := 20, col := INCHIOSTRO, grassetto := false) -> Label:
	var l := testo(t, size, col, grassetto)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = larghezza
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func ricco(t: String, larghezza: float, size := 20, col := INCHIOSTRO) -> RichTextLabel:
	carica_font()
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = larghezza
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(k, size)
	r.add_theme_color_override("default_color", col)
	r.text = t
	return r


static func immagine(t: Texture2D, w: float, h: float, tip := "") -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(w, h)
	r.tooltip_text = tip
	r.mouse_filter = Control.MOUSE_FILTER_PASS if tip != "" else Control.MOUSE_FILTER_IGNORE
	return r


static func bottone(t: String, size := 22, lato := "") -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", size)
	if lato == "om":
		tingi(b, ROSSO, ROSSO_SCURO)
	elif lato == "neutro":
		tingi(b, SEPPIA, SEPPIA.darkened(0.3))
	return b


static func tingi(b: Button, c: Color, giu: Color) -> void:
	b.add_theme_stylebox_override("normal", _btn(c, ORO_SCURO))
	b.add_theme_stylebox_override("hover", _btn(c, ORO, 0.13))
	b.add_theme_stylebox_override("pressed", _btn(giu, ORO))


static func riga(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func colonna(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func molla() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func svuota(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## Finestra modale: velo scuro e riquadro al centro. Restituisce [velo, contenuto].
static func finestra(padre: Control, tipo := "neutro", larghezza := 900.0) -> Array:
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.02, 0.03, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	padre.add_child(velo)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(cc)
	var p := pannello(tipo)
	p.custom_minimum_size.x = larghezza
	cc.add_child(p)
	var v := colonna(12)
	p.add_child(v)
	return [velo, v]
