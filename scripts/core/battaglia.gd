class_name Battaglia
extends RefCounted
## Una battaglia: round di Combattimento, carte, perdite, ritirata, assedi (regolamento, capitolo VI).

var m: Motore
var att := ""
var dif := ""
var da := ""
var a := ""
var tipo := ""
var fa := {}          # Armata attaccante (staccata dalla retroguardia)
var fd := {}          # Armata in difesa (riferimento alla regione)
var round_n := 0
var extra := {}       # forzati: round obbligati; primo_no_carte; meno_om; no_stop
var bianco_nz := false
var annullati := []   # Compagni con Comando e abilità annullati nel round
var rin := {"pl": 0, "om": 0}         # Comando a cui si è rinunciato nel round
var carte := {"pl": "", "om": ""}
var colpi_tot := {"pl": 0, "om": 0}
var finita := false
var esito := ""
var capi_iniziali := 0


func _init(motore: Motore) -> void:
	m = motore


func forza(l: String) -> Dictionary:
	return fa if l == att else fd


func combatti(p_att: String, p_da: String, p_a: String, p_tipo: String, gruppo: Dictionary, p_extra := {}) -> void:
	att = p_att
	dif = Dati.altro(att)
	da = p_da
	a = p_a
	tipo = p_tipo
	extra = p_extra
	fa = gruppo
	Forza.togli(m.reg[da][att], fa)
	fd = m.reg[a][dif]
	m.batt = {"att": att, "da": da, "a": a, "tipo": tipo, "fa": fa, "fd": fd, "round": 0}
	m.nota("%s: %s attacca %s." % [{"campale": "Battaglia", "assedio": "Assalto", "sortita": "Sortita"}[tipo], Dati.nome(da) if da != a else Dati.nome(a), Dati.nome(a) if da != a else ("la Roccaforte" if tipo == "assedio" else "gli assedianti")], att)
	# reazione politica: le Nazioni attaccate si attivano e avanzano
	for n in fd["u"].keys():
		if n in Dati.NAZ_PL:
			m.attiva_naz(n, "attacco_rohan" if a in ["edoras", "helms_deep"] else "attacco")
		m.avanza(n, "attacco")
	await m.mostra("battaglia", {})
	if "bianco" in forza("pl")["pers"] and _comando_nz() > 0:
		if await m.conferma("pl", "cavaliere_bianco", "Il Cavaliere Bianco", "Vuoi rinunciare al Comando di Gandalf il Bianco per annullare il Comando di tutti i Nazgûl in questa battaglia?", "Annulla i Nazgûl", "No"):
			bianco_nz = true
			m.nota("Il Cavaliere Bianco annulla il Comando dei Nazgûl.", "pl")
	while not finita and not m.finita():
		round_n += 1
		m.batt["round"] = round_n
		await _round()
	# la retroguardia e i superstiti si riuniscono
	if not Forza.vuota(fa):
		Forza.unisci(m.reg[da][att], fa)
		fa = Forza.nuova()
	m.batt = {}
	await m.mostra("fine_battaglia", {"esito": esito, "reg": a})
	await m.sistema(da)
	await m.sistema(a)


# ---------- Forza e Comando ----------

func _comando_nz() -> int:
	var fz := forza("om")
	return 0 if bianco_nz else fz["nz"] + (2 if "re_stregone" in fz["pers"] else 0)


func comando(l: String) -> int:
	var fz := forza(l)
	var n := Forza.capitani(fz)
	if l == "om":
		n += _comando_nz()
		if m.sar_ok():
			n += fz["u"].get("isengard", [0, 0])[1]
	for p in fz["pers"]:
		if p == "re_stregone" or p in annullati or (p == "bianco" and bianco_nz):
			continue
		n += int(Dati.pers(p)["com"])
	return maxi(0, n - rin[l])


func forza_comb(l: String) -> int:
	var fz := forza(l)
	var n := Forza.unita(fz)
	if n > 0:
		for p in fz["pers"]:
			if p in Dati.CAPITANI_OVEST and not p in annullati:
				n += 1
	return n


