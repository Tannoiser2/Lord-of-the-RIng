class_name Guerrieri
extends RefCounted
## «I Guerrieri della Terra di Mezzo»: le Fazioni (pedine, dadi, terzo mazzo), le Chiamate alla battaglia e le carte aggiunte.

var m: Motore
var faz := {}          # Fazione -> {stato: attesa|gioco|fuori, reg: {regione: n}, extra: pedine aggiunte alla preparazione, perse, pers}
var su_carta := {}     # pedine ferme su una carta del tavolo
var ent_marciato := false
var dado := {"pl": false, "om": false}

const PL := ["morti", "aquile_f", "ent"]
const OM := ["corsari", "dunlandiani", "ragni"]
const NOMI := {"morti": "i Morti di Dunclivo", "aquile_f": "le Aquile", "ent": "gli Ent", "corsari": "i Corsari di Umbar", "dunlandiani": "i Dunlandiani", "ragni": "i Ragni"}
const UNO := {"morti": "Morto", "aquile_f": "Aquila", "ent": "Ent", "corsari": "Corsaro", "dunlandiani": "Dunlandiano", "ragni": "Ragno"}
const TANTI := {"morti": "Morti", "aquile_f": "Aquile", "ent": "Ent", "corsari": "Corsari", "dunlandiani": "Dunlandiani", "ragni": "Ragni"}
const NOMI_DADO := {"r": "Fazione: recluta", "gp": "Fazione: gioca o pesca", "pr": "Fazione: gioca o recluta", "gr": "Fazione: pesca o recluta", "w": "Fazione: a scelta", "o": "Occhio"}
const CARTE_TAV := {"lunghe_file": "aquile_f", "saruman_vicino": "ent", "pietra_erech": "morti"}
const LIMITI := {"corsari": 5, "dunlandiani": 3}
const DUNLAND := ["north_dunland", "south_dunland"]
const OLTRE_MONTI := ["helms_deep", "westemnet", "edoras"]
## Carte dei mazzi base sostituite da questa espansione.
const TOLTE := ["gwaihir", "aquile", "ent_barbalbero", "ent_ucorni", "ent_consulta", "morti_dunclivo", "corsari", "furia_dunlandiani", "tana_shelob"]


func _init(motore: Motore) -> void:
	m = motore
	for f in PL + OM:
		faz[f] = {"stato": "attesa", "reg": {}, "extra": 0, "perse": 0, "pers": []}


# ---------- conti ----------

func gioca_f(f: String) -> bool:
	return faz[f]["stato"] == "gioco"


func n_in(f: String, r: String) -> int:
	return faz[f]["reg"].get(r, 0)


func tot(f: String) -> int:
	var n := 0
	for r in faz[f]["reg"]:
		n += faz[f]["reg"][r]
	return n


func riserva(f: String) -> int:
	var n: int = 8 - tot(f) - faz[f]["extra"] - faz[f]["perse"]
	for c in CARTE_TAV:
		if CARTE_TAV[c] == f:
			n -= su_carta.get(c, 0)
	return n


func di(lato: String) -> Array:
	return PL if lato == "pl" else OM


func regioni(f: String) -> Array:
	var rr: Array = faz[f]["reg"].keys()
	rr.sort()
	return rr


func dove_morti() -> String:
	return "" if faz["morti"]["reg"].is_empty() else faz["morti"]["reg"].keys()[0]


func quanti(f: String, n: int) -> String:
	return "%d %s" % [n, UNO[f] if n == 1 else TANTI[f]]


func metti(f: String, r: String, n := 1, da_carta := false) -> int:
	var k := n if da_carta else mini(n, riserva(f))
	if LIMITI.has(f):
		k = mini(k, LIMITI[f] - n_in(f, r))
	if k <= 0:
		return 0
	faz[f]["reg"][r] = n_in(f, r) + k
	m.nota("%s: %s." % [Dati.nome(r), quanti(f, k)], "pl" if f in PL else "om")
	return k


func togli(f: String, r: String, n := 1) -> void:
	var k := mini(n, n_in(f, r))
	if k <= 0:
		return
	faz[f]["reg"][r] -= k
	if faz[f]["reg"][r] <= 0:
		faz[f]["reg"].erase(r)
	if f in PL:
		faz[f]["perse"] += k
	if faz["morti"]["stato"] == "gioco" and f == "morti" and faz[f]["reg"].is_empty():
		_sciogli_morti(r)
	controlla()


func _sposta(f: String, da: String, a: String, n: int) -> void:
	faz[f]["reg"][da] = n_in(f, da) - n
	if faz[f]["reg"][da] <= 0:
		faz[f]["reg"].erase(da)
	faz[f]["reg"][a] = n_in(f, a) + n


## Aggiunge una pedina alla preparazione di una Fazione non ancora in gioco.
func _alla_preparazione(f: String, n: int, da_carta := false) -> void:
	var k := n if da_carta else mini(n, riserva(f))
	faz[f]["extra"] += k
	if k > 0:
		m.nota("%s in più quando la Fazione entrerà in gioco." % quanti(f, k), "pl" if f in PL else "om")


func _sciogli_morti(r: String) -> void:
	for p in faz["morti"]["pers"]:
		m.reg[r]["pl"]["pers"].append(p)
	faz["morti"]["pers"] = []


func congeda_morti() -> void:
	var r := dove_morti()
	_sciogli_morti(r)
	m.nota("%s lascia l'Armata dei Morti, che si scioglie." % m.nome_p(m.eventi._re()), "pl")
	_fuori("morti")


func _fuori(f: String) -> void:
	if f == "morti" and dove_morti() != "":
		_sciogli_morti(dove_morti())
	faz[f]["stato"] = "fuori"
	faz[f]["reg"] = {}
	faz[f]["extra"] = 0
	m.nota("La Fazione è eliminata: %s." % NOMI[f], "om" if f in PL else "pl")
	for c in CARTE_TAV:
		if CARTE_TAV[c] == f:
			su_carta[c] = 0


func compagno_a_fangorn() -> bool:
	return m.reg["fangorn"]["pl"]["pers"].any(func(p): return p != "barbalbero") or (not m.in_mordor() and not m.comp.get("mare", false) and m.comp["reg"] == "fangorn")


## Condizioni di eliminazione e carte sul tavolo da scartare.
func controlla() -> void:
	if gioca_f("morti") and (tot("morti") == 0 or not faz["morti"]["pers"].any(func(p): return p in ["grampasso", "aragorn"])):
		_fuori("morti")
	if gioca_f("aquile_f") and tot("aquile_f") == 0:
		_fuori("aquile_f")
	if gioca_f("ent") and (boschi().is_empty() or not (compagno_a_fangorn() or "barbalbero" in m.reg["fangorn"]["pl"]["pers"])):
		_fuori("ent")
	if gioca_f("ragni") and tot("ragni") == 0:
		_fuori("ragni")
	if faz["corsari"]["stato"] != "fuori" and m.reg["umbar"]["ctrl"] == "pl" and gioca_f("corsari"):
		_fuori("corsari")
	if gioca_f("dunlandiani") and DUNLAND.all(func(r): return m.reg[r]["ctrl"] == "pl"):
		_fuori("dunlandiani")
	for c in CARTE_TAV:
		if c in m.tavolo["pl"] and su_carta.get(c, 0) <= 0:
			m.scarta_tavolo("pl", c)
	if m.reg["helms_deep"]["ctrl"] == "om" and m.reg["edoras"]["ctrl"] == "om":
		m.scarta_tavolo("pl", "porta_oscura")
	if not "merry" in m.comp["comp"] or not "pipino" in m.comp["comp"]:
		m.scarta_tavolo("pl", "fidarsi")


