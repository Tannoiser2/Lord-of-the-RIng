class_name Motore
extends RefCounted
## Motore di La Guerra dell'Anello, seconda edizione: stato della partita e regole complete.
##
## Non conosce l'interfaccia. Quando serve una scelta chiama `chiedi(lato, richiesta)`, che la gira al controllore
## di quella parte (persona, IA o rete) e ne riceve un numero intero. Tutti i tiri e i mescolamenti usano il seme della
## partita: con lo stesso seme e le stesse risposte la partita è identica (salvataggi, online e replay finale).

var gen := RandomNumberGenerator.new()
var seme := 0
var controllori := {}
var vista                       # facoltativa: riceve gli avvisi (animazioni) con mostra(tipo, dati)
var copione: Array = []         # risposte da ripetere (ripresa di una partita salvata)
var mosse: Array = []           # tutte le risposte date
var diario: Array = []
var eventi: Eventi
var signori: Signori            # regole dell'espansione «I Signori della Terra di Mezzo»
var guerrieri: Guerrieri         # regole dell'espansione «I Guerrieri della Terra di Mezzo»
var opz := {"lome": false, "wome": false}   # espansioni in gioco
var speciali := {"pl": "", "om": ""}        # dado speciale scelto nel turno
var dadi_tolti: Array = []                  # dadi speciali tolti dal gioco
var anelli_n := {"vilya": "pl", "nenya": "pl", "narya": "pl"}   # dove si trova ogni Anello: pl, om, fuori
var balrog_attivo := false
var narya := false                          # Gandalf è il Custode di Narya
var stregone_cambiato := false
var vilya_ora := false                      # il prossimo dado usato resta disponibile (Anello Vilya)

var reg := {}                   # regione -> {pl, om, ctrl, assedio}
var riserva := {}
var caduti := {}
var nz_riserva := Dati.NAZGUL_RISERVA
var pol := {}
var attiva := {}
var comp := {}                  # la Compagnia: reg, passi, riv, mordor, corr, comp, guida, gollum
var pool := {"pl": 4, "om": 7}
var dadi := {"pl": [], "om": []}
var caccia := {"om": 0, "pl": 0}
var anelli := {"pl": 3, "om": 0}
var anello_usato := {"pl": false, "om": false}
var mazzi := {}
var scarti := {"pl": [], "om": []}
var mano := {"pl": [], "om": []}
var tavolo := {"pl": [], "om": []}
var sacchetto: Array = []
var tess_usate: Array = []
var tess_tolte: Array = []
var tess_attesa: Array = []     # tessere speciali in gioco, prima di Mordor
var pers_stato := {}            # personaggio -> "gioco", "morto", "attesa"
var servitore_visto := false
var bocca_usata := false
var turno := 0
var fase := ""
var di_turno := "pl"
var mossa_mordor := false
var vincitore := ""
var motivo := ""
var batt := {}                  # battaglia in corso (per la vista)
var interrotto := false
var osserva := Callable()       # facoltativa: riceve tutti gli avvisi, anche durante il copione (replay finale)


func _init() -> void:
	eventi = Eventi.new(self)
	signori = Signori.new(self)
	guerrieri = Guerrieri.new(self)


# ---------- preparazione ----------

func prepara(p_seme: int, p_opz := {}) -> void:
	seme = p_seme
	opz = {"lome": bool(p_opz.get("lome", false)), "wome": bool(p_opz.get("wome", false))}
	gen.seed = seme
	for r in Dati.regioni():
		var d := Dati.reg(r)
		reg[r] = {"pl": Forza.nuova(), "om": Forza.nuova(), "ctrl": d["lato"], "assedio": ""}
		var ini: Array = d["inizio"]
		if ini[0] + ini[1] + ini[2] > 0:
			var naz: String = d["naz"] if d["naz"] != "" else "gondor"
			var l := lato_naz(naz)
			for t in 2:
				if ini[t] > 0:
					Forza.aggiungi(reg[r][l], naz, t, int(ini[t]))
			if ini[2] > 0:
				if l == "om":
					reg[r][l]["nz"] = int(ini[2])
				else:
					Forza.aggiungi(reg[r][l], naz, 2, int(ini[2]))
	for n in Dati.RISERVE:
		riserva[n] = Dati.RISERVE[n].duplicate()
		caduti[n] = [0, 0, 0]
		pol[n] = Dati.POLITICA[n]
		attiva[n] = n == "elfi" or n in Dati.NAZ_OM
	comp = {"reg": "rivendell", "passi": 0, "riv": false, "mordor": -1, "corr": 0, "comp": Dati.COMPAGNI.duplicate(), "guida": "gandalf", "mare": false}
	for p in ["bianco", "aragorn", "saruman", "re_stregone", "bocca"]:
		pers_stato[p] = "attesa"
	for c in Dati.COMPAGNI:
		pers_stato[c] = "compagnia"
	for m in ["pl_p", "pl_s", "om_p", "om_s"]:
		mazzi[m] = []
	if opz["wome"]:
		mazzi["pl_f"] = []
		mazzi["om_f"] = []
		pers_stato["barbalbero"] = "attesa"
	for c in Dati.carte():
		if c["mazzo"] in mazzi and carta_usata(c):
			for k in int(c.get("copie", 1)):
				mazzi[c["mazzo"]].append(c["id"])
	for m in mazzi:
		mescola(mazzi[m])
	sacchetto = Dati.SACCHETTO.duplicate()
	if opz["lome"]:
		sacchetto.append_array(["smeagol", "smeagol"])
		for p in ["elrond", "galadriel", "smeagol", "balrog_moria", "gothmog", "numenoreano", "re_angmar"]:
			pers_stato[p] = "attesa"


## La carta fa parte della partita, con le espansioni scelte?
func carta_usata(c: Dictionary) -> bool:
	if c["set"] != "base":
		return opz[c["set"]] and c["id"] != "lo_avremo"
	return not (opz["lome"] and c["id"] == "balrog") and not (opz["wome"] and c["id"] in Guerrieri.TOLTE)


func mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := gen.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func d6() -> int:
	return gen.randi_range(1, 6)


# ---------- dialogo con i controllori ----------

## Una scelta. req: {ctx, titolo, testo, opz: [{t, reg?, carta?, dado?}], annulla}. Risponde l'indice, -1 = indietro.
func chiedi(lato: String, req: Dictionary) -> int:
	if interrotto:
		return -1 if req.get("annulla", false) else 0
	var r: int
	if mosse.size() < copione.size():
		r = int(copione[mosse.size()])
	else:
		r = int(await controllori[lato].decide(self, lato, req))
	if req.has("voci"):
		mosse.append(r)
		return r
	if r < 0 and not req.get("annulla", false):
		r = 0
	if r >= req["opz"].size():
		r = 0
	mosse.append(r)
	return r


## Sceglie una parte di una forza. Risponde una Forza (o {} se annullato). regola: "unita" = almeno un'unità.
func chiedi_truppe(lato: String, f: Dictionary, ctx: String, titolo: String, testo: String, extra := {}) -> Dictionary:
	var vv := Forza.voci(f)
	var req := {"ctx": ctx, "titolo": titolo, "testo": testo, "voci": vv, "opz": [], "annulla": extra.get("annulla", true), "min": extra.get("min", 1),
		"max": extra.get("max", 99), "capo": extra.get("capo", false), "reg": extra.get("reg", "")}
	req.merge(extra)
	var r := await chiedi(lato, req)
	if r < 0:
		return {}
	return Forza.decodifica(vv, r)


func conferma(lato: String, ctx: String, titolo: String, testo: String, si := "Sì", no := "No", extra := {}) -> bool:
	var q := {"ctx": ctx, "titolo": titolo, "testo": testo, "opz": [{"t": si}, {"t": no}]}
	q.merge(extra)
	return await chiedi(lato, q) == 0


func scegli_regione(lato: String, ctx: String, titolo: String, testo: String, rr: Array, annulla := false, extra := {}) -> String:
	if rr.is_empty():
		return ""
	if rr.size() == 1 and not annulla:
		return rr[0]
	var o := []
	for r in rr:
		o.append({"t": Dati.nome(r), "reg": r})
	var q := {"ctx": ctx, "titolo": titolo, "testo": testo, "opz": o, "annulla": annulla}
	q.merge(extra)
	var i := await chiedi(lato, q)
	return "" if i < 0 else rr[i]


func nota(t: String, lato := "") -> void:
	diario.append({"t": t, "l": lato, "n": turno})
	if vista != null:
		vista.nota(t, lato)


func mostra(tipo: String, d := {}) -> void:
	if osserva.is_valid():
		osserva.call(tipo, d)
	if vista != null and not interrotto and mosse.size() >= copione.size():
		await vista.mostra(tipo, d)


# ---------- domande sullo stato ----------

func lato_naz(n: String) -> String:
	return "pl" if n in Dati.NAZ_PL else "om"


func f(r: String, lato: String) -> Dictionary:
	return reg[r][lato]


func ha_armata(r: String, lato: String) -> bool:
	return Forza.unita(reg[r][lato]) > 0


func in_guerra(n: String) -> bool:
	return pol[n] == 0


func in_gioco(p: String) -> bool:
	return pers_stato.get(p, "") == "gioco"


func dove(p: String) -> String:
	for r in reg:
		if p in reg[r]["pl"]["pers"] or p in reg[r]["om"]["pers"]:
			return r
	if p in guerrieri.faz["morti"]["pers"]:
		return guerrieri.dove_morti()
	return ""


func assediata(r: String, lato: String) -> bool:
	return reg[r]["assedio"] == lato


## Regione libera per una parte: senza Armate nemiche né Insediamenti in mano al nemico
## (una Roccaforte nemica assediata da una propria Armata lascia libera la regione).
func libera(r: String, lato: String) -> bool:
	var n := Dati.altro(lato)
	if reg[r]["assedio"] == n:
		return true
	if ha_armata(r, n):
		return false
	return not (Dati.e_insediamento(r) and reg[r]["ctrl"] == n)


## Libera per il movimento delle Armate: anche un Insediamento nemico, purché senza unità nemiche.
func libera_movimento(r: String, lato: String) -> bool:
	var n := Dati.altro(lato)
	if reg[r]["assedio"] == n:
		return true
	return not ha_armata(r, n)


func protetta(r: String) -> bool:
	if "potere_grande" in tavolo["pl"] and r in ["lorien", "rivendell", "grey_havens"]:
		return true
	return "bombadil" in tavolo["pl"] and r in ["old_forest", "shire", "buckland"]


func conquistata(r: String) -> bool:
	return Dati.e_insediamento(r) and reg[r]["ctrl"] != Dati.reg(r)["lato"]


## Una forza può entrare (per confini politici) nella regione r?
func politica_ok(fz: Dictionary, r: String) -> bool:
	var nr: String = Dati.reg(r)["naz"]
	if nr == "":
		return true
	for n in fz["u"]:
		if not in_guerra(n) and n != nr:
			return false
	for n in fz["cap"]:
		if not in_guerra(n) and n != nr:
			return false
	return true


func puo_muovere_in(fz: Dictionary, lato: String, r: String) -> bool:
	if not libera_movimento(r, lato) or reg[r]["assedio"] == lato:
		return false
	if lato == "om" and protetta(r):
		return false
	return politica_ok(fz, r)


func punti(lato: String) -> int:
	var n := 0
	for r in reg:
		var d := Dati.reg(r)
		if d["pv"] > 0 and reg[r]["ctrl"] == lato and d["lato"] != lato:
			n += int(d["pv"])
	return n


## Il Re Stregone in gioco (una delle due versioni), o "".
func stregone() -> String:
	for p in Dati.STREGONI:
		if in_gioco(p):
			return p
	return ""


func sar_ok() -> bool:
	return in_gioco("saruman")


