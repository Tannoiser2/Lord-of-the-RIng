class_name Eventi
extends RefCounted
## Le carte Evento: quando si possono giocare e che cosa fanno.

var m: Motore

const TESSERE_SPECIALI := ["mantelli", "corda", "fiala", "smeagol_aiuta", "tana_shelob", "anello_mio", "avanti", "daccelo"]
## carta -> [Nazione, regione, numero di Capitani, carte da pescare]
const RECLUTA_UNO := {"guardie_cittadella": ["gondor", "minas_tirith", 1, 0], "galadhrim": ["elfi", "lorien", 0, 1], "grimbeorn": ["nord", "carrock", 1, 0],
	"imrahil": ["gondor", "dol_amroth", 1, 0], "glorfindel": ["elfi", "rivendell", 0, 1], "guardia_dain": ["nani", "erebor", 1, 0], "arcieri_thranduil": ["elfi", "woodland_realm", 0, 1]}
const EST := ["east_rhun", "south_rhun", "khand", "far_harad"]


func _init(motore: Motore) -> void:
	m = motore


func _in_reg_naz(p: String, nn: Array) -> bool:
	var r := m.dove(p)
	return r != "" and Dati.reg(r)["naz"] in nn


func _re() -> String:
	return "aragorn" if m.in_gioco("aragorn") else ("grampasso" if m.in_gioco("grampasso") else "")


func _re_con_armata() -> bool:
	return _re() != "" and not _re() in m.guerrieri.faz["morti"]["pers"] and m.ha_armata(m.dove(_re()), "pl")


func _guerra_ombra() -> bool:
	return Dati.NAZ_OM.all(func(n): return m.in_guerra(n))


func _lontana_insediamenti() -> bool:
	if m.in_mordor():
		return true
	var d := Dati.reg(m.comp["reg"])
	return not (Dati.e_insediamento(m.comp["reg"]) and d["lato"] == "pl")


func _assedi(filtro: Callable) -> bool:
	return m.reg.keys().any(func(r): return m.reg[r]["assedio"] == "pl" and filtro.call(r) and not m.protetta(r) and Forza.unita(m.belligerante(m.reg[r]["om"])) > 0)


func puo(lato: String, c: String) -> bool:
	match c:
		"ascia_arco":
			return "gimli" in m.comp["comp"] or "legolas" in m.comp["comp"]
		"corno":
			return "boromir" in m.comp["comp"]
		"bastone":
			return "gandalf" in m.comp["comp"]
		"andro_solo", "andata_ritorno":
			return not m.comp["comp"].is_empty() or c == "andata_ritorno"
		"gwaihir", "piu_veloci":
			return not m.comp["comp"].is_empty() or not m.compagni_mappa().is_empty()
		"sfida_re":
			return _re_con_armata() and _in_reg_naz(_re(), ["gondor", "rohan"])
		"aquile":
			return not _bersagli_aquile().is_empty()
		"ent_barbalbero", "ent_ucorni", "ent_consulta":
			return m.in_gioco("bianco") and not m.reg["fangorn"]["pl"]["pers"].is_empty()
		"morti_dunclivo":
			return _re() != "" and _in_reg_naz(_re(), ["rohan"])
		"casa_sovrintendenti":
			return m.in_gioco("boromir") and _in_reg_naz("boromir", ["gondor"])
		"grigia_compagnia":
			return _re_con_armata()
		"ultima_battaglia":
			return m.in_gioco("aragorn") and m.ha_armata(m.dove("aragorn"), "pl") and not Dati.reg(m.dove("aragorn"))["naz"] in Dati.NAZ_PL
		"spirito_mordor":
			return not _armate_miste().is_empty()
		"raminghi_faramir":
			return not _bersagli_faramir().is_empty() or m.ha_armata("osgiliath", "pl")
		"freccia_rossa":
			return m.attiva["gondor"]
		"aiuto_insperato":
			return not m.attacchi("pl", false).filter(_soccorso).is_empty()
		"sentieri_drughi":
			return m.in_guerra("rohan") and not _armate_rohan().is_empty() and not _dest_drughi().is_empty()
		"giorno_notte":
			return not _armate_compagno().is_empty()
		"navi_cirdan":
			return m.in_guerra("elfi") and not _coste().is_empty()
		"cavalieri_theoden":
			return not _reg_theoden().is_empty()
		"eomer":
			return not _reg_eomer().is_empty()
		"pattuglia", "flagello_isildur", "essere_immondo", "candele":
			return _lontana_insediamenti()
		"ricerca_nazgul", "tempo_crudele", "nazgul_colpiscono":
			return not m.in_mordor() and m.comp["passi"] >= 1
		"ferita_morgul", "richiamo_anello", "rottura":
			return m.comp["riv"]
		"occhio_palpebre":
			return m.dadi["om"].filter(func(x): return not ":" in x).size() > 1
		"incantesimi":
			return not _bersagli_incantesimi().is_empty()
		"grond":
			return m.stregone() != "" and _assedi(func(r): return Dati.c_e_stregone(m.reg[r]["om"]["pers"]))
		"uruk_hai":
			return m.sar_ok() and _assedi(func(r): return m.reg[r]["om"]["u"].has("isengard"))
		"palantir", "vermilinguo", "nuovo_potere":
			return m.sar_ok() and not (c == "vermilinguo" and m.attiva["rohan"])
		"spettri_giro":
			return m.nazgul_mappa() > 0
		"capitano_nero", "ritorno_stregone":
			return m.stregone() != ""
		"ritorno_valinor":
			return m.reg.keys().any(func(r): return Dati.reg(r)["naz"] == "elfi" and Dati.reg(r)["ins"] == "roccaforte" and m.reg[r]["ctrl"] == "om")
		"follia_denethor":
			return m.reg["minas_tirith"]["assedio"] == "pl"
		"giorno_senza_alba", "ombra_muove", "guerra_preparata":
			return _guerra_ombra()
		"corvo_tempesta":
			return not _naz_corvo().is_empty()
		"ombre_radunano":
			return not _partenze_raduno(3).is_empty()
		"ombra_allunga":
			return not _partenze_raduno(2).is_empty()
		"corsari":
			return m.in_guerra("sudest") and m.ha_armata("umbar", "om") and m.reg["umbar"]["assedio"] != "om" and not _dest_corsari().is_empty()
		"furia_dunlandiani":
			return m.in_guerra("isengard") and not _reg_dunland().is_empty()
		"mezzorchi":
			return m.in_guerra("isengard")
		"olog_hai", "troll_collina", "pozzi_mordor":
			return m.in_guerra("sauron")
		"re_rivelato":
			return m.in_gioco("aragorn") and m.recl_carta("minas_morgul", "om")
		"orda_est":
			return m.in_guerra("sudest") and not _reg_est().is_empty()
	return m.signori.puo(c) and m.guerrieri.puo(c)