# ---------- entrata in gioco e reclutamento ----------

func puo_entrare(f: String) -> bool:
	if faz[f]["stato"] != "attesa":
		return false
	match f:
		"morti":
			var r := m.dove(m.eventi._re()) if m.eventi._re() != "" else ""
			return r != "" and (r == "erech" or r in Dati.vicini("erech") or r in OLTRE_MONTI)
		"aquile_f":
			return m.in_mordor() or m.comp["reg"] != "rivendell" or m.in_gioco("bianco")
		"ent":
			return m.in_gioco("saruman") and compagno_a_fangorn()
		"corsari":
			return m.in_guerra("sudest") and m.reg["umbar"]["ctrl"] == "om"
		"dunlandiani":
			return m.in_gioco("saruman") and not _dunland().is_empty()
		"ragni":
			return m.in_mordor() or m.comp["reg"] != "rivendell"
	return false


func _dunland() -> Array:
	return DUNLAND.filter(func(r): return m.reg[r]["ctrl"] == "om")


func entra(f: String) -> void:
	faz[f]["stato"] = "gioco"
	m.nota("Entrano in gioco %s." % NOMI[f], "pl" if f in PL else "om")
	var ex: int = faz[f]["extra"]
	faz[f]["extra"] = 0
	var dd: Array = {"morti": ["erech"], "aquile_f": ["eagles_eyrie"], "ent": ["fangorn"], "corsari": ["umbar"], "dunlandiani": _dunland(), "ragni": ["dol_guldur", "minas_morgul"]}[f]
	var n: int = {"morti": 2, "aquile_f": 2, "ent": 2, "corsari": 3, "dunlandiani": 2, "ragni": 1}[f]
	if f == "morti":
		await _raccogli_morti()
	for r in dd:
		metti(f, r, n)
	for k in ex:
		var liberi := dd.filter(func(r): return not LIMITI.has(f) or n_in(f, r) < LIMITI[f])
		if liberi.is_empty():
			break
		var r := await m.scegli_regione("pl" if f in PL else "om", "faz_extra", "Entrano in gioco %s" % NOMI[f], "Dove metti la pedina in più?", liberi, false, {"faz": f})
		metti(f, r)
	await m.mostra("fazione", {"faz": f, "reg": dd[0]})
	controlla()


## Grampasso (o Aragorn) e i Compagni che vuole con lui raggiungono Erech.
func _raccogli_morti() -> void:
	var re := m.eventi._re()
	var da := m.dove(re)
	var cc := [re]
	var altri: Array = m.reg[da]["pl"]["pers"].filter(func(p): return p != re and m.livello(p) > 0)
	if not altri.is_empty():
		var g := Forza.nuova()
		g["pers"] = altri
		var x := await m.chiedi_truppe("pl", g, "morti_chi", "I Morti di Dunclivo", "Chi va a Erech con %s?" % m.nome_p(re), {"min": 0})
		if not x.is_empty():
			cc.append_array(x["pers"])
	for p in cc:
		m.reg[da]["pl"]["pers"].erase(p)
	faz["morti"]["pers"] = cc
	if da != "erech":
		await m.mostra("personaggi", {"da": da, "a": "erech", "pers": cc})


func dove_recluta(f: String) -> Array:
	if not gioca_f(f) or riserva(f) <= 0:
		return []
	match f:
		"morti":
			return [dove_morti()]
		"aquile_f":
			return ["eagles_eyrie"]
		"ent":
			return boschi()
		"corsari":
			return ["umbar"] if n_in(f, "umbar") < 5 else []
		"ragni":
			return ["dol_guldur"]
		"dunlandiani":
			var rr := ["dunland"] if _dunland().any(func(r): return n_in(f, r) < 3) else []
			for r in m.reg:
				if Dati.reg(r)["naz"] in ["isengard", "rohan"] and not r in DUNLAND and m.ha_armata(r, "om") and m.reg[r]["assedio"] != "om" and n_in(f, r) < 3:
					rr.append(r)
			return rr
	return []


func recluta(f: String) -> void:
	var rr := dove_recluta(f)
	if rr.is_empty():
		return
	match f:
		"ragni":
			metti(f, "dol_guldur")
			metti(f, "minas_morgul")
			await m.mostra("fazione", {"faz": f, "reg": "dol_guldur"})
		"dunlandiani":
			var i := 0
			if rr.size() > 1:
				var o := []
				for r in rr:
					o.append({"t": "Uno in ogni Insediamento del Dunland"} if r == "dunland" else {"t": "Uno a " + Dati.nome(r), "reg": r})
				i = await m.chiedi("om", {"ctx": "faz_recluta", "titolo": "Recluta i Dunlandiani", "testo": "Dove arrivano?", "opz": o, "faz": f})
			if rr[i] == "dunland":
				for r in _dunland():
					metti(f, r)
			else:
				metti(f, rr[i])
			await m.mostra("fazione", {"faz": f, "reg": "north_dunland" if rr[i] == "dunland" else rr[i]})
		_:
			var r: String = rr[0]
			if rr.size() > 1:
				r = await m.scegli_regione("pl", "faz_recluta", "Recluta %s" % NOMI[f], "In quale Bosco?", rr, false, {"faz": f})
			metti(f, r)
			await m.mostra("fazione", {"faz": f, "reg": r})


## Recluta (o aggiunge alla preparazione) per effetto di una carta.
func _recluta_carta(f: String, r := "") -> void:
	if gioca_f(f):
		if r == "":
			await recluta(f)
		else:
			metti(f, r)
			await m.mostra("fazione", {"faz": f, "reg": r})
	elif faz[f]["stato"] == "attesa":
		_alla_preparazione(f, 1)


## Recluta una delle pedine ferme su una carta.
func da_carta(c: String) -> void:
	var f: String = CARTE_TAV[c]
	if su_carta.get(c, 0) <= 0:
		return
	su_carta[c] -= 1
	if gioca_f(f):
		var r: String = {"aquile_f": "eagles_eyrie", "ent": "fangorn", "morti": dove_morti()}[f]
		metti(f, r, 1, true)
		await m.mostra("fazione", {"faz": f, "reg": r})
	else:
		_alla_preparazione(f, 1, true)
	controlla()


# ---------- movimenti ----------

func _corsari_ok(r: String) -> bool:
	return Dati.reg(r)["costa"] or (Dati.reg(r)["naz"] == "gondor" and r != "erech") or r == "osgiliath"


## «Ben custoditi»: le Fazioni dei Popoli Liberi restano fuori dalle regioni con una Roccaforte dell'Ombra.
func custodita(r: String) -> bool:
	return "ben_custoditi" in m.tavolo["om"] and Dati.reg(r)["ins"] == "roccaforte" and m.reg[r]["ctrl"] == "om"


