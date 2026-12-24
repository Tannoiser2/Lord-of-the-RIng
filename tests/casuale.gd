extends SceneTree
## Partite con scelte a caso: cercano errori e stati impossibili nel motore.
class Caso:
	var g := RandomNumberGenerator.new()
	func decide(m, _l, q):
		if q.has("voci"):
			var s := []
			for v in q["voci"]: s.append(g.randi_range(0, v[1]))
			if q.get("annulla", true) and g.randf() < .1: return -1
			return Forza.codifica(q["voci"], s)
		if q.get("annulla", false) and g.randf() < .12: return -1
		return g.randi_range(0, q["opz"].size() - 1)
func _init():
	var n := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 20
	var oz := {"lome": "lome" in OS.get_cmdline_user_args(), "wome": "wome" in OS.get_cmdline_user_args()}; var viste := {}
	var es := {}; var t0 := Time.get_ticks_msec(); var tt := 0
	for i in n:
		var m := Motore.new(); m.prepara(1000 + i, oz); var c := Caso.new(); c.g.seed = i
		m.controllori = {"pl": c, "om": c}
		await m.gioca()
		_controlla(m, i)
		for p in m.pers_stato: if not m.pers_stato[p] in ["attesa", "compagnia"]: viste[p] = viste.get(p, 0) + 1
		for l in ["pl", "om"]: for cx in m.scarti[l] + m.tavolo[l]: if Dati.carta(cx)["set"] != "base": viste[cx] = viste.get(cx, 0) + 1
		es[m.motivo] = es.get(m.motivo, 0) + 1; tt += m.turno
		if i < 3:
			var k := Motore.new(); k.prepara(1000 + i, oz); k.copione = m.mosse.duplicate(); k.controllori = {}; await k.gioca()
			if k.motivo != m.motivo or k.turno != m.turno or str(k.reg) != str(m.reg) or str(k.guerrieri.faz) != str(m.guerrieri.faz): print("REPLAY DIVERSO ", i)
	print(es, " turni medi ", float(tt) / n, " ms ", Time.get_ticks_msec() - t0)
	print(viste, viste_f); quit()
func _controlla(m, i):
	for naz in Dati.RISERVE:
		var tot := [0, 0, 0]
		for r in m.reg:
			var f = m.reg[r][m.lato_naz(naz)]
			for t in 2: tot[t] += f["u"].get(naz, [0, 0])[t]
			tot[2] += f["cap"].get(naz, 0)
		for t in 3: tot[t] += m.riserva[naz][t] + m.caduti[naz][t]
		var at = {"nani": [5, 5, 4], "elfi": [5, 10, 4], "gondor": [15, 5, 4], "nord": [10, 5, 4], "rohan": [10, 5, 4], "isengard": [12, 6, 0], "sauron": [36, 6, 0], "sudest": [24, 6, 0]}[naz]
		if tot != at: print("PARTITA ", i, " conto pedine ", naz, tot, at)
	var nz = m.nz_riserva
	for r in m.reg:
		nz += m.reg[r]["om"]["nz"]
		for l in ["pl", "om"]:
			if Forza.unita(m.reg[r][l]) > (5 if m.reg[r]["assedio"] == l else 10): print("limite ", r)
		if m.ha_armata(r, "pl") and m.ha_armata(r, "om") and m.reg[r]["assedio"] == "": print("PARTITA ", i, " convivenza ", r)
	if nz != 8: print("PARTITA ", i, " nazgul ", nz)
	for l in ["pl", "om"]:
		var cc = m.mano[l] + m.scarti[l] + m.tavolo[l] + m.mazzi[l + "_p"] + m.mazzi[l + "_s"] + (m.mazzi[l + "_f"] if m.opz["wome"] else [])
		cc = cc.filter(func(c): return c != "lo_avremo")
		if cc.size() != 48 + (6 if m.opz["lome"] else 0) + (20 if m.opz["wome"] else 0): print("PARTITA ", i, " carte ", l, " ", cc.size())
	if m.opz["lome"]:
		for l in ["pl", "om"]:
			if m.anelli_n.values().count(l) != m.anelli[l]: print("PARTITA ", i, " anelli ", m.anelli, m.anelli_n)
		for p in m.pers_stato:
			if (m.dove(p) != "") != (m.pers_stato[p] == "gioco"): print("PARTITA ", i, " personaggio ", p, " ", m.pers_stato[p], " ", m.dove(p))
	if m.opz["wome"]:
		for f in m.guerrieri.faz:
			if m.guerrieri.riserva(f) < 0 or m.guerrieri.faz[f]["reg"].values().any(func(n): return n <= 0): print("PARTITA ", i, " fazione ", f, m.guerrieri.faz[f], m.guerrieri.su_carta)
			if m.guerrieri.LIMITI.has(f) and m.guerrieri.faz[f]["reg"].values().any(func(n): return n > m.guerrieri.LIMITI[f]): print("PARTITA ", i, " limite fazione ", f, m.guerrieri.faz[f])
			if m.guerrieri.faz[f]["stato"] == "gioco": viste_f[f] = viste_f.get(f, 0) + 1
			elif m.guerrieri.faz[f]["stato"] == "fuori": viste_f[f + "-"] = viste_f.get(f + "-", 0) + 1
var viste_f := {}
