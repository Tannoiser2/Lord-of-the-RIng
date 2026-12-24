extends SceneTree
class V: 
	var m; 
	func mostra(tipo, d):
		if tipo == "turno" and m.turno % 3 == 0:
			var s := []
			for l in ["om","pl"]:
				for r in m.reg:
					var f = m.reg[r][l]; var u := Forza.unita(f)
					if u >= (3 if l == "om" else 1): s.append("%s%s:%d+%d/%d%s" % ["" if l=="om" else "PL ", r, u-Forza.scelte(f), Forza.scelte(f), Forza.capitani(f)+f["nz"]+f["pers"].size(), "*" if m.reg[r]["assedio"]!="" else ""])
			print("T", m.turno, " PV", m.punti("om"), " corr", m.comp["corr"], " ", " ".join(s))
	func nota(_t, _l): pass
func _init():
	var m := Motore.new(); m.prepara(int(OS.get_cmdline_user_args()[0])); m.controllori = {"pl": IA.new(), "om": IA.new()}
	var v := V.new(); v.m = m; m.vista = v
	await m.gioca()
	print(m.motivo)
	quit()
