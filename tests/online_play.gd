extends SceneTree
## Due istanze giocano una partita intera su un finto Firebase. PL_ROLE=host|guest, PL_CODEFILE. L'ospite può uscire e rientrare (PL_RIENTRO=1).
var mn; var ia := IA.new(); var t0 := 0; var rientrato := false
func _init(): process_frame.connect(_via, CONNECT_ONE_SHOT)
func aspetta(s): await create_timer(s).timeout
func _via():
	mn = load("res://scenes/Main.tscn").instantiate(); root.add_child(mn); await aspetta(0.4)
	var host := OS.get_environment("PL_ROLE") == "host"; var cf := OS.get_environment("PL_CODEFILE")
	var me = mn.corrente; me.ritmo = 0.0; if OS.get_environment("PL_ESP") == "1" and host: me.espansioni = {"lome": true, "wome": true}
	me._online(); me._nome.text = "Stefano" if host else "Ospite"
	var c := ""
	if host:
		me._crea()
		while mn.stanza.is_empty(): await aspetta(0.2)
		c = mn.stanza["codice"]; var f := FileAccess.open(cf, FileAccess.WRITE); f.store_string(c); f.close(); print("PL stanza ", c)
		while not me._avvia_b.visible: await aspetta(0.2)
		me._avvia_host()
	else:
		while c == "":
			if FileAccess.file_exists(cf): c = FileAccess.get_file_as_string(cf).strip_edges()
			await aspetta(0.2)
		me._cod.text = c; me._entra()
	var n := 0; t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 420000:
		await process_frame
		var g = mn.corrente
		if not ("m" in g) or g.m == null: continue
		if g.m.vincitore != "":
			print("PL impronta ", g.m.turno, " ", g.m.motivo, " mosse ", g.m.mosse.size(), " ", hash(g.m.mosse), " ", hash(str(g.m.salva()))); quit(); return
		if g.richiesta.is_empty(): continue
		n += 1
		if n % 25 == 0: print('PL ', (Time.get_ticks_msec() - t0) / 1000, 's scelte ', n, ' turno ', g.m.turno, ' mosse ', g.m.mosse.size())
		g._rispondi(ia.scegli(g.m, g.lato_req, g.richiesta))
		if n == 40 and OS.get_environment("PL_RIENTRO") == "1":
			mn.menu(); await aspetta(3.0); print("PL rientro")
			var m2 = mn.corrente; m2._online(); m2._nome.text = "Ospite"; m2._cod.text = c; m2._entra(); ia = IA.new()
	print("PL tempo scaduto"); quit(1)