func _compagni() -> Array:
	return forza("pl")["pers"]


func bersaglio(l: String) -> int:
	if l != att:
		return 5
	if tipo == "assedio":
		return 6
	if tipo == "campale" and round_n == 1 and Dati.reg(a)["ins"] in ["citta", "fortificazione"]:
		return 6
	return 5


func puo_ritirarsi() -> bool:
	return tipo != "assedio" and not _vie_ritirata().is_empty()


func _vie_ritirata() -> Array:
	var out := []
	for v in Dati.vicini(a):
		if m.libera(v, dif) and m.reg[v]["assedio"] != dif and not (dif == "om" and m.protetta(v)):
			out.append(v)
	out.sort()
	return out


func puo_rinchiudersi() -> bool:
	return tipo == "campale" and Dati.reg(a)["ins"] == "roccaforte" and m.reg[a]["ctrl"] == dif and m.reg[a]["assedio"] == ""


# ---------- un round ----------

func _round() -> void:
	annullati = []
	rin = {"pl": 0, "om": 0}
	carte = {"pl": "", "om": ""}
	var M := {"pl": {"c": 0, "r": 0, "max": 5, "meno": 0, "conv": 0, "no_r": false}, "om": {"c": 0, "r": 0, "max": 5, "meno": 0, "conv": 0, "no_r": false}}
	if puo_rinchiudersi():
		if await m.conferma(dif, "rinchiudi", "Difendi %s" % Dati.nome(a), "Combatti in campo aperto o ti ritiri nella Roccaforte? Dentro, il nemico colpisce solo con 6, ma restano al massimo cinque unità.", "Nella Roccaforte", "In campo aperto", {"batt": self}):
			await _rinchiudi()
			return
	# 1. carte Combattimento
	await _scegli_carta(att)
	await _scegli_carta(dif)
	if carte["pl"] != "" or carte["om"] != "":
		await m.mostra("carte_battaglia", carte.duplicate())
	for l in ["pl", "om"]:
		if carte[l] != "":
			m.nota("Carta Combattimento: «%s»." % Dati.combat(Dati.carta(carte[l])["cb"])["nome"], l)
	var cb := {"pl": Dati.carta(carte["pl"])["cb"] if carte["pl"] != "" else "", "om": Dati.carta(carte["om"])["cb"] if carte["om"] != "" else ""}
	var ordine := _ordine(cb)
	# il Negromante pesca dopo aver usato la carta nel primo round
	if round_n == 1 and carte["om"] != "" and "re_stregone" in forza("om")["pers"]:
		var mz: String = Dati.carta(carte["om"])["mazzo"]
		if not m.mazzi[mz].is_empty() and await m.conferma("om", "negromante", "Negromante", "Il Re Stregone è in battaglia: vuoi pescare una carta dallo stesso mazzo?", "Pesca", "No"):
			await m.pesca("om", mz)
			await m.limite_mano("om")
	# iniziativa 0: annullamenti
	for l in ordine:
		var n := Dati.altro(l)
		if cb[l] == "sfida" and cb["om"] != "":
			for p in _compagni():
				rin["pl"] += 0 if p in annullati or (p == "bianco" and bianco_nz) else int(Dati.pers(p)["com"])
			cb["om"] = ""
			m.nota("La carta dell'Ombra è annullata.", "pl")
		elif cb[l] == "pipistrelli":
			if cb["pl"] != "":
				cb["pl"] = ""
				m.nota("La carta dei Popoli Liberi è annullata.", "om")
			else:
				M["om"]["r"] += 1
		if cb[n] == "" and cb[l] in ["sfida", "pipistrelli"]:
			cb[l] = ""
	# iniziativa 1
	for l in ordine:
		if cb[l] == "parole_potere":
			var cc := _compagni().filter(func(p): return Dati.pers(p)["com"] > 0)
			if not cc.is_empty():
				var i := 0
				if cc.size() > 1:
					i = await m.chiedi("om", {"ctx": "parole", "titolo": "Parole di potere", "testo": "Quale Compagno annulli per questo round?", "opz": cc.map(func(p): return {"t": m.nome_p(p), "pers": p})})
				annullati.append(cc[i])
		elif cb[l] == "esploratori" and dif == "pl" and tipo != "assedio":
			if puo_rinchiudersi():
				var vie := not _vie_ritirata().is_empty()
				if not vie or await m.conferma("pl", "esploratori", "Esploratori", "Ti ritiri nella Roccaforte o in una regione vicina?", "Nella Roccaforte", "In una regione vicina"):
					await _rinchiudi()
					return
			if await _ritirata():
				return
	# iniziativa 2: attacchi preliminari, con perdite immediate
	for l in ordine:
		var nd := 0
		var sg := bersaglio(l)
		match cb[l]:
			"colpo_improvviso":
				nd = comando(l)
			"carica":
				nd = Forza.scelte(forza(l))
			"flagello_durin":
				nd = 3
				sg = 4
		if nd > 0:
			await _attacco_extra(l, mini(5, nd), sg)
			if await _verifica():
				return
	# iniziativa 3 e 4: modificatori
	for l in ordine:
		match cb[l]:
			"resistenza":
				M["om"]["meno"] += _compagni().size()
			"ira_ent":
				M["pl"]["c"] += 2
			"tenebra_ucorni":
				M["om"]["max"] = mini(M["om"]["max"], 2)
			"dono", "signore_oscuro":
				M[l]["c"] += 1
				M[l]["r"] += 1
			"fuoco_segreto", "valore", "diavoleria", "mumakil":
				M[l]["c"] += 1
			"luce_giorno":
				M["om"]["max"] = mini(M["om"]["max"], 3)
			"posizione":
				M["om"]["c"] -= 1
			"crudele_morte":
				if _comando_nz() - rin["om"] >= 2:
					rin["om"] += 2
					M["om"]["c"] += 1
			"terribili":
				if _comando_nz() - rin["om"] >= 1:
					rin["om"] += 1
					M["om"]["r"] += 1
			"terrore":
				var mx = _comando_nz() - rin["om"]
				if mx > 0:
					var k := 0
					if mx > 1:
						k = await m.chiedi("om", {"ctx": "terrore", "titolo": "Terrore e disperazione", "testo": "A quanti punti di Comando dei Nazgûl rinunci? I Popoli Liberi tirano un dado in meno per ognuno.", "opz": range(1, mx + 1).map(func(x): return {"t": str(x), "n": x}), "batt": self})
					rin["om"] += k + 1
					M["pl"]["meno"] += k + 1
			"fetore":
				if _comando_nz() >= comando("pl"):
					M["pl"]["no_r"] = true
			"disperata", "mortale":
				var x := 1 if cb[l] == "disperata" else 2
				for y in ["pl", "om"]:
					M[y]["c"] += x
					M[y]["r"] += x
			"incessante":
				var k := await m.chiedi("om", {"ctx": "incessante", "titolo": "Assalto incessante", "testo": "Quanti colpi infliggi alle tue unità? Ognuno aggiunge 1 al tiro di Combattimento.", "opz": [{"t": "Nessuno"}, {"t": "Uno"}, {"t": "Due"}], "batt": self})
				if k > 0:
					await perdite("om", k)
					M["om"]["c"] += k
					if await _verifica():
						return
			"attacco_possente":
				var cc := _compagni().filter(func(p): return Dati.pers(p)["com"] > 0 and not p in annullati)
				if not cc.is_empty():
					cc.sort_custom(func(x, y): return Dati.pers(x)["com"] < Dati.pers(y)["com"])
					rin["pl"] += int(Dati.pers(cc[0])["com"])
					M["pl"]["conv"] = 1
			"anduril":
				for p in ["aragorn", "grampasso"]:
					if p in _compagni() and not p in annullati:
						rin["pl"] += int(Dati.pers(p)["com"])
						M["pl"]["conv"] = 2 if p == "aragorn" else 1
	# 2. tiro di Combattimento
	var T := {}
	for l in ["pl", "om"]:
		var n := mini(mini(5, forza_comb(l)), M[l]["max"])
		if l == "om":
			M[l]["meno"] += int(extra.get("meno_om", 0))
		if M[l]["meno"] > 0:
			n = maxi(1, n - M[l]["meno"])
		var tt := []
		for i in n:
			tt.append(m.d6())
		T[l] = {"c": tt, "r": [], "colpi": 0, "colpi_r": 0, "sg": bersaglio(l), "mc": M[l]["c"], "mr": M[l]["r"]}
		for x in tt:
			if _colpisce(x, M[l]["c"], T[l]["sg"]):
				T[l]["colpi"] += 1
	var confusi := 0
	if cb["pl"] == "confusione":
		confusi = T["om"]["c"].count(1)
	# 3. tiro di Comando
	for l in ["pl", "om"]:
		var falliti: int = T[l]["c"].size() - T[l]["colpi"]
		if l == "om":
			falliti -= confusi
		var cv := mini(falliti, M[l]["conv"])
		falliti -= cv
		T[l]["conv"] = cv
		var n := 0 if M[l]["no_r"] else mini(mini(5, comando(l)), falliti)
		for i in n:
			var x := m.d6()
			T[l]["r"].append(x)
			if _colpisce(x, M[l]["r"], T[l]["sg"]):
				T[l]["colpi_r"] += 1
	var C := {}
	for l in ["pl", "om"]:
		C[l] = T[l]["colpi"] + T[l]["colpi_r"] + T[l]["conv"]
	C["pl"] += confusi
	await m.mostra("tiri", {"T": T, "round": round_n})
	m.nota("Round %d: Popoli Liberi %d %s, Ombra %d." % [round_n, C["pl"], "colpo" if C["pl"] == 1 else "colpi", C["om"]])
	# iniziativa 5 e 6
	for l in ordine:
		match cb[l]:
			"nessuna_pieta":
				if C["pl"] > 0:
					C["pl"] += 1
			"bosco_senza_nome":
				if C["pl"] > 0:
					C["pl"] += 2
			"mumakil":
				if C["om"] > C["pl"]:
					C["om"] += 1
	for l in ordine:
		match cb[l]:
			"muro_scudi":
				if C["om"] >= 2:
					C["om"] -= 1
			"colpo_fatale":
				if T["pl"]["colpi_r"] > 0:
					await _fatale(T["pl"]["colpi_r"])
			"lama":
				var ss: Array = forza("om")["pers"]
				if T["pl"]["colpi_r"] > 0 and not ss.is_empty():
					var o := [{"t": "Nessuno: tieni il colpo"}]
					for p in ss:
						o.append({"t": "Elimina " + m.nome_p(p), "pers": p})
					var i := await m.chiedi("pl", {"ctx": "lama", "titolo": "Lama dell'Ovesturia", "testo": "Usi un colpo per eliminare un Servitore?", "opz": o})
					if i > 0:
						C["pl"] -= 1
						_cade(ss[i - 1])
			"morte_eroica":
				if C["om"] > 0:
					var o := [{"t": "No"}]
					if Forza.capitani(forza("pl")) > 0:
						o.append({"t": "Elimina un Capitano: -1 colpo", "k": "cap"})
					for p in _compagni():
						o.append({"t": "Elimina %s: -%d colpi" % [m.nome_p(p), m.livello(p)], "k": p})
					var i := await m.chiedi("pl", {"ctx": "morte_eroica", "titolo": "Morte eroica", "testo": "Colpi subiti: %d. Vuoi sacrificare qualcuno?" % C["om"], "opz": o, "colpi": C["om"], "batt": self})
					if i > 0:
						if o[i]["k"] == "cap":
							_cade_capitano()
							C["om"] -= 1
						else:
							C["om"] = maxi(0, C["om"] - m.livello(o[i]["k"]))
							_cade(o[i]["k"])
			"alito_nero":
				if T["om"]["colpi_r"] > 0:
					var o := [{"t": "Nessuno"}]
					if Forza.capitani(forza("pl")) > 0:
						o.append({"t": "Elimina un Capitano", "k": "cap"})
					for p in _compagni():
						if m.livello(p) <= T["om"]["colpi_r"]:
							o.append({"t": "Elimina " + m.nome_p(p), "k": p})
					if o.size() > 1:
						var i := await m.chiedi("om", {"ctx": "alito", "titolo": "Alito Nero", "testo": "Chi colpisce l'Alito Nero?", "opz": o})
						if i > 0:
							if o[i]["k"] == "cap":
								_cade_capitano()
							else:
								_cade(o[i]["k"])
	# 4. perdite: prima l'attaccante
	for l in [att, dif]:
		await perdite(l, C[Dati.altro(l)])
	# iniziativa 7
	for l in ordine:
		if Forza.unita(forza("om")) == 0 or Forza.unita(forza("pl")) == 0:
			break
		match cb[l]:
			"massacro":
				var mx := mini(4, Forza.unita(forza("om")) + Forza.scelte(forza("om")))
				var k := await m.chiedi("om", {"ctx": "massacro", "titolo": "Massacro", "testo": "Quanti colpi infliggi alle tue unità? Per ognuno tiri un dado: 4 o più colpisce il nemico.", "opz": range(0, mx + 1).map(func(x): return {"t": str(x), "n": x}), "batt": self})
				if k > 0:
					await perdite("om", k)
					await _attacco_extra("om", k, 4, true)
			"uccidere":
				var s := Forza.scelte(forza("om"))
				if s > 0:
					await _attacco_extra("om", mini(5, s), 5, true)
			"grande_schiera":
				if Forza.unita(forza("om")) >= 2 * Forza.unita(forza("pl")):
					m.nota("La grande schiera segna un colpo.", "om")
					await perdite("pl", 1)
	if await _verifica():
		return
	await _continua()