func ha_capo(fz: Dictionary) -> bool:
	return Forza.ha_capo(fz, sar_ok()) or (balrog_attivo and "balrog_moria" in fz["pers"])


## Parte di una forza che può combattere (unità di Nazioni in guerra, con capitani e personaggi).
func belligerante(fz: Dictionary) -> Dictionary:
	var g: Dictionary = fz.duplicate(true)
	for n in fz["u"]:
		if not in_guerra(n):
			g["u"].erase(n)
	for n in fz["cap"]:
		if not in_guerra(n):
			g["cap"].erase(n)
	return g


func livello(p: String) -> int:
	if p == "barbalbero":
		return 2 if guerrieri.ent_marciato else 0
	if p == "balrog_moria":
		return 2 if balrog_attivo else 0
	if p == "smeagol":
		var l := 0
		for c in comp["comp"]:
			if c != "smeagol":
				l = maxi(l, int(Dati.pers(c)["liv"]))
		return l
	return int(Dati.pers(p)["liv"])


## Livello ai fini delle carte Combattimento.
func livello_cb(p: String) -> int:
	return 3 if p in ["elrond", "galadriel"] else livello(p)


func nome_p(p: String) -> String:
	return Dati.pers(p)["nome"]


func in_mordor() -> bool:
	return comp["mordor"] >= 0


# ---------- politica ----------

func attiva_naz(n: String, motivo_c := "") -> void:
	if attiva[n]:
		return
	if n == "rohan" and "vermilinguo" in tavolo["om"] and not motivo_c in ["compagno", "compagnia", "attacco_rohan"]:
		return
	attiva[n] = true
	nota("%s: la Nazione è attiva." % Dati.NOMI_NAZ[n].capitalize(), "pl")
	if n == "rohan" and "vermilinguo" in tavolo["om"]:
		scarta_tavolo("om", "vermilinguo")


func puo_avanzare(n: String) -> bool:
	return pol[n] > 0 and not (pol[n] == 1 and not attiva[n])


func avanza(n: String, causa := "") -> bool:
	if not puo_avanzare(n):
		return false
	pol[n] -= 1
	nota("%s avanza sul Tracciato Politico%s." % [Dati.NOMI_NAZ[n].capitalize(), ": è in guerra" if pol[n] == 0 else ""], lato_naz(n))
	if causa in ["attacco", "abilita"] and n in Dati.NAZ_PL and "minacce" in tavolo["om"]:
		scarta_tavolo("om", "minacce")
	return true


# ---------- carte ----------

func tipo_carta(id: String) -> String:
	return Dati.carta(id)["dado"]


func pesca(lato: String, mazzo: String, n := 1) -> void:
	for i in n:
		if mazzi[mazzo].is_empty() and mazzo.ends_with("_f"):
			guerrieri._rimescola(lato, guerrieri._scartate(lato))
		if mazzi[mazzo].is_empty():
			continue
		var c: String = mazzi[mazzo].pop_back()
		mano[lato].append(c)
		await mostra("pesca", {"lato": lato, "carta": c})


func limite_mano(lato: String) -> void:
	for faz in ([false, true] if opz["wome"] else [false]):
		while true:
			var cc = mano[lato].filter(func(c): return Dati.carta(c)["mazzo"].ends_with("_f") == faz)
			if cc.size() <= (4 if faz else 6):
				break
			var o := []
			for c in cc:
				o.append({"t": Dati.carta(c)["nome"], "carta": c})
			var i := await chiedi(lato, {"ctx": "scarta_eccesso", "titolo": "Troppe carte", "testo": "Hai più di %s: scegli quella da scartare." % ("quattro carte Fazione" if faz else "sei carte"), "opz": o})
			mano[lato].erase(cc[i])
			scarti[lato].append(cc[i])


func scarta_mano(lato: String, id: String) -> void:
	mano[lato].erase(id)
	scarti[lato].append(id)


func scarta_tavolo(lato: String, id: String) -> void:
	if id in tavolo[lato]:
		tavolo[lato].erase(id)
		scarti[lato].append(id)
		nota("«%s» è scartata." % Dati.carta(id)["nome"], lato)


## Carte sul tavolo la cui condizione non è più valida.
func controlla_tavolo() -> void:
	if not "gandalf" in comp["comp"]:
		scarta_tavolo("pl", "bastone")
	if not "boromir" in comp["comp"]:
		scarta_tavolo("pl", "corno")
	if not "gimli" in comp["comp"] and not "legolas" in comp["comp"]:
		scarta_tavolo("pl", "ascia_arco")
	if "ultima_battaglia" in tavolo["pl"]:
		var r := dove("aragorn")
		if r == "" or not ha_armata(r, "pl") or Dati.reg(r)["naz"] in Dati.NAZ_PL:
			scarta_tavolo("pl", "ultima_battaglia")
	if opz["wome"]:
		guerrieri.controlla()
	if not sar_ok():
		scarta_tavolo("om", "vermilinguo")
		scarta_tavolo("om", "palantir")
	if reg["minas_tirith"]["assedio"] != "pl":
		scarta_tavolo("om", "follia_denethor")


# ---------- pedine ----------

func recluta(naz: String, tipo: int, r: String, n := 1) -> int:
	var l := lato_naz(naz)
	var k := mini(n, riserva[naz][tipo])
	if k <= 0:
		return 0
	riserva[naz][tipo] -= k
	Forza.aggiungi(reg[r][l], naz, tipo, k)
	nota("%s: %d %s di %s." % [Dati.nome(r), k, ["Regolari", "Scelte", "Capitani"][tipo] if k > 1 else ["Regolare", "Scelta", "Capitano"][tipo], Forza.nome_naz(naz)], l)
	await mostra("recluta", {"reg": r, "lato": l})
	return k


func recluta_nz(r: String, n := 1) -> int:
	var k := mini(n, nz_riserva)
	if k > 0:
		nz_riserva -= k
		reg[r]["om"]["nz"] += k
		nota("%s: %d Nazgûl." % [Dati.nome(r), k], "om")
		await mostra("recluta", {"reg": r, "lato": "om"})
	return k


## Una carta può reclutare qui? Sì se la regione è libera, o in una propria Roccaforte assediata.
func recl_carta(r: String, lato: String) -> bool:
	if reg[r]["assedio"] == lato:
		return true
	return libera(r, lato)


## Toglie le pedine perse: Popoli Liberi fra i caduti, Ombra di nuovo nei rinforzi.
func _perdi(naz: String, tipo: int) -> void:
	if naz in Dati.NAZ_OM:
		riserva[naz][tipo] += 1
	else:
		caduti[naz][tipo] += 1


## Rispetta il limite di unità (10, o 5 dentro una Roccaforte assediata).
func limite_unita(r: String, lato: String) -> void:
	var fz: Dictionary = reg[r][lato]
	var mx := 5 if reg[r]["assedio"] == lato else 10
	if opz["wome"] and lato == "om" and "enormi" in tavolo["om"]:
		while Forza.unita(fz) > 0 and Forza.unita(fz) + guerrieri.n_in("ragni", r) > mx and guerrieri.n_in("ragni", r) > 0:
			guerrieri.togli("ragni", r)
	while Forza.unita(fz) > mx:
		var o := []
		var vv := []
		for v in Forza.voci(fz):
			if v[0].begins_with("u:"):
				var p: PackedStringArray = v[0].split(":")
				vv.append(p)
				o.append({"t": "%s di %s" % [["Regolare", "Scelta"][int(p[2])], Forza.nome_naz(p[1])]})
		var i := 0
		if o.size() > 1:
			i = await chiedi(lato, {"ctx": "eccesso", "titolo": "Troppe unità a " + Dati.nome(r), "testo": "Il limite è %d unità: scegli quale togliere (torna fra i rinforzi)." % mx, "opz": o, "reg": r})
		Forza.aggiungi(fz, vv[i][1], int(vv[i][2]), -1)
		riserva[vv[i][1]][int(vv[i][2])] += 1


func elimina_pers(p: String) -> void:
	var r := dove(p)
	if r != "":
		reg[r]["pl"]["pers"].erase(p)
		reg[r]["om"]["pers"].erase(p)
		guerrieri.faz["morti"]["pers"].erase(p)
	pers_stato[p] = "morto"
	nota("%s è eliminato." % nome_p(p), "om" if Dati.pers(p)["lato"] == "pl" else "pl")
	controlla_tavolo()


## Toglie capi e personaggi di un'Armata distrutta in battaglia.
func distruggi_capi(fz: Dictionary, lato: String) -> void:
	for n in fz["cap"]:
		caduti[n][2] += fz["cap"][n]
	fz["cap"] = {}
	if lato == "om":
		nz_riserva += fz["nz"]
		fz["nz"] = 0
	for p in fz["pers"].duplicate():
		fz["pers"].erase(p)
		pers_stato[p] = "morto"
		nota("%s cade in battaglia." % nome_p(p), Dati.altro(lato))


## Sistema una regione dopo una modifica: assedi finiti, Roccaforti espugnate, Capitani senza Armata.
func sistema(r: String) -> void:
	var s: Dictionary = reg[r]
	for l in ["pl", "om"]:
		if Forza.unita(s[l]) == 0 and Forza.capitani(s[l]) > 0:
			for n in s[l]["cap"]:
				caduti[n][2] += s[l]["cap"][n]
			s[l]["cap"] = {}
	if s["assedio"] != "":
		var dentro: String = s["assedio"]
		var fuori := Dati.altro(dentro)
		if not ha_armata(r, fuori):
			s["assedio"] = ""
			nota("L'assedio di %s è finito." % Dati.nome(r), dentro)
		elif not ha_armata(r, dentro):
			s["assedio"] = ""
			await conquista(r, fuori)
	controlla_tavolo()


func conquista(r: String, lato: String) -> void:
	if not Dati.e_insediamento(r) or reg[r]["ctrl"] == lato:
		return
	reg[r]["ctrl"] = lato
	var d := Dati.reg(r)
	var suo: bool = d["lato"] == lato
	nota("%s %s." % [Dati.nome(r), "è riconquistata" if suo else "è conquistata"], lato)
	if not suo:
		var n: String = d["naz"]
		if n in Dati.NAZ_PL:
			attiva_naz(n, "entrata")
		avanza(n, "conquista")
	await mostra("conquista", {"reg": r, "lato": lato})
	if lato == "om":
		for x in [["rivendell", "elrond"], ["lorien", "galadriel"]]:
			if r == x[0] and in_gioco(x[1]):
				elimina_pers(x[1])


## Un'Armata entra in una regione: attivazione della Nazione e conquista dell'Insediamento.
func arriva(r: String, lato: String) -> void:
	if not ha_armata(r, lato):
		return
	var n: String = Dati.reg(r)["naz"]
	if lato == "om" and n in Dati.NAZ_PL:
		attiva_naz(n, "entrata")
	if reg[r]["assedio"] == "" and Dati.e_insediamento(r) and reg[r]["ctrl"] != lato and not ha_armata(r, Dati.altro(lato)):
		await conquista(r, lato)


## Attivazione da parte di un Compagno che finisce il movimento (o entra in gioco) in una Città o Roccaforte.
func compagno_arriva(p: String, r: String) -> void:
	var d := Dati.reg(r)
	if not d["ins"] in ["citta", "roccaforte"] or d["lato"] != "pl" or reg[r]["ctrl"] != "pl":
		return
	var n: String = Dati.pers(p)["naz"]
	if n == "*" or n == d["naz"]:
		attiva_naz(d["naz"], "compagno")


# ---------- la partita ----------

func gioca() -> void:
	await mostra("inizio")
	if opz["lome"]:
		narya = await conferma("pl", "scegli_narya", "Quale Gandalf?", "Con «I Signori della Terra di Mezzo» puoi scegliere Gandalf il Grigio, Custode di Narya: se è la Guida aggiunge il dado Narya, ma non fa più pescare quando giochi una carta con un dado Evento.", "Custode di Narya", "Il Grigio Pellegrino")
	while vincitore == "" and not interrotto:
		await _turno()
	if not interrotto:
		fase = "fine"
		await mostra("fine", {"lato": vincitore, "motivo": motivo})


