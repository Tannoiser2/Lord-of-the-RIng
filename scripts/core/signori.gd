class_name Signori
extends RefCounted
## «I Signori della Terra di Mezzo»: dadi speciali dei Custodi e dei Servitori minori, Anelli con nome, Sméagol, il Balrog,
## Gothmog e le carte aggiunte.

var m: Motore
const CUSTODI := ["vilya", "nenya", "narya"]


func _init(motore: Motore) -> void:
	m = motore


# ---------- dadi speciali ----------

## Dadi speciali da tirare in questo turno (fase di recupero): prima toglie quelli con la stella, se è il caso.
func dadi_pronti(fp_in_caccia: int) -> Dictionary:
	for l in ["pl", "om"]:
		var x: String = m.speciali[l]
		if x.ends_with("x") and (m.in_gioco("bianco") if l == "pl" else m.stregone() != ""):
			_togli_dado(x.get_slice(":", 0))
	m.speciali = {"pl": "", "om": ""}
	if m.in_gioco("re_stregone"):
		_togli_dado("gothmog")
	for x in [["vilya", "elrond"], ["nenya", "galadriel"], ["balrog", "balrog_moria"], ["gothmog", "gothmog"]]:
		if m.pers_stato[x[1]] == "morto":
			_togli_dado(x[0])
	var out := {"pl": [], "om": []}
	if m.in_gioco("elrond"):
		out["pl"].append("vilya")
	if m.in_gioco("galadriel"):
		out["pl"].append("nenya")
	if m.narya and m.comp["guida"] == "gandalf" and (m.turno == 1 or fp_in_caccia > 0):
		out["pl"].append("narya")
	if m.in_gioco("balrog_moria"):
		out["om"].append("balrog")
	if m.in_gioco("gothmog"):
		out["om"].append("gothmog")
	for l in out:
		out[l] = out[l].filter(func(x): return not x in m.dadi_tolti)
	return out


func _togli_dado(d: String) -> void:
	if not d in m.dadi_tolti:
		m.dadi_tolti.append(d)
		m.nota("Il dado %s è tolto dal gioco." % Dati.NOMI_SPECIALI[d])


## Tira i dadi speciali: ogni parte ne tiene uno solo (l'Occhio, se è uscito) e sceglie per primo chi tira più dadi.
func tira_speciali(pronti: Dictionary) -> void:
	var ordine := ["pl", "om"]
	if m.pool["om"] - m.caccia["om"] + pronti["om"].size() > m.pool["pl"] + pronti["pl"].size():
		ordine = ["om", "pl"]
	var usciti := {"pl": [], "om": []}
	for l in ["pl", "om"]:
		for d in pronti[l]:
			usciti[l].append("%s:%s" % [d, Dati.DADI_SPECIALI[d][m.gen.randi_range(0, 5)]])
		if not usciti[l].is_empty():
			m.nota("Dadi speciali: %s." % ", ".join(usciti[l].map(func(x): return Dati.nome_dado(x))), l)
	pronti["usciti"] = usciti
	for l in ordine:
		var cc: Array = usciti[l]
		var occhi := cc.filter(func(x): return Dati.base_dado(x) == "o")
		if not occhi.is_empty():
			cc = occhi
		if cc.is_empty():
			continue
		var i := 0
		if cc.size() > 1:
			i = await m.chiedi(l, {"ctx": "dado_speciale", "titolo": "Dadi speciali", "testo": "Puoi tenere un solo dado speciale per turno%s. La stella indica che il dado può essere tolto dal gioco %s." % [": è uscito l'Occhio e sei obbligato a sceglierlo" if not occhi.is_empty() else "", "se Gandalf il Bianco è in gioco" if l == "pl" else "se il Re Stregone è in gioco"],
				"opz": cc.map(func(x): return {"t": Dati.nome_dado(x), "dado": x})})
		m.speciali[l] = cc[i]
		if Dati.base_dado(cc[i]) == "o":
			m.caccia["om"] += 1
			m.nota("L'Occhio del dado %s va nel riquadro della Caccia." % Dati.NOMI_SPECIALI[cc[i].get_slice(":", 0)], "om")
		else:
			m.dadi[l].append(cc[i])