func mete(f: String, da: String, passi: int) -> Array:
	if f == "aquile_f":
		var rr := m.reg.keys().filter(func(r): return r != da and not custodita(r))
		rr.sort()
		return rr
	if f != "corsari" and m.reg[da]["assedio"] == "om":
		return []
	var v := {da: 0}
	var q := [da]
	while not q.is_empty():
		var x: String = q.pop_front()
		if v[x] >= passi:
			continue
		for y in Dati.vicini(x):
			if v.has(y):
				continue
			if f == "corsari":
				if not _corsari_ok(y):
					continue
			else:
				if m.reg[y]["assedio"] == "om" or (m.ha_armata(y, "pl") and m.reg[y]["assedio"] != "pl"):
					continue
				var d := Dati.reg(y)
				if d["lato"] == "pl" and m.reg[y]["ctrl"] == "pl" and m.reg[y]["assedio"] != "pl" and (d["ins"] == "roccaforte" or (f == "ragni" and Dati.e_insediamento(y))):
					continue
			v[y] = v[x] + 1
			q.append(y)
	v.erase(da)
	var out := v.keys().filter(func(r): return not LIMITI.has(f) or n_in(f, r) < LIMITI[f])
	out.sort()
	return out


## Muove le pedine di una Fazione, un gruppo alla volta (ognuna si muove una volta sola).
func muovi(f: String, passi: int, scopo := "") -> void:
	var l := "pl" if f in PL else "om"
	var fermi := {}
	while not m.finita() and gioca_f(f):
		var rr := regioni(f).filter(func(r): return n_in(f, r) - fermi.get(r, 0) > 0 and not mete(f, r, passi).is_empty())
		if rr.is_empty():
			return
		var da := await m.scegli_regione(l, "faz_da", "Muovi %s" % NOMI[f], "Da dove partono? (Indietro per finire)", rr, true, {"faz": f, "scopo": scopo, "passi": passi, "fermi": fermi})
		if da == "":
			return
		var a := await m.scegli_regione(l, "faz_a", "Muovi %s" % NOMI[f], "Dove vanno?" + ("" if f == "aquile_f" else " (fino a %d regioni)" % passi), mete(f, da, passi), true, {"faz": f, "scopo": scopo, "da": da})
		if a == "":
			continue
		var mx: int = n_in(f, da) - fermi.get(da, 0)
		if LIMITI.has(f):
			mx = mini(mx, LIMITI[f] - n_in(f, a))
		var k := await _quanti(l, f, mx, "Da %s a %s" % [Dati.nome(da), Dati.nome(a)], {"scopo": scopo, "a": a})
		_sposta(f, da, a, k)
		fermi[a] = fermi.get(a, 0) + k
		m.nota("%s: da %s a %s." % [quanti(f, k), Dati.nome(da), Dati.nome(a)], l)
		await _vola(f, da, a, k)
		if f == "ragni":
			await m.limite_unita(a, "om")


func _vola(f: String, da: String, a: String, n: int) -> void:
	var g := Forza.nuova()
	g["faz"] = {f: n}
	await m.mostra("volo", {"da": da, "a": a, "g": g})


func _quanti(l: String, f: String, mx: int, titolo: String, extra := {}, minimo := 1) -> int:
	if mx <= minimo:
		return mx
	var o := []
	for k in range(mx, minimo - 1, -1):
		o.append({"t": "Tutti (%d)" % k if k == mx else ("Nessuno" if k == 0 else str(k)), "n": k})
	var q := {"ctx": "faz_quanti", "titolo": titolo, "testo": "Quanti %s?" % TANTI[f], "opz": o, "faz": f}
	q.merge(extra)
	return int(o[await m.chiedi(l, q)]["n"])


## Le Fazioni dell'Ombra seguono l'Armata che si sposta. obbligo: ritirata (Dunlandiani e Ragni devono seguirla).
func segue(da: String, a: String, obbligo := false, minimi := {}) -> void:
	for f in OM:
		var n := n_in(f, da)
		if n == 0 or (f == "corsari" and not _corsari_ok(a)):
			continue
		if LIMITI.has(f):
			n = mini(n, LIMITI[f] - n_in(f, a))
		if n <= 0:
			continue
		var k := n
		if not obbligo or f == "corsari":
			k = await _quanti("om", f, n, "%s seguono l'Armata?" % TANTI[f], {"segue": true, "da": da, "a": a}, mini(n, minimi.get(f, 0)))
			if k == 0:
				continue
		_sposta(f, da, a, k)
		m.nota("%s con l'Armata a %s." % [quanti(f, k), Dati.nome(a)], "om")
	if n_in("ragni", a) > 0:
		await m.limite_unita(a, "om")


## Un'Armata dell'Ombra è distrutta: Dunlandiani e Ragni con lei sono eliminati.
func armata_distrutta(r: String) -> void:
	for f in ["dunlandiani", "ragni"]:
		if n_in(f, r) > 0:
			m.nota("Con l'Armata cadono %s." % quanti(f, n_in(f, r)), "pl")
			togli(f, r, 8)


## Pedine che valgono come unità dell'Ombra nella regione della Compagnia.
func presenza_caccia(r: String) -> bool:
	return ("enormi" in m.tavolo["om"] and n_in("ragni", r) > 0) or ("armati_saruman" in m.tavolo["om"] and n_in("dunlandiani", r) > 0)


# ---------- dadi ----------

func tira_dadi() -> void:
	for l in ["pl", "om"]:
		if not dado[l]:
			continue
		var nome_d = "faz" + l
		var x: String = Dati.DADI_SPECIALI[nome_d][m.gen.randi_range(0, 5)]
		m.nota("Dado %s." % NOMI_DADO[x], l)
		if x == "o":
			m.caccia["om"] += 1
		else:
			m.dadi[l].append(nome_d + ":" + x)


func prepara_dadi() -> void:
	for l in ["pl", "om"]:
		dado[l] = di(l).any(func(f): return gioca_f(f))


func mazzo_ok(lato: String) -> bool:
	return not m.mazzi[lato + "_f"].is_empty() or m.scarti[lato].any(func(c): return Dati.carta(c)["mazzo"] == lato + "_f")


## Azioni con il dado Fazione.
func azioni_dado(lato: String, d: String) -> Array:
	var b := d.get_slice(":", 1)
	var o := []
	if b in ["r", "pr", "gr", "w"]:
		o.append_array(_entrate(lato))
		for f in di(lato):
			if not dove_recluta(f).is_empty():
				o.append({"t": "Recluta %s" % NOMI[f], "k": "faz_recluta", "faz": f, "gue": 1})
	if lato == "pl":
		for c in ["saruman_vicino", "pietra_erech"]:
			if c in m.tavolo["pl"]:
				o.append({"t": "Recluta %s da «%s»" % ["un Ent" if c == "saruman_vicino" else "un Morto", Dati.carta(c)["nome"]], "k": "faz_carta", "carta_t": c, "gue": 1})
	elif "vele_nere" in m.tavolo["om"] and gioca_f("corsari"):
		if not dove_recluta("corsari").is_empty():
			o.append({"t": "Vele nere: recluta un Corsaro", "k": "vele", "m": 0, "gue": 1})
		if tot("corsari") > 0:
			o.append({"t": "Vele nere: muovi i Corsari", "k": "vele", "m": 1, "gue": 1})
	if b in ["gp", "gr", "w"] and mazzo_ok(lato):
		o.append({"t": "Pesca una carta Fazione", "k": "pesca", "m": lato + "_f"})
	if b in ["gp", "pr", "w"]:
		for c in m.mano[lato]:
			if Dati.carta(c)["mazzo"] == lato + "_f" and m.eventi.puo(lato, c):
				o.append({"t": "Gioca «%s»" % Dati.carta(c)["nome"], "k": "carta", "carta": c})
	o.append({"t": "Scarta il dado senza fare nulla", "k": "nulla"})
	return o