func vince(lato: String, m: String) -> void:
	if vincitore == "":
		vincitore = lato
		motivo = m
		nota(m, lato)


func finita() -> bool:
	return vincitore != "" or interrotto


func _dadi_disponibili(lato: String) -> int:
	if lato == "pl":
		return mini(6, 4 + int(in_gioco("aragorn")) + int(in_gioco("bianco")))
	return mini(10, 7 + int(in_gioco("saruman")) + int(stregone() != "") + int(in_gioco("bocca")) + int(in_gioco("numenoreano")))


func _turno() -> void:
	turno += 1
	nota("Turno %d" % turno)
	# 1. dadi e carte
	fase = "pesca"
	var minimo := 1 if caccia["pl"] > 0 else 0
	var pronti := signori.dadi_pronti(caccia["pl"]) if opz["lome"] else {"pl": [], "om": []}
	caccia = {"om": 0, "pl": 0}
	anello_usato = {"pl": false, "om": false}
	bocca_usata = false
	if opz["wome"]:
		guerrieri.prepara_dadi()
	mossa_mordor = false
	dadi = {"pl": [], "om": []}
	for l in ["pl", "om"]:
		pool[l] = _dadi_disponibili(l)
	await mostra("turno", {"n": turno})
	for l in ["pl", "om"]:
		await pesca(l, l + "_p")
		await pesca(l, l + "_s")
		if opz["wome"]:
			await pesca(l, l + "_f")
		await limite_mano(l)
	# 2. Compagnia
	fase = "compagnia"
	await mostra("fase", {"f": fase})
	await _fase_compagnia()
	if finita():
		return
	# 3. assegnazione alla Caccia
	fase = "caccia"
	await mostra("fase", {"f": fase})
	var mx := maxi(1, comp["comp"].size())
	mx = mini(mx, pool["om"])
	var o := []
	for i in range(minimo, mx + 1):
		o.append({"t": "%d %s" % [i, "dado" if i == 1 else "dadi"], "n": i})
	var i := await chiedi("om", {"ctx": "caccia_dadi", "titolo": "La Caccia all'Anello", "testo": "Quanti dadi Azione metti nel riquadro della Caccia? (massimo quanti sono i Compagni nella Compagnia, almeno uno se nel turno scorso la Compagnia si è mossa)", "opz": o})
	caccia["om"] = int(o[i]["n"])
	# 4. tiro dei dadi
	fase = "tiro"
	for k in pool["pl"]:
		dadi["pl"].append(Dati.DADO_PL[gen.randi_range(0, 5)])
	for k in pool["om"] - caccia["om"]:
		var x: String = Dati.DADO_OM[gen.randi_range(0, 5)]
		if x == "o":
			caccia["om"] += 1
		else:
			dadi["om"].append(x)
	dadi["pl"].sort()
	dadi["om"].sort()
	if opz["lome"]:
		await signori.tira_speciali(pronti)
	if opz["wome"]:
		guerrieri.tira_dadi()
	nota("Caccia: %d %s nel riquadro." % [caccia["om"], "dado" if caccia["om"] == 1 else "dadi"], "om")
	await mostra("tiro", {})
	if opz["lome"]:
		await signori.sapere_anelli(pronti)
	# 5. azioni
	fase = "azioni"
	await mostra("fase", {"f": fase})
	di_turno = "pl"
	while not finita() and (not dadi["pl"].is_empty() or not dadi["om"].is_empty()):
		if dadi[di_turno].is_empty():
			di_turno = Dati.altro(di_turno)
		await mostra("di_turno", {"lato": di_turno})
		await _azione(di_turno)
		if finita():
			return
		di_turno = Dati.altro(di_turno)
	if in_mordor() and not mossa_mordor:
		await corruzione(1, "La Compagnia esita a Mordor")
	if finita():
		return
	# 6. vittoria
	fase = "vittoria"
	if punti("om") >= 10:
		vince("om", "L'Ombra ha conquistato la Terra di Mezzo.")
	elif punti("pl") >= 4:
		vince("pl", "Sauron è bandito dalla Terra di Mezzo.")


# ---------- la Compagnia ----------

func corruzione(n: int, causa := "") -> void:
	if n == 0 or finita():
		return
	comp["corr"] = clampi(comp["corr"] + n, 0, 12)
	nota("%s: Corruzione %s%d (totale %d)." % [causa if causa != "" else "Anello", "+" if n > 0 else "", n, comp["corr"]], "om" if n > 0 else "pl")
	await mostra("corruzione", {"n": n})
	if comp["corr"] >= 12:
		vince("om", "I Portatori dell'Anello cedono: l'Anello torna a Sauron.")


## Regioni raggiungibili dalla Compagnia entro i passi fatti: regione -> {passi, rocc: Roccaforti dell'Ombra toccate, moria}
func percorsi_compagnia(passi: int) -> Dictionary:
	var qui: String = "mare" if comp["mare"] else comp["reg"]
	var peso := func(r: String) -> int:
		return int(Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "om") * 10 + int(r == (dove("balrog_moria") if opz["lome"] else "moria"))
	var best := {qui: {"c": peso.call(qui), "via": [qui]}}
	var fr := {qui: best[qui]}
	for k in passi:
		var nx := {}
		for r in fr:
			for v in _vicini_comp(r):
				var c: int = fr[r]["c"] + peso.call(v)
				if (not best.has(v) or c < best[v]["c"]) and (not nx.has(v) or c < nx[v]["c"]):
					nx[v] = {"c": c, "via": fr[r]["via"] + [v]}
		for v in nx:
			best[v] = nx[v]
		fr = nx
	return best


## Adiacenze della Compagnia: «La via occidentale» unisce i Porti Grigi e le coste di Gondor.
func _vicini_comp(r: String) -> Array:
	if not "via_occidentale" in tavolo["pl"]:
		return Dati.vicini(r)
	var coste := reg.keys().filter(func(x): return Dati.reg(x)["costa"] and Dati.reg(x)["naz"] == "gondor")
	if r == "mare":
		return ["grey_havens"] + coste
	return Dati.vicini(r) + (["mare"] if r == "grey_havens" or r in coste else [])


## «In mare»: l'Ombra non può pescare tessere Caccia.
func in_mare() -> bool:
	return "via_occidentale" in tavolo["pl"] and not in_mordor() and comp["passi"] <= 1 and (comp["mare"] or comp["reg"] == "grey_havens")


func _luogo(r: String) -> void:
	comp["mare"] = r == "mare"
	comp["reg"] = "grey_havens" if r == "mare" else r


func _citta_pl(r: String) -> bool:
	return Dati.reg(r)["ins"] in ["citta", "roccaforte"] and Dati.reg(r)["lato"] == "pl" and reg[r]["ctrl"] == "pl"


func _fase_compagnia() -> void:
	if not in_mordor():
		if not comp["riv"]:
			var o := [{"t": "Non dichiarare"}]
			var perc := percorsi_compagnia(comp["passi"])
			var rr: Array = perc.keys()
			rr.sort()
			var serve: bool = comp["corr"] > 0 or not attiva.get(Dati.reg(comp["reg"])["naz"], true)
			if comp["passi"] > 0 or (_citta_pl(comp["reg"]) and serve and not comp["mare"]):
				for r in rr:
					o.append({"t": "Dichiara a " + Dati.nome(r), "reg": r} if r != "mare" else {"t": "Dichiara in mare aperto (La via occidentale)", "mare": true})
			if o.size() > 1:
				var i := await chiedi("pl", {"ctx": "dichiara", "titolo": "Fase della Compagnia", "testo": "La Compagnia ha fatto %d %s da %s. Vuoi dichiararne la posizione? In una Città o Roccaforte amica cura un punto Corruzione e attiva la Nazione." % [comp["passi"], "passo" if comp["passi"] == 1 else "passi", Dati.nome(comp["reg"])], "opz": o})
				if i > 0:
					await dichiara(rr[i - 1], perc[rr[i - 1]]["via"])
		if finita():
			return
		if comp["reg"] in ["minas_morgul", "morannon"] and comp["passi"] == 0:
			if await conferma("pl", "entra_mordor", "Alle porte di Mordor", "La Compagnia è a %s. Vuoi entrare a Mordor e cominciare l'ultimo tratto verso il Monte Fato?" % Dati.nome(comp["reg"]), "Entra a Mordor", "Aspetta"):
				await entra_mordor()
	await scegli_guida(true)


func dichiara(r: String, via: Array) -> void:
	_luogo(r)
	comp["passi"] = 0
	nota("La Compagnia si dichiara a %s." % Dati.nome(r), "pl")
	await mostra("compagnia", {"via": via, "riv": false})
	scarta_tavolo("pl", "ultima_battaglia")
	var salva := _citta_pl(r)
	if salva:
		attiva_naz(Dati.reg(r)["naz"], "compagnia")
		scarta_tavolo("om", "crebain")
		scarta_tavolo("om", "dolore_fatica")
		if comp["corr"] > 0:
			await corruzione(-1, "Riposo a " + Dati.nome(r))
	if opz["lome"]:
		await signori.dopo_dichiarazione(r, salva)
	await _balrog(via, salva)


func _balrog(via: Array, salva: bool) -> void:
	if "moria" in via and "balrog" in tavolo["om"] and not finita():
		if await conferma("om", "balrog", "Il Balrog di Moria", "La Compagnia ha attraversato Moria: vuoi scartare «Il Balrog di Moria» per pescare una tessera Caccia?", "Risveglia il Balrog", "Aspetta"):
			scarta_tavolo("om", "balrog")
			await tessera({"orig": "evento", "no_riv": salva})
	if opz["lome"]:
		await signori.fuoco_ombra(via)


func entra_mordor() -> void:
	comp["mordor"] = 0
	comp["passi"] = 0
	# tutti gli Occhi pescati tornano nella Riserva, con le tessere speciali in gioco
	for t in tess_usate.duplicate():
		if t == "O":
			tess_usate.erase(t)
			sacchetto.append(t)
	sacchetto.append_array(tess_attesa)
	tess_attesa = []
	mescola(sacchetto)
	nota("La Compagnia entra a Mordor.", "pl")
	await mostra("mordor", {"passo": 0})


func scegli_guida(facoltativo := false) -> void:
	if "smeagol" in comp["comp"]:
		if comp["comp"].size() > 1:
			comp["guida"] = "smeagol"
			return
		comp["comp"].erase("smeagol")
		pers_stato["smeagol"] = "sostituito"
	if comp["comp"].is_empty():
		if comp["guida"] != "gollum":
			comp["guida"] = "gollum"
			nota("I Portatori dell'Anello sono soli: Gollum diventa la Guida.", "pl")
			scarta_tavolo("om", "capitano_disperazione")
		return
	var mx := 0
	for c in comp["comp"]:
		mx = maxi(mx, livello(c))
	var cc := []
	for c in comp["comp"]:
		if livello(c) == mx:
			cc.append(c)
	if cc.size() == 1:
		comp["guida"] = cc[0]
		return
	if not facoltativo and comp["guida"] in cc:
		return
	var o := []
	for c in cc:
		o.append({"t": nome_p(c), "pers": c, "attuale": c == comp["guida"]})
	var i := await chiedi("pl", {"ctx": "guida", "titolo": "La Guida della Compagnia", "testo": "Scegli chi guida la Compagnia fra i Compagni di Livello più alto.", "opz": o})
	if comp["guida"] != cc[i]:
		comp["guida"] = cc[i]
		nota("%s guida la Compagnia." % nome_p(cc[i]), "pl")