## Ordine di applicazione: iniziativa più bassa, a parità la carta del difensore.
func _ordine(cb: Dictionary) -> Array:
	var ini := func(l: String) -> int: return Dati.combat(cb[l])["ini"] if cb[l] != "" else 99
	return [att, dif] if ini.call(att) < ini.call(dif) else [dif, att]


func _colpisce(x: int, mod: int, sg: int) -> bool:
	return x == 6 or (x != 1 and x + mod >= sg)


func _attacco_extra(l: String, n: int, sg: int, _dopo := false) -> void:
	var tt := []
	var c := 0
	for i in n:
		var x := m.d6()
		tt.append(x)
		if _colpisce(x, 0, sg):
			c += 1
	m.nota("Attacco aggiuntivo: %s, %d %s." % [tt, c, "colpo" if c == 1 else "colpi"], l)
	await m.mostra("tiri_extra", {"lato": l, "tiri": tt, "sg": sg, "colpi": c})
	await perdite(Dati.altro(l), c)


func _cade(p: String) -> void:
	for l in ["pl", "om"]:
		if p in forza(l)["pers"]:
			forza(l)["pers"].erase(p)
			m.pers_stato[p] = "morto"
			m.nota("%s è eliminato." % m.nome_p(p), Dati.altro(l))