# ---------- bersagli ----------

func _vicini_o_stessa(r: String) -> Array:
	return [r] + Dati.vicini(r)


func _bersagli_aquile() -> Array:
	var out := []
	for r in m.reg:
		if m.reg[r]["om"]["nz"] > 0 and m.ha_armata(r, "om"):
			if _vicini_o_stessa(r).any(func(v): return m.ha_armata(v, "pl") and not m.reg[v]["pl"]["pers"].is_empty()):
				out.append(r)
	out.sort()
	return out


func _bersagli_incantesimi() -> Array:
	var out := []
	for r in m.reg:
		if m.ha_armata(r, "pl") and _nz_vicini(r) > 0:
			out.append(r)
	out.sort()
	return out


func _nz_vicini(r: String) -> int:
	var b := 0
	for v in _vicini_o_stessa(r):
		if m.ha_armata(v, "om"):
			b = maxi(b, m.reg[v]["om"]["nz"] + int(Dati.c_e_stregone(m.reg[v]["om"]["pers"])))
	return b


func _armate_miste() -> Array:
	var rr := m.reg.keys().filter(func(r): return m.reg[r]["om"]["u"].size() >= 2)
	rr.sort()
	return rr


func _bersagli_faramir() -> Array:
	return ["osgiliath", "north_ithilien", "south_ithilien"].filter(func(r): return m.ha_armata(r, "om"))


func _soccorso(x: Dictionary) -> bool:
	return x["tipo"] == "campale" and m.reg[x["a"]]["assedio"] == "pl"


func _armate_rohan() -> Array:
	return m.reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "rohan" and m.ha_armata(r, "pl") and Forza.unita(m._parte_ammessa(m.reg[r]["pl"], "minas_tirith")) > 0)


func _dest_drughi() -> Array:
	if m.reg["minas_tirith"]["ctrl"] == "pl" and m.reg["minas_tirith"]["assedio"] == "":
		return ["minas_tirith"]
	return Dati.vicini("minas_tirith").filter(func(r): return m.libera_movimento(r, "pl"))


func _armate_compagno() -> Array:
	return m.reg.keys().filter(func(r): return m.ha_armata(r, "pl") and m.reg[r]["assedio"] != "pl" and m.reg[r]["pl"]["pers"].any(func(p): return m.livello(p) > 0) and not m.destinazioni(m.reg[r]["pl"], "pl", r).is_empty())


func _coste() -> Array:
	return m.reg.keys().filter(func(r): return Dati.reg(r)["costa"] and m.ha_armata(r, "pl"))


func _reg_theoden() -> Array:
	return m.reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "rohan" and (r == "edoras" or not m.reg[r]["pl"]["pers"].is_empty()) and m.recl_carta(r, "pl"))


func _reg_eomer() -> Array:
	return m.reg.keys().filter(func(r): return Dati.reg(r)["naz"] == "rohan" and Dati.e_insediamento(r) and m.libera(r, "pl") and m.reg[r]["assedio"] != "pl")


func _naz_corvo() -> Array:
	var nn := {}
	if not m.in_mordor():
		nn[Dati.reg(m.comp["reg"])["naz"]] = true
	for r in m.reg:
		if not m.reg[r]["pl"]["pers"].is_empty():
			nn[Dati.reg(r)["naz"]] = true
	return nn.keys().filter(func(n): return n in Dati.NAZ_PL and not m.in_guerra(n))


func _dest_corsari() -> Array:
	return ["anfalas", "dol_amroth", "lamedon", "pelargir"].filter(func(r): return Forza.unita(m._parte_ammessa(m.reg["umbar"]["om"], r)) > 0)


func _reg_dunland() -> Array:
	var out := []
	for d in ["north_dunland", "south_dunland"]:
		for v in Dati.vicini(d):
			if not v in out and m.libera(v, "om") and not m.protetta(v):
				out.append(v)
	out.sort()
	return out


func _reg_est() -> Array:
	return EST.filter(func(r): return m.libera(r, "om"))


## Percorsi per «Le ombre si radunano» e «L'ombra si allunga»: destinazione -> strada.
func _mete_raduno(da: String, passi: int) -> Dictionary:
	var fz: Dictionary = m.reg[da]["om"]
	var via := {da: [da]}
	var q := [da]
	var out := {}
	while not q.is_empty():
		var x: String = q.pop_front()
		if via[x].size() > passi:
			continue
		for y in Dati.vicini(x):
			if via.has(y) or not m.libera_movimento(y, "om") or m.reg[y]["assedio"] == "om" or m.protetta(y) or Forza.unita(m._parte_ammessa(fz, y)) == 0:
				continue
			via[y] = via[x] + [y]
			q.append(y)
			if m.ha_armata(y, "om"):
				out[y] = via[y]
	return out


func _partenze_raduno(passi: int) -> Array:
	var out := []
	for r in m.reg:
		if m.ha_armata(r, "om") and m.reg[r]["assedio"] != "om" and not _mete_raduno(r, passi).is_empty():
			out.append(r)
	out.sort()
	return out