## «Il sapere degli Anelli Elfici»: un Occhio sui dadi dei Custodi lascia cambiare un dado all'Ombra.
func sapere_anelli(pronti: Dictionary) -> void:
	if not "sapere_anelli" in m.tavolo["om"] or not pronti["usciti"]["pl"].any(func(x): return Dati.base_dado(x) == "o"):
		return
	var dd := []
	for x in m.dadi["om"]:
		if not ":" in x and not x in dd:
			dd.append(x)
	if dd.is_empty():
		return
	var i := await m.chiedi("om", {"ctx": "sapere_da", "titolo": "Il sapere degli Anelli Elfici", "testo": "Un Custode ha attirato l'Occhio: puoi cambiare un tuo dado in un altro risultato.", "opz": dd.map(func(x): return {"t": Dati.NOMI_DADO[x], "dado": x}), "annulla": true})
	if i < 0:
		return
	var rr := ["p", "e", "r", "v", "re", "o"].filter(func(x): return x != dd[i])
	var j := await m.chiedi("om", {"ctx": "sapere_a", "titolo": "Il sapere degli Anelli Elfici", "testo": "In quale risultato lo trasformi?", "opz": rr.map(func(x): return {"t": Dati.NOMI_DADO[x], "dado": x})})
	m.dadi["om"].erase(dd[i])
	if rr[j] == "o":
		m.caccia["om"] += 1
	else:
		m.dadi["om"].append(rr[j])
	m.nota("Il sapere degli Anelli Elfici: un dado %s diventa %s." % [Dati.NOMI_DADO[dd[i]], Dati.NOMI_DADO[rr[j]]], "om")


# ---------- Sméagol e la Caccia ----------

func perdi_smeagol() -> void:
	if not "smeagol" in m.comp["comp"]:
		return
	m.comp["comp"].erase("smeagol")
	m.pers_stato["smeagol"] = "morto"
	m.nota("Sméagol è scartato: «Lo avremo» entra in gioco.", "om")
	await m.mostra("perdita", {"pers": "smeagol"})
	m.tavolo["om"].append("lo_avremo")
	await m.scegli_guida()
	m.controlla_tavolo()


func entra_smeagol() -> void:
	m.nota("Tessera Caccia: «Sméagol»: il danno è 0.", "pl")
	if "smeagol" in m.comp["comp"]:
		return
	m.pers_stato["smeagol"] = "compagnia"
	m.comp["comp"].append("smeagol")
	m.nota("Sméagol si unisce alla Compagnia e ne diventa la Guida.", "pl")
	await m.scegli_guida()
	await m.mostra("personaggio", {"pers": "smeagol", "reg": m.comp["reg"]})


func non_torneremo(q: Dictionary) -> void:
	if not "non_torneremo" in m.tavolo["om"] or not q["orig"] in ["caccia", "mordor"]:
		return
	var o := [{"t": "Niente"}, {"t": "Scarta «Non torneremo indietro»", "carta": "non_torneremo"}]
	for c in m.mano["om"]:
		if Dati.carta(c)["mazzo"] == "om_p":
			o.append({"t": "Scarta «%s»" % Dati.carta(c)["nome"], "carta": c})
	var i := await m.chiedi("om", {"ctx": "non_torneremo", "titolo": "Non torneremo indietro", "testo": "È uscita una tessera Sméagol: scarta una carta per aggiungere due punti Corruzione.", "opz": o})
	if i == 0:
		return
	if i == 1:
		m.scarta_tavolo("om", "non_torneremo")
	else:
		m.scarta_mano("om", o[i]["carta"])
	await m.corruzione(2, "Non torneremo indietro")