## Muove la Compagnia di un passo. con_dado: il dado usato va nel riquadro della Caccia dopo la Caccia.
func muovi_compagnia(con_dado: bool) -> void:
	mossa_mordor = true
	if in_mordor():
		nota("La Compagnia avanza a Mordor.", "pl")
		var res := await tessera({"orig": "mordor"})
		if not finita() and not res.get("stop", false):
			comp["mordor"] += 1
			await mostra("mordor", {"passo": comp["mordor"]})
			if comp["mordor"] >= 5 and comp["corr"] < 12:
				vince("pl", "L'Unico Anello cade nella Voragine del Fato: Sauron è sconfitto.")
	else:
		comp["passi"] = mini(comp["passi"] + 1, 12)
		nota("La Compagnia si muove (passo %d)." % comp["passi"], "pl")
		await mostra("passo", {})
		await caccia_tiro()
	if con_dado and not "ultima_battaglia" in tavolo["pl"]:
		caccia["pl"] += 1


func ritiri_caccia() -> int:
	var r: String = comp["reg"]
	if comp["mare"]:
		return 0
	return int(Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "om") + int(ha_armata(r, "om") or (opz["wome"] and guerrieri.presenza_caccia(r))) + int(reg[r]["om"]["nz"] > 0 or Dati.c_e_stregone(reg[r]["om"]["pers"]))


func caccia_tiro() -> void:
	var n := mini(5, caccia["om"])
	if n == 0:
		return
	var mod: int = caccia["pl"]
	if "crebain" in tavolo["om"]:
		if await conferma("om", "crebain", "Stormi di Crebain", "Vuoi scartare «Stormi di Crebain» per aggiungere 1 a tutti i dadi di questo tiro di Caccia?", "Usa i Crebain", "Tienili"):
			scarta_tavolo("om", "crebain")
			mod += 1
	var tiri := []
	var succ := 0
	for i in n:
		var x := d6()
		tiri.append(x)
		if x != 1 and x + mod >= 6:
			succ += 1
	var rit := mini(ritiri_caccia(), n - succ)
	var tiri2 := []
	for i in rit:
		var x := d6()
		tiri2.append(x)
		if x != 1 and x + mod >= 6:
			succ += 1
	nota("Tiro di Caccia: %s%s%s, %s." % [tiri, " e ritiri " + str(tiri2) if rit > 0 else "", " (+%d)" % mod if mod > 0 else "", "%d %s" % [succ, "successo" if succ == 1 else "successi"] if succ > 0 else "nessun successo"], "om")
	await mostra("tiro_caccia", {"tiri": tiri, "ritiri": tiri2, "mod": mod, "succ": succ})
	if succ > 0:
		await tessera({"orig": "caccia", "succ": succ})


func _pesca_tessera() -> String:
	if sacchetto.is_empty():
		for t in tess_usate:
			if Dati.TESSERE[t]["sp"] == "":
				sacchetto.append(t)
		tess_usate = tess_usate.filter(func(t): return Dati.TESSERE[t]["sp"] != "")
		mescola(sacchetto)
	if sacchetto.is_empty():
		return ""
	return sacchetto.pop_at(gen.randi_range(0, sacchetto.size() - 1))


## Pesca una tessera; con l'espansione risolve subito l'effetto delle tessere Sméagol che non possono valere.
func _estrai(q: Dictionary) -> String:
	while true:
		var t := _pesca_tessera()
		if t != "":
			await mostra("tessera", {"t": t})
		if t != "smeagol":
			return t
		tess_tolte.append(t)
		await signori.non_torneremo(q)
		if finita():
			return ""
		if "smeagol" in comp["comp"] or (pers_stato["smeagol"] == "attesa" and not comp["comp"].is_empty()):
			return t
		nota("Sméagol non può più entrare in gioco: si pesca un'altra tessera.")
	return ""


## Pesca e risolve una tessera Caccia. q: {orig: caccia|mordor|roccaforte|evento, succ, no_riv, diretto, casuale, scioglie}
func tessera(q: Dictionary) -> Dictionary:
	var res := {"stop": false}
	if finita():
		return res
	if in_mare():
		nota("La Compagnia è in mare: l'Ombra non può pescare tessere Caccia.", "pl")
		return res
	if "bastone" in tavolo["pl"]:
		if await conferma("pl", "bastone", "Il bastone dello Stregone", "L'Ombra sta per pescare una tessera Caccia: vuoi scartare «Il bastone dello Stregone» per impedirlo?", "Usa il bastone", "Lascia pescare", {"q": q}):
			scarta_tavolo("pl", "bastone")
			return res
	var t := await _estrai(q)
	if t == "":
		return res
	if "mithril" in tavolo["pl"]:
		if await conferma("pl", "mithril", "Cotta di mithril e Pungolo", "È uscita la tessera %s. Vuoi scartare «Cotta di mithril e Pungolo» per farne pescare un'altra?" % nome_tessera(t), "Pescane un'altra", "Tieni questa", {"tess": t, "q": q}):
			scarta_tavolo("pl", "mithril")
			var t2 := await _estrai(q)
			sacchetto.append(t)
			if t2 != "":
				t = t2
	if opz["lome"] and t != "smeagol":
		t = await signori.cambia_tessera(t, q)
	if t == "smeagol":
		await signori.entra_smeagol()
		return res
	if t == "":
		return res
	var d: Dictionary = Dati.TESSERE[t]
	if d["sp"] == "":
		tess_usate.append(t)
	nota("Tessera Caccia: %s." % nome_tessera(t), "om")
	var ev: bool = q["orig"] == "evento"
	if q["orig"] in ["balrog", "porte"] and d["v"] == 99 and d["sp"] == "":
		if q["orig"] == "balrog" and comp["guida"] != "gollum":
			elimina_pers("balrog_moria")
			await _elimina_dalla_compagnia(comp["guida"])
		else:
			nota("La tessera non ha effetto.")
		return res
	if (ev and d["v"] == 99) or (ev and d["sp"] == "pl"):
		nota("La tessera non ha effetto.")
		return res
	res["stop"] = d["stop"]
	var danno: int = d["v"]
	if danno == 99:
		match q["orig"]:
			"caccia":
				danno = q.get("succ", 1)
			"mordor":
				danno = caccia["om"] + caccia["pl"]
			_:
				danno = 0
	elif danno == 98:
		danno = d6()
		nota("Il dado della tana di Shelob: %d." % danno, "om")
	if q.get("scioglie", false):
		await _sciogli(danno)
		return res
	if danno < 0:
		await corruzione(danno, "Un dono degli Elfi")
	else:
		danno = await _danno_caccia(danno, q, t)
	if finita():
		return res
	var riv: bool = d["riv"] and not q.get("no_riv", false)
	if riv and comp["guida"] == "gollum" and d["sp"] == "" and d["v"] != 99:
		riv = false
		nota("Gollum tiene nascosta la Compagnia.", "pl")
	if riv and "fidarsi" in tavolo["pl"]:
		if await conferma("pl", "fidarsi", "Prendi qualcuno di cui ti fidi", "La tessera rivela la Compagnia: vuoi scartare la carta per ignorare l'icona?", "Scarta la carta", "No"):
			scarta_tavolo("pl", "fidarsi")
			riv = false
	if riv:
		await rivela()
	return res


func nome_tessera(t: String) -> String:
	if t == "smeagol":
		return "«Sméagol» (0)"
	var d: Dictionary = Dati.TESSERE[t]
	var s := ("Occhio" if d["v"] == 99 else ("dado" if d["v"] == 98 else str(d["v"])))
	if d["sp"] != "":
		s = "«%s» (%s)" % [Dati.carta(t)["nome"], s]
	if d["riv"]:
		s += " con Rivela"
	if d["stop"]:
		s += " e Stop"
	return s


## Difese della Compagnia contro il danno: carte, abilità della Guida, perdite, e infine l'Anello.
func _danno_caccia(danno: int, q: Dictionary, t: String) -> int:
	if q.get("diretto", false):
		await corruzione(danno, "Il Flagello di Isildur")
		return 0
	if danno > 0:
		var o := [{"t": "Nessuna carta"}]
		for c in ["ascia_arco", "corno"]:
			if c in tavolo["pl"]:
				o.append({"t": Dati.carta(c)["nome"], "carta": c})
		if o.size() > 1:
			var i := await chiedi("pl", {"ctx": "riduci", "titolo": "Danno della Caccia: %d" % danno, "testo": "Puoi scartare una carta dal tavolo per ridurre il danno di uno.", "opz": o, "danno": danno})
			if i > 0:
				scarta_tavolo("pl", o[i]["carta"])
				danno -= 1
	# abilità della Guida (ripetibile se cambia la Guida)
	while danno > 0 and not finita():
		var g: String = comp["guida"]
		if g in Dati.HOBBIT and not in_mordor():
			if not await conferma("pl", "guida_hobbit", "Danno della Caccia: %d" % danno, "%s è la Guida: vuoi separarlo dalla Compagnia per ridurre il danno di uno?" % nome_p(g), "Separa " + nome_p(g), "No", {"danno": danno}):
				break
			danno -= 1
			await separa([g], livello(g))
			continue
		if g in Dati.HOBBIT and in_mordor():
			if not await conferma("pl", "guida_hobbit", "Danno della Caccia: %d" % danno, "%s è la Guida: vuoi che si separi per ridurre il danno di uno? A Mordor chi si separa è perduto." % nome_p(g), "Separa " + nome_p(g), "No", {"danno": danno}):
				break
			danno -= 1
			await separa([g], 0)
			continue
		if g == "gollum" and not comp["riv"] and not (Dati.TESSERE[t]["riv"] and (Dati.TESSERE[t]["v"] == 99 or Dati.TESSERE[t]["sp"] != "")):
			if not q.get("no_riv", false) and await conferma("pl", "guida_gollum", "Danno della Caccia: %d" % danno, "Gollum è la Guida: vuoi rivelare la Compagnia per ridurre il danno di uno?", "Rivela la Compagnia", "No", {"danno": danno}):
				danno -= 1
				q["gollum_riv"] = true
		break
	if danno > 0 and not comp["comp"].is_empty() and not finita():
		if q.get("casuale", false):
			danno = maxi(0, danno - await _perdita(true))
		else:
			var o := [{"t": "Usa l'Anello: +%d Corruzione" % danno, "k": "anello"},
				{"t": "Perdi la Guida: %s (Livello %d)" % [nome_p(comp["guida"]), livello(comp["guida"])], "k": "guida"}]
			if comp["comp"].size() > 1:
				o.append({"t": "Perdi un Compagno a caso", "k": "caso"})
			var i := await chiedi("pl", {"ctx": "danno", "titolo": "Danno della Caccia: %d" % danno, "testo": "Come lo affronta la Compagnia? Un Compagno perduto assorbe tanto danno quanto il suo Livello; il resto diventa Corruzione.", "opz": o, "danno": danno})
			if o[i]["k"] != "anello":
				danno = maxi(0, danno - await _perdita(o[i]["k"] == "caso"))
	if danno > 0:
		await corruzione(danno, "Caccia")
	if q.get("gollum_riv", false) and not finita():
		await rivela()
	return danno


## Un Compagno è una perdita della Caccia. Restituisce il suo Livello.
func _perdita(a_caso: bool) -> int:
	var c: String = comp["guida"]
	if a_caso:
		c = comp["comp"][gen.randi_range(0, comp["comp"].size() - 1)]
	var liv := livello(c)
	await _elimina_dalla_compagnia(c)
	if "dolore_fatica" in tavolo["om"] and not finita():
		var tv = tavolo["pl"].filter(func(x): return Dati.tipo_ev(x) == "p")
		var mn = mano["pl"].filter(func(x): return Dati.tipo_ev(x) == "p")
		var o := [{"t": "Nessuna"}]
		if not mn.is_empty():
			o.append({"t": "Una a caso dalla mano", "k": "mano"})
		for x in tv:
			o.append({"t": Dati.carta(x)["nome"], "carta": x, "k": "tav"})
		if o.size() > 1:
			var i := await chiedi("om", {"ctx": "dolore", "titolo": "Consunti dal dolore e dalla fatica", "testo": "Puoi far scartare una carta Personaggio ai Popoli Liberi.", "opz": o})
			if i > 0:
				if o[i]["k"] == "mano":
					var x: String = mn[gen.randi_range(0, mn.size() - 1)]
					scarta_mano("pl", x)
					nota("I Popoli Liberi scartano «%s»." % Dati.carta(x)["nome"], "om")
				else:
					scarta_tavolo("pl", o[i]["carta"])
	return liv