# ---------- aiuti ----------

func _uno_o_scelta(lato: String, naz: String, r: String, n := 1) -> void:
	for k in n:
		var o := []
		if m.riserva[naz][1] > 0:
			o.append({"t": "Una Scelta", "tipo": 1})
		if m.riserva[naz][0] > 0:
			o.append({"t": "Una Regolare", "tipo": 0})
		if o.is_empty():
			return
		var i := 0
		if o.size() > 1:
			i = await m.chiedi(lato, {"ctx": "reg_o_scelta", "titolo": "Recluta a " + Dati.nome(r), "testo": "Quale unità di %s?" % Forza.nome_naz(naz), "opz": o})
		await m.recluta(naz, o[i]["tipo"], r)
	await m.limite_unita(r, lato)


## Colpi inflitti da una carta. attacco: conta come attacco (politica, e cadono anche i personaggi).
func _colpisci(lato_vittima: String, r: String, n: int, attacco: bool, solo_naz := "") -> void:
	var fz: Dictionary = m.reg[r][lato_vittima]
	if attacco:
		for k in fz["u"].keys():
			m.avanza(k, "attacco")
	var b := Battaglia.new(m)
	b.a = r
	b.da = r
	b.dif = lato_vittima
	b.att = Dati.altro(lato_vittima)
	if solo_naz != "":
		var g := Forza.nuova()
		if fz["u"].has(solo_naz):
			g["u"][solo_naz] = fz["u"][solo_naz]
		await b.perdite(lato_vittima, n, g)
		if not g["u"].has(solo_naz):
			fz["u"].erase(solo_naz)
	else:
		await b.perdite(lato_vittima, n, fz)
	if Forza.unita(fz) == 0 and attacco:
		m.distruggi_capi(fz, lato_vittima)
		if lato_vittima == "om" and m.opz["wome"]:
			m.guerrieri.armata_distrutta(r)
	await m.sistema(r)


func _tira(lato: String, n: int, sg: int, titolo: String) -> int:
	var tt := []
	var c := 0
	for i in n:
		var x := m.d6()
		tt.append(x)
		if x >= sg:
			c += 1
	m.nota("%s: %s, %d a segno." % [titolo, tt, c], lato)
	await m.mostra("tiri_carta", {"lato": lato, "tiri": tt, "sg": sg, "colpi": c, "titolo": titolo})
	return c


func _separa_o_muovi(extra: int, liv: int) -> void:
	var o := []
	if not m.comp["comp"].is_empty():
		o.append({"t": "Separa Compagni dalla Compagnia", "k": "s"})
	if not m.compagni_mappa().is_empty():
		o.append({"t": "Muovi Compagni sulla mappa", "k": "m"})
	var i := 0
	if o.size() > 1:
		i = await m.chiedi("pl", {"ctx": "separa_o_muovi", "titolo": "Compagni", "testo": "Separi o muovi?", "opz": o})
	if o[i]["k"] == "s":
		await m._az_separa(extra, true, liv)
	else:
		await m.muovi_compagni(true, extra, liv, true)


func _recluta_in(naz: String, n: int, r: String, tipo := 0) -> void:
	if m.recl_carta(r, "om"):
		await m.recluta(naz, tipo, r, n)
		await m.limite_unita(r, "om")


# ---------- effetti ----------