## Nenya e «Lo avremo» possono cambiare la tessera appena pescata. Restituisce la tessera da risolvere.
func cambia_tessera(t: String, q: Dictionary) -> String:
	while t == "O" and m.in_gioco("galadriel") and m.anelli_n["nenya"] == "pl" and q["orig"] in ["caccia", "mordor", "balrog"]:
		if not await m.conferma("pl", "nenya", "Nenya, l'Anello di Diamante", "È uscito un Occhio: vuoi usare l'Anello Nenya per annullarlo e pescare un'altra tessera? L'Occhio è tolto dal gioco.", "Usa Nenya", "No", {"q": q}):
			break
		await m.spendi_anello("pl", "nenya")
		m.tess_tolte.append(t)
		t = await m._estrai(q)
	if t != "" and t != "smeagol" and "lo_avremo" in m.tavolo["om"] and m.comp["guida"] == "gollum":
		if await m.conferma("om", "lo_avremo", "Lo avremo", "È uscita la tessera %s. Vuoi scartare «Lo avremo» per pescarne un'altra al suo posto?" % m.nome_tessera(t), "Pescane un'altra", "Tieni questa", {"tess": t, "q": q}):
			m.scarta_tavolo("om", "lo_avremo")
			m.scarti["om"].erase("lo_avremo")
			var t2 := await m._estrai(q)
			m.sacchetto.append(t)
			t = t2
	return t


func dopo_dichiarazione(r: String, salva: bool) -> void:
	var rocc: bool = Dati.reg(r)["ins"] == "roccaforte"
	if salva:
		await perdi_smeagol()
		if rocc:
			m.scarta_tavolo("om", "capitano_disperazione")
	if m.in_gioco("re_angmar") and not (salva and rocc) and m.dove("re_angmar") != r and not m.finita():
		if await m.conferma("om", "vede_e_sa", "Vede e sa", "La Compagnia si è dichiarata a %s: il Re Stregone la raggiunge?" % Dati.nome(r), "Raggiungila", "Resta dov'è"):
			await m.sposta_pers(["re_angmar"], m.dove("re_angmar"), r, "om")


## La Compagnia, dichiarata o rivelata, ha toccato la regione del Balrog o una Roccaforte dell'Ombra.
func fuoco_ombra(via: Array) -> void:
	if m.in_gioco("balrog_moria") and m.dove("balrog_moria") in via and not m.finita():
		m.nota("Fuoco e Ombra: la Compagnia incontra il Balrog.", "om")
		await m.tessera({"orig": "balrog", "no_riv": true})
	if "porte_chiuse" in m.tavolo["om"] and not m.finita():
		var rr := via.filter(func(r): return Dati.reg(r)["ins"] == "roccaforte" and Dati.reg(r)["lato"] == "om" and m.reg[r]["ctrl"] == "om")
		if not rr.is_empty() and await m.conferma("om", "porte_chiuse", "Le porte sono chiuse", "La Compagnia ha toccato %s: vuoi scartare «Le porte sono chiuse» per pescare un'altra tessera Caccia?" % Dati.nome(rr[0]), "Pesca una tessera", "Aspetta"):
			m.scarta_tavolo("om", "porte_chiuse")
			await m.tessera({"orig": "porte", "no_riv": true})


# ---------- personaggi ----------

func entra_balrog() -> void:
	m.balrog_attivo = false
	if m.reg["moria"]["ctrl"] == "om" and m.reg["moria"]["assedio"] == "" and not m.ha_armata("moria", "pl"):
		await m.eventi._uno_o_scelta("om", "sauron", "moria")
	m.avanza("elfi")
	m.avanza("nani")


func attiva_balrog() -> void:
	if m.balrog_attivo:
		await _usa_balrog()
		return
	m.balrog_attivo = true
	m.nota("Il Balrog si risveglia: ora è di Livello 2 e può lasciare Moria.", "om")
	await m.mostra("personaggio", {"pers": "balrog_moria", "reg": m.dove("balrog_moria")})


func _con(p: String) -> Callable:
	return func(r): return p in m.reg[r]["om"]["pers"]


func _usa_balrog() -> void:
	await _usa_armata("balrog_moria", true)


