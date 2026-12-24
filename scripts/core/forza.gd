class_name Forza
## Un gruppo di pedine di una parte in una regione: unità per Nazione [Regolari, Scelte], Capitani per Nazione,
## Nazgûl e personaggi. È un semplice dizionario, così si copia e si salva facilmente.

static func nuova() -> Dictionary:
	return {"u": {}, "cap": {}, "nz": 0, "pers": []}


static func unita(f: Dictionary) -> int:
	var n := 0
	for k in f["u"]:
		n += f["u"][k][0] + f["u"][k][1]
	return n


static func scelte(f: Dictionary) -> int:
	var n := 0
	for k in f["u"]:
		n += f["u"][k][1]
	return n


static func capitani(f: Dictionary) -> int:
	var n := 0
	for k in f["cap"]:
		n += f["cap"][k]
	return n


static func vuota(f: Dictionary) -> bool:
	return unita(f) == 0 and capitani(f) == 0 and f["nz"] == 0 and f["pers"].is_empty()


static func ha_capo(f: Dictionary, scelte_isengard := false) -> bool:
	if capitani(f) > 0 or f["nz"] > 0:
		return true
	if scelte_isengard and f["u"].get("isengard", [0, 0])[1] > 0:
		return true
	for p in f["pers"]:
		if Dati.pers(p)["liv"] > 0:
			return true
	return false


static func aggiungi(f: Dictionary, naz: String, tipo: int, n := 1) -> void:
	if tipo == 2:
		f["cap"][naz] = f["cap"].get(naz, 0) + n
		if f["cap"][naz] <= 0:
			f["cap"].erase(naz)
		return
	if not f["u"].has(naz):
		f["u"][naz] = [0, 0]
	f["u"][naz][tipo] += n
	if f["u"][naz][0] <= 0 and f["u"][naz][1] <= 0:
		f["u"].erase(naz)


static func unisci(a: Dictionary, b: Dictionary) -> void:
	for k in b["u"]:
		for t in 2:
			if b["u"][k][t] > 0:
				aggiungi(a, k, t, b["u"][k][t])
	for k in b["cap"]:
		aggiungi(a, k, 2, b["cap"][k])
	a["nz"] += b["nz"]
	a["pers"].append_array(b["pers"])


static func togli(a: Dictionary, b: Dictionary) -> void:
	for k in b["u"]:
		for t in 2:
			if b["u"][k][t] > 0:
				aggiungi(a, k, t, -b["u"][k][t])
	for k in b["cap"]:
		aggiungi(a, k, 2, -b["cap"][k])
	a["nz"] -= b["nz"]
	for p in b["pers"]:
		a["pers"].erase(p)


static func svuota(f: Dictionary) -> void:
	f["u"] = {}
	f["cap"] = {}
	f["nz"] = 0
	f["pers"] = []


## Voci elementari di una forza, nell'ordine usato per scegliere una parte dell'Armata:
## [chiave, quantità massima]. Chiavi: "u:gondor:0", "c:rohan", "nz", "p:aragorn".
static func voci(f: Dictionary) -> Array:
	var out := []
	var nn: Array = f["u"].keys()
	nn.sort()
	for k in nn:
		for t in 2:
			if f["u"][k][t] > 0:
				out.append(["u:%s:%d" % [k, t], f["u"][k][t]])
	var cc: Array = f["cap"].keys()
	cc.sort()
	for k in cc:
		out.append(["c:" + k, f["cap"][k]])
	if f["nz"] > 0:
		out.append(["nz", f["nz"]])
	for p in f["pers"]:
		out.append(["p:" + p, 1])
	return out


static func codifica(vv: Array, scelti: Array) -> int:
	var n := 0
	var m := 1
	for i in vv.size():
		n += int(scelti[i]) * m
		m *= int(vv[i][1]) + 1
	return n


static func decodifica(vv: Array, cod: int) -> Dictionary:
	var f := nuova()
	for v in vv:
		var b: int = int(v[1]) + 1
		var q: int = cod % b
		@warning_ignore("integer_division")
		cod = cod / b
		if q == 0:
			continue
		var p: PackedStringArray = v[0].split(":")
		match p[0]:
			"u":
				aggiungi(f, p[1], int(p[2]), q)
			"c":
				aggiungi(f, p[1], 2, q)
			"nz":
				f["nz"] = q
			"p":
				f["pers"].append(p[1])
	return f


static func descrivi(f: Dictionary) -> String:
	var s := []
	for v in voci(f):
		var p: PackedStringArray = v[0].split(":")
		match p[0]:
			"u":
				s.append("%d %s di %s" % [v[1], (["Regolare", "Scelta"] if v[1] == 1 else ["Regolari", "Scelte"])[int(p[2])], nome_naz(p[1])])
			"c":
				s.append("%d Capitan%s di %s" % [v[1], "o" if v[1] == 1 else "i", nome_naz(p[1])])
			"nz":
				s.append("%d Nazgûl" % v[1])
			"p":
				s.append(Dati.pers(p[1])["nome"])
	return ", ".join(s) if not s.is_empty() else "nessuna pedina"


static func nome_naz(n: String) -> String:
	return "Nord" if n == "nord" else Dati.NOMI_NAZ[n]