func gioca(lato: String, c: String) -> void:
	if c in TESSERE_SPECIALI:
		if m.in_mordor():
			m.sacchetto.append(c)
		else:
			m.tess_attesa.append(c)
		m.nota("La tessera speciale «%s» è in gioco." % Dati.carta(c)["nome"], lato)
		return
	if RECLUTA_UNO.has(c):
		var x: Array = RECLUTA_UNO[c]
		if m.recl_carta(x[1], "pl"):
			await _uno_o_scelta("pl", x[0], x[1])
			if x[2] > 0:
				await m.recluta(x[0], 2, x[1])
		if x[3] > 0:
			await m.pesca("pl", "pl_s")
		return
	match c:
		# ----- Popoli Liberi, Personaggio
		"athelas":
			await m.corruzione(-await _tira("pl", 3, 3 if m.comp["guida"] == "grampasso" else 5, "Athelas"), "Athelas")
		"altra_via":
			await m.corruzione(-1, "C'è un'altra via")
			if m.comp["guida"] == "gollum":
				if m.comp["riv"]:
					if await m.conferma("pl", "altra_via", "C'è un'altra via", "Vuoi nascondere la Compagnia?", "Nascondi", "No"):
						await m.nascondi()
				elif await m.conferma("pl", "altra_via", "C'è un'altra via", "Vuoi muovere la Compagnia?", "Muovi", "No"):
					await m.muovi_compagnia(false)
		"andro_solo":
			await m._az_separa(1)
			await m.corruzione(-1, "Andrò da solo")
		"canto_bilbo":
			await m.corruzione(-2 if m.comp["guida"] == "gollum" else -1, "Il canto di Bilbo")
		"specchio":
			if "p" in m.dadi["pl"]:
				# il dado usato per giocare la carta non conta: se è un Personaggio ne serve un altro
				m.dadi["pl"].erase("p")
				m.dadi["pl"].append("w")
				m.dadi["pl"].sort()
				m.nota("Un dado Personaggio diventa Volontà dell'Ovest.", "pl")
			if not m.in_mordor() and m.comp["reg"] == "lorien" and m.reg["lorien"]["ctrl"] == "pl":
				await m.corruzione(-1, "Lo Specchio di Galadriel")
		"sfida_re":
			var tt := []
			for i in 3:
				var t := m._pesca_tessera()
				if t != "":
					tt.append(t)
			var oo := tt.filter(func(t): return Dati.TESSERE[t]["v"] == 99)
			m.nota("Tessere pescate: %s." % ", ".join(tt.map(func(t): return m.nome_tessera(t))), "pl")
			await m.mostra("tessere", {"tt": tt})
			if oo.size() == 3:
				m.sacchetto.append_array(tt)
				m.elimina_pers(_re())
			else:
				for t in tt:
					if t in oo:
						m.tess_tolte.append(t)
					else:
						m.sacchetto.append(t)
				if not oo.is_empty():
					m.nota("%d %s dalla Riserva di Caccia per sempre." % [oo.size(), "Occhio è tolto" if oo.size() == 1 else "Occhi sono tolti"], "pl")
		"gwaihir":
			await _separa_o_muovi(0, 4)
		"piu_veloci":
			await _separa_o_muovi(2, 0)
		"andata_ritorno":
			if not m.comp["comp"].is_empty():
				await m._az_separa(1)
			for p in ["gimli", "legolas"]:
				var r := m.dove(p)
				if r in ["dale", "erebor", "woodland_realm"] and m.reg[r]["ctrl"] == "pl":
					m.attiva_naz("nani")
					m.attiva_naz("nord")
					for n in ["nani", "elfi", "nord"]:
						m.avanza(n)
					break
		"aquile":
			var r := await m.scegli_regione("pl", "aquile", "Arrivano le Aquile!", "Contro quale Armata?", _bersagli_aquile())
			var k := mini(m.reg[r]["om"]["nz"], await _tira("pl", mini(5, m.reg[r]["om"]["nz"]), 5, "Le Aquile"))
			m.reg[r]["om"]["nz"] -= k
			m.nz_riserva += k
			var resto: int = m.reg[r]["om"]["nz"]
			if resto > 0:
				var dd := m.reg.keys().filter(func(x): return x != r and Dati.reg(x)["naz"] == "sauron" and Dati.reg(x)["ins"] == "roccaforte" and m.reg[x]["ctrl"] == "om")
				dd.sort()
				if not dd.is_empty():
					var a := await m.scegli_regione("om", "nazgul_fuga", "Le Aquile", "Dove fuggono i Nazgûl superstiti?", dd)
					m.reg[r]["om"]["nz"] = 0
					m.reg[a]["om"]["nz"] += resto
					var g := Forza.nuova()
					g["nz"] = resto
					await m.mostra("volo", {"da": r, "a": a, "g": g})
		"ent_barbalbero", "ent_ucorni", "ent_consulta":
			var k := await _tira("pl", 3, 4, "Gli Ent")
			if m.ha_armata("orthanc", "om"):
				await _colpisci("om", "orthanc", k, true)
			elif "saruman" in m.reg["orthanc"]["om"]["pers"]:
				m.elimina_pers("saruman")
			var rb := m.dove("bianco")
			if rb == "fangorn" or (rb != "" and Dati.reg(rb)["naz"] == "rohan"):
				var cc = m.mano["pl"].filter(func(x): return Dati.tipo_ev(x) == "p" and puo("pl", x))
				if not cc.is_empty():
					var o := [{"t": "Nessuna"}]
					for x in cc:
						o.append({"t": Dati.carta(x)["nome"], "carta": x})
					var i := await m.chiedi("pl", {"ctx": "altra_carta", "titolo": "Gli Ent si destano", "testo": "Puoi giocare subito un'altra carta Personaggio senza usare un dado.", "opz": o})
					if i > 0:
						var x: String = cc[i - 1]
						m.mano["pl"].erase(x)
						(m.tavolo if Dati.carta(x)["tavolo"] else m.scarti)["pl"].append(x)
						m.nota("Carta giocata: «%s»." % Dati.carta(x)["nome"], "pl")
						await m.mostra("carta", {"carta": x, "lato": "pl"})
						await gioca("pl", x)
		"morti_dunclivo":
			var da := m.dove(_re())
			var a := await m.scegli_regione("pl", "morti", "I Morti di Dunclivo", "Dove emerge %s?" % m.nome_p(_re()), ["erech", "lamedon", "pelargir"])
			var cc := [_re()]
			var altri: Array = m.reg[da]["pl"]["pers"].filter(func(p): return p != _re() and m.livello(p) > 0)
			if not altri.is_empty():
				var g := Forza.nuova()
				g["pers"] = altri
				var x := await m.chiedi_truppe("pl", g, "morti_chi", "I Morti di Dunclivo", "Chi va con lui?", {"min": 0})
				if not x.is_empty():
					cc.append_array(x["pers"])
			for p in cc:
				m.reg[da]["pl"]["pers"].erase(p)
			await m.mostra("personaggi", {"da": da, "a": a, "pers": cc})
			if m.ha_armata(a, "om"):
				var k := m.d6()
				m.nota("I Morti colpiscono: %d." % k, "pl")
				await _colpisci("om", a, k, true)
				if m.ha_armata(a, "om"):
					var vie := Dati.vicini(a).filter(func(v): return m.libera(v, "om") and not m.protetta(v))
					if vie.is_empty():
						for n in m.reg[a]["om"]["u"].keys():
							for t in 2:
								m.riserva[n][t] += m.reg[a]["om"]["u"][n][t]
						m.reg[a]["om"]["u"] = {}
						m.distruggi_capi(m.reg[a]["om"], "om")
					else:
						var v := await m.scegli_regione("om", "ritirata", "Ritirata", "I Morti scacciano la tua Armata: dove si ritira?", vie)
						var g2: Dictionary = m.reg[a]["om"].duplicate(true)
						Forza.svuota(m.reg[a]["om"])
						Forza.unisci(m.reg[v]["om"], g2)
						await m.mostra("armata", {"da": a, "a": v, "g": g2, "lato": "om"})
						await m.limite_unita(v, "om")
			m.reg[a]["pl"]["pers"].append_array(cc)
			var n: int = mini(3, m.riserva["gondor"][0])
			if n > 0 and not m.ha_armata(a, "om"):
				await m.recluta("gondor", 0, a, n)
				await m.conquista(a, "pl")
				await m.limite_unita(a, "pl")
			for p in cc:
				m.compagno_arriva(p, a)
		"casa_sovrintendenti":
			var r := m.dove("boromir")
			if m.recl_carta(r, "pl"):
				await _uno_o_scelta("pl", "gondor", r)
			await m.pesca("pl", "pl_s", 2)
		"grigia_compagnia":
			var r := m.dove(_re())
			var nn = m.reg[r]["pl"]["u"].keys().filter(func(n): return m.reg[r]["pl"]["u"][n][0] > 0 and m.riserva[n][1] > 0)
			nn.sort()
			if not nn.is_empty():
				var i := 0
				if nn.size() > 1:
					i = await m.chiedi("pl", {"ctx": "grigia", "titolo": "La Grigia Compagnia", "testo": "Quale Regolare diventa Scelta?", "opz": nn.map(func(n): return {"t": Forza.nome_naz(n)})})
				Forza.aggiungi(m.reg[r]["pl"], nn[i], 0, -1)
				m.caduti[nn[i]][0] += 1
				await m.recluta(nn[i], 1, r)
			await m.pesca("pl", "pl_s", 2)
		# ----- Popoli Liberi, Strategia
		"potere_grande":
			m.avanza("elfi")
		"bombadil":
			m.avanza("nord")
		"mazarbul", "paura_fuoco":
			await m.muovi_compagni()
			var rr := ["erebor", "ered_luin"] if c == "mazarbul" else ["shire", "bree"]
			var n := "nani" if c == "mazarbul" else "nord"
			if rr.any(func(r): return not m.reg[r]["pl"]["pers"].is_empty() and m.reg[r]["ctrl"] == "pl"):
				m.attiva_naz(n)
				while m.avanza(n):
					pass
		"spirito_mordor":
			var r := await m.scegli_regione("pl", "bersaglio_pl", "Lo spirito di Mordor", "Quale Armata dell'Ombra si divide?", _armate_miste())
			await _colpisci("om", r, await _tira("pl", 5, 5, "Lo spirito di Mordor"), false)
		"raminghi_faramir":
			var bb := _bersagli_faramir()
			if not bb.is_empty():
				var r := await m.scegli_regione("pl", "bersaglio_pl", "I Raminghi di Faramir", "Quale Armata dell'Ombra colpiscono?", bb)
				await _colpisci("om", r, await _tira("pl", 3, 5, "I Raminghi"), false)
			if m.ha_armata("osgiliath", "pl"):
				await _uno_o_scelta("pl", "gondor", "osgiliath")
				await m.recluta("gondor", 2, "osgiliath")
		"saggezza_elrond":
			var nn := Dati.NAZ_PL.filter(func(n): return m.pol[n] > 0)
			if not nn.is_empty():
				var i := 0
				if nn.size() > 1:
					i = await m.chiedi("pl", {"ctx": "naz_elrond", "titolo": "La saggezza di Elrond", "testo": "Quale Nazione?", "opz": nn.map(func(n): return {"t": Forza.nome_naz(n), "naz": n})})
				m.attiva_naz(nn[i])
				m.avanza(nn[i])
				await m.mostra("politica", {"naz": nn[i]})
		"freccia_rossa":
			m.avanza("rohan")
			if m.recl_carta("edoras", "pl"):
				await _uno_o_scelta("pl", "rohan", "edoras")
				await m.recluta("rohan", 2, "edoras")
		"aiuto_insperato":
			var a := {}
			var ex := {}
			var solo := func(x): return _soccorso(x)
			# il malus dipende dalla Roccaforte soccorsa: lo calcola la battaglia dal numero di assediati
			ex["soccorso"] = true
			a = ex
			var aa := m.attacchi("pl", false).filter(solo)
			var mx := 0
			for x in aa:
				mx = maxi(mx, Forza.unita(m.reg[x["a"]]["pl"]))
			a["meno_om"] = mx
			if aa.size() > 1:
				var mete := {}
				for x in aa:
					mete[x["a"]] = true
				if mete.size() > 1:
					var r := await m.scegli_regione("pl", "bersaglio_pl", "Aiuto insperato", "Quale Roccaforte soccorri?", mete.keys())
					a["meno_om"] = Forza.unita(m.reg[r]["pl"])
					solo = func(x): return _soccorso(x) and x["a"] == r
			await m.attacca_scelta("pl", false, Callable(), a, solo)
		"sentieri_drughi":
			var da := await m.scegli_regione("pl", "muovi_da", "I sentieri dei Drughi", "Quale Armata parte?", _armate_rohan())
			var a := await m.scegli_regione("pl", "muovi_a", "I sentieri dei Drughi", "Dove arriva?", _dest_drughi(), false, {"da": da})
			var g := await m.scegli_parte("pl", m._immobili(m._parte_ammessa(m.reg[da]["pl"], a)), da, a, false)
			if not g.is_empty():
				await m.sposta("pl", da, a, g)
		"giorno_notte":
			var da := await m.scegli_regione("pl", "muovi_da", "Per un giorno e una notte", "Quale Armata con un Compagno si muove?", _armate_compagno(), false, {"compagno": true})
			var g := {}
			for k in 2:
				var fz: Dictionary = m.reg[da]["pl"] if g.is_empty() else g
				var dd := m.destinazioni(fz, "pl", da).filter(func(r): return g.is_empty() or m.puo_muovere_in(g, "pl", r))
				if dd.is_empty():
					break
				var a := await m.scegli_regione("pl", "muovi_a", "Per un giorno e una notte", "Regione %d di 2 (Indietro per fermarti)." % (k + 1), dd, true, {"da": da})
				if a == "":
					break
				if g.is_empty():
					g = await m.scegli_parte("pl", m._immobili(m._parte_ammessa(m.reg[da]["pl"], a)), da, a, true)
					if g.is_empty():
						break
				await m.sposta("pl", da, a, g.duplicate(true), k == 1)
				da = a
			await m.limite_unita(da, "pl")
		"navi_cirdan":
			var r := await m.scegli_regione("pl", "recluta_dove", "Le navi di Círdan", "Dove sbarcano gli Elfi?", _coste(), false, {"naz": "elfi"})
			await _uno_o_scelta("pl", "elfi", r, 2)
		"cavalieri_theoden", "eomer":
			var rr := _reg_theoden() if c == "cavalieri_theoden" else _reg_eomer()
			rr.sort()
			var r := await m.scegli_regione("pl", "recluta_dove", Dati.carta(c)["nome"], "Dove recluti?", rr, false, {"naz": "rohan"})
			await _uno_o_scelta("pl", "rohan", r)
			await m.recluta("rohan", 2, r)
		"uomini_brand":
			if m.recl_carta("dale", "pl"):
				await m.recluta("nord", 0, "dale", 2)
				await m.limite_unita("dale", "pl")
			await m.pesca("pl", "pl_s")
		"spade_eriador":
			if m.recl_carta("shire", "pl"):
				await _uno_o_scelta("pl", "nord", "shire")
			if m.recl_carta("ered_luin", "pl"):
				await _uno_o_scelta("pl", "nani", "ered_luin")
			await m.pesca("pl", "pl_s")
		# ----- Ombra, Personaggio
		"pattuglia":
			await m.tessera({"orig": "evento"})
		"flagello_isildur":
			await m.tessera({"orig": "evento", "diretto": true})
		"essere_immondo":
			await m.tessera({"orig": "evento", "casuale": true})
		"rottura":
			if m.comp["guida"] == "gollum":
				await m.corruzione(1, "La Compagnia si scioglie")
			else:
				await m.tessera({"orig": "evento", "scioglie": true})
		"candele":
			await m.corruzione(await _tira("om", 3, 6 if m.comp["guida"] == "gollum" else 4, "Candele di cadaveri"), "Candele di cadaveri")
		"ferita_morgul":
			await m.corruzione(2 if m.comp["corr"] <= 3 else 1, "Ferita di Morgul")
		"richiamo_anello":
			if m.comp["guida"] == "gollum":
				await m.corruzione(1, "Il richiamo dell'Anello")
			else:
				var x: String = m.comp["comp"][m.gen.randi_range(0, m.comp["comp"].size() - 1)]
				var i := await m.chiedi("pl", {"ctx": "richiamo", "titolo": "Il richiamo dell'Anello", "testo": "L'Anello tenta %s (Livello %d)." % [m.nome_p(x), m.livello(x)], "opz": [{"t": "+%d Corruzione" % m.livello(x)}, {"t": "Elimina " + m.nome_p(x)}], "pers": x})
				if i == 0:
					await m.corruzione(m.livello(x), "Il richiamo dell'Anello")
				else:
					await m._elimina_dalla_compagnia(x)
		"ricerca_nazgul", "nazgul_colpiscono":
			await m.muovi_nazgul(false)
			var r: String = m.comp["reg"]
			if m.reg[r]["om"]["nz"] > 0 or Dati.c_e_stregone(m.reg[r]["om"]["pers"]):
				if c == "ricerca_nazgul":
					await m.rivela()
				else:
					var o := [{"t": "Tira per la Caccia"}]
					for x in m.tavolo["pl"]:
						if Dati.tipo_ev(x) == "p":
							o.append({"t": "Scarta «%s»" % Dati.carta(x)["nome"], "carta": x})
					var i := 0
					if o.size() > 1:
						i = await m.chiedi("om", {"ctx": "nazgul_colpo", "titolo": "I Nazgûl colpiscono!", "testo": "Che cosa fanno?", "opz": o})
					if i == 0:
						await m.caccia_tiro()
					else:
						m.scarta_tavolo("pl", o[i]["carta"])
		"tempo_crudele":
			var r := await m.scegli_regione("om", "tempo", "Tempo crudele", "Dove spingi la Compagnia?", Dati.vicini(m.comp["reg"]).duplicate())
			var da: String = m.comp["reg"]
			m._luogo(r)
			m.nota("Il tempo crudele spinge la Compagnia a %s." % Dati.nome(r), "om")
			await m.mostra("compagnia", {"via": [da, r], "riv": m.comp["riv"]})
		"occhio_palpebre":
			for k in 3:
				# il dado usato per giocare la carta resta fuori
				if m.dadi["om"].filter(func(x): return not ":" in x).size() <= 1:
					break
				var o := [{"t": "Basta così"}]
				var dd := []
				for x in m.dadi["om"]:
					if not x in dd and not ":" in x:
						dd.append(x)
						o.append({"t": Dati.NOMI_DADO[x], "dado": x})
				var i := await m.chiedi("om", {"ctx": "occhio", "titolo": "L'Occhio senza palpebre", "testo": "Quale dado diventa un Occhio? (%d di 3)" % (k + 1), "opz": o})
				if i == 0:
					break
				m.dadi["om"].erase(dd[i - 1])
				m.caccia["om"] += 1
		"incantesimi":
			var r := await m.scegli_regione("om", "bersaglio_om", "Incantesimi terribili", "Quale Armata colpisci?", _bersagli_incantesimi())
			await _colpisci("pl", r, await _tira("om", mini(5, _nz_vicini(r)), 5, "Incantesimi terribili"), false)
		"grond", "uruk_hai":
			var ok := func(x): return x["tipo"] == "assedio" and ((Dati.c_e_stregone(m.reg[x["da"]]["om"]["pers"])) if c == "grond" else m.reg[x["da"]]["om"]["u"].has("isengard"))
			await m.attacca_scelta("om", false, Callable(), {"forzati": 3, "primo_no_carte": true}, ok)
		"spettri_giro":
			await m.muovi_nazgul(false)
			var con_nz := func(r): return m.reg[r]["om"]["nz"] > 0 or Dati.c_e_stregone(m.reg[r]["om"]["pers"])
			await _muovi_o_attacca(con_nz, 2)
		"capitano_nero":
			var r := m.dove(m.stregone())
			var i := 1
			if m.nz_riserva > 0:
				i = await m.chiedi("om", {"ctx": "capitano", "titolo": "Il Capitano Nero comanda", "testo": "Che cosa ordina?", "opz": [{"t": "Recluta due Nazgûl a " + Dati.nome(r)}, {"t": "Muovi i Nazgûl"}]})
			if i == 0:
				await m.recluta_nz(r, 2)
			else:
				await m.muovi_nazgul(false)
			await _muovi_o_attacca(func(x): return Dati.c_e_stregone(m.reg[x]["om"]["pers"]), 1)
		# ----- Ombra, Strategia
		"ritorno_valinor":
			for r in ["grey_havens", "lorien", "rivendell", "woodland_realm"]:
				var n: Array = m.reg[r]["pl"]["u"].get("elfi", [0, 0])
				if m.reg[r]["assedio"] == "" and n[0] + n[1] > 0:
					await _colpisci("pl", r, await _tira("om", mini(5, n[0] + n[1]), 6, "Ritorno a Valinor, " + Dati.nome(r)), false, "elfi")
		"follia_denethor":
			var cap: Dictionary = m.reg["minas_tirith"]["pl"]["cap"]
			if not cap.is_empty():
				var n: String = cap.keys()[0]
				Forza.aggiungi(m.reg["minas_tirith"]["pl"], n, 2, -1)
				m.caduti[n][2] += 1
				m.nota("Un Capitano muore a Minas Tirith.", "om")
		"giorno_senza_alba":
			var n: int = m.dadi["pl"].count("w")
			m.dadi["pl"] = m.dadi["pl"].filter(func(x): return x != "w")
			m.nota("I Popoli Liberi perdono %d %s Volontà dell'Ovest." % [n, "dado" if n == 1 else "dadi"], "om")
		"corvo_tempesta":
			var nn := _naz_corvo()
			nn.sort()
			var i := 0
			if nn.size() > 1:
				i = await m.chiedi("om", {"ctx": "corvo", "titolo": "Corvo della tempesta", "testo": "Quale Nazione arretra?", "opz": nn.map(func(n): return {"t": Forza.nome_naz(n), "naz": n})})
			var n: String = nn[i]
			m.pol[n] = mini(3, m.pol[n] + 1)
			m.nota("%s arretra sul Tracciato Politico." % Dati.NOMI_NAZ[n].capitalize(), "om")
			var o := []
			var rr := m.reg.keys()
			rr.sort()
			for r in rr:
				var u: Array = m.reg[r]["pl"]["u"].get(n, [0, 0])
				for t in 2:
					if u[t] > 0:
						o.append({"t": "%s: una %s" % [Dati.nome(r), ["Regolare", "Scelta"][t]], "reg": r, "tipo": t})
				if m.reg[r]["pl"]["cap"].get(n, 0) > 0:
					o.append({"t": "%s: un Capitano" % Dati.nome(r), "reg": r, "tipo": 2})
			if not o.is_empty():
				var k := 0
				if o.size() > 1:
					k = await m.chiedi("pl", {"ctx": "corvo_perdita", "titolo": "Corvo della tempesta", "testo": "Quale pedina di %s perdi?" % Forza.nome_naz(n), "opz": o})
				Forza.aggiungi(m.reg[o[k]["reg"]]["pl"], n, o[k]["tipo"], -1)
				m.caduti[n][o[k]["tipo"]] += 1
				await m.sistema(o[k]["reg"])
		"ombre_radunano":
			await _raduna(1, 3)
		"ombra_allunga":
			await _raduna(2, 2)
		"ombra_muove":
			await m._az_muovi("om", false, 4)
		"corsari":
			var a := await m.scegli_regione("om", "corsari", "I Corsari di Umbar", "Dove sbarcano?", _dest_corsari())
			var fz := m._immobili(m._parte_ammessa(m.reg["umbar"]["om"], a))
			var g := await m.scegli_parte("om", fz, "umbar", a, false)
			if g.is_empty():
				g = fz
			if m.libera_movimento(a, "om"):
				await m.sposta("om", "umbar", a, g)
			else:
				var gia: bool = m.reg[a]["assedio"] == "pl"
				await Battaglia.new(m).combatti("om", "umbar", a, "assedio" if gia else "campale", g, {} if gia else {"no_stop": true})
		"furia_dunlandiani":
			var a := await m.scegli_regione("om", "recluta_dove", "La furia dei Dunlandiani", "Dove colpiscono?", _reg_dunland(), false, {"naz": "isengard"})
			await m.recluta("isengard", 0, a, 2)
			var resto := 4
			for d in ["north_dunland", "south_dunland"]:
				var u: Array = m.reg[d]["om"]["u"].get("isengard", [0, 0])
				if d == a or resto == 0 or u[0] + u[1] == 0 or m.reg[d]["assedio"] == "om":
					continue
				var fz := Forza.nuova()
				fz["u"]["isengard"] = u.duplicate()
				var g := await m.chiedi_truppe("om", fz, "furia_truppe", "Dal %s" % Dati.nome(d), "Quante unità si uniscono? (al massimo %d)" % resto, {"min": 0, "max": resto, "reg": d, "a": a})
				if not g.is_empty() and Forza.unita(g) > 0 and Forza.unita(g) <= resto:
					resto -= Forza.unita(g)
					Forza.togli(m.reg[d]["om"], g)
					Forza.unisci(m.reg[a]["om"], g)
					await m.mostra("armata", {"da": d, "a": a, "g": g, "lato": "om"})
					await m.sistema(d)
			await m.arriva(a, "om")
			await m.limite_unita(a, "om")
		"ritorno_stregone":
			var da := m.dove(m.stregone())
			if da != "angmar" and not (m.reg["angmar"]["ctrl"] == "pl" and m.ha_armata("angmar", "pl")):
				await m.sposta_pers([m.stregone()], da, "angmar", "om")
			await _recluta_in("sauron", 2, "angmar")
			await _recluta_in("sauron", 1, "angmar", 1)
		"mezzorchi", "olog_hai":
			var rr := m.reg.keys().filter(func(r): return m.ha_armata(r, "om"))
			rr.sort()
			var n := "isengard" if c == "mezzorchi" else "sauron"
			await _uno_o_scelta("om", n, await m.scegli_regione("om", "recluta_dove", Dati.carta(c)["nome"], "In quale Armata?", rr, false, {"naz": n}))
		"troll_collina":
			for k in 2:
				var rr := m.reg.keys().filter(func(r): return m.reg[r]["om"]["u"].get("sauron", [0, 0])[0] > 0)
				rr.sort()
				if rr.is_empty() or m.riserva["sauron"][1] == 0:
					break
				await m.promuovi(await m.scegli_regione("om", "promuovi", "Troll delle colline", "Dove una Regolare diventa Scelta? (%d di 2)" % (k + 1), rr), "sauron", 1)
		"nuovo_potere":
			await _recluta_in("isengard", 2, "north_dunland")
			await _recluta_in("isengard", 2, "south_dunland")
			if m.recl_carta("orthanc", "om"):
				await _uno_o_scelta("om", "isengard", "orthanc", 2)
		"molti_re", "pozzi_mordor":
			var n := "sudest" if c == "molti_re" else "sauron"
			var rr := m.reg.keys().filter(func(r): return Dati.reg(r)["naz"] == n and Dati.reg(r)["lato"] == "om" and (n == "sudest" or Dati.reg(r)["ins"] == "roccaforte") and m.recl_carta(r, "om"))
			rr.sort()
			for k in 3:
				if rr.is_empty() or m.riserva[n][0] == 0:
					break
				var r := await m.scegli_regione("om", "recluta_dove", Dati.carta(c)["nome"], "Dove recluti due Regolari? (%d di 3)" % (k + 1), rr, false, {"naz": n})
				rr.erase(r)
				await _recluta_in(n, 2, r)
		"re_rivelato":
			await m.recluta_nz("minas_morgul")
			await _recluta_in("sauron", 5, "minas_morgul")
		"ombre_monti":
			var rr := ["mount_gram", "moria"].filter(func(r): return m.recl_carta(r, "om"))
			if not rr.is_empty():
				var r := await m.scegli_regione("om", "recluta_dove", "Ombre sui Monti Nebbiosi", "Dove recluti?", rr, false, {"naz": "sauron"})
				await m.recluta_nz(r)
				await _uno_o_scelta("om", "sauron", r, 2)
		"orchi_moltiplicano":
			await _recluta_in("sauron", 3, "dol_guldur")
			await _recluta_in("sauron", 3, "mount_gundabad")
		"orda_est":
			await _recluta_in("sudest", 5, await m.scegli_regione("om", "recluta_dove", "L'orda dall'Est", "Dove arriva l'orda?", _reg_est(), false, {"naz": "sudest"}))
		"mostri_destati":
			for r in ["angmar", "ettenmoors", "weather_hills"]:
				await _recluta_in("sauron", 1, r)
			await _recluta_in("sauron", 1, "trollshaws", 1)
		"guerra_preparata":
			await _recluta_in("sudest", 5, "gorgoroth")
			await _recluta_in("sauron", 5, "nurn")
		_:
			await (m.guerrieri if Dati.carta(c)["set"] == "wome" else m.signori).gioca(c)