func _entrate(lato: String) -> Array:
	var o := []
	for f in di(lato):
		if puo_entrare(f):
			o.append({"t": "Entrano in gioco %s" % NOMI[f], "k": "faz_entra", "faz": f, "gue": 1})
	if lato == "pl" and not m.dove_entra("barbalbero").is_empty():
		o.append({"t": "Metti in gioco Barbalbero", "k": "personaggio", "pers": "barbalbero"})
	return o


## Azioni aggiunte ai dadi normali.
func azioni(lato: String, b: String) -> Array:
	var o := []
	if b in ["r", "re", "w"]:
		o.append_array(_entrate(lato))
	if lato == "pl":
		if "ben_custoditi" in m.tavolo["om"] and (b == "w" or m.anelli["pl"] > 0):
			o.append({"t": "Fai scartare «Ben custoditi»" + ("" if b == "w" else " (con un Anello Elfico)"), "k": "via_carta", "carta_t": "ben_custoditi", "anello": b != "w", "gue": 1})
		if "dalla_parte" in m.tavolo["om"] and (b == "w" or m.in_gioco("bianco")):
			o.append({"t": "Fai scartare «Dalla parte di nessuno»", "k": "via_carta", "carta_t": "dalla_parte", "gue": 1})
		for c in ["enormi", "armati_saruman"]:
			if c in m.tavolo["om"] and b == "w":
				o.append({"t": "Fai scartare «%s»" % Dati.carta(c)["nome"], "k": "via_carta", "carta_t": c, "gue": 1})
	elif "maesta" in m.tavolo["pl"] and b == "p" and m.mano["om"].size() >= 2:
		o.append({"t": "Fai scartare «Maestà e gloria» (scarti due carte)", "k": "via_maesta", "gue": 1})
	return o


func esegui(a: Dictionary) -> bool:
	match a["k"]:
		"faz_entra":
			await entra(a["faz"])
		"faz_recluta":
			await recluta(a["faz"])
		"faz_carta":
			await da_carta(a["carta_t"])
		"via_carta":
			if a.get("anello", false):
				await m.spendi_anello("pl")
			m.scarta_tavolo("om", a["carta_t"])
		"via_maesta":
			for k in 2:
				var c := await _scegli_carta("om", m.mano["om"], "scarta_per", "Maestà e gloria", "Scegli la carta da scartare (%d di 2)." % (k + 1))
				m.scarta_mano("om", c)
			m.scarta_tavolo("pl", "maesta")
		"vele":
			if a["m"] == 0:
				await recluta("corsari")
			else:
				await muovi("corsari", 4, "costa")
			await _vele_nere()
	return true


func _vele_nere() -> void:
	var r: String = m.comp["reg"]
	if tot("corsari") == 0 or m.in_mordor():
		return
	if m.in_mare() or (m.comp["riv"] and (Dati.reg(r)["naz"] == "gondor" or r in ["west_harondor", "osgiliath"])):
		if await m.conferma("om", "ragno_scarta", "Vele nere", "Vuoi scartare un Corsaro per infliggere un punto di danno alla Compagnia?", "Scarta un Corsaro", "No"):
			togli("corsari", regioni("corsari")[0])
			await m._danno_caccia(1, {"orig": "evento"}, "1")


# ---------- carte ----------

func _scegli_carta(l: String, cc: Array, ctx: String, titolo: String, testo: String) -> String:
	if cc.size() == 1:
		return cc[0]
	return cc[await m.chiedi(l, {"ctx": ctx, "titolo": titolo, "testo": testo, "opz": cc.map(func(c): return {"t": Dati.carta(c)["nome"], "carta": c})})]


func _scartate(lato: String, f := "") -> Array:
	return m.scarti[lato].filter(func(c): return Dati.carta(c)["mazzo"] == lato + "_f" and (f == "" or Dati.carta(c)["faz"] == f))


func _rimescola(lato: String, cc: Array) -> void:
	for c in cc:
		m.scarti[lato].erase(c)
		m.mazzi[lato + "_f"].append(c)
	m.mescola(m.mazzi[lato + "_f"])


func _tre_carte(lato: String) -> Array:
	var tt := []
	for k in 3:
		if m.mazzi[lato + "_f"].is_empty():
			var ss := _scartate(lato)
			_rimescola(lato, ss)
		if m.mazzi[lato + "_f"].is_empty():
			break
		tt.append(m.mazzi[lato + "_f"].pop_back())
	return tt


func puo(c: String) -> bool:
	var d := Dati.carta(c)
	if d["set"] != "wome":
		return true
	if "dalla_parte" in m.tavolo["om"] and d.get("faz", "") in ["ent", "aquile_f"]:
		return false
	match c:
		"lunga_battaglia":
			return true
		"fidarsi":
			return "merry" in m.comp["comp"] and "pipino" in m.comp["comp"]
		"via_occidentale":
			return not m.in_mordor()
		"barche":
			return not m.in_mordor() and not m.comp["riv"] and not m.comp["mare"] and Dati.e_insediamento(m.comp["reg"]) and Dati.reg(m.comp["reg"])["lato"] == "pl" and m.reg[m.comp["reg"]]["ctrl"] == "pl"
		"creature_alate":
			return m.eventi._guerra_ombra() and m.nz_riserva > 0
		"dalla_parte":
			return PL.any(func(f): return gioca_f(f))
		"pietra_erech", "ent_destano", "piu_vento", "prole", "selvaggi", "grande_flotta":
			return faz[d["faz"]]["stato"] != "fuori"
		"saruman_vicino":
			return m.in_gioco("saruman") and faz["ent"]["stato"] != "fuori"
		"sentieri_morti":
			return gioca_f("morti") or (faz["morti"]["stato"] == "attesa" and m.eventi._re() != "" and m.eventi._in_reg_naz(m.eventi._re(), ["rohan", "gondor"]))
		"porta_oscura":
			return m.reg["helms_deep"]["ctrl"] == "pl" or m.reg["edoras"]["ctrl"] == "pl"
		"lunghe_file":
			return gioca_f("aquile_f") and riserva("aquile_f") > 0
		"spettri_paura", "servono_ali", "padri_alberi", "marcia_ent", "piombarono", "vele_nere", "arti_shelob":
			return gioca_f(d["faz"])
		"portati_lontano":
			return gioca_f("aquile_f") and not m.in_mordor() and not m.comp["riv"]
		"unione_forze":
			return m.mano["pl"].any(func(x): return Dati.carta(x).get("faz", "") != "")
		"navi_pescaggio":
			return gioca_f("corsari") and not _porti(4, {}).is_empty() or (gioca_f("corsari") and not m.attacchi("om", false, _con_corsari).is_empty())
		"morte_forgoil":
			return gioca_f("dunlandiani") and not _attacchi_forgoil().is_empty()
		"armati_saruman":
			return m.in_guerra("isengard")
		"enormi":
			return m.in_guerra("sauron")
		"cose_malvagie", "figli_ungoliant":
			return gioca_f("ragni") and not m.in_mordor() and m.eventi._lontana_insediamenti()
		"volonta_malizia":
			return not _scartate("om").is_empty()
	return true