func _elimina_dalla_compagnia(c: String) -> void:
	if c == "smeagol":
		await signori.perdi_smeagol()
		return
	comp["comp"].erase(c)
	pers_stato[c] = "morto"
	nota("%s è perduto." % nome_p(c), "om")
	await mostra("perdita", {"pers": c})
	if c in Dati.HOBBIT and not in_mordor():
		nota("Prendeteli vivi! %s è di nuovo in gioco." % nome_p(c), "pl")
		await _piazza_separati([c], comp["passi"] + 1, false)
	await scegli_guida()
	controlla_tavolo()


func _sciogli(n: int) -> void:
	n = mini(n, comp["comp"].size())
	for k in n:
		var o := []
		for c in comp["comp"]:
			o.append({"t": nome_p(c), "pers": c})
		var i := await chiedi("pl", {"ctx": "sciogli", "titolo": "La Compagnia si scioglie", "testo": "Scegli un Compagno da separare (%d di %d)." % [k + 1, n], "opz": o})
		var c: String = comp["comp"][i]
		if c == "smeagol":
			await signori.perdi_smeagol()
			if comp["comp"].is_empty():
				break
			continue
		comp["comp"].erase(c)
		if in_mordor():
			pers_stato[c] = "morto"
		else:
			pers_stato[c] = "gioco"
			reg[comp["reg"]]["pl"]["pers"].append(c)
			compagno_arriva(c, comp["reg"])
		nota("%s lascia la Compagnia." % nome_p(c), "pl")
	await scegli_guida()
	controlla_tavolo()


## La Compagnia è rivelata: i Popoli Liberi spostano i Portatori fin dove possono essere arrivati.
func rivela() -> void:
	if finita() or comp["riv"]:
		return
	comp["riv"] = true
	scarta_tavolo("pl", "ultima_battaglia")
	if in_mordor():
		nota("La Compagnia è rivelata a Mordor.", "om")
		await mostra("rivelata", {})
		return
	var perc := percorsi_compagnia(comp["passi"])
	var rr := []
	for r in perc:
		if comp["passi"] == 0 or not _citta_pl(r):
			rr.append(r)
	rr.sort()
	if rr.is_empty():
		rr = [comp["reg"]]
	var o := []
	for r in rr:
		@warning_ignore("integer_division")
		o.append({"t": Dati.nome(r), "reg": r, "rocc": int(perc[r]["c"]) / 10, "moria": int(perc[r]["c"]) % 10})
		if r == "mare":
			o[-1].erase("reg")
			o[-1]["mare"] = true
	var i := 0
	if rr.size() > 1:
		i = await chiedi("pl", {"ctx": "rivelata", "titolo": "La Compagnia è rivelata!", "testo": "Scegli dove si trova (entro %d %s). Se tocca una Roccaforte dell'Ombra, l'Ombra pesca un'altra tessera per ognuna." % [comp["passi"], "passo" if comp["passi"] == 1 else "passi"], "opz": o})
	var via: Array = perc[rr[i]]["via"]
	_luogo(rr[i])
	comp["passi"] = 0
	nota("La Compagnia è rivelata: %s." % Dati.nome(rr[i]), "om")
	await mostra("compagnia", {"via": via, "riv": true})
	await _balrog(via, false)
	for r in via:
		if finita():
			return
		if Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "om":
			nota("La Compagnia tocca %s: un'altra tessera." % Dati.nome(r), "om")
			await tessera({"orig": "roccaforte"})


func nascondi() -> void:
	comp["riv"] = false
	mossa_mordor = true
	nota("La Compagnia si nasconde.", "pl")
	await mostra("nascosta", {})


## Separa dei Compagni dalla Compagnia e li muove insieme (extra: passi oltre a quelli del Tracciato).
func separa(cc: Array, extra: int, assedio_ok := false) -> void:
	if "smeagol" in cc:
		await signori.perdi_smeagol()
		cc = cc.filter(func(c): return c != "smeagol")
		if cc.is_empty():
			return
	for c in cc:
		comp["comp"].erase(c)
	if in_mordor():
		for c in cc:
			pers_stato[c] = "morto"
			nota("%s si separa a Mordor ed è perduto." % nome_p(c), "pl")
	else:
		await _piazza_separati(cc, comp["passi"] + extra, assedio_ok)
	await scegli_guida()
	controlla_tavolo()


func _piazza_separati(cc: Array, mosse_max: int, assedio_ok: bool) -> void:
	var rr: Array = raggiungibili("mare" if comp["mare"] else comp["reg"], mosse_max, "pl", assedio_ok, true).keys()
	rr.erase("mare")
	rr.sort()
	var nomi := ", ".join(cc.map(func(c): return nome_p(c)))
	var r := await scegli_regione("pl", "separati", "Compagni separati", "Dove va %s? (fino a %d regioni)" % [nomi, mosse_max], rr, false, {"cc": cc})
	for c in cc:
		pers_stato[c] = "gioco"
		reg[r]["pl"]["pers"].append(c)
	nota("%s lascia la Compagnia e raggiunge %s." % [nomi, Dati.nome(r)], "pl")
	await mostra("personaggi", {"da": comp["reg"], "a": r, "pers": cc})
	for c in cc:
		compagno_arriva(c, r)


## Regioni raggiungibili da personaggi che si muovono da soli.
func raggiungibili(da: String, n: int, lato: String, assedio_ok := false, separa_c := false) -> Dictionary:
	var out := {da: 0}
	if da != "mare" and reg[da]["assedio"] == lato:
		return out
	var q := [da]
	while not q.is_empty():
		var x: String = q.pop_front()
		if out[x] >= n:
			continue
		if x != da and Dati.reg(x)["ins"] == "roccaforte" and reg[x]["ctrl"] != lato:
			continue
		for y in (_vicini_comp(x) if separa_c else Dati.vicini(x)) + (_oltre_monti(x) if lato == "pl" and "porta_oscura" in tavolo["pl"] else []):
			if out.has(y):
				continue
			if y == "mare":
				out[y] = out[x] + 1
				q.append(y)
				continue
			if reg[y]["assedio"] == lato and not assedio_ok:
				continue
			if lato == "om" and Dati.reg(y)["ins"] == "roccaforte" and reg[y]["ctrl"] == "pl" and reg[y]["assedio"] != "pl":
				continue
			out[y] = out[x] + 1
			if reg[y]["assedio"] != lato:
				q.append(y)
	return out


func _oltre_monti(r: String) -> Array:
	return Guerrieri.OLTRE_MONTI if r == "erech" else (["erech"] if r in Guerrieri.OLTRE_MONTI else [])


# ---------- azioni ----------

func _azione(lato: String) -> void:
	while not finita():
		var altro := Dati.altro(lato)
		var o := []
		var visti := {}
		for i in dadi[lato].size():
			var x: String = dadi[lato][i]
			if not visti.has(x):
				visti[x] = true
				o.append({"t": Dati.nome_dado(x), "dado": x, "k": "dado"})
		if anelli[lato] > 0 and not anello_usato[lato] and dadi[lato].any(func(x): return not ":" in x):
			o.append({"t": "Usa un Anello Elfico", "k": "anello"})
		if lato == "pl" and opz["lome"] and in_gioco("elrond") and anelli_n["vilya"] == "pl":
			o.append({"t": "Vilya: non tenere il dado" if vilya_ora else "Vilya: tieni il prossimo dado usato", "k": "vilya"})
		if lato == "pl" and opz["wome"] and guerrieri.gioca_f("morti"):
			o.append({"t": "%s lascia l'Armata dei Morti (la Fazione si scioglie)" % nome_p(eventi._re()), "k": "congeda"})
		if dadi[lato].size() < dadi[altro].size():
			o.append({"t": "Passa", "k": "passa"})
		var i := await chiedi(lato, {"ctx": "dado", "titolo": "Scegli un dado Azione", "testo": "", "opz": o})
		match o[i]["k"]:
			"passa":
				nota("%s passano." % ["I Popoli Liberi", "Le forze dell'Ombra"][int(lato == "om")], lato)
				return
			"vilya":
				vilya_ora = not vilya_ora
				continue
			"congeda":
				guerrieri.congeda_morti()
				await mostra("aggiorna", {})
				continue
			"anello":
				await _usa_anello(lato)
				if dadi[lato].is_empty():
					return
				continue
		var d: String = o[i]["dado"]
		var az := azioni_dado(lato, d)
		var k := await chiedi(lato, {"ctx": "azione", "titolo": Dati.nome_dado(d), "testo": "Che cosa fai con questo dado?", "opz": az, "annulla": true, "dado": d})
		if k < 0:
			continue
		var a: Dictionary = az[k]
		var disp: bool = lato == "om" and "capitano_disperazione" in tavolo["om"] and Dati.base_dado(d) == "p"
		var in_caccia: int = caccia["pl"]
		if await esegui(lato, d, a):
			if vilya_ora and d != "w" and not d.begins_with("faz") and d in dadi[lato] and anelli_n["vilya"] == "pl":
				await spendi_anello("pl", "vilya")
				caccia["pl"] = in_caccia
				nota("Vilya: il dado resta fra quelli disponibili.", "pl")
			elif d in dadi[lato]:
				dadi[lato].erase(d)
			vilya_ora = false
			if disp:
				caccia["om"] += 1
				nota("Capitano della disperazione: il dado va nel riquadro della Caccia.", "om")
			for r in reg:
				if reg[r]["assedio"] != "":
					await sistema(r)
			controlla_tavolo()
			await mostra("aggiorna", {})
			return


func _usa_anello(lato: String) -> void:
	var o := []
	for i in dadi[lato].size():
		if (i == 0 or dadi[lato][i] != dadi[lato][i - 1]) and not ":" in dadi[lato][i]:
			o.append({"t": Dati.NOMI_DADO[dadi[lato][i]], "dado": dadi[lato][i]})
	var i := await chiedi(lato, {"ctx": "anello_da", "titolo": "Anello Elfico", "testo": "Quale dado vuoi cambiare?", "opz": o, "annulla": true})
	if i < 0:
		return
	var da: String = o[i]["dado"]
	var p := []
	for x in (["p", "r", "v", "re"] if lato == "pl" else ["p", "e", "r", "v", "re", "o"]):
		if x != da:
			p.append({"t": Dati.NOMI_DADO[x], "dado": x})
	if lato == "pl" and da != "e":
		p.append({"t": Dati.NOMI_DADO["e"], "dado": "e"})
	var j := await chiedi(lato, {"ctx": "anello_a", "titolo": "Anello Elfico", "testo": "In quale risultato lo trasformi?", "opz": p, "annulla": true})
	if j < 0:
		return
	var a: String = p[j]["dado"]
	await spendi_anello(lato)
	anello_usato[lato] = true
	dadi[lato].erase(da)
	nota("Un Anello Elfico cambia un dado %s in %s." % [Dati.NOMI_DADO[da], Dati.NOMI_DADO[a]], lato)
	if a == "o":
		caccia["om"] += 1
	else:
		dadi[lato].append(a)
		dadi[lato].sort()
	await mostra("anello", {"lato": lato})