## Muovi o attacca con l'Armata di un personaggio (o muovi lui solo).
func _usa_armata(p: String, solo: bool) -> void:
	var o := [{"t": "Niente", "k": "no"}]
	if not m.armate_mobili("om", true).filter(_con(p)).is_empty():
		o.append({"t": "Muovi l'Armata con " + m.nome_p(p), "k": "m"})
	if not m.attacchi("om", false, _con(p)).is_empty():
		o.append({"t": "Attacca con l'Armata", "k": "a"})
	if solo and m.reg[m.dove(p)]["assedio"] != "om":
		o.append({"t": "Muovi " + m.nome_p(p) + " da solo", "k": "s"})
	if o.size() == 1:
		return
	var i := await m.chiedi("om", {"ctx": "muovi_o_attacca", "titolo": m.nome_p(p), "testo": "Che cosa fa?", "opz": o, "pers": p})
	match o[i]["k"]:
		"m":
			await m._az_muovi("om", true, 1, _con(p))
		"a":
			await m.attacca_scelta("om", false, _con(p))
		"s":
			var da := m.dove(p)
			var rg := m.raggiungibili(da, m.livello(p), "om")
			var dd := m.dest_nazgul().filter(func(r): return r != da and rg.has(r))
			var a := await m.scegli_regione("om", "servo_a", m.nome_p(p), "Dove va?", dd, true, {"pers": p})
			if a != "":
				await m.sposta_pers([p], da, a, "om")


func ferma_balrog() -> void:
	m.balrog_attivo = false
	m.nota("Il Balrog torna inattivo.", "pl")
	if m.dove("balrog_moria") != "moria":
		m.elimina_pers("balrog_moria")


# ---------- azioni con i dadi ----------

func azioni(lato: String, d: String, b: String) -> Array:
	var o := []
	if lato == "pl":
		var g := m.dove("gandalf") if m.narya and m.in_gioco("gandalf") else ""
		if g != "" and m.anelli_n["narya"] == "pl" and Dati.e_insediamento(g) and Dati.reg(g)["lato"] == "pl" and m.reg[g]["ctrl"] == "pl" and not m.in_guerra(Dati.reg(g)["naz"]):
			o.append({"t": "Narya il Grande: %s va subito in guerra (usi l'Anello Narya)" % Dati.NOMI_NAZ[Dati.reg(g)["naz"]], "k": "narya", "naz": Dati.reg(g)["naz"], "sig": 1})
		if m.balrog_attivo and m.in_gioco("balrog_moria"):
			var r := m.dove("balrog_moria")
			if b == "w" or (b == "p" and (m.dove("gandalf") == r or m.dove("bianco") == r)):
				o.append({"t": "Ferma il Balrog" + ("" if r == "moria" else " (è eliminato)"), "k": "ferma_balrog", "sig": 1})
		if "porte_chiuse" in m.tavolo["om"] and (b == "w" or (b == "p" and m.comp["guida"] in ["gandalf", "gollum"])):
			o.append({"t": "Fai scartare «Le porte sono chiuse»", "k": "via_carta", "carta_t": "porte_chiuse", "sig": 1})
		if "sapere_anelli" in m.tavolo["om"] and (b == "w" or m.anelli["pl"] > 0):
			o.append({"t": "Fai scartare «Il sapere degli Anelli Elfici»" + ("" if b == "w" else " (con un Anello Elfico)"), "k": "via_carta", "carta_t": "sapere_anelli", "anello": b != "w", "sig": 1})
		return o
	if b == "b" and m.in_gioco("balrog_moria"):
		o.append({"t": "Risveglia il Balrog" if not m.balrog_attivo else "Usa il Balrog", "k": "balrog", "sig": 1})
	if b in ["r", "re"]:
		if m.in_gioco("gothmog"):
			var r := m.dove("gothmog")
			if m.ha_armata(r, "om") and m.libera(r, "om") and m.reg[r]["assedio"] != "om":
				if m.riserva["sauron"][0] > 0 and Forza.unita(m.reg[r]["om"]) < 10:
					o.append({"t": "Gothmog: recluta una Regolare di Sauron a " + Dati.nome(r), "k": "gothmog", "m": 0, "sig": 1})
				if m.riserva["sauron"][1] > 0 and m.reg[r]["om"]["u"].get("sauron", [0, 0])[0] > 0:
					o.append({"t": "Gothmog: una Regolare di Sauron diventa Scelta a " + Dati.nome(r), "k": "gothmog", "m": 1, "sig": 1})
		if m.in_gioco("numenoreano") and not m.bocca_usata and m.ha_armata(m.dove("numenoreano"), "om"):
			var filtro := _con("numenoreano")
			if not m.armate_mobili("om", true).filter(filtro).is_empty() or not m.attacchi("om", true, filtro).is_empty():
				o.append({"t": "Grande stregoneria: usa l'Armata della Bocca di Sauron", "k": "stregoneria", "sig": 1})
	return o