func gioca(c: String) -> void:
	match c:
		"lunga_battaglia":
			var rr := m.reg.keys().filter(func(r): return m.ha_armata(r, "pl") and (Forza.capitani(m.reg[r]["pl"]) > 0 or m.reg[r]["pl"]["pers"].any(func(p): return Dati.pers(p)["com"] > 0)) and OM.any(func(f): return n_in(f, r) > 0))
			rr.sort()
			if not rr.is_empty():
				var r := await m.scegli_regione("pl", "faz_colpisci", "Lunga battaglia", "Dove elimini le Fazioni dell'Ombra?", rr)
				for f in OM:
					togli(f, r, 8)
			await m.pesca_scelta("pl", "Lunga battaglia")
		"presagio":
			var tt := []
			for k in 3:
				var t := m._pesca_tessera()
				if t != "":
					tt.append(t)
			if not tt.is_empty():
				await m.mostra("tessere", {"tt": tt})
				var i := await m.chiedi("pl", {"ctx": "presagio", "titolo": "Presagio di pericolo", "testo": "Quale tessera togli dal gioco?", "opz": tt.map(func(t): return {"t": m.nome_tessera(t), "tess": t})})
				m.tess_tolte.append(tt[i])
				m.nota("Presagio: tolta dal gioco la tessera %s." % m.nome_tessera(tt[i]), "pl")
				tt.remove_at(i)
				m.sacchetto.append_array(tt)
		"barche":
			m.comp["passi"] = mini(m.comp["passi"] + 1, 12)
			m.nota("Barche veloci: la Compagnia si muove senza tiro di Caccia.", "pl")
			await m.mostra("passo", {})
		"creature_alate":
			var rr := m.reg.keys().filter(func(r): return m.ha_armata(r, "om") and m.reg[r]["om"]["nz"] > 0)
			rr.sort()
			for r in rr:
				await m.recluta_nz(r)
		# ----- Popoli Liberi
		"pietra_erech", "lunghe_file", "saruman_vicino":
			su_carta[c] = mini(3, riserva(CARTE_TAV[c]))
			m.nota("%s sulla carta «%s»." % [quanti(CARTE_TAV[c], su_carta[c]), Dati.carta(c)["nome"]], "pl")
			controlla()
		"sentieri_morti":
			if faz["morti"]["stato"] == "attesa":
				await entra("morti")
			await _recluta_carta("morti")
			_rimescola("pl", _scartate("pl", "morti"))
		"spettri_paura":
			await _marcia_morti()
		"piu_vento", "ent_destano":
			var f: String = Dati.carta(c)["faz"]
			if gioca_f(f) or faz[f]["stato"] == "attesa":
				await _recluta_carta(f, "eagles_eyrie" if f == "aquile_f" else "")
			await _altra_o_rimescola(f)
		"piombarono":
			await muovi("aquile_f", 0, "nazgul")
			await _aquile_nazgul()
		"servono_ali":
			await muovi("aquile_f", 0, "ferme")
			if (not m.comp["comp"].is_empty() and not m.in_mordor()) or not m.compagni_mappa().is_empty():
				if await _sacrifica("aquile_f", "Vuoi eliminare un'Aquila per portare un Compagno o un gruppo come se avesse Livello 4?"):
					await m.eventi._separa_o_muovi(0, 4)
		"portati_lontano":
			await muovi("aquile_f", 0, "ferme")
			if await _sacrifica("aquile_f", "Vuoi eliminare un'Aquila per muovere la Compagnia?"):
				await m.muovi_compagnia(false)
		"padri_alberi":
			var n := tot("ent")
			faz["ent"]["reg"] = {"fangorn": n}
			metti("ent", "fangorn")
			await m.mostra("fazione", {"faz": "ent", "reg": "fangorn"})
			if n_in("ent", "fangorn") >= 2 and await m.conferma("pl", "secondo_bosco", "Padri degli alberi", "Vuoi mettere un Ent nella Vecchia Foresta per formare un secondo Bosco degli Ent?", "Sì", "No"):
				_sposta("ent", "fangorn", "old_forest", 1)
				secondo_bosco = true
		"marcia_ent":
			await _marcia_ent()
		"unione_forze":
			var cc: Array = m.mano["pl"].filter(func(x): return Dati.carta(x).get("faz", "") != "")
			var x := await _scegli_carta("pl", cc, "scarta_per", "L'unione di tutte le nostre forze", "Scegli la carta Fazione da scartare.")
			m.scarta_mano("pl", x)
			var ss := _scartate("pl").filter(func(y): return Dati.carta(y)["faz"] != "" and Dati.carta(y)["faz"] != Dati.carta(x)["faz"])
			var i := 1
			if not ss.is_empty():
				i = await m.chiedi("pl", {"ctx": "unione", "titolo": "L'unione di tutte le nostre forze", "testo": "Riprendi una carta di un'altra Fazione dagli scarti o peschi da un mazzo?", "opz": [{"t": "Riprendi una carta"}, {"t": "Pesca da un mazzo"}]})
			if i == 0:
				var y := await _scegli_carta("pl", ss, "faz_carta_buona", "Carte scartate", "Quale riprendi?")
				m.scarti["pl"].erase(y)
				m.mano["pl"].append(y)
			else:
				await m.pesca_scelta("pl", "L'unione di tutte le nostre forze")
		"caso_previsione":
			var tt := _tre_carte("pl")
			if tt.is_empty():
				return
			var x := await _scegli_carta("pl", tt, "faz_carta_buona", "Per caso o per previdenza", "Quale carta tieni in mano?")
			tt.erase(x)
			m.mano["pl"].append(x)
			if not tt.is_empty():
				var i := await m.chiedi("pl", {"ctx": "cima_fondo", "titolo": "Per caso o per previdenza", "testo": "Le altre carte vanno in cima o in fondo al mazzo?", "opz": [{"t": "In cima"}, {"t": "In fondo"}]})
				if tt.size() > 1:
					var y := await _scegli_carta("pl", tt, "faz_carta_buona", "Per caso o per previdenza", "Quale delle due sarà pescata per prima?")
					tt.erase(y)
					tt.append(y)
				if i == 0:
					m.mazzi["pl_f"].append_array(tt)
				else:
					m.mazzi["pl_f"] = tt + m.mazzi["pl_f"]
		# ----- Ombra
		"grande_flotta":
			await _recluta_carta("corsari", "umbar")
			if gioca_f("corsari"):
				await muovi("corsari", 4, "costa")
		"navi_pescaggio":
			await _navi()
		"selvaggi":
			if gioca_f("dunlandiani"):
				for r in _dunland():
					if m.libera(r, "om"):
						metti("dunlandiani", r)
				await m.mostra("fazione", {"faz": "dunlandiani", "reg": "north_dunland"})
				await muovi("dunlandiani", 2, "rohan")
			else:
				_alla_preparazione("dunlandiani", _dunland().size())
		"morte_forgoil":
			await _forgoil()
		"arti_shelob":
			await muovi("ragni", 2, "compagnia")
			if not "tana_shelob" in m.sacchetto and not "tana_shelob" in m.tess_attesa and not "tana_shelob" in m.tess_usate and not tana_vista:
				tana_vista = true
				(m.sacchetto if m.in_mordor() else m.tess_attesa).append("tana_shelob")
				m.nota("La tessera speciale «La tana di Shelob» è in gioco.", "om")
		"cose_malvagie", "figli_ungoliant":
			await muovi("ragni", 2, "compagnia")
			var r: String = m.comp["reg"]
			if n_in("ragni", r) > 0 and not m.comp["mare"]:
				if c == "cose_malvagie":
					if await m.conferma("om", "ragno_scarta", "Cose malvagie", "Vuoi scartare un Ragno per pescare una tessera Caccia?", "Scarta un Ragno", "No"):
						togli("ragni", r)
						await m.tessera({"orig": "porte"})
				elif await m.conferma("om", "ragno_scarta", "Figli di Ungoliant", "Vuoi scartare un Ragno per infliggere un punto di danno alla Compagnia?", "Scarta un Ragno", "No"):
					togli("ragni", r)
					if not m.comp["riv"] and await m.conferma("pl", "ungoliant_rivela", "Figli di Ungoliant", "I Ragni attaccano: riveli la Compagnia per evitare un punto di danno?", "Rivela la Compagnia", "Subisci il danno"):
						await m.rivela()
					else:
						await m._danno_caccia(1, {"orig": "evento"}, "1")
		"prole":
			if gioca_f("ragni"):
				metti("ragni", "dol_guldur")
				metti("ragni", "minas_morgul")
				await m.mostra("fazione", {"faz": "ragni", "reg": "dol_guldur"})
				await muovi("ragni", 2, "compagnia")
			else:
				_alla_preparazione("ragni", 2)
		"volonta_malizia":
			var cc := _scartate("om")
			cc.erase("volonta_malizia")
			if not cc.is_empty():
				var x := await _scegli_carta("om", _unici(cc), "faz_carta_buona", "La sua volontà e la sua malizia", "Quale carta riprendi?")
				m.scarti["om"].erase(x)
				m.mano["om"].append(x)
		"servi_sauron":
			var tt := _tre_carte("om")
			if not tt.is_empty():
				var x := await _scegli_carta("om", tt, "faz_carta_buona", "Servi di Sauron", "Quale carta tieni in mano?")
				tt.erase(x)
				m.mano["om"].append(x)
				m.mazzi["om_f"].append_array(tt)
			_rimescola("om", _scartate("om"))