func _cade_capitano() -> void:
	var fz := forza("pl")
	var nn: Array = fz["cap"].keys()
	nn.sort()
	if not nn.is_empty():
		Forza.aggiungi(fz, nn[0], 2, -1)
		m.caduti[nn[0]][2] += 1
		m.nota("Un Capitano dei Popoli Liberi cade.", "om")


func _fatale(k: int) -> void:
	var fz := forza("om")
	var o := []
	if fz["nz"] > 0:
		o.append({"t": "Un Nazgûl", "k": "nz"})
	if "re_stregone" in fz["pers"] and k < 2 and fz["nz"] == 0:
		pass
	if k >= 2:
		for p in fz["pers"]:
			o.append({"t": m.nome_p(p), "k": p})
	if o.is_empty():
		return
	var i := 0
	if o.size() > 1:
		i = await m.chiedi("pl", {"ctx": "fatale", "titolo": "Colpo fatale", "testo": "Chi elimini?", "opz": o})
	if o[i]["k"] == "nz":
		fz["nz"] -= 1
		m.nz_riserva += 1
		m.nota("Un Nazgûl è eliminato.", "pl")
	else:
		_cade(o[i]["k"])


# ---------- perdite ----------

## Una parte toglie le perdite: Regolari, Scelte ridotte a Regolari, o (due colpi) Scelte eliminate.
func perdite(l: String, n: int, fz := {}) -> void:
	if fz.is_empty():
		fz = forza(l)
	while n > 0 and Forza.unita(fz) > 0 and not m.interrotto:
		var o := []
		var nn: Array = fz["u"].keys()
		nn.sort()
		for k in nn:
			if fz["u"][k][0] > 0:
				o.append({"t": "Togli una Regolare di " + Forza.nome_naz(k), "naz": k, "k": "r", "c": 1})
			if fz["u"][k][1] > 0:
				if m.caduti[k][0] + m.riserva[k][0] > 0:
					o.append({"t": "Riduci una Scelta di %s a Regolare" % Forza.nome_naz(k), "naz": k, "k": "e", "c": 1})
					if n >= 2:
						o.append({"t": "Togli una Scelta di %s (due colpi)" % Forza.nome_naz(k), "naz": k, "k": "ee", "c": 2})
				else:
					o.append({"t": "Togli una Scelta di %s (niente Regolari per sostituirla)" % Forza.nome_naz(k), "naz": k, "k": "ee", "c": 1})
		var i := 0
		if o.size() > 1:
			i = await m.chiedi(l, {"ctx": "perdite", "titolo": "Perdite: %d %s" % [n, "colpo" if n == 1 else "colpi"], "testo": "Scegli come assorbire i colpi.", "opz": o, "colpi": n, "forza": fz, "reg": a})
		var x: Dictionary = o[i]
		match x["k"]:
			"r":
				Forza.aggiungi(fz, x["naz"], 0, -1)
				m._perdi(x["naz"], 0)
			"e":
				_riduci(fz, x["naz"])
			"ee":
				Forza.aggiungi(fz, x["naz"], 1, -1)
				m._perdi(x["naz"], 1)
		n -= x["c"]
		await m.mostra("colpo", {"lato": l, "reg": a if l == dif else da})


