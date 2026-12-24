extends SceneTree
## Partite fra due IA: risultati, durata, motivi. Uso: godot --headless --path . -s tests/sim.gd -- 40 [seme]
func _init():
	var a := OS.get_cmdline_user_args(); var n := int(a[0]) if a.size() > 0 else 20; var s0 := int(a[1]) if a.size() > 1 else 1
	var es := {}; var t0 := Time.get_ticks_msec(); var tt := 0; var vp := 0; var co := 0; var mor := 0; var ar := 0; var bi := 0; var mi := [0, 0, 0]
	var pp := {}; var pq := {}
	for x in a:
		if "=" in x: pp[x.get_slice("=", 0)] = float(x.get_slice("=", 1))
	for i in n:
		var m := Motore.new(); m.prepara(s0 * 1000 + i, {"lome": "lome" in a, "wome": "wome" in a})
		m.controllori = {"pl": IA.new(), "om": IA.new()}
		for k in ["pl", "om"]: m.controllori[k].pesi.merge(pp, true)
		await m.gioca()
		es[m.motivo] = es.get(m.motivo, 0) + 1; tt += m.turno; vp += m.punti("om"); co += m.comp["corr"]; mor += int(m.in_mordor())
		ar += int(m.pers_stato["aragorn"] != "attesa"); bi += int(m.pers_stato["bianco"] != "attesa")
		for k in 3: mi[k] += int(m.pers_stato[["saruman", "re_stregone", "bocca"][k]] != "attesa")
		for p in m.pers_stato: if m.pers_stato[p] in ["gioco", "morto", "sostituito"]: pq[p] = pq.get(p, 0) + 1
		if "x" in a: print(i, " t", m.turno, " pv ", m.punti("om"), "-", m.punti("pl"), " corr ", m.comp["corr"], " ", m.motivo)
	print(es, "\nturni ", float(tt) / n, " pv om ", float(vp) / n, " corr ", float(co) / n, " a Mordor ", mor, " aragorn ", ar, " bianco ", bi, " servitori ", mi, " ms/partita ", (Time.get_ticks_msec() - t0) / n)
	print(pq); quit()
