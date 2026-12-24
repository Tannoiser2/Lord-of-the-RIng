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
	var es := {}; var t0 := Time.get_ticks_msec(); var tt := 0
	for i in n:
		var m := Motore.new(); m.prepara(1000 + i); var c := Caso.new(); c.g.seed = i
		m.controllori = {"pl": c, "om": c}
		await m.gioca()
		_controlla(m, i)
		es[m.motivo] = es.get(m.motivo, 0) + 1; tt += m.turno
		if i < 3:
			var k := Motore.new(); k.prepara(1000 + i); k.copione = m.mosse.duplicate(); k.controllori = {}; await k.gioca()
			if k.motivo != m.motivo or k.turno != m.turno or str(k.reg) != str(m.reg): print("REPLAY DIVERSO ", i)
	print(es, " turni medi ", float(tt) / n, " ms ", Time.get_ticks_msec() - t0)
	quit()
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
	if m.mano["pl"].size() + m.scarti["pl"].size() + m.tavolo["pl"].size() + m.mazzi["pl_p"].size() + m.mazzi["pl_s"].size() != 48: print("PARTITA ", i, " carte pl ", m.mano["pl"].size() + m.scarti["pl"].size() + m.tavolo["pl"].size() + m.mazzi["pl_p"].size() + m.mazzi["pl_s"].size())
	if m.mano["om"].size() + m.scarti["om"].size() + m.tavolo["om"].size() + m.mazzi["om_p"].size() + m.mazzi["om_s"].size() != 48: print("PARTITA ", i, " carte om")