func _riduci(fz: Dictionary, naz: String) -> void:
	Forza.aggiungi(fz, naz, 1, -1)
	m._perdi(naz, 1)
	if m.caduti[naz][0] > 0:
		m.caduti[naz][0] -= 1
	else:
		m.riserva[naz][0] -= 1
	Forza.aggiungi(fz, naz, 0, 1)


# ---------- fine del round e della battaglia ----------

## Armate distrutte? Restituisce true se la battaglia è finita.
func _verifica() -> bool:
	var ma := Forza.unita(fa) == 0
	var md := Forza.unita(fd) == 0
	if not ma and not md:
		return false
	finita = true
	if ma:
		m.distruggi_capi(fa, att)
	if md:
		m.distruggi_capi(fd, dif)
	esito = "pari" if ma and md else (dif if ma else att)
	m.nota({"pl": "I Popoli Liberi vincono la battaglia.", "om": "L'Ombra vince la battaglia.", "pari": "Entrambe le Armate sono distrutte."}[esito], esito)
	if md and not ma:
		if tipo == "assedio":
			if m.reg[a]["assedio"] == dif:
				m.reg[a]["assedio"] = ""
			Forza.unisci(m.reg[a][att], fa)
			fa = Forza.nuova()
			await m.conquista(a, att)
		elif tipo == "campale":
			await _avanza()
	return true