var secondo_bosco := false
var tana_vista := false


func _unici(cc: Array) -> Array:
	var out := []
	for c in cc:
		if not c in out:
			out.append(c)
	return out


func boschi() -> Array:
	var rr := []
	if n_in("ent", "fangorn") > 0:
		rr.append("fangorn")
	if secondo_bosco and n_in("ent", "old_forest") > 0:
		rr.append("old_forest")
	return rr


## Dopo una carta Fazione dei Popoli Liberi: «In lunghe file veloci».
func dopo_carta(c: String) -> void:
	if c == "lunghe_file" or not "lunghe_file" in m.tavolo["pl"] or not gioca_f("aquile_f") or m.finita():
		return
	var i := await m.chiedi("pl", {"ctx": "lunghe_file", "titolo": "In lunghe file veloci", "testo": "Hai giocato una carta Fazione: puoi usare le Aquile.", "opz": [{"t": "Recluta un'Aquila dalla carta"}, {"t": "Muovi tutte le Aquile"}, {"t": "Niente"}]})
	if i == 0:
		await da_carta("lunghe_file")
	elif i == 1:
		await muovi("aquile_f", 0, "ferme")


func _altra_o_rimescola(f: String) -> void:
	var cc := _unici(m.mano["pl"].filter(func(x): return Dati.carta(x)["mazzo"] == "pl_f" and m.eventi.puo("pl", x)))
	var o := []
	for x in cc:
		o.append({"t": "Gioca «%s»" % Dati.carta(x)["nome"], "carta": x})
	o.append({"t": "Rimescola le carte de%s scartate" % ("lle Aquile" if f == "aquile_f" else "gli Ent")})
	var i := 0
	if o.size() > 1:
		i = await m.chiedi("pl", {"ctx": "faz_altra", "titolo": "Un'altra carta Fazione", "testo": "Giochi subito un'altra carta Fazione, o rimescoli nel mazzo le carte scartate di questa Fazione?", "opz": o})
	if i == o.size() - 1:
		_rimescola("pl", _scartate("pl", f))
		return
	var x: String = cc[i]
	m.mano["pl"].erase(x)
	(m.tavolo if Dati.carta(x)["tavolo"] else m.scarti)["pl"].append(x)
	m.nota("Carta giocata: «%s»." % Dati.carta(x)["nome"], "pl")
	await m.mostra("carta", {"carta": x, "lato": "pl"})
	await gioca(x)
	await dopo_carta(x)


## Elimina una pedina di propria scelta per ottenere un effetto.
func _sacrifica(f: String, testo: String) -> bool:
	if not gioca_f(f) or tot(f) == 0:
		return false
	if not await m.conferma("pl", "faz_sacrifica", TANTI[f], testo, "Elimina", "No", {"faz": f}):
		return false
	var r := await m.scegli_regione("pl", "faz_elimina", TANTI[f], "Quale elimini?", regioni(f), false, {"faz": f})
	togli(f, r)
	return true


# ---------- le Aquile sui Nazgûl ----------

func _aquile_nazgul() -> void:
	var rr := regioni("aquile_f").filter(func(r): return m.reg[r]["om"]["nz"] > 0)
	if rr.is_empty():
		return
	var r := await m.scegli_regione("pl", "aquile", "Piombarono sui Nazgûl", "Dove attaccano le Aquile?", rr)
	var k := mini(mini(await m.eventi._tira("pl", mini(5, n_in("aquile_f", r)), 4, "Le Aquile"), m.reg[r]["om"]["nz"]), n_in("aquile_f", r))
	if k == 0:
		return
	m.reg[r]["om"]["nz"] -= k
	m.nz_riserva += k
	togli("aquile_f", r, k)
	var g := Forza.nuova()
	g["nz"] = m.reg[r]["om"]["nz"]
	g["pers"] = m.reg[r]["om"]["pers"].filter(func(p): return p in Dati.STREGONI)
	if Forza.vuota(g):
		return
	var dd := m.reg.keys().filter(func(x): return x != r and Dati.reg(x)["naz"] == "sauron" and Dati.reg(x)["ins"] == "roccaforte" and m.reg[x]["ctrl"] == "om")
	dd.sort()
	if dd.is_empty():
		return
	var a := await m.scegli_regione("om", "nazgul_fuga", "Le Aquile", "Dove fuggono i Nazgûl superstiti?", dd)
	Forza.togli(m.reg[r]["om"], g)
	Forza.unisci(m.reg[a]["om"], g)
	await m.mostra("volo", {"da": r, "a": a, "g": g})


# ---------- la marcia dei Morti ----------

func _vicini_morti(r: String) -> Array:
	var vv := Dati.vicini(r).duplicate()
	if "porta_oscura" in m.tavolo["pl"]:
		if r == "erech":
			vv.append_array(OLTRE_MONTI)
		elif r in OLTRE_MONTI:
			vv.append("erech")
	return vv


