extends Control
## Radice dell'applicazione: alterna menu, partita e guida.

var corrente: Control
var rete: Net
var stanza := {}          # stanza online in preparazione: {ruolo, codice, posto}
var scelte := {}          # ultime scelte del menu
var sfondo: TextureRect


func dai_rete() -> Net:
	if rete == null:
		rete = Net.new()
		add_child(rete)
	return rete


func _ready() -> void:
	theme = UI.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nero := ColorRect.new()
	nero.color = UI.NOTTE
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nero)
	sfondo = TextureRect.new()
	sfondo.texture = UI.tex("res://assets/ui/sfondo.webp")
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sfondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sfondo)
	menu()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_F11:
		var pieno := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if pieno else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _cambia(n: Control, sf: bool) -> void:
	if corrente != null:
		corrente.queue_free()
	sfondo.visible = sf
	n.main = self
	corrente = n
	add_child(n)


func menu() -> void:
	_cambia(preload("res://scripts/ui/menu.gd").new(), true)


func gioca(cfg: Dictionary) -> void:
	var g := preload("res://scripts/ui/partita.gd").new()
	g.cfg = cfg
	_cambia(g, false)


func guida(sezione := 0) -> void:
	var g := preload("res://scripts/ui/guida.gd").new()
	g.sezione = sezione
	_cambia(g, true)