## Un Anello Elfico cambia mano (o esce dal gioco). Con l'espansione ogni Anello ha il suo nome.
func spendi_anello(lato: String, quale := "") -> void:
	if opz["lome"]:
		if lato == "om":
			for n in anelli_n:
				if anelli_n[n] == "om":
					anelli_n[n] = "fuori"
					break
		else:
			if quale == "":
				var nn := anelli_n.keys().filter(func(n): return anelli_n[n] == "pl")
				var i := 0
				if nn.size() > 1:
					i = await chiedi("pl", {"ctx": "quale_anello", "titolo": "Quale Anello?", "testo": "L'Anello usato passa all'Ombra e la sua abilità speciale non sarà più disponibile.", "opz": nn.map(func(n): return {"t": Dati.NOMI_SPECIALI[n], "anello": n})})
				quale = nn[i]
			anelli_n[quale] = "om"
	anelli[lato] -= 1
	if lato == "pl":
		anelli["om"] += 1


## Le azioni possibili con un dado: [{t, k, …}]
func azioni_dado(lato: String, d: String) -> Array:
	if d.begins_with("faz"):
		return guerrieri.azioni_dado(lato, d)
	var o := []
	var b := Dati.base_dado(d)
	var P: bool = b in ["p", "w"]
	var E: bool = b in ["e", "re", "w"]
	var R: bool = b in ["r", "re", "w"]
	var V: bool = b in ["v", "w"]
	if lato == "pl":
		if P and (in_mordor() or true) and not comp["riv"]:
			o.append({"t": "Muovi la Compagnia", "k": "compagnia"})
		if comp["riv"] and (P or comp["guida"] == "grampasso"):
			o.append({"t": "Nascondi la Compagnia", "k": "nascondi"})
		if P and not comp["comp"].is_empty() and not in_mordor():
			o.append({"t": "Separa Compagni dalla Compagnia", "k": "separa"})
		if P and not compagni_mappa().is_empty():
			o.append({"t": "Muovi i Compagni sulla mappa", "k": "compagni"})
	elif P and (nazgul_mappa() > 0 or Dati.A_PIEDI.any(func(p): return in_gioco(p) and livello(p) > 0)):
		o.append({"t": "Muovi Nazgûl e Servitori", "k": "servitori"})
	if P or E:
		if not armate_mobili(lato, P and not E).is_empty():
			o.append({"t": "Muovi %s" % ("due Armate" if E else "un'Armata con un capo"), "k": "muovi", "capo": P and not E})
		if not attacchi(lato, P and not E).is_empty():
			o.append({"t": "Attacca%s" % ("" if E else " con un'Armata con un capo"), "k": "attacca", "capo": P and not E})
	if lato == "om" and b == "r" and in_gioco("bocca") and not bocca_usata:
		if not armate_mobili(lato, false).is_empty():
			o.append({"t": "Messaggero della Torre Oscura: muovi due Armate", "k": "muovi", "capo": false, "bocca": true})
		if not attacchi(lato, false).is_empty():
			o.append({"t": "Messaggero della Torre Oscura: attacca", "k": "attacca", "capo": false, "bocca": true})
	if R:
		for n in Dati.naz_di(lato):
			if puo_avanzare(n) and not (lato == "pl" and not attiva[n] and "minacce" in tavolo["om"]):
				o.append({"t": "Diplomazia: avanza %s" % Dati.NOMI_NAZ[n], "k": "diplomazia", "naz": n})
		if not reclutabili(lato).is_empty():
			o.append({"t": "Recluta rinforzi", "k": "recluta"})
		if lato == "pl" and opz["lome"]:
			for p in ["elrond", "galadriel"]:
				if not dove_entra(p).is_empty():
					o.append({"t": "Metti in gioco " + nome_p(p), "k": "personaggio", "pers": p})
		if lato == "om":
			for p in ["saruman", "re_stregone", "bocca"] + (["re_angmar", "numenoreano", "balrog_moria", "gothmog"] if opz["lome"] else []):
				if not dove_entra(p).is_empty():
					o.append({"t": "Metti in gioco " + (nome_p(p) + (", " + str(Dati.pers(p)["sotto"]) if opz["lome"] and p != "saruman" else "")), "k": "personaggio", "pers": p})
			if sar_ok() and reg["orthanc"]["ctrl"] == "om" and reg["orthanc"]["assedio"] != "om":
				if riserva["isengard"][0] > 0:
					o.append({"t": "La voce di Saruman: una Regolare in ogni Insediamento di Isengard", "k": "voce", "m": 0})
				if reg["orthanc"]["om"]["u"].get("isengard", [0, 0])[0] > 0 and riserva["isengard"][1] > 0:
					o.append({"t": "La voce di Saruman: due Regolari a Orthanc diventano Scelte", "k": "voce", "m": 1})
	if d == "w":
		for p in ["bianco", "aragorn"]:
			if not dove_entra(p).is_empty():
				o.append({"t": "Metti in gioco " + nome_p(p), "k": "personaggio", "pers": p})
	if lato == "pl":
		for a in [["legolas", "elfi"], ["gimli", "nani"], ["boromir", "gondor"]]:
			var r := dove(a[0]) if in_gioco(a[0]) else ""
			if r != "" and puo_avanzare(a[1]) and reg[r]["ctrl"] == "pl" and Dati.reg(r)["naz"] == a[1]:
				var ins: String = Dati.reg(r)["ins"]
				if (a[0] == "gimli" and r == "erebor") or (a[0] == "legolas" and ins == "roccaforte") or (a[0] == "boromir" and ins in ["citta", "roccaforte"]):
					o.append({"t": "%s: avanza %s" % [nome_p(a[0]), Dati.NOMI_NAZ[a[1]]], "k": "abilita", "naz": a[1]})
		if "palantir" in tavolo["om"] and (d == "w" or (anelli["pl"] > 0 and not anello_usato["pl"])):
			o.append({"t": "Fai scartare «Il Palantír di Orthanc»" + ("" if d == "w" else " (con un Anello Elfico)"), "k": "via_palantir"})
		if "follia_denethor" in tavolo["om"]:
			var mt: Array = reg["minas_tirith"]["pl"]["pers"]
			if d == "w" or "gandalf" in mt or "bianco" in mt or "aragorn" in mt:
				o.append({"t": "Fai scartare «La follia di Denethor»", "k": "via_follia"})
	else:
		for c in ["potere_grande", "bombadil"]:
			if c in tavolo["pl"] and _carte_da_scartare("e").size() > 0 and _carte_da_scartare("p").size() > 0:
				o.append({"t": "Fai scartare «%s» (scarti una carta Esercito e una Personaggio)" % Dati.carta(c)["nome"], "k": "via_protezione", "carta_t": c})
	if opz["lome"]:
		o.append_array(signori.azioni(lato, d, b))
	if opz["wome"]:
		o.append_array(guerrieri.azioni(lato, b))
	if V or b == "c":
		for m in ["_p", "_s"]:
			if not mazzi[lato + m].is_empty():
				o.append({"t": "Pesca una carta %s" % ("Personaggio" if m == "_p" else "Strategia"), "k": "pesca", "m": lato + m})
		if opz["wome"] and guerrieri.mazzo_ok(lato):
			o.append({"t": "Pesca una carta Fazione", "k": "pesca", "m": lato + "_f"})
	for c in mano[lato]:
		var tc := tipo_carta(c)
		if (V or (tc == "p" and P) or (tc == "e" and E) or (tc == "r" and R)) and eventi.puo(lato, c):
			o.append({"t": "Gioca «%s»" % Dati.carta(c)["nome"], "k": "carta", "carta": c})
	o.append({"t": "Scarta il dado senza fare nulla", "k": "nulla"})
	return o


func _carte_da_scartare(t: String) -> Array:
	return mano["om"].filter(func(c): return Dati.tipo_ev(c) == t)


func compagni_mappa() -> Array:
	var out := []
	for r in reg:
		for p in reg[r]["pl"]["pers"]:
			if livello(p) > 0:
				out.append(p)
	return out


func nazgul_mappa() -> int:
	var n := 0
	for r in reg:
		n += reg[r]["om"]["nz"] + int(Dati.c_e_stregone(reg[r]["om"]["pers"]))
	return n


## Personaggi dell'Ombra che si possono muovere con un'azione dalla regione r.
func servitori_mobili(r: String, con_servitori: bool, fatti: Array) -> Array:
	return reg[r]["om"]["pers"].filter(func(p): return not p in fatti and (p in Dati.STREGONI or (con_servitori and p in Dati.A_PIEDI and livello(p) > 0 and reg[r]["assedio"] != "om")))


## Esegue l'azione scelta. false = annullata senza effetti.
func esegui(lato: String, d: String, a: Dictionary) -> bool:
	if a.has("gue"):
		return await guerrieri.esegui(a)
	if a.has("sig"):
		return await signori.esegui(d, a)
	match a["k"]:
		"nulla":
			nota("Un dado è scartato.", lato)
		"compagnia":
			await muovi_compagnia(true)
		"nascondi":
			await nascondi()
		"separa":
			return await _az_separa(0)
		"compagni":
			await muovi_compagni()
		"servitori":
			await muovi_nazgul(true)
		"muovi":
			if not await _az_muovi(lato, a["capo"], 1 if a["capo"] else 2):
				return false
			if a.get("bocca", false):
				bocca_usata = true
		"attacca":
			if not await attacca_scelta(lato, a["capo"]):
				return false
			if a.get("bocca", false):
				bocca_usata = true
		"diplomazia":
			avanza(a["naz"])
			await mostra("politica", {"naz": a["naz"]})
			if lato == "pl" and "pietra_erech" in tavolo["pl"]:
				await guerrieri.da_carta("pietra_erech")
		"abilita":
			avanza(a["naz"], "abilita")
			await mostra("politica", {"naz": a["naz"]})
		"recluta":
			return await _az_recluta(lato)
		"personaggio":
			return await entra(a["pers"], true)
		"voce":
			if a["m"] == 0:
				for r in ["orthanc", "north_dunland", "south_dunland"]:
					if libera(r, "om") and reg[r]["ctrl"] == "om":
						await recluta("isengard", 0, r)
						await limite_unita(r, "om")
			else:
				await promuovi("orthanc", "isengard", 2)
			if "saruman_vicino" in tavolo["pl"]:
				await guerrieri.da_carta("saruman_vicino")
		"via_palantir":
			if d != "w":
				await spendi_anello("pl")
				anello_usato["pl"] = true
			scarta_tavolo("om", "palantir")
		"via_follia":
			scarta_tavolo("om", "follia_denethor")
		"via_protezione":
			var sc := []
			for t in ["e", "p"]:
				var cc := _carte_da_scartare(t)
				var i := 0
				if cc.size() > 1:
					i = await chiedi("om", {"ctx": "scarta_per", "titolo": "Scarta una carta", "testo": "Scegli la carta %s da scartare." % ("Esercito" if t == "e" else "Personaggio"), "opz": cc.map(func(c): return {"t": Dati.carta(c)["nome"], "carta": c}), "annulla": sc.is_empty()})
					if i < 0:
						return false
				sc.append(cc[i])
			for c in sc:
				scarta_mano("om", c)
			scarta_tavolo("pl", a["carta_t"])
		"pesca":
			await pesca(lato, a["m"])
			nota("%s una carta %s." % ["I Popoli Liberi pescano" if lato == "pl" else "L'Ombra pesca", "Personaggio" if a["m"].ends_with("_p") else ("Fazione" if a["m"].ends_with("_f") else "Strategia")], lato)
			await limite_mano(lato)
		"carta":
			var c: String = a["carta"]
			mano[lato].erase(c)
			nota("Carta giocata: «%s»." % Dati.carta(c)["nome"], lato)
			await mostra("carta", {"carta": c, "lato": lato})
			var pal = "palantir" in tavolo["om"]
			var guida_g: bool = comp["guida"] == "gandalf" and not narya
			var lancia: bool = lato == "om" and opz["lome"] and Dati.carta(c)["mazzo"] == "om_p" and in_gioco("re_angmar") and not in_mordor() and dove("re_angmar") == comp["reg"]
			if Dati.carta(c)["tavolo"]:
				tavolo[lato].append(c)
			else:
				scarti[lato].append(c)
			await eventi.gioca(lato, c)
			if lato == "pl" and opz["wome"] and Dati.carta(c)["mazzo"] == "pl_f":
				await guerrieri.dopo_carta(c)
			if finita():
				return true
			await limite_mano(lato)
			if lancia and not mazzi["om_p"].is_empty() and await conferma("om", "lancia", "Lancia di terrore", "Il Re Stregone è con la Compagnia: vuoi pescare un'altra carta Personaggio?", "Pesca", "No"):
				await pesca("om", "om_p")
				await limite_mano("om")
				pal = false
			if Dati.base_dado(d) == "v" or (d == "w" and not _tipo_diretto(c, "w")):
				if lato == "pl" and guida_g and comp["guida"] == "gandalf":
					var mz: String = Dati.carta(c)["mazzo"]
					if (not mazzi[mz].is_empty() or (mz == "pl_f" and guerrieri.mazzo_ok("pl"))) and await conferma("pl", "gandalf_pesca", "Gandalf guida la Compagnia", "Hai giocato una carta con un dado Evento: vuoi pescarne una dallo stesso mazzo?", "Pesca", "No"):
						await pesca("pl", mz)
						await limite_mano("pl")
				if lato == "om" and pal and "palantir" in tavolo["om"]:
					await pesca_scelta("om", "Il Palantír di Orthanc")
	return true