func esegui(d: String, a: Dictionary) -> bool:
	match a["k"]:
		"narya":
			await m.spendi_anello("pl", "narya")
			m.attiva_naz(a["naz"], "compagno")
			m.attiva[a["naz"]] = true
			m.pol[a["naz"]] = 0
			m.nota("Narya il Grande: %s è in guerra." % Dati.NOMI_NAZ[a["naz"]], "pl")
			await m.mostra("politica", {"naz": a["naz"]})
		"ferma_balrog":
			ferma_balrog()
		"via_carta":
			if a.get("anello", false):
				await m.spendi_anello("pl")
			m.scarta_tavolo("om", a["carta_t"])
		"balrog":
			await attiva_balrog()
		"gothmog":
			var r := m.dove("gothmog")
			if a["m"] == 0:
				await m.recluta("sauron", 0, r)
			else:
				await m.promuovi(r, "sauron", 1)
		"stregoneria":
			m.bocca_usata = true
			await _usa_armata("numenoreano", false)
	return true


# ---------- carte Evento ----------

func puo(c: String) -> bool:
	match c:
		"tre_anelli":
			return m.anelli_n.values().any(func(x): return x != "pl")
		"vento_ovest":
			return not m.tavolo["om"].is_empty() or not m.mano["om"].is_empty()
		"raminghi_nord":
			return not _ombra_nord().is_empty()
		"arriva_balrog":
			return m.in_gioco("balrog_moria")
		"non_torneremo":
			return "smeagol" in m.comp["comp"]
		"capitano_disperazione":
			return m.stregone() != "" and m.comp["guida"] != "gollum"
		"follia_orrore":
			return m.in_guerra("sauron") and not _bersagli_follia().is_empty()
		"ombra_dol_guldur":
			return m.reg["dol_guldur"]["om"]["nz"] > 0 or Dati.c_e_stregone(m.reg["dol_guldur"]["om"]["pers"])
	return true


func _ombra_nord() -> Array:
	var rr := m.reg.keys().filter(func(r): return m.ha_armata(r, "om") and (Dati.reg(r)["naz"] == "nord" or Dati.vicini(r).any(func(v): return Dati.reg(v)["naz"] == "nord")))
	rr.sort()
	return rr


func _rocc_sauron() -> Array:
	return m.reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "sauron" and Dati.reg(r)["ins"] == "roccaforte")


func _bersagli_follia() -> Array:
	var ss := _rocc_sauron()
	var rr := m.reg.keys().filter(func(r): return m.ha_armata(r, "pl") and (r in ss or Dati.vicini(r).any(func(v): return v in ss)))
	rr.sort()
	return rr