func _avanza() -> void:
	if m.reg[a]["assedio"] == dif:
		pass
	var g := {}
	if Forza.voci(fa).size() == 1 and Forza.unita(fa) == 1:
		if await m.conferma(att, "avanza", "Avanzata", "Vuoi occupare %s?" % Dati.nome(a), "Avanza", "Resta", {"batt": self}):
			g = fa.duplicate(true)
	else:
		var amm := m._parte_ammessa(fa, a)
		amm["pers"] = amm["pers"].filter(func(p): return m.livello(p) > 0)
		if Forza.unita(amm) > 0:
			g = await m.chiedi_truppe(att, amm, "avanza_truppe", "Avanzata a " + Dati.nome(a), "Quali pedine occupano la regione? (Indietro per restare)", {"min": 1, "unita": true, "reg": da, "a": a, "batt": self})
	if g.is_empty() or Forza.unita(g) == 0:
		return
	Forza.togli(fa, g)
	Forza.unisci(m.reg[a][att], g)
	await m.mostra("armata", {"da": da, "a": a, "g": g, "lato": att})
	await m.arriva(a, att)
	if att == "pl":
		for p in g["pers"]:
			m.compagno_arriva(p, a)
	await m.limite_unita(a, att)


func _rinchiudi() -> void:
	finita = true
	esito = "assedio"
	m.nota("I difensori si chiudono nella Roccaforte di %s." % Dati.nome(a), dif)
	var g := {}
	var amm := m._parte_ammessa(fa, a)
	amm["pers"] = amm["pers"].filter(func(p): return m.livello(p) > 0)
	if Forza.unita(amm) > 0:
		g = await m.chiedi_truppe(att, amm, "avanza_truppe", "Assedio di " + Dati.nome(a), "Quali pedine cingono d'assedio la Roccaforte? (Indietro per restare)", {"min": 1, "unita": true, "reg": da, "a": a, "assedio": true, "batt": self})
	if g.is_empty() or Forza.unita(g) == 0:
		return
	m.reg[a]["assedio"] = dif
	Forza.togli(fa, g)
	Forza.unisci(m.reg[a][att], g)
	await m.mostra("armata", {"da": da, "a": a, "g": g, "lato": att})
	await m.arriva(a, att)
	await m.limite_unita(a, dif)
	await m.limite_unita(a, att)