func _tipo_diretto(_c: String, d: String) -> bool:
	# la Volontà dell'Ovest si può sempre usare come dado Evento
	return d != "w"


func pesca_scelta(lato: String, titolo: String) -> void:
	var o := []
	for m in ["_p", "_s"]:
		if not mazzi[lato + m].is_empty():
			o.append({"t": "Mazzo Personaggio" if m == "_p" else "Mazzo Strategia", "m": lato + m})
	if opz["wome"] and guerrieri.mazzo_ok(lato):
		o.append({"t": "Mazzo Fazione", "m": lato + "_f"})
	if o.is_empty():
		return
	var i := 0
	if o.size() > 1:
		i = await chiedi(lato, {"ctx": "pesca_scelta", "titolo": titolo, "testo": "Da quale mazzo peschi?", "opz": o})
	await pesca(lato, o[i]["m"])
	await limite_mano(lato)


func promuovi(r: String, naz: String, n: int) -> void:
	var l := lato_naz(naz)
	var k: int = mini(n, mini(reg[r][l]["u"].get(naz, [0, 0])[0], riserva[naz][1]))
	for i in k:
		Forza.aggiungi(reg[r][l], naz, 0, -1)
		riserva[naz][0] += 1
		riserva[naz][1] -= 1
		Forza.aggiungi(reg[r][l], naz, 1, 1)
	nota("%s: %d Regolari diventano Scelte." % [Dati.nome(r), k], l)
	await mostra("recluta", {"reg": r, "lato": l})


func _az_separa(extra: int, assedio_ok := false, liv_fisso := 0) -> bool:
	var o := []
	for c in comp["comp"]:
		o.append([ "p:" + c, 1])
	var r := await chiedi("pl", {"ctx": "chi_separa", "titolo": "Separa Compagni", "testo": "Scegli uno o più Compagni: si muovono insieme di %d regioni più il Livello più alto del gruppo." % (comp["passi"] + extra), "voci": o, "opz": [], "annulla": true, "min": 1, "max": 7})
	if r < 0:
		return false
	var cc: Array = Forza.decodifica(o, r)["pers"]
	if cc.is_empty():
		return false
	var liv := liv_fisso
	if liv == 0:
		for c in cc:
			liv = maxi(liv, livello(c))
	await separa(cc, liv + extra, assedio_ok)
	return true


func _liv_mov(cc: Array) -> int:
	var l := 0
	for c in cc:
		var x := livello(c)
		if c == "bianco" and (cc.size() == 1 or (cc.size() == 2 and (cc[0] in Dati.HOBBIT or cc[1] in Dati.HOBBIT))):
			x = 4
		l = maxi(l, x)
	return l


## Muove i Compagni sulla mappa, un gruppo alla volta. uno: un solo gruppo; extra e liv: vedi carte.
func muovi_compagni(uno := false, extra := 0, liv := 0, assedio_ok := false) -> void:
	var fatti := []
	while not finita():
		var rr := []
		for r in reg:
			if reg[r]["assedio"] != "pl" and reg[r]["pl"]["pers"].any(func(p): return livello(p) > 0 and not p in fatti):
				rr.append(r)
		rr.sort()
		if rr.is_empty():
			return
		var da := await scegli_regione("pl", "compagni_da", "Muovi i Compagni", "Scegli la regione da cui muovere un Compagno o un gruppo (Indietro per finire).", rr, true)
		if da == "":
			return
		var sub := Forza.nuova()
		sub["pers"] = reg[da]["pl"]["pers"].filter(func(p): return livello(p) > 0 and not p in fatti)
		var g: Dictionary = sub
		if sub["pers"].size() > 1:
			g = await chiedi_truppe("pl", sub, "compagni_chi", "Muovi i Compagni", "Chi si muove insieme?", {"min": 1, "reg": da})
			if g.is_empty() or g["pers"].is_empty():
				continue
		var n: int = (liv if liv > 0 else _liv_mov(g["pers"])) + extra
		var dd: Array = raggiungibili(da, n, "pl", assedio_ok).keys()
		dd.erase(da)
		dd.sort()
		var a := await scegli_regione("pl", "compagni_a", "Muovi i Compagni", "Dove vanno? (fino a %d regioni)" % n, dd, true, {"cc": g["pers"], "da": da})
		if a == "":
			continue
		await sposta_pers(g["pers"], da, a, "pl")
		fatti.append_array(g["pers"])
		if uno:
			return


func sposta_pers(cc: Array, da: String, a: String, lato: String) -> void:
	for c in cc:
		reg[da][lato]["pers"].erase(c)
		reg[a][lato]["pers"].append(c)
	nota("%s: da %s a %s." % [", ".join(cc.map(func(c): return nome_p(c))), Dati.nome(da), Dati.nome(a)], lato)
	await mostra("personaggi", {"da": da, "a": a, "pers": cc})
	if lato == "pl":
		for c in cc:
			compagno_arriva(c, a)
	controlla_tavolo()


## Dove può volare un Nazgûl: ovunque, tranne le Roccaforti dei Popoli Liberi non assediate.
func dest_nazgul() -> Array:
	var out := []
	for r in reg:
		if Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "pl" and reg[r]["assedio"] != "pl":
			continue
		out.append(r)
	out.sort()
	return out


func muovi_nazgul(con_servitori: bool) -> void:
	var fermi := {}   # Nazgûl arrivati in questa azione: non si muovono di nuovo
	var fatti := []
	while not finita():
		var rr := []
		for r in reg:
			var fz: Dictionary = reg[r]["om"]
			if fz["nz"] - fermi.get(r, 0) > 0 or not servitori_mobili(r, con_servitori, fatti).is_empty():
				rr.append(r)
		rr.sort()
		if rr.is_empty():
			return
		var da := await scegli_regione("om", "nazgul_da", "Muovi Nazgûl e Servitori", "Scegli la regione da cui partono (Indietro per finire).", rr, true, {"fermi": fermi, "fatti": fatti})
		if da == "":
			return
		var sub := Forza.nuova()
		sub["nz"] = reg[da]["om"]["nz"] - fermi.get(da, 0)
		sub["pers"] = servitori_mobili(da, con_servitori, fatti)
		var g: Dictionary = sub
		if sub["nz"] + sub["pers"].size() > 1:
			g = await chiedi_truppe("om", sub, "nazgul_chi", "Muovi Nazgûl e Servitori", "Chi si muove?", {"min": 1, "reg": da})
			if g.is_empty() or Forza.vuota(g):
				continue
		var dd := dest_nazgul()
		for p in g["pers"]:
			if p in Dati.A_PIEDI:
				var rg := raggiungibili(da, livello(p), "om")
				dd = dd.filter(func(r): return rg.has(r))
		dd.erase(da)
		var a := await scegli_regione("om", "nazgul_a", "Muovi Nazgûl e Servitori", "Dove vanno?", dd, true, {"da": da, "g": g})
		if a == "":
			continue
		Forza.togli(reg[da]["om"], g)
		Forza.unisci(reg[a]["om"], g)
		fermi[a] = fermi.get(a, 0) + g["nz"]
		fatti.append_array(g["pers"])
		nota("%s: da %s a %s." % [Forza.descrivi(g), Dati.nome(da), Dati.nome(a)], "om")
		await mostra("volo", {"da": da, "a": a, "g": g})
	controlla_tavolo()


# ---------- movimento delle Armate ----------

func armate_mobili(lato: String, capo: bool, escluse := {}) -> Array:
	var out := []
	for r in reg:
		if not ha_armata(r, lato) or reg[r]["assedio"] == lato:
			continue
		var fz: Dictionary = reg[r][lato]
		if escluse.has(r):
			fz = fz.duplicate(true)
			Forza.togli(fz, escluse[r])
			if Forza.unita(fz) == 0:
				continue
		if capo and not ha_capo(fz):
			continue
		if not destinazioni(fz, lato, r).is_empty():
			out.append(r)
	out.sort()
	return out


## Regioni adiacenti in cui può entrare almeno una parte dell'Armata.
func destinazioni(fz: Dictionary, lato: String, da: String) -> Array:
	var out := []
	for v in Dati.vicini(da):
		if not libera_movimento(v, lato) or reg[v]["assedio"] == lato or (lato == "om" and protetta(v)):
			continue
		if not Forza.vuota(_parte_ammessa(fz, v)) and Forza.unita(_parte_ammessa(fz, v)) > 0:
			out.append(v)
	out.sort()
	return out


## La parte di un'Armata che può entrare nella regione r (Nazioni in guerra, o a casa loro).
func _parte_ammessa(fz: Dictionary, r: String) -> Dictionary:
	var nr: String = Dati.reg(r)["naz"]
	var g: Dictionary = fz.duplicate(true)
	if nr == "":
		return g
	for n in fz["u"]:
		if not in_guerra(n) and n != nr:
			g["u"].erase(n)
	for n in fz["cap"]:
		if not in_guerra(n) and n != nr:
			g["cap"].erase(n)
	return g


func _immobili(fz: Dictionary) -> Dictionary:
	var g: Dictionary = fz.duplicate(true)
	g["pers"] = g["pers"].filter(func(p): return livello(p) > 0)
	return g


## Muove fino a n Armate di una regione. false se non ne è stata mossa nessuna.
func _az_muovi(lato: String, capo: bool, n: int, filtro := Callable()) -> bool:
	var arrivate := {}
	var fatte := 0
	while fatte < n and not finita():
		var rr := armate_mobili(lato, capo, arrivate)
		if filtro.is_valid():
			rr = rr.filter(filtro)
		if rr.is_empty():
			break
		var da := await scegli_regione(lato, "muovi_da", "Muovi un'Armata", "Scegli l'Armata da muovere%s." % (" (%d di %d; Indietro per finire)" % [fatte + 1, n] if n > 1 else ""), rr, true, {"fatte": fatte, "capo": capo, "arrivate": arrivate})
		if da == "":
			break
		var fz: Dictionary = reg[da][lato].duplicate(true)
		if arrivate.has(da):
			Forza.togli(fz, arrivate[da])
		var a := await scegli_regione(lato, "muovi_a", "Muovi un'Armata", "Dove va l'Armata di %s?" % Dati.nome(da), destinazioni(fz, lato, da), true, {"da": da})
		if a == "":
			continue
		var g := await scegli_parte(lato, _immobili(_parte_ammessa(fz, a)), da, a, capo)
		if g.is_empty():
			continue
		await sposta(lato, da, a, g)
		if not arrivate.has(a):
			arrivate[a] = Forza.nuova()
		Forza.unisci(arrivate[a], g)
		fatte += 1
	return fatte > 0