func gioca(c: String) -> void:
	match c:
		"sentieri_sicuri":
			await m.corruzione(-1, "Sentieri sicuri nel buio")
			var tt := ["lo_avremo", "non_torneremo"].filter(func(x): return x in m.tavolo["om"])
			if not tt.is_empty():
				var i := 0
				if tt.size() > 1:
					i = await m.chiedi("pl", {"ctx": "scarta_nemica", "titolo": "Sentieri sicuri nel buio", "testo": "Quale carta dell'Ombra scarti?", "opz": tt.map(func(x): return {"t": Dati.carta(x)["nome"], "carta": x})})
				m.scarta_tavolo("om", tt[i])
				m.scarti["om"].erase("lo_avremo")
		"conosci_strada":
			m.sacchetto.append_array(["smeagol", "smeagol"])
			m.nota("Due tessere Sméagol entrano nella Riserva di Caccia.", "pl")
		"tre_anelli":
			var k := await m.eventi._tira("pl", 3, 5, "Tre Anelli")
			for x in k:
				var nn: Array = m.anelli_n.keys().filter(func(n): return m.anelli_n[n] == "fuori")
				if nn.is_empty():
					nn = m.anelli_n.keys().filter(func(n): return m.anelli_n[n] == "om")
				if nn.is_empty():
					break
				var i := 0
				if nn.size() > 1:
					i = await m.chiedi("pl", {"ctx": "quale_anello", "riprendi": true, "titolo": "Tre Anelli per i re degli Elfi", "testo": "Quale Anello riprendi?", "opz": nn.map(func(n): return {"t": Dati.NOMI_SPECIALI[n], "anello": n})})
				if m.anelli_n[nn[i]] == "om":
					m.anelli["om"] -= 1
				m.anelli_n[nn[i]] = "pl"
				m.anelli["pl"] += 1
				m.nota("I Popoli Liberi riprendono l'Anello %s." % Dati.NOMI_SPECIALI[nn[i]], "pl")
		"vento_ovest":
			var tt: Array = m.tavolo["om"].duplicate()
			if not tt.is_empty():
				var i := 0
				if tt.size() > 1:
					i = await m.chiedi("pl", {"ctx": "scarta_nemica", "titolo": "Vento dall'Ovest", "testo": "Quale carta sul tavolo scarti?", "opz": tt.map(func(x): return {"t": Dati.carta(x)["nome"], "carta": x})})
				m.scarta_tavolo("om", tt[i])
				m.scarti["om"].erase("lo_avremo")
			else:
				tt = m.mano["om"].duplicate()
				var i := await m.chiedi("pl", {"ctx": "scarta_nemica", "titolo": "Vento dall'Ovest", "testo": "Questa è la mano dell'Ombra: scegli una carta da scartare.", "opz": tt.map(func(x): return {"t": Dati.carta(x)["nome"], "carta": x})})
				m.scarta_mano("om", tt[i])
				m.nota("Vento dall'Ovest: l'Ombra scarta «%s»." % Dati.carta(tt[i])["nome"], "pl")
		"ogni_poco":
			for r in ["pelargir", "lossarnach", "lamedon"]:
				if m.recl_carta(r, "pl"):
					await m.recluta("gondor", 0, r)
					await m.limite_unita(r, "pl")
			await m.pesca("pl", "pl_s")
		"raminghi_nord":
			var r := await m.scegli_regione("pl", "bersaglio_pl", "I Raminghi del Nord", "Quale Armata dell'Ombra colpiscono?", _ombra_nord())
			await m.eventi._colpisci("om", r, await m.eventi._tira("pl", 3, 5, "I Raminghi del Nord"), false)
			var dd := Dati.vicini(r).filter(func(v): return Dati.reg(v)["naz"] == "nord" and m.libera(v, "pl") and m.reg[v]["assedio"] != "pl")
			dd.sort()
			if not dd.is_empty():
				var a := await m.scegli_regione("pl", "recluta_dove", "I Raminghi del Nord", "Dove si radunano?", dd, false, {"naz": "nord"})
				await m.eventi._uno_o_scelta("pl", "nord", a)
				if m.ha_armata(a, "pl"):
					await m.recluta("nord", 2, a)
		"arriva_balrog":
			await attiva_balrog()
		"follia_orrore":
			var r := await m.scegli_regione("om", "bersaglio_om", "Follia e orrore", "Quale Armata colpisci?", _bersagli_follia())
			var assediata: bool = m.reg[r]["assedio"] == "pl" and r in _rocc_sauron()
			await m.eventi._colpisci("pl", r, await m.eventi._tira("om", 3, 5, "Follia e orrore"), false)
			if assediata:
				await m.recluta("sauron", 0, r, 2)
				await m.limite_unita(r, "om")
			else:
				var dd := Dati.vicini(r).filter(func(v): return m.libera(v, "om") and m.reg[v]["assedio"] != "om")
				dd.sort()
				if not dd.is_empty():
					var a := await m.scegli_regione("om", "recluta_dove", "Follia e orrore", "Dove recluti due Regolari di Sauron?", dd, false, {"naz": "sauron"})
					await m.recluta("sauron", 0, a, 2)
					await m.arriva(a, "om")
					await m.limite_unita(a, "om")
		"ombra_dol_guldur":
			var fz: Dictionary = m.reg["dol_guldur"]["om"]
			var n: int = fz["nz"]
			for p in fz["pers"]:
				if p in Dati.STREGONI:
					n += int(Dati.pers(p)["com"])
			n = mini(mini(5, n), 10 - Forza.unita(fz))
			if n > 0:
				await m.recluta("sauron", 0, "dol_guldur", n)
			await m.eventi._muovi_o_attacca(func(r): return r == "dol_guldur", 1)