func _marcia_morti() -> void:
	while gioca_f("morti") and not m.finita():
		var qui := dove_morti()
		var o := [{"t": "Fermati", "k": "no"}]
		if tot("morti") > 1:
			for v in _vicini_morti(qui):
				if m.libera_movimento(v, "pl") and not custodita(v):
					o.append({"t": "Muovi a " + Dati.nome(v), "k": "m", "reg": v})
		for v in [qui] + _vicini_morti(qui):
			if m.ha_armata(v, "om") and not custodita(v):
				o.append({"t": "Attacca l'Armata a " + Dati.nome(v), "k": "a", "reg": v})
		var i := 0
		if o.size() > 1:
			i = await m.chiedi("pl", {"ctx": "marcia_morti", "titolo": "L'Armata dei Morti", "testo": "Ogni regione percorsa e ogni attacco costano un Morto (ne hai %d). Dopo aver attaccato il movimento è finito." % tot("morti"), "opz": o})
		match o[i]["k"]:
			"no":
				break
			"m":
				var a: String = o[i]["reg"]
				faz["morti"]["perse"] += 1
				var n := tot("morti") - 1
				faz["morti"]["reg"] = {a: n}
				m.nota("L'Armata dei Morti raggiunge %s." % Dati.nome(a), "pl")
				await _vola("morti", qui, a, n)
				for p in faz["morti"]["pers"]:
					m.compagno_arriva(p, a)
			"a":
				await _attacca_morti(o[i]["reg"])
				return


func _attacca_morti(r: String) -> void:
	var qui := dove_morti()
	while gioca_f("morti") and m.ha_armata(r, "om") and not m.finita():
		togli("morti", qui)
		var k := await m.eventi._tira("pl", 3, 4, "I Morti")
		await m.eventi._colpisci("om", r, k, true)
		if not gioca_f("morti") or not m.ha_armata(r, "om"):
			break
		if not await m.conferma("pl", "morti_ancora", "L'Armata dei Morti", "Vuoi eliminare un altro Morto per attaccare ancora? (ne restano %d)" % tot("morti"), "Attacca", "Basta", {"reg": r}):
			break
	if m.ha_armata(r, "om") and m.reg[r]["assedio"] != "om":
		var vie := Dati.vicini(r).filter(func(v): return v != qui and m.libera(v, "om") and m.reg[v]["assedio"] != "om" and not m.protetta(v))
		vie.sort()
		if not vie.is_empty():
			var v := await m.scegli_regione("om", "ritirata", "Ritirata", "I Morti scacciano la tua Armata: dove si ritira?", vie)
			var g := m._immobili(m.reg[r]["om"])
			Forza.togli(m.reg[r]["om"], g)
			Forza.unisci(m.reg[v]["om"], g)
			await m.mostra("armata", {"da": r, "a": v, "g": g, "lato": "om"})
			await segue(r, v, true)
			await m.sistema(r)
			await m.arriva(v, "om")
			await m.limite_unita(v, "om")
	if gioca_f("morti") and r != qui and not m.ha_armata(r, "om"):
		if await m.conferma("pl", "morti_avanza", "L'Armata dei Morti", "Vuoi avanzare a %s senza perdere Morti?" % Dati.nome(r), "Avanza", "Resta"):
			var n := tot("morti")
			faz["morti"]["reg"] = {r: n}
			await _vola("morti", qui, r, n)
			for p in faz["morti"]["pers"]:
				m.compagno_arriva(p, r)


# ---------- la marcia degli Ent ----------

func _marcia_ent() -> void:
	ent_marciato = true
	var bb := boschi()
	var bosco: String = bb[0]
	if bb.size() > 1:
		bosco = await m.scegli_regione("pl", "bosco", "La marcia degli Ent", "Quale Bosco degli Ent usi?", bb)
	while gioca_f("ent") and n_in("ent", bosco) > 0 and not m.finita():
		var vic := {}
		for r in regioni("ent"):
			vic[r] = true
			for v in Dati.vicini(r):
				vic[v] = true
		var rr := vic.keys()
		rr.sort()
		var o := [{"t": "Fermati", "k": "no"}]
		for v in rr:
			if custodita(v):
				continue
			if m.ha_armata(v, "om"):
				o.append({"t": "Attacca l'Armata a " + Dati.nome(v), "k": "a", "reg": v})
			elif n_in("ent", bosco) > 1 and n_in("ent", v) == 0:
				o.append({"t": "Un Ent avanza a " + Dati.nome(v), "k": "m", "reg": v})
		var i := 0
		if o.size() > 1:
			i = await m.chiedi("pl", {"ctx": "marcia_ent", "titolo": "La marcia degli Ent", "testo": "Ogni mossa e ogni attacco usano un Ent del Bosco (ne hai %d)." % n_in("ent", bosco), "opz": o, "bosco": bosco})
		var r: String = o[i].get("reg", "")
		match o[i]["k"]:
			"no":
				return
			"m":
				_sposta("ent", bosco, r, 1)
				m.nota("Un Ent avanza a %s." % Dati.nome(r), "pl")
				await _vola("ent", bosco, r, 1)
				if r == "orthanc":
					_orthanc()
			"a":
				togli("ent", bosco)
				var k := await m.eventi._tira("pl", 3, 4, "Gli Ent")
				if "armati_saruman" in m.tavolo["om"] and k > 0 and n_in("dunlandiani", r) > 0:
					var x := await _quanti("om", "dunlandiani", mini(k, n_in("dunlandiani", r)), "Perdite contro gli Ent", {"perdite": true}, 0)
					togli("dunlandiani", r, x)
					k -= x
				await m.eventi._colpisci("om", r, k, true)
				if r == "orthanc" and not m.ha_armata("orthanc", "om"):
					_orthanc()
				controlla()


func _orthanc() -> void:
	if m.in_gioco("saruman"):
		m.elimina_pers("saruman")


# ---------- i Corsari trasportano ----------

func _con_corsari(r: String) -> bool:
	return n_in("corsari", r) > 0


func _mete_navi(da: String, passi: int) -> Array:
	var f: Dictionary = m.reg[da]["om"]
	var v := {da: 0}
	var q := [da]
	while not q.is_empty():
		var x: String = q.pop_front()
		if v[x] >= passi:
			continue
		for y in Dati.vicini(x):
			if v.has(y) or not _corsari_ok(y) or not m.libera_movimento(y, "om") or m.reg[y]["assedio"] == "om" or m.protetta(y) or Forza.unita(m._parte_ammessa(f, y)) == 0:
				continue
			v[y] = v[x] + 1
			q.append(y)
	v.erase(da)
	var out := v.keys()
	out.sort()
	return out


func _porti(passi: int, fatte: Dictionary) -> Array:
	return regioni("corsari").filter(func(r): return m.ha_armata(r, "om") and m.reg[r]["assedio"] != "om" and not fatte.has(r) and not _mete_navi(r, passi).is_empty())


## Trasporta un'Armata: restituisce la regione d'arrivo ("" se non parte).
func _trasporta(passi: int, fatte: Dictionary, testo: String) -> String:
	var rr := _porti(passi, fatte)
	if rr.is_empty():
		return ""
	var da := await m.scegli_regione("om", "navi_da", "Navi di gran pescaggio", testo, rr, true)
	if da == "":
		return ""
	var a := await m.scegli_regione("om", "navi_a", "Navi di gran pescaggio", "Dove sbarca l'Armata?", _mete_navi(da, passi), true, {"da": da, "attacco": passi == 2})
	if a == "":
		return ""
	var mx: int = 2 * n_in("corsari", da)
	var amm := m._immobili(m._parte_ammessa(m.reg[da]["om"], a))
	var g := await m.chiedi_truppe("om", amm, "navi_truppe", "Da %s a %s" % [Dati.nome(da), Dati.nome(a)], "I Corsari possono trasportare fino a %d unità." % mx, {"min": 1, "unita": true, "max_u": mx, "reg": da, "a": a})
	if g.is_empty() or Forza.unita(g) == 0:
		return ""
	for t in 2:
		for n in g["u"].keys():
			while Forza.unita(g) > mx and g["u"].has(n) and g["u"][n][t] > 0:
				Forza.aggiungi(g, n, t, -1)
	@warning_ignore("integer_division")
	minimo_navi = (Forza.unita(g) + 1) / 2
	await m.sposta("om", da, a, g)
	minimo_navi = 0
	return a