func _ritirata() -> bool:
	var vie := _vie_ritirata()
	if vie.is_empty():
		return false
	var r := await m.scegli_regione(dif, "ritirata", "Ritirata", "Dove si ritira l'Armata di %s?" % Dati.nome(a), vie, false, {"da": a, "batt": self})
	var g: Dictionary = fd.duplicate(true)
	g["pers"] = g["pers"].filter(func(p): return m.livello(p) > 0)
	Forza.togli(m.reg[a][dif], g)
	Forza.unisci(m.reg[r][dif], g)
	finita = true
	esito = "ritirata"
	m.nota("L'Armata si ritira a %s." % Dati.nome(r), dif)
	await m.mostra("armata", {"da": a, "a": r, "g": g, "lato": dif})
	await m.arriva(r, dif)
	await m.limite_unita(r, dif)
	if tipo == "campale":
		await _avanza()
	elif tipo == "sortita":
		m.reg[a]["assedio"] = ""
	return true


func _continua() -> void:
	var forzati := int(extra.get("forzati", 0))
	if round_n < forzati:
		return
	if tipo == "assedio":
		var o := [{"t": "Interrompi l'assalto"}]
		var nn: Array = fa["u"].keys()
		nn.sort()
		for n in nn:
			if fa["u"][n][1] > 0 and m.caduti[n][0] + m.riserva[n][0] > 0:
				o.append({"t": "Continua: riduci una Scelta di " + Forza.nome_naz(n), "naz": n})
		var i := 0
		if o.size() > 1:
			i = await m.chiedi(att, {"ctx": "continua_assedio", "titolo": "L'assalto", "testo": "Un assalto dura un round, ma puoi prolungarlo riducendo una Scelta a Regolare.", "opz": o, "batt": self})
		if i == 0:
			finita = true
			esito = "interrotta"
			return
		_riduci(fa, o[i]["naz"])
		return
	if not extra.get("no_stop", false):
		if not await m.conferma(att, "continua", "La battaglia di " + Dati.nome(a), "Vuoi continuare l'attacco?", "Continua", "Interrompi", {"batt": self}):
			finita = true
			esito = "interrotta"
			m.nota("L'attacco si interrompe.", att)
			return
	if puo_ritirarsi():
		if await m.conferma(dif, "ritirati", "La battaglia di " + Dati.nome(a), "Il nemico continua l'attacco: vuoi ritirarti?", "Ritirata", "Resisti", {"batt": self}):
			await _ritirata()


