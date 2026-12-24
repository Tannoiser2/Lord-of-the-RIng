extends SceneTree
## Partita intera giocata attraverso l'interfaccia: la persona sceglie quello che consiglierebbe l'IA, premendo i pulsanti veri quando ci sono.
func _init(): process_frame.connect(_v, CONNECT_ONE_SHOT)
func _v():
	var a := OS.get_cmdline_user_args(); var se := int(a[0]) if a.size() > 0 else 3
	var mn = load("res://scenes/Main.tscn").instantiate(); root.add_child(mn); await process_frame
	mn.gioca({"pl": "persona" if "pl" in a or not "om" in a else "ia", "om": "persona" if "om" in a else "ia", "seme": se, "ritmo": 0.02 if "anim" in a else 0.0, "vista3d": "3d" in a, "tutorial": "tut" in a, "opz": {"lome": "lome" in a, "wome": "wome" in a}})
	var g = mn.corrente; var ia := {"pl": IA.new(), "om": IA.new()}; var n := 0; var ferma := 0; var ctx := {}
	while g.m == null or g.m.vincitore == "":
		await process_frame
		if g.passa_dispositivo != "" or (g.guida_t != null and g.guida_t._box != null and is_instance_valid(g.guida_t._box)):
			for b in g.find_children("*", "Button", true, false):
				if b.text in ["Sono pronto", "Avanti", "Comincia", "Ho capito"]: b.pressed.emit()
			await process_frame
		if g.richiesta.is_empty():
			ferma += 1
			if ferma > 4000: print("FERMA ", g.m.turno, " ", g.m.fase); break
			continue
		ferma = 0; n += 1
		if n % 100 == 0: print(Time.get_ticks_msec() / 1000, ' s, decisione ', n, ' turno ', g.m.turno, ' ', g.richiesta['ctx'], ' fps ', Engine.get_frames_per_second())
		var q = g.richiesta; ctx[q["ctx"]] = ctx.get(q["ctx"], 0) + 1
		g.consiglio()
		var i: int = ia[g.lato_req].scegli(g.m, g.lato_req, q)
		if q.has("voci") or i < 0: g._rispondi(i)
		elif q["ctx"] == "dado" and q["opz"][i]["k"] == "dado":
			var az: Dictionary = ia[g.lato_req].piano["a"]; var d: String = q["opz"][i]["dado"]
			if az["k"] == "carta": g.filtro = d; g._gioca_carta(az["carta"])
			else: g._avvia_azione(d, az)
		elif q["opz"][i].has("reg"):
			g.clic_regione(q["opz"][i]["reg"])
			if is_same(g.richiesta, q): g._rispondi(i)
		else: g._rispondi(i)
	for k in 30: await process_frame
	print("decisioni ", n, " turno ", g.m.turno, " ", g.m.motivo, "\n", ctx)
	if "replay" in a:
		for b in g.find_children("*", "Button", true, false):
			if b.text == "Rivedi la partita": b.pressed.emit(); break
		var t0 := Time.get_ticks_msec(); await create_timer(1.0).timeout
		while g.find_children("*", "Button", true, false).any(func(b): return b.text == "Ferma il replay"): await process_frame
		print("replay ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	quit()