var minimo_navi := 0


func _navi() -> void:
	var o := []
	if not _porti(4, {}).is_empty():
		o.append({"t": "Trasporta fino a due Armate, fino a quattro regioni", "k": "t"})
	o.append({"t": "Trasporta un'Armata fino a due regioni e attacca", "k": "a"})
	var i := 0
	if o.size() > 1:
		i = await m.chiedi("om", {"ctx": "navi", "titolo": "Navi di gran pescaggio", "testo": "Come usi i Corsari?", "opz": o})
	if o[i]["k"] == "t":
		var fatte := {}
		for k in 2:
			var a := await _trasporta(4, fatte, "Quale Armata s'imbarca? (%d di 2, Indietro per finire)" % (k + 1))
			if a == "":
				return
			fatte[a] = true
		return
	var a := await _trasporta(2, {}, "Quale Armata s'imbarca? (Indietro per attaccare da dove si trova)")
	var ok := _con_corsari if a == "" else func(r): return r == a
	if not m.finita() and not m.attacchi("om", false, ok).is_empty():
		await m.attacca_scelta("om", false, ok)


# ---------- «Morte ai Forgoil!» ----------

func _attacchi_forgoil() -> Array:
	return m.attacchi("om", false, func(r): return n_in("dunlandiani", r) > 0).filter(_vs_forgoil)


func _vs_forgoil(x: Dictionary) -> bool:
	var u: Dictionary = m.reg[x["a"]]["pl"]["u"]
	return x["tipo"] != "sortita" and (u.has("rohan") or u.has("gondor"))


func _forgoil() -> void:
	await m.attacca_scelta("om", false, func(r): return n_in("dunlandiani", r) > 0, {"forgoil": true}, _vs_forgoil)


# ---------- Chiamate alla battaglia ----------

func chiamate(b: Battaglia, l: String) -> Array:
	var out := []
	if l == "pl":
		if custodita(b.a):
			return out
		if gioca_f("morti") and (dove_morti() == b.a or b.a in _vicini_morti(dove_morti())):
			out.append_array(["terrore_morti", "re_morti"])
		if not "dalla_parte" in m.tavolo["om"]:
			if gioca_f("aquile_f") and regioni("aquile_f").any(func(r): return Dati.dist(r, b.a) <= 4):
				if b._comando_nz() > 0:
					out.append("alte_arie")
				out.append("vento_raduna")
			if gioca_f("ent") and not boschi().is_empty() and ([b.a] + Dati.vicini(b.a)).any(func(r): return n_in("ent", r) > 0):
				out.append_array(["foresta_sorge", "sventura"])
		return out
	var r := b.reg_ombra()
	var assediata: bool = m.reg[r]["assedio"] == "om"
	if gioca_f("dunlandiani") and n_in("dunlandiani", r) > 0 and not assediata:
		out.append_array(["popolo_feroce", "vecchio_odio"])
	if gioca_f("ragni") and n_in("ragni", r) > 0:
		out.append_array(["rapidita_orribile", "tele_ombra"])
	if gioca_f("corsari") and n_in("corsari", r) > 0 and not assediata:
		if b.tipo == "assedio":
			out.append("ultimo_colpo")
		if not _vicine_vento(r).is_empty():
			out.append("portati_vento")
	return out


func _vicine_vento(r: String) -> Array:
	var rr := Dati.vicini(r).filter(func(v): return m.ha_armata(v, "om") and m.reg[v]["assedio"] != "om" and Forza.unita(m._parte_ammessa(m.reg[v]["om"], r)) > 0)
	rr.sort()
	return rr


## Forza aggiunta quando «Armati da Saruman» o «Enormi e orribili» sono sul tavolo.
func forza_in_piu(cb: String, r: String) -> int:
	if cb in ["popolo_feroce", "vecchio_odio"] and "armati_saruman" in m.tavolo["om"]:
		return n_in("dunlandiani", r)
	if cb in ["rapidita_orribile", "tele_ombra"] and "enormi" in m.tavolo["om"]:
		return n_in("ragni", r)
	return 0


func chiama_aquile(a: String) -> void:
	var mx := 0
	var rr := regioni("aquile_f").filter(func(r): return r != a and Dati.dist(r, a) <= 4)
	rr.sort_custom(func(x, y): return Dati.dist(x, a) < Dati.dist(y, a) or (Dati.dist(x, a) == Dati.dist(y, a) and x < y))
	for r in rr:
		mx += n_in("aquile_f", r)
	if mx == 0:
		return
	var k := await _quanti("pl", "aquile_f", mx, "Le Aquile a " + Dati.nome(a), {"chiama": true}, 0 if n_in("aquile_f", a) > 0 else 1)
	for r in rr:
		var x := mini(k, n_in("aquile_f", r))
		if x > 0:
			_sposta("aquile_f", r, a, x)
			k -= x
			await _vola("aquile_f", r, a, x)


## Un Ent del Bosco o un Morto è speso per una Chiamata. false se non ce ne sono.
func spendi(f: String) -> bool:
	if f == "ent":
		ent_marciato = true
		var bb := boschi()
		if bb.is_empty():
			return false
		togli("ent", bb[0])
		return true
	if dove_morti() == "":
		return false
	togli("morti", dove_morti())
	return true


func vento_porta(b: Battaglia) -> void:
	var r := b.reg_ombra()
	if n_in("corsari", r) == 0 or _vicine_vento(r).is_empty():
		return
	if not await m.conferma("om", "vento_porta", "Portati dal vento", "Vuoi eliminare un Corsaro per portare fino a due unità dalle regioni vicine?", "Elimina un Corsaro", "No", {"batt": b}):
		return
	togli("corsari", r)
	var resto := 2
	while resto > 0:
		var rr := _vicine_vento(r)
		var fz: Dictionary = b.forza("om")
		if rr.is_empty() or Forza.unita(fz) >= 10:
			return
		var da := await m.scegli_regione("om", "vento_da", "Portati dal vento", "Da dove arrivano?", rr, true)
		if da == "":
			return
		var amm := m._parte_ammessa(m.reg[da]["om"], r)
		amm["cap"] = {}
		amm["nz"] = 0
		amm["pers"] = []
		var g := await m.chiedi_truppe("om", amm, "vento_truppe", "Da " + Dati.nome(da), "Quali unità arrivano? (al massimo %d)" % resto, {"min": 1, "max": resto, "reg": da, "a": r})
		if g.is_empty() or Forza.unita(g) == 0 or Forza.unita(g) > resto:
			return
		resto -= Forza.unita(g)
		Forza.togli(m.reg[da]["om"], g)
		Forza.unisci(fz, g)
		m.nota("Portati dal vento: %s da %s." % [Forza.descrivi(g), Dati.nome(da)], "om")
		await m.mostra("armata", {"da": da, "a": r, "g": g, "lato": "om"})
		if m.reg[da]["assedio"] != "":
			await m.sistema(da)