func scegli_parte(lato: String, fz: Dictionary, da: String, a: String, capo: bool) -> Dictionary:
	if Forza.voci(fz).size() == 1 and Forza.voci(fz)[0][1] == 1:
		return fz
	var g := await chiedi_truppe(lato, fz, "muovi_truppe", "Da %s a %s" % [Dati.nome(da), Dati.nome(a)], "Quali pedine si muovono?", {"min": 1, "unita": true, "capo": capo, "reg": da, "a": a})
	if g.is_empty() or Forza.unita(g) == 0 or (capo and not ha_capo(g)):
		return {}
	return g


func sposta(lato: String, da: String, a: String, g: Dictionary, finale := true) -> void:
	Forza.togli(reg[da][lato], g)
	Forza.unisci(reg[a][lato], g)
	nota("%s muove da %s a %s: %s." % [["Un'Armata libera", "Un'Armata dell'Ombra"][int(lato == "om")], Dati.nome(da), Dati.nome(a), Forza.descrivi(g)], lato)
	await mostra("armata", {"da": da, "a": a, "g": g, "lato": lato})
	if opz["wome"] and lato == "om":
		await guerrieri.segue(da, a, false, {"corsari": guerrieri.minimo_navi})
	await sistema(da)
	await arriva(a, lato)
	if lato == "pl":
		for p in g["pers"]:
			compagno_arriva(p, a)
	if finale:
		await limite_unita(a, lato)
	await sistema(a)


# ---------- reclutamento ----------

## Coppie possibili con un dado Reclutamento: [{naz, tipo, reg}] (tipo 3 = Nazgûl)
func reclutabili(lato: String) -> Array:
	var out := []
	for r in reg:
		var d := Dati.reg(r)
		if not Dati.e_insediamento(r) or d["lato"] != lato or reg[r]["ctrl"] != lato or ((reg[r]["assedio"] == lato or not libera(r, lato)) and not (r == "lorien" and lato == "pl" and reg[r]["assedio"] == "pl" and in_gioco("galadriel"))):
			continue
		var n: String = d["naz"]
		if not in_guerra(n):
			continue
		for t in 3:
			if riserva[n][t] > 0 and not (t == 2 and lato == "om"):
				out.append({"naz": n, "tipo": t, "reg": r})
		if n == "sauron" and d["ins"] == "roccaforte" and nz_riserva > 0:
			out.append({"naz": n, "tipo": 3, "reg": r})
	return out


func _az_recluta(lato: String) -> bool:
	var primo := {}
	for k in 2:
		var tt := []
		for x in reclutabili(lato):
			if k == 1 and (x["tipo"] == 1 or x["reg"] == primo["reg"]):
				continue
			tt.append(x)
		if tt.is_empty():
			break
		var o := []
		for x in tt:
			o.append({"t": "%s: %s" % [Dati.nome(x["reg"]), ["una Regolare", "una Scelta (azione intera)", "un Capitano", "un Nazgûl"][x["tipo"]]], "reg": x["reg"], "naz": x["naz"], "tipo": x["tipo"]})
		var i := await chiedi(lato, {"ctx": "recluta", "titolo": "Recluta rinforzi", "testo": "Una Scelta, oppure due pedine fra Regolari e %s in due Insediamenti diversi.%s" % ["Capitani" if lato == "pl" else "Nazgûl", " Scegli la seconda (Indietro per fermarti)." if k == 1 else ""], "opz": o, "annulla": true, "k": k, "primo": primo})
		if i < 0:
			return k == 1
		var x: Dictionary = tt[i]
		if x["tipo"] == 3:
			await recluta_nz(x["reg"])
		else:
			await recluta(x["naz"], x["tipo"], x["reg"])
		await limite_unita(x["reg"], lato)
		if x["tipo"] == 1:
			return true
		primo = x
	return true


func dove_entra(p: String) -> Array:
	if pers_stato.get(p, "") != "attesa":
		return []
	match p:
		"saruman":
			return ["orthanc"] if in_guerra("isengard") and reg["orthanc"]["ctrl"] == "om" else []
		"elrond", "galadriel":
			var c := "rivendell" if p == "elrond" else "lorien"
			return [c] if (in_guerra("sauron") or in_guerra("elfi")) and reg[c]["ctrl"] == "pl" else []
		"barbalbero":
			return ["fangorn"] if in_gioco("bianco") and guerrieri.compagno_a_fangorn() else []
		"balrog_moria":
			return ["moria"]
		"gothmog":
			return ["minas_morgul"] if in_guerra("sauron") and reg["minas_morgul"]["ctrl"] == "om" and not in_gioco("re_stregone") else []
		"re_angmar":
			if in_mordor() or stregone_cambiato or pers_stato["re_stregone"] == "morto":
				return []
			if Dati.reg(comp["reg"])["ins"] == "roccaforte" and _citta_pl(comp["reg"]):
				return []
			return [dove("re_stregone")] if in_gioco("re_stregone") else [comp["reg"]]
		"numenoreano":
			if pers_stato["bocca"] != "attesa" or not (in_mordor() or punti("pl") >= 1):
				return []
			var rr := reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "sauron" and Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "om")
			rr.sort()
			return rr
		"re_stregone":
			if pers_stato.get("re_angmar", "attesa") == "morto" or stregone_cambiato:
				return []
			if in_gioco("re_angmar"):
				return [dove("re_angmar")] if in_guerra("sauron") and Dati.NAZ_PL.any(func(n): return in_guerra(n)) else []
			if not in_guerra("sauron") or not Dati.NAZ_PL.any(func(n): return in_guerra(n)):
				return []
			var rr := reg.keys().filter(func(r): return reg[r]["om"]["u"].has("sauron"))
			rr.sort()
			return rr
		"bocca":
			if pers_stato.get("numenoreano", "attesa") != "attesa":
				return []
			if not in_mordor() and not Dati.NAZ_PL.all(func(n): return in_guerra(n)):
				return []
			var rr := reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "sauron" and Dati.reg(r)["ins"] == "roccaforte" and reg[r]["ctrl"] == "om")
			rr.sort()
			return rr
		"bianco":
			if "gandalf" in comp["comp"] or not servitore_visto:
				return []
			var r := dove("gandalf")
			if r != "":
				return [r]
			var rr := ["fangorn"]
			for x in ["grey_havens", "lorien", "rivendell", "woodland_realm"]:
				if reg[x]["ctrl"] == "pl":
					rr.append(x)
			return rr
		"aragorn":
			var r := dove("grampasso")
			return [r] if r in ["minas_tirith", "dol_amroth", "pelargir"] and reg[r]["ctrl"] == "pl" else []
	return []


func entra(p: String, annulla := false) -> bool:
	var rr := dove_entra(p)
	var r := await scegli_regione("om" if Dati.pers(p)["lato"] == "om" else "pl", "entra_dove", nome_p(p), "Dove entra in gioco?", rr, annulla and rr.size() > 1, {"pers": p})
	if r == "":
		return false
	var l: String = Dati.pers(p)["lato"]
	if p == "bianco":
		var g := dove("gandalf")
		if g != "":
			reg[g]["pl"]["pers"].erase("gandalf")
		pers_stato["gandalf"] = "sostituito"
	if p == "aragorn":
		pers_stato["grampasso"] = "sostituito"
		if "grampasso" in guerrieri.faz["morti"]["pers"]:
			guerrieri.faz["morti"]["pers"].erase("grampasso")
			guerrieri.faz["morti"]["pers"].append("aragorn")
			pers_stato[p] = "gioco"
			nota("Aragorn entra in gioco a %s, alla testa dei Morti." % Dati.nome(r), "pl")
			await mostra("personaggio", {"pers": p, "reg": r})
			compagno_arriva(p, r)
			return true
		reg[r]["pl"]["pers"].erase("grampasso")
	if p in Dati.STREGONI:
		var altro_s: String = Dati.STREGONI[1 - Dati.STREGONI.find(p)]
		if in_gioco(altro_s):
			reg[r]["om"]["pers"].erase(altro_s)
			pers_stato[altro_s] = "sostituito"
			stregone_cambiato = true
	pers_stato[p] = "gioco"
	reg[r][l]["pers"].append(p)
	nota("%s entra in gioco a %s." % [nome_p(p), Dati.nome(r)], l)
	await mostra("personaggio", {"pers": p, "reg": r})
	if l == "om":
		if not p in ["re_angmar", "balrog_moria", "gothmog"]:
			servitore_visto = true
		if p == "balrog_moria":
			await signori.entra_balrog()
		if p == "re_stregone":
			for n in Dati.NAZ_PL:
				attiva_naz(n, "stregone")
	else:
		compagno_arriva(p, r)
	return true


# ---------- battaglie (vedi battaglia.gd) ----------

## Attacchi possibili: [{da, a, tipo}]  tipo: campale, assedio, sortita
func attacchi(lato: String, capo: bool, filtro := Callable()) -> Array:
	var out := []
	var n := Dati.altro(lato)
	for r in reg:
		if not ha_armata(r, lato):
			continue
		var fz := belligerante(reg[r][lato])
		if Forza.unita(fz) == 0 or (capo and not ha_capo(fz)):
			continue
		if filtro.is_valid() and not filtro.call(r):
			continue
		if reg[r]["assedio"] == n:
			if not (lato == "om" and protetta(r)):
				out.append({"da": r, "a": r, "tipo": "assedio"})
		if reg[r]["assedio"] == lato:
			out.append({"da": r, "a": r, "tipo": "sortita"})
			continue
		for v in Dati.vicini(r):
			if ha_armata(v, n) and reg[v]["assedio"] != n and not (lato == "om" and protetta(v)):
				out.append({"da": r, "a": v, "tipo": "campale"})
	return out


func attacca_scelta(lato: String, capo: bool, filtro := Callable(), extra := {}, solo := Callable()) -> bool:
	while not finita():
		var aa := attacchi(lato, capo, filtro)
		if solo.is_valid():
			aa = aa.filter(solo)
		if aa.is_empty():
			return false
		var o := []
		for x in aa:
			var nm: String = {"campale": "Da %s attacca %s" % [Dati.nome(x["da"]), Dati.nome(x["a"])], "assedio": "Assalto alla Roccaforte: %s" % Dati.nome(x["a"]), "sortita": "Sortita da %s" % Dati.nome(x["a"])}[x["tipo"]]
			o.append({"t": nm, "reg": x["a"], "da": x["da"], "tipo": x["tipo"]})
		var i := await chiedi(lato, {"ctx": "attacca", "titolo": "Attacca", "testo": "Scegli l'attacco.", "opz": o, "annulla": true, "capo": capo})
		if i < 0:
			return false
		var x: Dictionary = aa[i]
		var fz := belligerante(reg[x["da"]][lato])
		var g: Dictionary = fz
		if Forza.voci(fz).size() > 1 or Forza.unita(fz) > 1:
			g = await chiedi_truppe(lato, fz, "attacca_truppe", "Chi attacca?", "Il resto rimane come retroguardia e non partecipa alla battaglia.", {"min": 1, "unita": true, "capo": capo, "reg": x["da"], "a": x["a"], "tipo": x["tipo"]})
			if g.is_empty() or Forza.unita(g) == 0 or (capo and not ha_capo(g)):
				continue
		await Battaglia.new(self).combatti(lato, x["da"], x["a"], x["tipo"], g, extra)
		return true
	return false


# ---------- salvataggio ----------

func salva() -> Dictionary:
	return {"seme": seme, "mosse": mosse.duplicate()}