# ---------- scelta delle carte ----------

func carte_giocabili(l: String) -> Array:
	if l == "pl":
		if "follia_denethor" in m.tavolo["om"] and a == "minas_tirith":
			return []
		if round_n == 1 and extra.get("primo_no_carte", false) and _compagni().is_empty():
			return []
	var out := []
	for c in m.mano[l]:
		if cb_ok(l, Dati.carta(c)["cb"]):
			out.append(c)
	if l == "om" and "balrog" in m.tavolo["om"] and cb_ok("om", "flagello_durin"):
		out.append("balrog")
	return out


func cb_ok(l: String, cb: String) -> bool:
	var p := _compagni()
	var capi := Forza.capitani(forza("pl")) > 0 or not p.is_empty()
	var ra := Dati.reg(a)
	match cb:
		"resistenza", "sfida", "attacco_possente":
			return not p.is_empty()
		"morte_eroica", "colpo_improvviso", "colpo_fatale":
			return capi
		"ira_ent", "bosco_senza_nome", "tenebra_ucorni":
			return ra["naz"] == "rohan" or a in ["fangorn", "orthanc"]
		"dono", "signore_oscuro":
			return not m.in_mordor() and m.comp["reg"] == a
		"anduril":
			return "grampasso" in p or "aragorn" in p
		"lama":
			return "merry" in p or "pipino" in p
		"fuoco_segreto":
			return "gandalf" in p or "bianco" in p
		"valore", "carica":
			return Forza.scelte(forza("pl")) > 0
		"posizione":
			return ra["naz"] in Dati.NAZ_PL
		"esploratori":
			return dif == "pl" and tipo != "assedio" and (puo_rinchiudersi() or not _vie_ritirata().is_empty())
		"flagello_durin":
			return Dati.dist("moria", a) <= 2
		"alito_nero", "parole_potere":
			return forza("om")["nz"] > 0 or "re_stregone" in forza("om")["pers"]
		"crudele_morte":
			return _comando_nz() >= 2
		"terribili", "terrore", "fetore":
			return _comando_nz() >= 1
		"diavoleria":
			return forza("om")["u"].has("isengard") and (tipo == "assedio" or (dif == "om" and ra["ins"] == "roccaforte"))
		"mumakil":
			return forza("om")["u"].get("sudest", [0, 0])[1] > 0
		"uccidere":
			return Forza.scelte(forza("om")) > 0
	return true


func _scegli_carta(l: String) -> void:
	var cc := carte_giocabili(l)
	if cc.is_empty():
		return
	var o := [{"t": "Nessuna carta"}]
	for c in cc:
		o.append({"t": Dati.combat(Dati.carta(c)["cb"])["nome"], "carta": c})
	var i := await m.chiedi(l, {"ctx": "carta_battaglia", "titolo": "Carta Combattimento", "testo": "Round %d a %s: vuoi giocare una carta per il suo effetto di Combattimento?" % [round_n, Dati.nome(a)], "opz": o, "batt": self})
	if i > 0:
		carte[l] = cc[i - 1]
		m.scarti[l].append(cc[i - 1])
		if cc[i - 1] in m.mano[l]:
			m.mano[l].erase(cc[i - 1])
		else:
			m.tavolo[l].erase(cc[i - 1])