## «Poi puoi muovere … oppure attaccare»: Armate che soddisfano il filtro.
func _muovi_o_attacca(filtro: Callable, n: int) -> void:
	var o := [{"t": "Niente altro", "k": "no"}]
	if not m.armate_mobili("om", false).filter(filtro).is_empty():
		o.append({"t": "Muovi %s" % ("due Armate" if n == 2 else "l'Armata"), "k": "m"})
	if not m.attacchi("om", false, filtro).is_empty():
		o.append({"t": "Attacca", "k": "a"})
	if o.size() == 1:
		return
	var i := await m.chiedi("om", {"ctx": "muovi_o_attacca", "titolo": "Gli Spettri guidano le Armate", "testo": "Puoi muovere o attaccare.", "opz": o})
	if o[i]["k"] == "m":
		await m._az_muovi("om", true, n, filtro)
	elif o[i]["k"] == "a":
		await m.attacca_scelta("om", true, filtro)


func _raduna(n: int, passi: int) -> void:
	var fatte := {}
	for k in n:
		var rr := _partenze_raduno(passi).filter(func(r): return not fatte.has(r))
		if rr.is_empty():
			return
		var da := await m.scegli_regione("om", "muovi_da", "Le Armate si radunano", "Quale Armata si muove? (%d di %d)" % [k + 1, n], rr, k > 0, {"raduno": passi})
		if da == "":
			return
		var mete := _mete_raduno(da, passi)
		var dd: Array = mete.keys()
		dd.sort()
		var a := await m.scegli_regione("om", "muovi_a", "Le Armate si radunano", "Quale Armata raggiunge?", dd, false, {"da": da, "raduno": passi})
		var g := m._immobili(m.reg[da]["om"])
		for x in mete[a].slice(1):
			g = m._parte_ammessa(g, x)
		g = await m.scegli_parte("om", g, da, a, false)
		if g.is_empty() or Forza.unita(g) == 0:
			return
		Forza.togli(m.reg[da]["om"], g)
		for x in mete[a].slice(1):
			Forza.unisci(m.reg[x]["om"], g)
			await m.arriva(x, "om")
			if x != a:
				Forza.togli(m.reg[x]["om"], g)
		m.nota("Un'Armata dell'Ombra raggiunge %s: %s." % [Dati.nome(a), Forza.descrivi(g)], "om")
		await m.mostra("armata", {"da": da, "a": a, "g": g, "lato": "om", "via": mete[a]})
		if m.opz["wome"]:
			await m.guerrieri.segue(da, a)
		await m.sistema(da)
		await m.limite_unita(a, "om")
		fatte[a] = true
