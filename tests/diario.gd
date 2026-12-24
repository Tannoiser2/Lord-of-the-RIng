extends SceneTree
func _init():
	var m := Motore.new(); m.prepara(int(OS.get_cmdline_user_args()[0])); m.controllori = {"pl": IA.new(), "om": IA.new()}
	await m.gioca()
	for x in m.diario: print(x["l"], "|", x["t"])
	quit()
