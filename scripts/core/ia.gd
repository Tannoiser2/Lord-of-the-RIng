class_name IA
extends RefCounted
## Il giocatore artificiale, per i Popoli Liberi e per l'Ombra. A ogni dado confronta tutte le azioni possibili e sceglie
## quella che rende di più; per le battaglie usa la simulazione (Stima). Conosce solo ciò che vedrebbe una persona:
## la mappa, le carte sul tavolo e la propria mano, mai quella dell'avversario.

var piano := {}
var spiegazione := ""
var livello := 2          # 1 facile (sceglie con imprecisione), 2 normale
var pesi := {"asse": 3.0, "rocc": 3.0, "om_mov": 2.2, "om_car": 0.7, "om_rec": 0.8}   # messi a punto con centinaia di partite di prova
var rng := RandomNumberGenerator.new()
var _min_mem := {}
var _min_stato := -1

## Valore di base delle carte come Evento (corretto dalla situazione in _val_carta).
const VAL := {"mantelli": 3, "corda": 3, "fiala": 6, "smeagol_aiuta": 5, "mithril": 9, "ascia_arco": 8, "corno": 7, "bastone": 9, "athelas": 5, "altra_via": 6,
	"andro_solo": 5, "canto_bilbo": 5, "specchio": 5, "sfida_re": 6, "gwaihir": 3, "piu_veloci": 3, "andata_ritorno": 4, "aquile": 7, "ent_barbalbero": 10, "ent_ucorni": 10,
	"ent_consulta": 10, "morti_dunclivo": 9, "casa_sovrintendenti": 9, "grigia_compagnia": 9, "ultima_battaglia": 4, "potere_grande": 5, "bombadil": 4, "mazarbul": 3,
	"spirito_mordor": 6, "raminghi_faramir": 8, "paura_fuoco": 3, "saggezza_elrond": 7, "freccia_rossa": 8, "aiuto_insperato": 4, "sentieri_drughi": 3, "giorno_notte": 2,
	"navi_cirdan": 6, "guardie_cittadella": 9, "galadhrim": 7, "cavalieri_theoden": 8, "grimbeorn": 5, "imrahil": 7, "uomini_brand": 7, "spade_eriador": 6, "glorfindel": 6,
	"guardia_dain": 6, "eomer": 8, "arcieri_thranduil": 6,
	"tana_shelob": 7, "anello_mio": 6, "avanti": 8, "daccelo": 6, "pattuglia": 8, "flagello_isildur": 9, "essere_immondo": 9, "candele": 9, "ricerca_nazgul": 6, "tempo_crudele": 5,
	"nazgul_colpiscono": 7, "ferita_morgul": 11, "richiamo_anello": 9, "rottura": 8, "dolore_fatica": 4, "crebain": 5, "balrog": 4, "occhio_palpebre": 3, "incantesimi": 6, "grond": 12,
	"palantir": 6, "vermilinguo": 5, "spettri_giro": 5, "capitano_nero": 7, "ritorno_valinor": 5, "uruk_hai": 12, "follia_denethor": 9, "giorno_senza_alba": 5, "minacce": 5,
	"corvo_tempesta": 6, "ombre_radunano": 3, "ombra_allunga": 5, "ombra_muove": 9, "corsari": 5, "furia_dunlandiani": 7, "ritorno_stregone": 3, "mezzorchi": 4, "olog_hai": 4,
	"troll_collina": 5, "nuovo_potere": 11, "molti_re": 9, "re_rivelato": 10, "ombre_monti": 8, "orchi_moltiplicano": 9, "orda_est": 8, "mostri_destati": 6, "guerra_preparata": 11, "pozzi_mordor": 10,
	"sentieri_sicuri": 4, "conosci_strada": 6, "tre_anelli": 5, "vento_ovest": 5, "ogni_poco": 8, "raminghi_nord": 7, "arriva_balrog": 4, "porte_chiuse": 6, "non_torneremo": 6, "sapere_anelli": 3,
	"capitano_disperazione": 4, "follia_orrore": 7, "ombra_dol_guldur": 8, "lo_avremo": 5,
	"lunga_battaglia": 4, "fidarsi": 5, "maesta": 5, "via_occidentale": 0, "presagio": 5, "barche": 9, "creature_alate": 8, "ben_custoditi": 4, "dalla_parte": 5,
	"pietra_erech": 4, "sentieri_morti": 6, "porta_oscura": 1, "spettri_paura": 8, "piu_vento": 4, "lunghe_file": 4, "piombarono": 6, "servono_ali": 3, "portati_lontano": 9, "ent_destano": 5,
	"saruman_vicino": 4, "padri_alberi": 3, "marcia_ent": 9, "unione_forze": 3, "caso_previsione": 4, "grande_flotta": 5, "vele_nere": 4, "navi_pescaggio": 7, "selvaggi": 5, "morte_forgoil": 7,
	"armati_saruman": 4, "arti_shelob": 5, "cose_malvagie": 7, "figli_ungoliant": 6, "enormi": 4, "prole": 5, "volonta_malizia": 4, "servi_sauron": 4}


func decide(m: Motore, lato: String, q: Dictionary) -> int:
	return scegli(m, lato, q)


func scegli(m: Motore, lato: String, q: Dictionary) -> int:
	var ctx: String = q["ctx"]
	if ctx == "dado":
		piano = _pianifica(m, lato, q)
		if not m.vilya_ora and piano.get("p", 0.0) >= 11.0 and piano.get("d", "w") != "w" and piano.get("anello", "") == "":
			for i in q["opz"].size():
				if q["opz"][i]["k"] == "vilya":
					return i
		if piano.is_empty():
			return _indice(q, func(o): return o["k"] == "passa", 0)
		if piano.get("anello", "") != "":
			return _indice(q, func(o): return o["k"] == "anello", 0)
		if piano.get("passa", false):
			return _indice(q, func(o): return o["k"] == "passa", 0)
		var d: String = piano["d"]
		return _indice(q, func(o): return o.get("dado", "") == d, 0)
	if ctx == "azione":
		var a: Dictionary = piano.get("a", {})
		for i in q["opz"].size():
			if q["opz"][i]["t"] == a.get("t", "?"):
				return i
		return q["opz"].size() - 1
	# risposte previste dal piano
	var via: Dictionary = piano.get("via", {})
	if via.has(ctx) and not via[ctx].is_empty():
		var x = via[ctx].pop_front()
		var r := _da_piano(q, x)
		if r != -99:
			return r
	return _rispondi(m, lato, ctx, q)


func _indice(q: Dictionary, cond: Callable, altrimenti: int) -> int:
	for i in q["opz"].size():
		if cond.call(q["opz"][i]):
			return i
	return altrimenti


func _da_piano(q: Dictionary, x) -> int:
	if x is Dictionary and q.has("voci"):
		return _cod(q["voci"], x)
	if x is String:
		if x == "-":
			return -1
		for i in q["opz"].size():
			if q["opz"][i].get("reg", "") == x or q["opz"][i].get("dado", "") == x:
				return i
		return -99
	if x is int:
		return x if x < q["opz"].size() else -99
	if x is Dictionary:
		for i in q["opz"].size():
			var ok := true
			for k in x:
				if q["opz"][i].get(k, null) != x[k]:
					ok = false
			if ok:
				return i
	return -99


## Codifica una Forza desiderata rispetto alle voci offerte (limitando alle quantità disponibili).
func _cod(voci: Array, f: Dictionary) -> int:
	var s := []
	for v in voci:
		var p: PackedStringArray = v[0].split(":")
		var n := 0
		match p[0]:
			"u":
				n = f["u"].get(p[1], [0, 0])[int(p[2])]
			"c":
				n = f["cap"].get(p[1], 0)
			"nz":
				n = f["nz"]
			"p":
				n = int(p[1] in f["pers"])
		s.append(mini(n, v[1]))
	return Forza.codifica(voci, s)


func _tutto(voci: Array) -> int:
	return Forza.codifica(voci, voci.map(func(v): return v[1]))


# ---------- misure sulla mappa ----------

func _peso(f: Dictionary) -> float:
	return Forza.unita(f) + 0.8 * Forza.scelte(f)


func _comando(m: Motore, f: Dictionary) -> int:
	var n: int = Forza.capitani(f) + f["nz"]
	for p in f["pers"]:
		n += int(Dati.pers(p)["com"])
	if m.sar_ok():
		n += f["u"].get("isengard", [0, 0])[1]
	if "elrond" in f["pers"]:
		n += f["u"].get("elfi", [0, 0])[1]
	return n


func _stat(m: Motore, f: Dictionary) -> Array:
	var e := Forza.scelte(f)
	var b := 0
	for p in f["pers"]:
		if p in Dati.CAPITANI_OVEST:
			b += 1
		elif p == "balrog_moria":
			b += 2
	return [Forza.unita(f) - e, e, _comando(m, f), b]


func stima(m: Motore, fa: Dictionary, fd: Dictionary, tipo: String, a: String) -> Dictionary:
	return Stima.battaglia(_stat(m, fa), _stat(m, fd), tipo, tipo == "campale" and Dati.reg(a)["ins"] in ["citta", "fortificazione"])


## Quanto è minacciata una regione dalle Armate nemiche vicine.
func minaccia(m: Motore, r: String, lato: String) -> float:
	if _min_stato != m.mosse.size():
		_min_mem.clear()
		_min_stato = m.mosse.size()
	var k := r + lato
	if _min_mem.has(k):
		return _min_mem[k]
	var n := Dati.altro(lato)
	var tot := 0.0
	var dd := Dati.distanze(r)
	for x in dd:
		if dd[x] <= 3 and m.ha_armata(x, n):
			var f: Dictionary = m.reg[x][n]
			var w := _peso(f)
			var bel := _peso(m.belligerante(f))
			w = bel + (w - bel) * 0.35
			tot += w * [1.2, 1.0, 0.55, 0.25][dd[x]]
	_min_mem[k] = tot
	return tot


func difesa(m: Motore, r: String, lato: String) -> float:
	var f: Dictionary = m.reg[r][lato]
	var b: float = {"roccaforte": 1.7, "citta": 1.15, "fortificazione": 1.15}.get(Dati.reg(r)["ins"], 1.0)
	return (_peso(f) + 0.6 * _comando(m, f)) * b


# ---------- scelta del dado e dell'azione ----------

func _pianifica(m: Motore, lato: String, q: Dictionary) -> Dictionary:
	var best := {}
	var visti := {}
	for d in m.dadi[lato]:
		if visti.has(d):
			continue
		visti[d] = true
		for a in m.azioni_dado(lato, d):
			var pl := _valuta(m, lato, d, a)
			if pl.is_empty():
				continue
			var p: float = pl["p"]
			var fam: String = {"muovi": "mov", "attacca": "att", "recluta": "rec", "voce": "rec", "servitori": "naz", "carta": "car", "pesca": "pes", "compagnia": "com"}.get(a["k"], "")
			if fam != "" and p > 0:
				p = p * float(pesi.get(lato + "_" + fam, 1.0)) + float(pesi.get(lato + "_" + fam + "+", 0.0))
			# il dado Fazione serve solo alle Fazioni: si usa volentieri quando gli altri rendono poco
			if d == "w":
				p -= 3.0
			elif d == "re":
				p -= 0.6
			if livello == 1:
				p += rng.randfn(0.0, 2.5)
			if best.is_empty() or p > best["p"]:
				best = pl
				best["p"] = p
				best["d"] = d
				best["a"] = a
	# un Anello Elfico, se trasforma un dado inutile in un'azione importante
	if m.anelli[lato] > 0 and not m.anello_usato[lato] and q["opz"].any(func(o): return o["k"] == "anello"):
		var alt := _con_anello(m, lato, best.get("p", -5.0))
		if not alt.is_empty():
			return alt
	if best.is_empty() or best["p"] < 0.8:
		if q["opz"].any(func(o): return o["k"] == "passa"):
			return {"passa": true}
	return best


func _con_anello(m: Motore, lato: String, ora: float) -> Dictionary:
	var cand := ["p", "r"] if lato == "pl" else ["r", "p", "e"]
	var peggiore := ""
	for d in ["v", "re", "e", "r", "p"]:
		if d in m.dadi[lato]:
			peggiore = d
			break
	if peggiore == "":
		return {}
	for d in cand:
		if d in m.dadi[lato] or d == peggiore or "w" in m.dadi[lato]:
			continue
		var b := -9.0
		for a in m.azioni_dado(lato, d):
			var pl := _valuta(m, lato, d, a)
			if not pl.is_empty():
				b = maxf(b, pl["p"])
		var soglia := 11.0 if lato == "pl" else 13.0
		if m.anelli[lato] == 1 and lato == "pl":
			soglia += 2.0
		if b >= soglia and b > ora + 4.0:
			return {"anello": d, "p": b, "via": {"anello_da": [peggiore], "anello_a": [d]}}
	return {}


func _valuta(m: Motore, lato: String, d: String, a: Dictionary) -> Dictionary:
	match a["k"]:
		"nulla":
			return {"p": 0.0}
		"compagnia":
			return {"p": _val_passo(m)}
		"nascondi":
			return {"p": 14.0 if m.in_mordor() else 10.5}
		"separa":
			return _piano_separa(m)
		"compagni":
			return _piano_compagni(m)
		"servitori":
			return _piano_nazgul(m)
		"muovi":
			return _piano_muovi(m, lato, a["capo"])
		"narya":
			return {"p": _val_diplomazia(m, "pl", a["naz"]) + 3.0 * (m.pol[a["naz"]] - 1)}
		"ferma_balrog":
			return {"p": 3.0 if m.dove("balrog_moria") == "moria" else 9.0}
		"via_carta":
			return {"p": 1.5 if a.get("anello", false) else 3.0}
		"balrog", "stregoneria":
			return _piano_servitore(m, "balrog_moria" if a["k"] == "balrog" else "numenoreano")
		"gothmog":
			return {"p": 3.4 if a["m"] == 0 else 3.0}
		"attacca":
			return _piano_attacco(m, lato, a["capo"])
		"diplomazia", "abilita":
			return {"p": _val_diplomazia(m, lato, a["naz"]) + (0.5 if a["k"] == "abilita" else 0.0)}
		"recluta":
			return _piano_recluta(m, lato)
		"personaggio":
			return _piano_entra(m, a["pers"])
		"voce":
			if a["m"] == 0:
				return {"p": 2.2 * mini(3, m.riserva["isengard"][0]) + 0.5}
			return {"p": 2.6 * mini(2, mini(m.reg["orthanc"]["om"]["u"].get("isengard", [0, 0])[0], m.riserva["isengard"][1])) + 0.3}
		"pesca":
			if a["m"].ends_with("_f"):
				var nf: int = m.mano[lato].filter(func(c): return Dati.carta(c)["mazzo"].ends_with("_f")).size()
				return {"p": ([4.0, 3.6, 3.0, 2.0, 0.6][mini(nf, 4)] if d.begins_with("faz") else [3.4, 2.6, 1.8, 0.8, 0.0][mini(nf, 4)]) if Guerrieri.PL.any(func(f): return m.guerrieri.gioca_f(f)) or lato == "om" or nf < 2 else 0.9}
			var n: int = m.mano[lato].filter(func(c): return not Dati.carta(c)["mazzo"].ends_with("_f")).size()
			var p = [5.5, 5.2, 4.8, 4.2, 3.6, 2.6, 1.0][mini(n, 6)]
			if lato == "om" and a["m"] == "om_p" and m.comp["corr"] >= 5:
				p += 0.8
			if a["m"].ends_with("_s"):
				p += 0.2
			return {"p": p}
		"carta":
			return {"p": _val_carta(m, lato, a["carta"])}
		"faz_entra":
			return {"p": {"morti": 9.0, "aquile_f": 7.0, "ent": 11.0, "corsari": 7.5, "dunlandiani": 8.5, "ragni": 6.5}[a["faz"]]}
		"faz_recluta":
			return {"p": {"morti": 4.0, "aquile_f": 3.0, "ent": 4.5, "corsari": 2.8, "dunlandiani": 4.0, "ragni": 3.0}[a["faz"]] - 0.25 * m.guerrieri.tot(a["faz"])}
		"faz_carta":
			return {"p": 4.2}
		"vele":
			return {"p": 2.5}
		"via_maesta":
			return {"p": 0.6}
		"via_palantir":
			return {"p": 2.5}
		"via_follia":
			return {"p": 7.0}
		"via_protezione":
			if a["carta_t"] == "potere_grande":
				for r in ["lorien", "rivendell"]:
					if m.reg[r]["ctrl"] == "pl" and minaccia(m, r, "pl") > 5.0:
						return {"p": 5.0}
			return {"p": 0.5}
	return {}


# ---------- la Compagnia ----------

func _meta(m: Motore) -> Array:
	var b := "morannon"
	if Dati.dist(m.comp["reg"], "minas_morgul") < Dati.dist(m.comp["reg"], "morannon"):
		b = "minas_morgul"
	return [b, Dati.dist(m.comp["reg"], b)]


func _val_passo(m: Motore) -> float:
	var fretta: float = clampf((m.punti("om") - 3) * 0.9, 0.0, 7.0)
	if m.in_mordor():
		var v := 15.0 if not m.mossa_mordor else 8.0
		var dadi_c: int = m.caccia["om"] + m.caccia["pl"]
		v -= dadi_c * 0.7
		if m.mossa_mordor and m.comp["corr"] >= 7 and dadi_c >= 3:
			v -= 5.0
		return v + fretta
	var mancano: int = _meta(m)[1] - m.comp["passi"]
	if mancano <= 0:
		return -4.0
	var n := mini(5, m.caccia["om"])
	var p1 := minf(1.0, (1.0 + m.caccia["pl"]) / 6.0)
	var pr := 1.0 - pow(1.0 - p1, n + (m.ritiri_caccia() if n > 0 else 0) * 0.7) if n > 0 else 0.0
	var costo = pr * (4.0 + m.comp["corr"] * 0.45)
	if m.comp["comp"].is_empty():
		costo *= 1.25
	return 11.5 + fretta - costo - 1.1 * m.caccia["pl"]


func _dichiara(m: Motore, q: Dictionary) -> int:
	var mt := _meta(m)
	var best := 0
	var bp := 0.0
	var resto: int = mt[1] - m.comp["passi"]
	var perc := m.percorsi_compagnia(m.comp["passi"])
	for i in range(1, q["opz"].size()):
		var r: String = q["opz"][i]["reg"]
		var p := 0.0
		if r in ["minas_morgul", "morannon"]:
			p = 12.0 - maxf(0.0, m.comp["corr"] - 6) * 1.5 if m.reg[r]["ctrl"] == "om" or true else 0.0
		elif m._citta_pl(r):
			var dd := mini(Dati.dist(r, "morannon"), Dati.dist(r, "minas_morgul"))
			p = (3.5 + m.comp["corr"] * 0.35 if m.comp["corr"] > 0 else 0.0) - 2.6 * maxi(0, dd - resto)
			var n: String = Dati.reg(r)["naz"]
			if not m.attiva[n]:
				p += {"gondor": 4.0, "rohan": 4.0, "nord": 2.5, "nani": 1.5}.get(n, 0.0)
			if m.reg[r]["assedio"] == "pl":
				p -= 1.0
			p -= 1.2
			if "ultima_battaglia" in m.tavolo["pl"]:
				p -= 4.0
		else:
			continue
		if "moria" in perc[r]["via"] and "balrog" in m.tavolo["om"]:
			p -= 4.0
		if m.opz["lome"]:
			if m.in_gioco("balrog_moria") and m.dove("balrog_moria") in perc[r]["via"]:
				p -= 5.0
			if "smeagol" in m.comp["comp"] and m._citta_pl(r):
				p -= 2.5
		if p > bp:
			bp = p
			best = i
	return best


func _val_compagno(m: Motore, c: String) -> float:
	match c:
		"gandalf":
			return 5.0 if m.servitore_visto else 11.0
		"grampasso":
			return 13.0
		"merry", "pipino":
			return 3.5
		"boromir":
			return 6.0
		"smeagol":
			return 4.0
	return 5.5


func _costo_corr(m: Motore, n: int) -> float:
	var c: int = m.comp["corr"]
	if c + n >= 12:
		return 999.0
	var t := 0.0
	for i in n:
		t += 3.0 + (c + i) * 0.55 + (3.0 if c + i >= 8 else 0.0)
	return t


func _danno(m: Motore, q: Dictionary) -> int:
	var n: int = q["danno"]
	var best := 0
	var bp := 9999.0
	for i in q["opz"].size():
		var k: String = q["opz"][i]["k"]
		var c := 0.0
		if k == "anello":
			c = _costo_corr(m, n)
		elif k == "guida":
			c = _val_compagno(m, m.comp["guida"]) + _costo_corr(m, maxi(0, n - m.livello(m.comp["guida"])))
		else:
			for x in m.comp["comp"]:
				c += _val_compagno(m, x) + _costo_corr(m, maxi(0, n - m.livello(x)))
			c /= m.comp["comp"].size()
		if c < bp:
			bp = c
			best = i
	return best


func _rivelata(m: Motore, q: Dictionary) -> int:
	var best := 0
	var bp := 999.0
	for i in q["opz"].size():
		var o: Dictionary = q["opz"][i]
		var r: String = o["reg"]
		var c := 1.6 * mini(Dati.dist(r, "morannon"), Dati.dist(r, "minas_morgul"))
		c += o["rocc"] * 5.0
		if o["moria"] > 0 and "balrog" in m.tavolo["om"]:
			c += 5.0
		c += 0.7 * float(m.ha_armata(r, "om")) + 0.7 * float(m.reg[r]["om"]["nz"] > 0)
		if Dati.e_insediamento(r) and Dati.reg(r)["lato"] == "pl":
			c -= 1.5
		if c < bp:
			bp = c
			best = i
	return best


# ---------- Compagni ----------

func _val_arrivo(m: Motore, p: String, r: String) -> float:
	var d := Dati.reg(r)
	var v := 0.0
	if p == "grampasso" and m.pers_stato.get("aragorn", "") == "attesa":
		if r in ["minas_tirith", "dol_amroth", "pelargir"] and m.reg[r]["ctrl"] == "pl" and m.reg[r]["assedio"] != "pl":
			v += 9.0
		else:
			var dd := mini(Dati.dist(r, "minas_tirith"), mini(Dati.dist(r, "dol_amroth"), Dati.dist(r, "pelargir")))
			v += maxf(0.0, 5.0 - dd)
	if d["ins"] in ["citta", "roccaforte"] and d["lato"] == "pl" and m.reg[r]["ctrl"] == "pl":
		var n: String = d["naz"]
		var np: String = Dati.pers(p)["naz"]
		if not m.attiva[n] and (np == "*" or np == n):
			v += {"gondor": 5.0, "rohan": 5.0, "nord": 3.5, "nani": 2.5}.get(n, 0.0)
		if (p == "boromir" and n == "gondor") or (p == "legolas" and n == "elfi") or (p == "gimli" and r == "erebor"):
			v += 1.0 * m.pol[n]
		var mi := minaccia(m, r, "pl")
		if m.ha_armata(r, "pl"):
			v += minf(2.5, mi * 0.35)
			if mi > 2.2 * difesa(m, r, "pl"):
				v -= 4.0
	elif m.ha_armata(r, "pl"):
		v += 0.5
	if p in ["bianco", "aragorn"] and m.ha_armata(r, "pl"):
		v += minf(3.0, Forza.unita(m.reg[r]["pl"]) * 0.5)
	return v


func _piano_separa(m: Motore) -> Dictionary:
	var cc: Array = m.comp["comp"]
	var best := {"p": -9.0}
	var gruppi := []
	if "grampasso" in cc:
		gruppi.append(["grampasso"])
		if "boromir" in cc:
			gruppi.append(["grampasso", "boromir"])
	if "gandalf" in cc and m.servitore_visto:
		gruppi.append(["gandalf"])
	if "boromir" in cc:
		gruppi.append(["boromir"])
	if "legolas" in cc:
		gruppi.append(["legolas"])
	if "gimli" in cc:
		gruppi.append(["gimli"])
	if "merry" in cc and "pipino" in cc and m.comp["corr"] < 4:
		gruppi.append(["merry"])
	for g in gruppi:
		if cc.size() - g.size() < 2 and not m.servitore_visto:
			continue
		var liv := 0
		for c in g:
			liv = maxi(liv, m.livello(c))
		var rr := m.raggiungibili(m.comp["reg"], m.comp["passi"] + liv, "pl")
		for r in rr:
			var v := 0.0
			for c in g:
				v += _val_arrivo(m, c, r)
				v -= {"gandalf": 1.0, "grampasso": 3.0}.get(c, 3.6)
			if g == ["gandalf"]:
				v += 5.5
			# lasciare la Compagnia toglie protezione ma toglie anche dadi alla Caccia
			v -= 1.0 if cc.size() > 4 else 2.5
			if v > best["p"]:
				var fz := Forza.nuova()
				fz["pers"] = g.duplicate()
				best = {"p": v, "via": {"chi_separa": [fz], "separati": [r]}}
	return best if best["p"] > 0 else {}


func _piano_compagni(m: Motore) -> Dictionary:
	var tot := 0.0
	var da := []
	var chi := []
	var aa := []
	for r in m.reg:
		if m.reg[r]["assedio"] == "pl":
			continue
		for p in m.reg[r]["pl"]["pers"]:
			if m.livello(p) == 0:
				continue
			var ora := _val_arrivo(m, p, r)
			var b := ora
			var ba := ""
			var rg := m.raggiungibili(r, m._liv_mov([p]), "pl")
			for x in rg:
				var v := _val_arrivo(m, p, x)
				if v > b + 0.8:
					b = v
					ba = x
			if ba != "":
				tot += b - ora
				da.append(r)
				var fz := Forza.nuova()
				fz["pers"] = [p]
				if m.reg[r]["pl"]["pers"].filter(func(x): return m.livello(x) > 0 and not chi.any(func(y): return x in y["pers"])).size() > 1:
					chi.append(fz)
				aa.append(ba)
	if tot <= 0:
		return {}
	da.append("-")
	return {"p": tot, "via": {"compagni_da": da, "compagni_chi": chi, "compagni_a": aa}}


# ---------- politica e rinforzi ----------

func _val_diplomazia(m: Motore, lato: String, n: String) -> float:
	if lato == "om":
		match n:
			"isengard":
				return 15.0
			"sauron":
				return 13.5
			"sudest":
				return 10.5 if m.pol[n] == 1 else 7.5
	var mi := 0.0
	for r in Dati.regioni():
		if Dati.reg(r)["naz"] == n and Dati.reg(r)["pv"] > 0 and m.reg[r]["ctrl"] == "pl":
			mi = maxf(mi, minaccia(m, r, "pl"))
	var v: float = {"gondor": 4.6, "rohan": 4.4, "nord": 3.0, "nani": 2.6, "elfi": 3.4}[n] + minf(3.5, mi * 0.35)
	if m.pol[n] == 1:
		v += 1.8
	if not m.attiva[n]:
		v -= 1.5
	return v


## Quanto vale mettere un'unità in una regione.
func _val_rinforzo(m: Motore, lato: String, r: String) -> float:
	var f: Dictionary = m.reg[r][lato]
	var u := Forza.unita(f)
	if u >= 10 or (m.reg[r]["assedio"] == lato and u >= 5):
		return -2.0
	if lato == "pl":
		var pv: int = Dati.reg(r)["pv"]
		var mi := minaccia(m, r, "pl")
		var df := difesa(m, r, "pl")
		var v := 1.0 + pv * 0.5
		if mi > 0.5:
			v += clampf(mi - df * 0.7, -1.0, 3.5) * (0.5 + 0.4 * pv)
		if u >= 5 and Dati.reg(r)["ins"] == "roccaforte":
			v -= 1.2
		return v
	var b := 0.0
	for t in _bersagli(m):
		b = maxf(b, t[1] / (1.5 + Dati.dist(r, t[0])))
	return 1.2 + b * 0.5 - (0.6 if u >= 8 else 0.0)


func _piano_recluta(m: Motore, lato: String) -> Dictionary:
	var tt := m.reclutabili(lato)
	var b1 := {}
	var best := {"p": -9.0}
	for x in tt:
		var v := _val_rinforzo(m, lato, x["reg"])
		if x["tipo"] == 1:
			var p := v * 1.9
			if p > best["p"]:
				best = {"p": p, "via": {"recluta": [{"reg": x["reg"], "tipo": 1}]}}
			continue
		if x["tipo"] == 2:
			v = v * 0.75 + (1.0 if Forza.capitani(m.reg[x["reg"]]["pl"]) == 0 and Forza.unita(m.reg[x["reg"]]["pl"]) >= 2 else -0.8)
			if Forza.unita(m.reg[x["reg"]]["pl"]) == 0:
				v = -5.0
		if x["tipo"] == 3:
			v = 3.0 if m.nz_riserva >= 3 else 2.2
		if not b1.has(x["reg"]) or v > b1[x["reg"]][0]:
			b1[x["reg"]] = [v, x["tipo"]]
	var rr := b1.keys()
	rr.sort_custom(func(p, q): return b1[p][0] > b1[q][0])
	if rr.size() >= 1:
		var p: float = b1[rr[0]][0]
		var via := [{"reg": rr[0], "tipo": b1[rr[0]][1]}]
		if rr.size() >= 2 and b1[rr[1]][0] > 0:
			p += b1[rr[1]][0]
			via.append({"reg": rr[1], "tipo": b1[rr[1]][1]})
		else:
			via.append("-")
		if p > best["p"]:
			best = {"p": p, "via": {"recluta": via}}
	return best if best["p"] > 0 else {}


func _piano_entra(m: Motore, p: String) -> Dictionary:
	var v: float = {"saruman": 22.0, "re_stregone": 17.0, "bocca": 16.0, "bianco": 21.0, "aragorn": 22.0, "elrond": 15.0, "galadriel": 15.5,
		"balrog_moria": 14.0, "gothmog": 14.0, "re_angmar": 19.0, "numenoreano": 16.0, "barbalbero": 2.5}[p]
	if p == "re_stregone" and m.in_gioco("re_angmar"):
		v = 4.0
	elif p == "re_angmar" and m.in_gioco("re_stregone"):
		return {}
	elif p == "elrond" and minaccia(m, "rivendell", "pl") > difesa(m, "rivendell", "pl") * 2.0 or p == "galadriel" and minaccia(m, "lorien", "pl") > difesa(m, "lorien", "pl") * 2.0:
		v = 7.0
	var rr := m.dove_entra(p)
	var best: String = rr[0]
	var bp := -9.0
	for r in rr:
		var x := 0.0
		if p == "bianco":
			x = _val_arrivo(m, p, r)
		elif p != "saruman" and p != "aragorn":
			x = minf(8.0, Forza.unita(m.reg[r]["om"]))
			for t in _bersagli(m):
				x = maxf(x, x + t[1] * 0.4 / (1.0 + Dati.dist(r, t[0])))
		if x > bp:
			bp = x
			best = r
	return {"p": v, "via": {"entra_dove": [best]}}


## Usare l'Armata di un Servitore (il Balrog, la Bocca di Sauron).
func _piano_servitore(m: Motore, p: String) -> Dictionary:
	if p == "balrog_moria" and not m.balrog_attivo:
		return {"p": 5.0}
	var r := m.dove(p)
	return {"p": maxf(0.5, maxf(_piano_attacco(m, "om", false, r).get("p", 0.0), _piano_muovi(m, "om", true, r).get("p", 0.0))) + (0.5 if p == "balrog_moria" else 0.0)}


# ---------- bersagli e movimenti ----------

var _bers_mem := []
var _bers_stato := -1

## Insediamenti da conquistare per l'Ombra: [regione, valore]
func _bersagli(m: Motore) -> Array:
	if _bers_stato == m.mosse.size():
		return _bers_mem
	var out := []
	for r in Dati.regioni():
		var d := Dati.reg(r)
		if d["lato"] != "pl" or m.reg[r]["ctrl"] != "pl" or d["pv"] == 0 or m.protetta(r):
			continue
		var df := difesa(m, r, "pl")
		var forza_v := minaccia(m, r, "pl")
		var v: float = d["pv"] * 10.0 / (1.0 + 0.09 * df) + minf(6.0, forza_v * 0.45)
		if m.reg[r]["assedio"] == "pl":
			v += 5.0
		out.append([r, v])
	out.sort_custom(func(a, b): return a[1] > b[1])
	_bers_mem = out
	_bers_stato = m.mosse.size()
	return out


## Bersagli dei Popoli Liberi: Roccaforti dell'Ombra poco difese (servono 4 punti) e proprie città da riprendere.
func _bersagli_pl(m: Motore) -> Array:
	var out := []
	for r in Dati.regioni():
		var d := Dati.reg(r)
		if d["pv"] == 0 or m.reg[r]["ctrl"] != "om":
			continue
		var df := difesa(m, r, "om") if m.ha_armata(r, "om") else 0.0
		var v: float = d["pv"] * (9.0 if d["lato"] == "om" else 6.0) / (1.0 + 0.3 * df)
		out.append([r, v])
	return out


func _guarnigione(m: Motore, r: String, lato: String) -> int:
	var d := Dati.reg(r)
	if d["pv"] == 0 or m.reg[r]["ctrl"] != lato:
		return 0
	var n := Dati.altro(lato)
	var vic := 0.0
	var dd := Dati.distanze(r)
	for x in dd:
		if dd[x] <= 2 and m.ha_armata(x, n):
			vic += _peso(m.belligerante(m.reg[x][n])) / maxi(1, dd[x])
	if lato == "om":
		if vic < 0.6:
			return 1 if d["lato"] == "pl" and Dati.vicini(r).any(func(v): return m.ha_armata(v, "pl")) else 0
		return clampi(ceili(vic * 0.45), 1, 4)
	return clampi(ceili(vic * 0.6), 1, 5)


## La parte mobile di un'Armata, lasciando la guarnigione (Regolari per prime).
func _mobile(m: Motore, f: Dictionary, lato: String, r: String, tieni: int) -> Dictionary:
	var g := m._immobili(f)
	g = g.duplicate(true)
	var nn: Array = g["u"].keys()
	for t in 2:
		for n in nn:
			while tieni > 0 and g["u"].has(n) and g["u"][n][t] > 0:
				Forza.aggiungi(g, n, t, -1)
				tieni -= 1
	if lato == "pl" and Forza.unita(m.reg[r][lato]) > Forza.unita(g) and Forza.capitani(g) > 1:
		for n in g["cap"].keys():
			if g["cap"][n] > 1:
				g["cap"][n] -= 1
				break
	return g


func _pot(m: Motore, bb: Array, r: String, w: float) -> float:
	var b := 0.0
	for t in bb:
		var dist := Dati.dist(r, t[0])
		b = maxf(b, t[1] * minf(1.0, 0.25 + w / 9.0) / (1.0 + dist * 0.75))
	return b


func _piano_muovi(m: Motore, lato: String, capo: bool, solo := "") -> Dictionary:
	var bb := _bersagli(m) if lato == "om" else _bersagli_pl(m)
	var mosse := []
	for da in m.armate_mobili(lato, capo):
		if solo != "" and da != solo:
			continue
		var f: Dictionary = m.reg[da][lato]
		var assedia: bool = m.reg[da]["assedio"] == Dati.altro(lato)
		var tieni := _guarnigione(m, da, lato)
		if assedia:
			tieni = mini(Forza.unita(f), Forza.unita(m.reg[da][Dati.altro(lato)]) + 3)
		var g0 := _mobile(m, f, lato, da, tieni)
		if Forza.unita(g0) == 0:
			continue
		for a in m.destinazioni(f, lato, da):
			var g := m._parte_ammessa(g0, a)
			if Forza.unita(g) == 0 or (capo and not m.ha_capo(g)):
				continue
			var w := _peso(g)
			var la: Dictionary = m.reg[a][lato]
			var tot := Forza.unita(g) + Forza.unita(la)
			if tot > 10:
				continue
			var da_a := Dati.reg(a)
			var p := 0.0
			if lato == "om":
				p = 1.1 * (_pot(m, bb, a, w + _peso(la)) - _pot(m, bb, da, w)) * minf(1.0, 0.35 + w * 0.13)
				if m.reg[a]["assedio"] == "pl":
					# rinforza un assedio che ne ha bisogno
					p = 4.5 if Forza.unita(la) < 9 else 0.0
				if Dati.e_insediamento(a) and m.reg[a]["ctrl"] == "pl" and m.reg[a]["assedio"] == "":
					p += da_a["pv"] * 8.0 + 1.5
				var mi := minaccia(m, a, "om")
				if mi > w * 2.2:
					p -= 2.5
				if da_a["naz"] in Dati.NAZ_PL and not m.attiva[da_a["naz"]] and da_a["pv"] == 0:
					p -= 1.0
			else:
				p = 0.8 * (_pot(m, bb, a, w) - _pot(m, bb, da, w))
				if Dati.e_insediamento(a) and m.reg[a]["ctrl"] == "om" and m.reg[a]["assedio"] == "":
					p += da_a["pv"] * (9.0 if da_a["lato"] == "om" else 7.0) + 1.0
				if da_a["pv"] > 0 and m.reg[a]["ctrl"] == "pl":
					p += clampf((minaccia(m, a, "pl") - difesa(m, a, "pl")) * 0.7, 0.0, 5.0)
				var mi2 := minaccia(m, a, "pl")
				if da_a["pv"] == 0 and mi2 > (w + _peso(la)) * 1.2:
					p -= 4.0
				# via dalle regioni indifendibili
				if Dati.reg(da)["pv"] == 0 and minaccia(m, da, "pl") > _peso(f) * 1.6 and mi2 < minaccia(m, da, "pl"):
					p += 2.0
			mosse.append([p, da, a, g])
	mosse.sort_custom(func(x, y): return x[0] > y[0])
	if mosse.is_empty() or mosse[0][0] <= 0.3:
		return {}
	var p1: Array = mosse[0]
	var via := {"muovi_da": [p1[1]], "muovi_a": [p1[2]], "muovi_truppe": [p1[3]]}
	var tot: float = p1[0]
	if not capo:
		var ok := false
		for x in mosse.slice(1):
			if x[1] != p1[1] and x[1] != p1[2] and x[2] != p1[1] and x[0] > 0.3 and (x[2] != p1[2] or Forza.unita(x[3]) + Forza.unita(p1[3]) + Forza.unita(m.reg[x[2]][lato]) <= 10):
				via["muovi_da"].append(x[1])
				via["muovi_a"].append(x[2])
				if not (Forza.voci(x[3]).size() == 1 and Forza.unita(x[3]) == 1 and Forza.unita(m.reg[x[1]][lato]) == 1):
					via["muovi_truppe"].append(x[3])
				tot += x[0] * 0.8
				ok = true
				break
		if not ok:
			via["muovi_da"].append("-")
	return {"p": tot, "via": via}


# ---------- attacchi ----------

func _piano_attacco(m: Motore, lato: String, capo: bool, solo := "") -> Dictionary:
	var best := {"p": -9.0}
	var nem := Dati.altro(lato)
	for x in m.attacchi(lato, capo):
		if solo != "" and x["da"] != solo:
			continue
		var da: String = x["da"]
		var a: String = x["a"]
		var f := m.belligerante(m.reg[da][lato])
		var tieni := _guarnigione(m, da, lato) if x["tipo"] == "campale" else 0
		tieni = maxi(0, tieni - (Forza.unita(m.reg[da][lato]) - Forza.unita(f)))
		if x["tipo"] == "campale" and m.reg[da]["assedio"] == nem:
			tieni = maxi(tieni, mini(Forza.unita(f) - 1, Forza.unita(m.reg[da][nem]) + 2))
		var g := _mobile(m, f, lato, da, mini(tieni, Forza.unita(f) - 1))
		if x["tipo"] != "campale":
			g = f
		if Forza.unita(g) == 0 or (capo and not m.ha_capo(g)):
			continue
		var fd: Dictionary = m.reg[a][nem]
		var s := stima(m, g, fd, x["tipo"], a)
		var d := Dati.reg(a)
		var valore: float = d["pv"] * (13.0 if m.reg[a]["ctrl"] == nem else 0.0)
		var ucc: float = Forza.unita(fd) - s["resto_d"]
		var per: float = Forza.unita(g) - s["resto_a"]
		var p := 0.0
		if lato == "om":
			if x["tipo"] == "assedio":
				var hd := Forza.unita(fd) + Forza.scelte(fd)
				p = s["vince"] * valore + ucc * 4.0 - per * 0.6 + (3.5 if hd <= 3 else 1.0) + float(pesi.get("asse", 0.0))
				if Forza.unita(g) >= 5 and p < 5.0:
					p = 5.0
			elif d["ins"] == "roccaforte" and m.reg[a]["ctrl"] == nem and m.reg[a]["assedio"] == "":
				# il difensore si chiuderà nella Roccaforte: conta quanto pesa l'assedio
				var rap := _peso(g) / maxf(1.0, _peso(fd))
				p = clampf(rap, 0.0, 2.2) * 3.8 + d["pv"] * 1.8 + float(pesi.get("rocc", 0.0))
				if Forza.unita(g) < 5 or rap < 1.1:
					p -= 5.0
			else:
				p = s["vince"] * (valore + 3.0) + ucc * 1.8 - per * 0.9
				if s["vince"] < 0.45:
					p -= 4.0
			for n in fd["u"]:
				if not m.in_guerra(n) and valore == 0.0:
					p -= 0.8
			if m.punti("om") + d["pv"] >= 10 and m.reg[a]["ctrl"] == nem:
				p += s["vince"] * 15.0
		else:
			p = s["vince"] * (valore + 2.0) + ucc * 1.3 - per * 2.4
			if s["vince"] < 0.6:
				p -= 3.0
			if x["tipo"] == "sortita":
				p -= 2.0
			if m.reg[a]["assedio"] == "pl" and x["tipo"] == "campale":
				p += s["vince"] * 6.0
			if m.punti("pl") + d["pv"] >= 4 and d["lato"] == "om":
				p += s["vince"] * 14.0
		if p > best["p"]:
			best = {"p": p, "via": {"attacca": [{"reg": a, "da": da, "tipo": x["tipo"]}], "attacca_truppe": [g]}}
	return best if best["p"] > 0.5 else {}


# ---------- Nazgûl ----------

func _piano_nazgul(m: Motore) -> Dictionary:
	var p := 0.0
	var da := []
	var chi := []
	var aa := []
	var liberi := {}
	for r in m.reg:
		if m.reg[r]["om"]["nz"] > 0:
			liberi[r] = m.reg[r]["om"]["nz"]
	var fr: String = m.comp["reg"]
	var ok := m.dest_nazgul()
	var usa := func(meta: String, n: int) -> bool:
		var b := ""
		var bs := -9.0
		for r in liberi:
			if r == meta or liberi[r] <= 0:
				continue
			var s := 1.0 if not m.ha_armata(r, "om") else 0.0
			s += 0.3 * m.reg[r]["om"]["nz"]
			if m.reg[r]["assedio"] == "pl":
				s -= 3.0
			if r == fr:
				s -= 2.0
			if Forza.unita(m.reg[r]["om"]) >= 5 and _comando(m, m.reg[r]["om"]) - 1 < 3 and Dati.vicini(r).any(func(v): return m.ha_armata(v, "pl")):
				s -= 4.0
			if s > bs:
				bs = s
				b = r
		if b == "" or bs < -1.0:
			return false
		var k := mini(n, liberi[b])
		liberi[b] -= k
		da.append(b)
		var fz := Forza.nuova()
		fz["nz"] = k
		chi.append(fz)
		aa.append(meta)
		return true
	if not m.in_mordor() and fr in ok and m.reg[fr]["om"]["nz"] == 0 and m.caccia["om"] > 0 and not (m.dadi["pl"].is_empty()):
		if usa.call(fr, 1):
			p += 3.8 + 0.8 * m.caccia["om"]
	# capi alle Armate che assediano o stanno per attaccare
	for r in m.reg:
		if p > 12.0:
			break
		if m.ha_armata(r, "om") and r in ok and Forza.unita(m.reg[r]["om"]) >= 5 and _comando(m, m.reg[r]["om"]) < 3:
			var vic: bool = m.reg[r]["assedio"] == "pl" or Dati.vicini(r).any(func(v): return m.ha_armata(v, "pl") and Dati.reg(v)["pv"] > 0)
			if vic and usa.call(r, 2):
				p += 4.6 if m.reg[r]["assedio"] == "pl" else 3.0
	if p <= 0:
		return {}
	da.append("-")
	return {"p": p, "via": {"nazgul_da": da, "nazgul_chi": chi, "nazgul_a": aa}}


# ---------- carte ----------

func _val_carta(m: Motore, lato: String, c: String) -> float:
	var v: float = VAL.get(c, 4)
	var corr: int = m.comp["corr"]
	var nel_pericolo: bool = not m.in_mordor()
	match c:
		"athelas", "canto_bilbo", "altra_via":
			if corr == 0:
				return -1.0
			v += corr * 0.45
			if c == "canto_bilbo" and m.comp["guida"] == "gollum" and corr >= 2:
				v += 3.0
			if c == "altra_via" and m.comp["guida"] == "gollum":
				v += 3.0
		"andro_solo":
			v = 1.5 + (2.5 if corr > 0 else 0.0)
		"specchio":
			v = (6.0 if ("p" in m.dadi["pl"]) and ((not m.dove_entra("aragorn").is_empty()) or not m.dove_entra("bianco").is_empty()) else 0.5) + (3.0 if m.comp["reg"] == "lorien" and corr > 0 else 0.0)
		"fiala", "smeagol_aiuta", "mantelli", "corda":
			var dd: int = 0 if m.in_mordor() else _meta(m)[1] - m.comp["passi"]
			v += clampf(4.0 - dd * 0.4, -0.5, 4.0)
		"mithril", "bastone", "ascia_arco", "corno":
			v += minf(2.0, corr * 0.25)
		"gwaihir", "piu_veloci", "andata_ritorno":
			var pl := _piano_separa(m)
			v = pl.get("p", 0.0) + (1.0 if c == "gwaihir" else 0.5)
		"aquile":
			var b := 0
			for r in m.eventi._bersagli_aquile():
				b = maxi(b, m.reg[r]["om"]["nz"])
			v = 1.0 + 1.7 * b
		"ent_barbalbero", "ent_ucorni", "ent_consulta":
			v = 3.0 + (7.0 if m.in_gioco("saruman") else 0.0) + (0.0 if m.ha_armata("orthanc", "om") else 6.0) if m.ha_armata("orthanc", "om") or m.in_gioco("saruman") else -1.0
		"ultima_battaglia":
			v = 3.0
		"giorno_notte", "sentieri_drughi", "aiuto_insperato":
			v = 1.2
		"raminghi_faramir":
			v = 4.0 + 1.5 * m.eventi._bersagli_faramir().size() + (3.0 if m.ha_armata("osgiliath", "pl") else 0.0)
		"saggezza_elrond":
			var b := 0.0
			for n in Dati.NAZ_PL:
				if m.pol[n] > 0:
					b = maxf(b, _val_diplomazia(m, "pl", n) + (2.0 if not m.attiva[n] else 0.0))
			v = b + 0.7
		"freccia_rossa", "eomer", "cavalieri_theoden":
			v += 0.25 * minaccia(m, "edoras", "pl")
		"guardie_cittadella":
			v = 5.5 + _val_rinforzo(m, "pl", "minas_tirith")
		"imrahil":
			v = 4.0 + _val_rinforzo(m, "pl", "dol_amroth")
		"guardia_dain":
			v = 3.0 + _val_rinforzo(m, "pl", "erebor")
		"galadhrim":
			v = 4.2 + _val_rinforzo(m, "pl", "lorien")
		"arcieri_thranduil":
			v = 4.0 + _val_rinforzo(m, "pl", "woodland_realm")
		"glorfindel":
			v = 4.0 + _val_rinforzo(m, "pl", "rivendell")
		"uomini_brand":
			v = 4.0 + _val_rinforzo(m, "pl", "dale")
		"potere_grande":
			v = 3.0 + 0.5 * maxf(minaccia(m, "lorien", "pl"), minaccia(m, "rivendell", "pl")) - (0.0 if m.reg["lorien"]["ctrl"] == "pl" or m.reg["rivendell"]["ctrl"] == "pl" else 5.0)
		"mazarbul", "paura_fuoco":
			v = 1.0
			var rr := ["erebor", "ered_luin"] if c == "mazarbul" else ["shire", "bree"]
			if rr.any(func(r): return not m.reg[r]["pl"]["pers"].is_empty()):
				v = 8.0
			v += maxf(0.0, _piano_compagni(m).get("p", 0.0) - 1.0)
		"pattuglia", "essere_immondo", "candele", "flagello_isildur":
			v += corr * 0.35 + (2.0 if m.comp["comp"].is_empty() else 0.0)
		"ferita_morgul", "richiamo_anello":
			v += corr * 0.5
		"rottura":
			v = 6.0 if m.comp["comp"].size() > 1 else 5.0
		"ricerca_nazgul":
			v = 5.5 + minf(3.0, m.comp["passi"] * 0.5)
		"nazgul_colpiscono":
			v = 4.0 + 1.2 * m.caccia["om"]
		"tempo_crudele":
			v = 5.0
		"dolore_fatica", "crebain", "balrog":
			if m.in_mordor() and c != "dolore_fatica":
				return -1.0
			if c == "balrog":
				var da_r: int = Dati.dist(m.comp["reg"], "moria")
				v = 5.0 if da_r <= 3 + m.comp["passi"] else 1.0
		"tana_shelob", "anello_mio", "avanti", "daccelo":
			var dd: int = 0 if m.in_mordor() else _meta(m)[1] - m.comp["passi"]
			v += clampf(4.0 - dd * 0.5, -2.5, 4.0)
		"occhio_palpebre":
			v = 1.0 if m.dadi["om"].size() < 4 else 2.0
		"incantesimi":
			var b := 0
			for r in m.eventi._bersagli_incantesimi():
				b = maxi(b, mini(5, m.eventi._nz_vicini(r)))
			v = 1.0 + 1.9 * b
		"spettri_giro", "capitano_nero":
			v += _piano_nazgul(m).get("p", 0.0) * 0.5
		"ritorno_valinor":
			var n := 0
			for r in ["grey_havens", "lorien", "rivendell", "woodland_realm"]:
				if m.reg[r]["assedio"] == "" and m.reg[r]["pl"]["u"].has("elfi"):
					n += m.reg[r]["pl"]["u"]["elfi"][0] + m.reg[r]["pl"]["u"]["elfi"][1]
			v = n * 0.6
		"giorno_senza_alba":
			v = 6.0 * m.dadi["pl"].count("w") - 1.0
		"minacce":
			v = 1.0 + 1.2 * Dati.NAZ_PL.filter(func(n): return not m.attiva[n]).size()
		"vermilinguo":
			v = 5.0 if not m.attiva["rohan"] else -1.0
		"corsari":
			v = 1.0
			for r in m.eventi._dest_corsari():
				if not m.ha_armata(r, "pl") and m.reg[r]["ctrl"] == "pl" and Dati.reg(r)["pv"] > 0:
					v = 12.0
				elif Dati.reg(r)["pv"] > 0 and m.reg[r]["ctrl"] == "pl" and _peso(m.reg["umbar"]["om"]) > 1.6 * _peso(m.reg[r]["pl"]):
					v = maxf(v, 8.0)
		"ombre_radunano", "ombra_allunga":
			v = 2.0
		"ombra_muove":
			v = 1.0 + 1.5 * _piano_muovi(m, "om", false).get("p", 0.0)
		"re_rivelato", "guerra_preparata", "pozzi_mordor", "orchi_moltiplicano", "molti_re", "nuovo_potere", "orda_est", "ombre_monti":
			var res: int = m.riserva["isengard" if c == "nuovo_potere" else ("sudest" if c in ["molti_re", "orda_est"] else "sauron")][0]
			if res < 4:
				v *= 0.25 + 0.18 * res
		"troll_collina":
			v = 2.6 * mini(2, m.riserva["sauron"][1])
		"olog_hai", "mezzorchi":
			v = 4.0 if m.riserva["sauron" if c == "olog_hai" else "isengard"][1] > 0 else 1.5
		"ritorno_stregone":
			v = 1.5
		"sentieri_sicuri":
			v = (2.5 + corr * 0.4 if corr > 0 else 0.0) + (3.0 if "lo_avremo" in m.tavolo["om"] or "non_torneremo" in m.tavolo["om"] else 0.0)
		"conosci_strada":
			v = 6.5 if not m.comp["comp"].is_empty() and m.pers_stato["smeagol"] in ["attesa", "compagnia"] else -2.0
			if "non_torneremo" in m.tavolo["om"]:
				v -= 4.0
		"tre_anelli":
			v = 1.0 + 2.2 * mini(2, m.anelli_n.values().filter(func(x): return x != "pl").size())
		"vento_ovest":
			v = 3.5
			for x in m.tavolo["om"]:
				v = maxf(v, 2.0 + VAL.get(x, 4) * 0.7)
		"ogni_poco":
			v = 8.0
		"arriva_balrog":
			v = _piano_servitore(m, "balrog_moria")["p"]
		"sapere_anelli":
			v = 1.0 + 1.5 * (int(m.in_gioco("elrond")) + int(m.in_gioco("galadriel")) + int(m.narya and "gandalf" in m.comp["comp"]))
		"porte_chiuse":
			v = -1.0 if m.in_mordor() else 6.0
		"capitano_disperazione":
			v = 4.0
		"non_torneremo":
			v = 3.0 + 2.0 * m.sacchetto.count("smeagol")
		"lunga_battaglia":
			v = 2.5 + 1.2 * Guerrieri.OM.reduce(func(s, f): return s + m.guerrieri.regioni(f).reduce(func(t, r): return t + (m.guerrieri.n_in(f, r) if m.ha_armata(r, "pl") else 0), 0), 0)
		"barche", "portati_lontano":
			v = _val_passo(m) + 0.5
			if c == "portati_lontano":
				v -= 1.5
		"creature_alate":
			v = 2.2 * mini(m.nz_riserva, m.reg.keys().filter(func(r): return m.ha_armata(r, "om") and m.reg[r]["om"]["nz"] > 0).size())
		"via_occidentale", "porta_oscura":
			v = -0.5
		"pietra_erech", "saruman_vicino":
			v = 4.0 if m.guerrieri.gioca_f(Dati.carta(c)["faz"]) else 2.0
		"sentieri_morti":
			v = 9.0 if not m.guerrieri.gioca_f("morti") else 4.0
		"spettri_paura":
			v = _val_marcia_morti(m)
		"marcia_ent":
			v = _val_marcia_ent(m)
		"piombarono":
			var b := 0
			for r in m.reg:
				b = maxi(b, m.reg[r]["om"]["nz"])
			v = 0.5 + 1.3 * mini(b, m.guerrieri.tot("aquile_f"))
		"servono_ali":
			v = maxf(0.5, _piano_separa(m).get("p", 0.0) + 0.5)
		"unione_forze":
			v = 2.0
		"navi_pescaggio":
			v = 0.5
			for t in m.guerrieri._porti(4, {}):
				for x in m.guerrieri._mete_navi(t, 4):
					var pv: int = Dati.reg(x)["pv"]
					if pv > 0 and m.reg[x]["ctrl"] == "pl" and m.reg[x]["assedio"] == "":
						v = maxf(v, 11.0 * pv)
			for x in m.attacchi("om", false, m.guerrieri._con_corsari):
				v = maxf(v, _piano_attacco(m, "om", false, x["da"]).get("p", 0.0))
		"morte_forgoil":
			v = 0.5
			for x in m.guerrieri._attacchi_forgoil():
				v = maxf(v, _piano_attacco(m, "om", false, x["da"]).get("p", 0.0) + 1.5)
		"cose_malvagie", "figli_ungoliant":
			var vic: bool = m.guerrieri.regioni("ragni").any(func(r): return r == m.comp["reg"] or m.comp["reg"] in m.guerrieri.mete("ragni", r, 2))
			v = (7.5 if c == "cose_malvagie" else 6.0) + corr * 0.3 if vic else 1.0
		"arti_shelob":
			v = 5.0 if not m.guerrieri.tana_vista else 1.5
		"presagio":
			v = 3.0 + corr * 0.3
		"ombra_dol_guldur":
			v = 3.5 + 1.2 * mini(5, m.reg["dol_guldur"]["om"]["nz"])
	if not nel_pericolo and c in ["ricerca_nazgul", "tempo_crudele", "nazgul_colpiscono"]:
		return -5.0
	if lato == "pl" and m.reg.is_empty():
		return 0.0
	return v


## Bersagli dei Morti: l'Armata dell'Ombra migliore raggiungibile, contando che ogni regione costa un Morto.
func _val_marcia_morti(m: Motore) -> float:
	var g := m.guerrieri
	if not g.gioca_f("morti"):
		return -1.0
	var n := g.tot("morti")
	var b := 0.5
	for r in m.reg:
		if m.ha_armata(r, "om") and not g.custodita(r):
			var d := maxi(0, _dist_morti(m, g.dove_morti(), r) - 1)
			if n - d >= 1:
				b = maxf(b, _colpo_faz(m, r, n - d))
	return b


func _dist_morti(m: Motore, a: String, b: String) -> int:
	var d := Dati.dist(a, b)
	if "porta_oscura" in m.tavolo["pl"] and a == "erech":
		for x in Guerrieri.OLTRE_MONTI:
			d = mini(d, 1 + Dati.dist(x, b))
	return d


## Quanto rende attaccare la regione r con k pedine (1,5 colpi l'una).
func _colpo_faz(m: Motore, r: String, k: int) -> float:
	var f: Dictionary = m.reg[r]["om"]
	var u := Forza.unita(f) + Forza.scelte(f)
	var v := minf(u, 1.5 * k) * 1.7 + (2.0 if m.reg[r]["assedio"] == "pl" else 0.0)
	if 1.5 * k >= u:
		v += 2.0 * Forza.unita(f) * 0.3 + 1.5 * f["nz"] + 3.0 * f["pers"].size() + (6.0 if "saruman" in f["pers"] else 0.0)
	return v + 0.3 * minaccia(m, r, "om") * 0.2


func _val_marcia_ent(m: Motore) -> float:
	var g := m.guerrieri
	if not g.gioca_f("ent") or g.boschi().is_empty():
		return -1.0
	var n := g.n_in("ent", g.boschi()[0])
	var b := 0.5
	for r in m.reg:
		if g.custodita(r):
			continue
		var d := 99
		for e in g.regioni("ent"):
			d = mini(d, maxi(1, Dati.dist(e, r)))
		var resto := n - (d - 1)
		if m.ha_armata(r, "om") and resto >= 1:
			b = maxf(b, _colpo_faz(m, r, resto))
		elif r == "orthanc" and m.in_gioco("saruman") and not m.ha_armata(r, "om") and n - d >= 1:
			b = maxf(b, 14.0)
	return b


## Valore di un effetto di Combattimento nella situazione della battaglia.
func _val_combat(b: Battaglia, l: String, cb: String) -> float:
	var m := b.m
	var io := b.forza(l)
	var lui := b.forza(Dati.altro(l))
	var dadi_io := mini(5, b.forza_comb(l))
	var dadi_lui := mini(5, b.forza_comb(Dati.altro(l)))
	var cl := mini(5, b.comando(l))
	match cb:
		"resistenza":
			return 0.45 * mini(dadi_lui - 1, b._compagni().size())
		"ira_ent":
			return dadi_io * 0.33 * 1.0
		"tenebra_ucorni":
			return 0.45 * maxi(0, dadi_lui - 2)
		"luce_giorno":
			return 0.4 * maxi(0, dadi_lui - 3)
		"colpo_improvviso":
			return 0.33 * cl + 0.2
		"carica":
			return 0.33 * mini(5, Forza.scelte(io)) + 0.2
		"flagello_durin":
			return 1.7
		"dono", "signore_oscuro":
			return dadi_io * 0.17 + cl * 0.1
		"fuoco_segreto", "valore", "diavoleria", "posizione":
			return (dadi_lui if cb == "posizione" else dadi_io) * 0.17 + 0.15
		"mumakil":
			return dadi_io * 0.17 + 0.5
		"attacco_possente", "anduril":
			return 0.6
		"muro_scudi":
			return 0.65 if dadi_lui >= 3 else 0.2
		"nessuna_pieta":
			return 0.75 if dadi_io >= 3 else 0.35
		"bosco_senza_nome":
			return 1.6
		"confusione":
			return dadi_lui * 0.17
		"colpo_fatale":
			return 0.9 if lui["nz"] > 0 and cl >= 2 else 0.0
		"lama":
			return 0.9 if not lui["pers"].is_empty() and cl > 0 else 0.0
		"morte_eroica":
			return 0.4 if Forza.unita(io) <= 2 and Forza.capitani(io) > 0 else 0.0
		"sfida", "pipistrelli":
			return 0.5 if b.att != l else 0.35
		"esploratori":
			var s := Stima.battaglia(_stat(m, lui), _stat(m, io), "campale")
			return 1.8 if s["vince"] > 0.65 else 0.0
		"alito_nero":
			return 0.6 if cl >= 2 else 0.2
		"crudele_morte":
			return dadi_io * 0.17 - 0.35
		"terribili":
			return cl * 0.1 - 0.1
		"terrore":
			return 0.35 if b._comando_nz() >= 2 else 0.1
		"parole_potere":
			return 0.45 if not b._compagni().is_empty() else 0.0
		"fetore":
			return 0.3 * mini(5, b.comando("pl")) if b._comando_nz() >= b.comando("pl") else 0.0
		"massacro":
			return 1.3 if Forza.unita(io) >= 6 else 0.2
		"disperata", "mortale":
			var k := 0.17 if cb == "disperata" else 0.33
			var peso_l := 0.6 if l == "om" else 1.0
			return k * (dadi_io + cl * 0.5) - k * peso_l * dadi_lui + (0.25 if b.tipo == "assedio" else 0.0)
		"incessante":
			return 0.9 if Forza.unita(io) >= 7 else 0.1
		"uccidere":
			return 0.33 * mini(5, Forza.scelte(io)) + 0.1
		"re_morti", "sventura":
			var ff := "morti" if cb == "re_morti" else "ent"
			return 1.3 if m.guerrieri.tot(ff) >= 2 else 0.5
		"terrore_morti", "foresta_sorge":
			return 0.9 if b.att != l and Dati.reg(b.a)["pv"] > 0 and dadi_lui >= 3 else 0.0
		"alte_arie":
			return 0.33 * mini(b._comando_nz(), dadi_lui)
		"vento_raduna":
			return 0.17 * mini(5, m.guerrieri.regioni("aquile_f").filter(func(r): return Dati.dist(r, b.a) <= 4).reduce(func(t, r): return t + m.guerrieri.n_in("aquile_f", r), 0)) + 0.2
		"popolo_feroce":
			return 0.9 if dadi_lui >= 2 else 0.4
		"vecchio_odio":
			return 0.25 + 0.17 * m.guerrieri.n_in("dunlandiani", b.reg_ombra()) + 0.33 * mini(5 - dadi_io, m.guerrieri.forza_in_piu(cb, b.reg_ombra()))
		"rapidita_orribile":
			return 0.55 if Forza.capitani(lui) > 0 or b._compagni().any(func(p): return m.livello(p) == 1) else 0.1
		"tele_ombra":
			return 0.65 if dadi_io > dadi_lui else 0.3
		"ultimo_colpo":
			return 1.1
		"portati_vento":
			return 0.6 if Forza.unita(io) <= 7 else 0.0
		"ritirata_ordinata":
			return 0.55 if dadi_lui >= 3 and (b.att != l or Forza.unita(io) <= 3) else 0.1
		"paura_padroni":
			return dadi_io * 0.33 - cl * 0.3 - dadi_lui * 0.17
		"servo_ombra":
			return 0.35 if dadi_lui >= 3 else 0.0
		"grande_schiera":
			return 1.0 if Forza.unita(io) >= 2 * Forza.unita(lui) else 0.3
	return 0.2


func _carta_battaglia(m: Motore, l: String, q: Dictionary) -> int:
	var b: Battaglia = q["batt"]
	var best := 0
	var bp := 0.42
	var pv: int = Dati.reg(b.a)["pv"]
	var imp := 1.0 + 0.3 * pv + (0.4 if Forza.unita(b.forza(Dati.altro(l))) >= 4 else 0.0)
	if Forza.unita(b.forza(l)) <= 1 and l == "pl" and pv == 0:
		return 0
	for i in range(1, q["opz"].size()):
		var c: String = q["opz"][i]["carta"]
		var v := _val_combat(b, l, Dati.carta(c)["cb"]) * imp
		if not Dati.carta(c)["mazzo"].begins_with("cb"):
			v -= 0.05 * maxf(0.0, VAL.get(c, 4) - (1.5 if m.mano[l].size() >= 5 else 0.0))
		if v > bp:
			bp = v
			best = i
	return best


# ---------- tutte le altre risposte ----------

func _sn(si: bool) -> int:
	return 0 if si else 1


func _max_opz(q: Dictionary, val: Callable) -> int:
	var b := 0
	var bp := -99999.0
	for i in q["opz"].size():
		var v: float = val.call(q["opz"][i])
		if v > bp:
			bp = v
			b = i
	return b


func _rispondi(m: Motore, lato: String, ctx: String, q: Dictionary) -> int:
	if q.has("voci"):
		return _truppe(m, lato, ctx, q)
	match ctx:
		"scarta_eccesso", "scarta_per":
			return _max_opz(q, func(o): return -maxf(_val_carta(m, lato, o["carta"]), VAL.get(o["carta"], 4) * 0.7))
		"dichiara":
			return _dichiara(m, q)
		"entra_mordor":
			return 0
		"guida":
			return _max_opz(q, func(o): return {"gandalf": 3.0, "grampasso": 4.0 if m.comp["corr"] > 0 or m.turno > 1 else 2.0, "merry": 2.0, "pipino": 1.5}.get(o["pers"], 1.0))
		"caccia_dadi":
			return _dadi_caccia(m, q)
		"rivelata":
			return _rivelata(m, q)
		"danno":
			return _danno(m, q)
		"riduci":
			return 1
		"guida_hobbit":
			return _sn(not m.in_mordor() or m.comp["corr"] + q["danno"] >= 9)
		"guida_gollum":
			return _sn(m.comp["corr"] + q["danno"] >= 11 or (m.comp["corr"] >= 7 and "p" in m.dadi["pl"]))
		"bastone":
			var qq: Dictionary = q["q"]
			return _sn(qq["orig"] in ["mordor", "evento", "roccaforte"] or qq.get("succ", 1) >= 2 or m.comp["corr"] >= 3)
		"mithril":
			var t: Dictionary = Dati.TESSERE[q["tess"]]
			var dn: int = t["v"]
			if dn == 99:
				dn = m.caccia["om"] + m.caccia["pl"] if q["q"]["orig"] == "mordor" else (q["q"].get("succ", 1) if q["q"]["orig"] == "caccia" else 0)
			if dn == 98:
				dn = 4
			return _sn(dn >= 3 or (dn >= 2 and (m.comp["corr"] >= 7 or t["stop"])))
		"balrog":
			return 0
		"crebain":
			return _sn(m.caccia["om"] >= 2 or m.caccia["pl"] >= 1)
		"dolore":
			return 1
		"sciogli":
			return _max_opz(q, func(o): return -_val_compagno(m, o["pers"]) if o["pers"] != "gandalf" else (5.0 if m.servitore_visto else -9.0))
		"richiamo":
			return 1 if _val_compagno(m, q["pers"]) < _costo_corr(m, m.livello(q["pers"])) else 0
		"separati":
			var cc: Array = q["cc"]
			return _max_opz(q, func(o):
				var v := 0.0
				for c in cc:
					v += _val_arrivo(m, c, o["reg"])
				return v)
		"separa_o_muovi":
			return 0 if _piano_separa(m).get("p", -9.0) >= _piano_compagni(m).get("p", -9.0) else q["opz"].size() - 1
		"compagni_da":
			return -1
		"compagni_a":
			var cc: Array = q["cc"]
			return _max_opz(q, func(o): return _val_arrivo(m, cc[0], o["reg"]))
		"altra_via", "gandalf_pesca", "negromante", "cavaliere_bianco":
			return 0
		"nazgul_da":
			if piano.get("nz_fatto", 0) >= 3:
				return -1
			piano["nz_fatto"] = piano.get("nz_fatto", 0) + 1
			var pn := _piano_nazgul(m)
			if pn.is_empty() or pn["via"]["nazgul_da"][0] == "-":
				# per le carte che vogliono un Nazgûl con la Compagnia
				return -1
			if not piano.has("via"):
				piano["via"] = {}
			piano["via"]["nazgul_chi"] = pn["via"]["nazgul_chi"].duplicate()
			piano["via"]["nazgul_a"] = pn["via"]["nazgul_a"].duplicate()
			var i := _da_piano(q, pn["via"]["nazgul_da"][0])
			return i if i != -99 else -1
		"nazgul_a", "nazgul_fuga":
			var fr: String = m.comp["reg"]
			return _max_opz(q, func(o): return 5.0 if o["reg"] == fr and not m.in_mordor() else Forza.unita(m.reg[o["reg"]]["om"]) * 0.2)
		"nazgul_colpo":
			return 0 if m.caccia["om"] >= 2 or q["opz"].size() == 1 else 1
		"tempo":
			return _max_opz(q, func(o): return mini(Dati.dist(o["reg"], "morannon"), Dati.dist(o["reg"], "minas_morgul")) + 0.6 * float(m.ha_armata(o["reg"], "om")) + 0.8 * float(m.reg[o["reg"]]["ctrl"] == "om"))
		"occhio":
			return 1 if m.dadi["om"].size() > 5 and not m.in_mordor() == false else 0
		"recluta":
			return -1
		"reg_o_scelta":
			return 0
		"recluta_dove", "promuovi":
			return _max_opz(q, func(o): return _val_rinforzo(m, lato, o["reg"]))
		"entra_dove":
			var pe := _piano_entra(m, q["pers"])
			return maxi(0, _da_piano(q, pe["via"]["entra_dove"][0]))
		"naz_elrond":
			return _max_opz(q, func(o): return _val_diplomazia(m, "pl", o["naz"]) + (3.0 if not m.attiva[o["naz"]] else 0.0))
		"corvo":
			return _max_opz(q, func(o): return {"gondor": 3.0, "rohan": 3.0}.get(o["naz"], 1.0) - m.pol[o["naz"]] * 0.5)
		"corvo_perdita":
			return _max_opz(q, func(o): return [1.0, -1.0, 0.5][o["tipo"]] - minaccia(m, o["reg"], "pl") * 0.2)
		"aquile":
			return _max_opz(q, func(o): return m.reg[o["reg"]]["om"]["nz"])
		"morti":
			return _max_opz(q, func(o): return (4.0 if m.ha_armata(o["reg"], "om") else 0.0) + (3.0 if o["reg"] == "pelargir" else 0.0))
		"bersaglio_pl":
			return _max_opz(q, func(o): return Forza.unita(m.reg[o["reg"]]["om"]) + (4.0 if m.reg[o["reg"]]["assedio"] == "pl" else 0.0))
		"bersaglio_om":
			return _max_opz(q, func(o): return m.eventi._nz_vicini(o["reg"]) * 1.0 + Dati.reg(o["reg"])["pv"] * 1.5 + (3.0 if Forza.unita(m.reg[o["reg"]]["pl"]) <= 2 else 0.0))
		"altra_carta":
			return _max_opz(q, func(o): return _val_carta(m, "pl", o["carta"]) if o.has("carta") else 2.0)
		"capitano":
			return 0 if m.nz_riserva >= 2 and m.comp["passi"] == 0 else 1
		"muovi_o_attacca":
			var so: String = m.dove(q["pers"]) if q.has("pers") else ""
			var pa := _piano_attacco(m, "om", so == "", so)
			var pm := _piano_muovi(m, "om", true, so)
			if maxf(pa.get("p", 0.0), pm.get("p", 0.0)) < 0.5:
				return 0
			var k := "a" if pa.get("p", 0.0) >= pm.get("p", 0.0) else "m"
			piano = {"via": (pa if k == "a" else pm).get("via", {})}
			return _indice(q, func(o): return o["k"] == k, 0)
		"muovi_da":
			if q.has("raduno"):
				return _raduno(m, q)
			var pm := _piano_muovi(m, lato, false)
			if pm.is_empty():
				return -1 if q.get("annulla", false) else 0
			piano = {"via": pm["via"]}
			var i := _da_piano(q, piano["via"]["muovi_da"].pop_front())
			return i if i >= 0 else (-1 if q.get("annulla", false) else 0)
		"muovi_a":
			if q.has("raduno"):
				return _max_opz(q, func(o): return _pot(m, _bersagli(m), o["reg"], 6.0) - (9.0 if Forza.unita(m.reg[o["reg"]]["om"]) >= 8 else 0.0))
			return _max_opz(q, func(o): return _pot(m, _bersagli(m) if lato == "om" else _bersagli_pl(m), o["reg"], 5.0) - (minaccia(m, o["reg"], lato) * 0.4 if lato == "pl" else 0.0))
		"attacca":
			var pa := _piano_attacco(m, lato, q.get("capo", false))
			if not pa.is_empty():
				var i := _da_piano(q, pa["via"]["attacca"][0])
				if i >= 0:
					piano["via"] = {"attacca_truppe": pa["via"]["attacca_truppe"]}
					return i
			return 0
		"corsari":
			return _max_opz(q, func(o): return Dati.reg(o["reg"])["pv"] * 4.0 - difesa(m, o["reg"], "pl") * 1.2)
		# --- «I Guerrieri della Terra di Mezzo»
		"faz_extra", "faz_recluta", "bosco":
			return _max_opz(q, func(o): return (3.0 if o.get("reg", "dunland") == "dunland" else 0.0) + _pot(m, _bersagli(m), o.get("reg", "north_dunland"), 5.0) * 0.6)
		"faz_da", "faz_a":
			return _muovi_faz(m, ctx, q)
		"faz_quanti":
			if q.get("perdite", false):
				return 0
			if q.get("scopo", "") == "nazgul":
				return 0
			if q["faz"] == "ragni" and q.get("a", "") == m.comp["reg"] and q["opz"].size() > 2 and not q.get("segue", false):
				return q["opz"].size() - 2
			return 0
		"faz_carta_buona":
			return _max_opz(q, func(o): return _val_carta(m, lato, o["carta"]) + VAL.get(o["carta"], 4) * 0.3)
		"faz_colpisci":
			return _max_opz(q, func(o): return Guerrieri.OM.reduce(func(s, f): return s + m.guerrieri.n_in(f, o["reg"]), 0))
		"faz_altra":
			var i := _max_opz(q, func(o): return _val_carta(m, "pl", o["carta"]) if o.has("carta") else 3.5)
			return i
		"faz_sacrifica", "ragno_scarta", "ferma_battaglia", "ultimo_colpo", "vento_porta", "tele_ombra", "morti_avanza":
			if ctx == "tele_ombra":
				return _sn(m.guerrieri.n_in("ragni", q["batt"].reg_ombra()) >= 2 or Forza.unita(q["batt"].forza("pl")) <= 2)
			if ctx == "ferma_battaglia":
				return _sn(Stima.battaglia(_stat(m, q["batt"].forza("om")), _stat(m, q["batt"].forza("pl")), "campale")["vince"] > 0.55)
			return 0
		"morti_ancora":
			return _sn(m.guerrieri.tot("morti") >= 2 or Forza.unita(m.reg[q["reg"]]["om"]) <= 2)
		"marcia_morti", "marcia_ent":
			return _marcia(m, ctx, q)
		"secondo_bosco":
			return 1
		"unione", "cima_fondo":
			return 0
		"lunghe_file":
			return 0
		"presagio":
			return _max_opz(q, func(o):
				var t: Dictionary = Dati.TESSERE[o["tess"]]
				return -5.0 if t["sp"] in ["pl", "sm"] else (4.0 if t["v"] == 99 else float(t["v"])) + float(t["stop"]) + 0.6 * float(t["riv"]))
		"fidarsi":
			return _sn(m.in_mordor() or m.comp["passi"] >= 2)
		"maesta":
			return _sn(Dati.reg(q["batt"].a)["pv"] > 0 or Forza.unita(q["batt"].forza("om")) >= 5)
		"ungoliant_rivela":
			return _sn(m.comp["corr"] >= 9)
		"navi":
			var pa := 0.0
			for x in m.attacchi("om", false, m.guerrieri._con_corsari):
				pa = maxf(pa, _piano_attacco(m, "om", false, x["da"]).get("p", 0.0))
			var vuota := 0.0
			for t in m.guerrieri._porti(4, {}):
				for x in m.guerrieri._mete_navi(t, 4):
					if Dati.reg(x)["pv"] > 0 and m.reg[x]["ctrl"] == "pl":
						vuota = 11.0 * Dati.reg(x)["pv"]
			return _indice(q, func(o): return o["k"] == ("a" if pa > vuota else "t"), 0)
		"navi_da":
			if m.attacchi("om", false, m.guerrieri._con_corsari).any(func(x): return _piano_attacco(m, "om", false, x["da"]).get("p", 0.0) > 3.0) and q["testo"].contains("attaccare da dove"):
				return -1
			return _max_opz(q, func(o): return _peso(m.reg[o["reg"]]["om"]) if m.reg[o["reg"]]["assedio"] == "" else -1.0)
		"navi_a":
			return _max_opz(q, func(o):
				var r: String = o["reg"]
				var v = _pot(m, _bersagli(m), r, 6.0) + (20.0 * Dati.reg(r)["pv"] if m.reg[r]["ctrl"] == "pl" and m.reg[r]["assedio"] == "" else 0.0)
				return v + (2.0 if m.reg[r]["assedio"] == "pl" and Forza.unita(m.reg[r]["om"]) < 8 else 0.0))
		"vento_da":
			return _max_opz(q, func(o): return _peso(m.reg[o["reg"]]["om"]))
		# --- «I Signori della Terra di Mezzo»
		"scegli_narya", "vede_e_sa", "porte_chiuse", "lancia":
			return 0
		"dado_speciale":
			var tolto: bool = m.in_gioco("bianco") if lato == "pl" else m.stregone() != ""
			return _max_opz(q, func(o):
				var d: String = o["dado"]
				var v: float = {"p": 4.0, "r": 3.8, "e": 3.4, "v": 3.0, "b": 2.5, "c": 2.4, "o": 0.0}[Dati.base_dado(d)]
				return v - (3.0 if tolto and d.ends_with("x") else 0.0))
		"sapere_da":
			return _max_opz(q, func(o): return {"v": 2.0, "p": 1.5, "e": 1.0}.get(o["dado"], 0.0))
		"sapere_a":
			return _max_opz(q, func(o): return {"r": 2.0, "e": 1.5}.get(o["dado"], 0.0))
		"quale_anello":
			var segno := 1.0 if q.get("riprendi", false) else -1.0
			return _max_opz(q, func(o): return segno * {"vilya": 2.0 * float(m.pers_stato["elrond"] != "morto"), "nenya": 3.0 * float(m.pers_stato["galadriel"] != "morto"), "narya": 1.5 * float(m.narya and m.pers_stato["gandalf"] in ["compagnia", "gioco"])}[o["anello"]])
		"non_torneremo":
			return _max_opz(q, func(o): return 5.5 - VAL.get(o["carta"], 4) if o.has("carta") else 0.0)
		"nenya":
			return _sn(m.in_mordor() or q["q"].get("succ", 1) >= 2 or q["q"]["orig"] == "balrog")
		"lo_avremo":
			var t: Dictionary = Dati.TESSERE[q["tess"]]
			return _sn(t["v"] <= 1 and not t["stop"])
		"servo_a":
			return _max_opz(q, func(o): return (3.0 if m.ha_armata(o["reg"], "om") else 0.0) + _pot(m, _bersagli(m), o["reg"], 4.0) * 0.2)
		"scarta_nemica":
			return _max_opz(q, func(o): return VAL.get(o["carta"], 4))
		"ritirata_ordinata":
			var b: Battaglia = q["batt"]
			return _sn(Forza.unita(b.forza("pl")) <= q["colpi"] + 1 or b.att == "om")
		"servo_ombra":
			return _max_opz(q, func(o): return float(Dati.pers(o["pers"])["com"]))
		# --- battaglia
		"carta_battaglia":
			return _carta_battaglia(m, lato, q)
		"rinchiudi":
			var b: Battaglia = q["batt"]
			var s := Stima.battaglia(_stat(m, b.fa), _stat(m, b.fd), "campale")
			return _sn(s["vince"] > (0.3 if lato == "pl" else 0.45) and Forza.unita(b.fd) <= 7)
		"esploratori":
			return 0
		"ritirata":
			return _max_opz(q, func(o): return difesa(m, o["reg"], lato) - minaccia(m, o["reg"], lato) * 0.7 + (2.0 if Dati.reg(o["reg"])["ins"] == "roccaforte" else 0.0) + Dati.reg(o["reg"])["pv"])
		"ritirati":
			var b: Battaglia = q["batt"]
			var s := Stima.battaglia(_stat(m, b.fa), _stat(m, b.fd), "campale")
			var pv: int = Dati.reg(b.a)["pv"] if m.reg[b.a]["ctrl"] == lato else 0
			return _sn(s["vince"] > 0.6 + 0.12 * pv and Forza.unita(b.fd) >= 1)
		"continua":
			var b: Battaglia = q["batt"]
			var s := Stima.battaglia(_stat(m, b.fa), _stat(m, b.fd), b.tipo)
			var pv: int = Dati.reg(b.a)["pv"] if m.reg[b.a]["ctrl"] != lato else 0
			return _sn(s["vince"] > (0.42 if lato == "om" else 0.55) - 0.08 * pv)
		"continua_assedio":
			var b: Battaglia = q["batt"]
			var hd := Forza.unita(b.fd) + Forza.scelte(b.fd)
			var ha := Forza.unita(b.fa) + Forza.scelte(b.fa)
			if hd <= 2 or (hd <= 4 and ha >= hd * 2 and Forza.scelte(b.fa) >= 2):
				return 1
			return 0
		"perdite":
			return _perdite(m, lato, q)
		"parole":
			return _max_opz(q, func(o): return float(Dati.pers(o["pers"])["com"]) + (0.5 if o["pers"] in Dati.CAPITANI_OVEST else 0.0))
		"terrore":
			return 0
		"incessante":
			return 1 if Forza.unita(q["batt"].forza("om")) >= 7 else 0
		"massacro":
			var n := Forza.unita(q["batt"].forza("om"))
			return mini(q["opz"].size() - 1, clampi(n - 4, 0, 4))
		"lama", "fatale":
			return q["opz"].size() - 1
		"morte_eroica":
			var b: Battaglia = q["batt"]
			var cap := Forza.capitani(b.forza("pl"))
			if cap > 1 or q["colpi"] >= Forza.unita(b.forza("pl")):
				return _indice(q, func(o): return o.get("k", "") == "cap", 0)
			return 0
		"alito":
			return _max_opz(q, func(o): return {"cap": 1.0, "aragorn": 9.0, "bianco": 8.0, "grampasso": 7.0}.get(o.get("k", ""), 3.0 if o.has("k") else 0.0))
		"avanza":
			var b: Battaglia = q["batt"]
			var pv: int = Dati.reg(b.a)["pv"] if m.reg[b.a]["ctrl"] != lato else 0
			return _sn(pv > 0 or minaccia(m, b.a, lato) < _peso(b.fa) * 1.5)
		"eccesso":
			return _max_opz(q, func(o): return 1.0 if o["t"].begins_with("Regolare") else 0.0)
		"pesca_scelta":
			return 0 if lato == "om" and m.comp["corr"] >= 4 else q["opz"].size() - 1
		"grigia":
			return 0
	return 0


func _raduno(m: Motore, q: Dictionary) -> int:
	var bb := _bersagli(m)
	var best := -1 if q.get("annulla", false) else 0
	var bp := -9.0
	for i in q["opz"].size():
		var r: String = q["opz"][i]["reg"]
		var mete := m.eventi._mete_raduno(r, q["raduno"])
		var w := _peso(m.reg[r]["om"])
		if _guarnigione(m, r, "om") >= Forza.unita(m.reg[r]["om"]) or m.reg[r]["assedio"] == "pl":
			continue
		for a in mete:
			if Forza.unita(m.reg[a]["om"]) + Forza.unita(m.reg[r]["om"]) > 10:
				continue
			var p := _pot(m, bb, a, w + 3.0) - _pot(m, bb, r, w)
			if p > bp and p > 0:
				bp = p
				best = i
	return best


## Dove volano, navigano o strisciano le Fazioni.
func _muovi_faz(m: Motore, ctx: String, q: Dictionary) -> int:
	var f: String = q["faz"]
	var g := m.guerrieri
	var val: Callable
	match q["scopo"]:
		"nazgul":
			val = func(r): return 3.0 * m.reg[r]["om"]["nz"]
		"compagnia":
			val = func(r): return 0.0 if m.in_mordor() else 9.0 - Dati.dist(r, m.comp["reg"]) - (0.7 * g.n_in(f, r) if r == m.comp["reg"] else 0.0)
		"costa":
			val = func(r): return (3.0 if m.ha_armata(r, "om") else 0.0) + (3.0 if m.reg[r]["assedio"] == "pl" else 0.0) + _pot(m, _bersagli(m), r, 4.0) * 0.3
		"rohan":
			val = func(r): return (4.0 if m.ha_armata(r, "om") else 0.0) + (3.0 if m.reg[r]["assedio"] == "pl" else 0.0) - 0.8 * mini(Dati.dist(r, "helms_deep"), Dati.dist(r, "edoras"))
		_:
			return -1 if ctx == "faz_da" else 0
	if q["scopo"] == "nazgul":
		# tutte insieme sul gruppo più numeroso di Nazgûl
		var best := ""
		for r in m.reg:
			if not g.custodita(r) and m.reg[r]["om"]["nz"] > 0 and (best == "" or m.reg[r]["om"]["nz"] > m.reg[best]["om"]["nz"]):
				best = r
		if best == "":
			return -1 if ctx == "faz_da" else 0
		if ctx == "faz_a":
			return maxi(0, _indice(q, func(o): return o["reg"] == best, 0))
		return _indice(q, func(o): return o["reg"] != best, -1)
	if ctx == "faz_a":
		return _max_opz(q, func(o): return val.call(o["reg"]))
	for i in q["opz"].size():
		var da: String = q["opz"][i]["reg"]
		var ora: float = val.call(da)
		if q["scopo"] == "costa" and da != "umbar" and m.ha_armata(da, "om"):
			continue
		if g.mete(f, da, q["passi"]).any(func(r): return val.call(r) > ora + 0.5):
			return i
	return -1


func _marcia(m: Motore, ctx: String, q: Dictionary) -> int:
	var g := m.guerrieri
	var morti: bool = ctx == "marcia_morti"
	var n := g.tot("morti") if morti else g.n_in("ent", q["bosco"])
	var att := 0
	var va := 2.5
	for i in q["opz"].size():
		if q["opz"][i]["k"] == "a":
			var v := _colpo_faz(m, q["opz"][i]["reg"], n)
			if v > va:
				va = v
				att = i
	# se conviene, avvicinarsi a un bersaglio migliore
	var muo := 0
	var vm := va + 1.5
	for i in q["opz"].size():
		if q["opz"][i]["k"] == "m":
			var r: String = q["opz"][i]["reg"]
			if not morti and r == "orthanc" and m.in_gioco("saruman"):
				return i
			for x in Dati.vicini(r) + [r]:
				if m.ha_armata(x, "om") and not g.custodita(x) and n >= 3:
					var v := _colpo_faz(m, x, n - 1)
					if v > vm:
						vm = v
						muo = i
				elif not morti and x == "orthanc" and m.in_gioco("saruman") and not m.ha_armata(x, "om") and n >= 3:
					vm = 14.0
					muo = i
	return muo if muo > 0 else att


func _dadi_caccia(m: Motore, q: Dictionary) -> int:
	var n := 1
	var corr: int = m.comp["corr"]
	if m.in_mordor():
		n = 2 + int(corr >= 5) + int(corr >= 8)
	else:
		if m.pool["om"] >= 8:
			n = 2
		if corr >= 6:
			n += 1
		if m.comp["riv"]:
			n = maxi(1, n - 1)
		if m.punti("om") >= 8:
			n = 1
		if m.turno == 1:
			n = 1
	# con le espansioni la Compagnia corre di più: la Caccia deve essere più fitta
	n += int(pesi.get("caccia", 0)) + int(m.opz["lome"] or m.opz["wome"]) + int(m.opz["lome"] and not m.opz["wome"] and corr >= 4)
	return _max_opz(q, func(o): return -absf(o["n"] - n))


func _perdite(m: Motore, lato: String, q: Dictionary) -> int:
	var f: Dictionary = q["forza"]
	var n: int = q["colpi"]
	var u := Forza.unita(f)
	return _max_opz(q, func(o):
		var v := 0.0
		match o["k"]:
			"r":
				# oltre la quinta unità si perdono Regolari senza perdere dadi
				v = 2.0 if u - n >= 5 else 0.6
			"e":
				v = 1.2 if u <= 5 or lato == "pl" else 0.8
				if o["naz"] == "isengard" and m.sar_ok():
					v -= 0.6
			"ee":
				v = 0.3 if o["c"] == 2 else 0.1
				if o["c"] == 2 and u >= 7:
					v = 0.9
		return v)


func _truppe(m: Motore, lato: String, ctx: String, q: Dictionary) -> int:
	var vv: Array = q["voci"]
	var tutto := _tutto(vv)
	match ctx:
		"muovi_truppe":
			var r: String = q["reg"]
			var f := Forza.decodifica(vv, tutto)
			var g := _mobile(m, f, lato, r, mini(_guarnigione(m, r, lato), Forza.unita(f) - 1))
			if Forza.unita(g) > 0 and (not q["capo"] or m.ha_capo(g)):
				return _cod(vv, g)
			return tutto
		"attacca_truppe":
			return tutto
		"avanza_truppe":
			var b: Battaglia = q["batt"]
			var f := Forza.decodifica(vv, tutto)
			var tieni := _guarnigione(m, b.da, lato)
			if q.get("assedio", false):
				if Forza.unita(f) < 4 and Forza.unita(f) < Forza.unita(m.reg[b.a][Dati.altro(lato)]):
					return -1
				tieni = mini(tieni, maxi(0, Forza.unita(f) - 6))
			elif Dati.reg(b.a)["pv"] == 0 and minaccia(m, b.a, lato) > _peso(f) * 1.4 and lato == "pl":
				return -1
			var g := _mobile(m, f, lato, b.da, mini(tieni, Forza.unita(f) - 1))
			return _cod(vv, g) if Forza.unita(g) > 0 else tutto
		"navi_truppe":
			return _cod(vv, _solo(Forza.decodifica(vv, tutto), q["max_u"]))
		"vento_truppe":
			return _cod(vv, _solo(Forza.decodifica(vv, tutto), q["max"]))
		"compagni_chi", "nazgul_chi":
			return tutto
		"chi_separa":
			var pl := _piano_separa(m)
			if pl.has("via"):
				if not piano.has("via"):
					piano["via"] = {}
				piano["via"]["separati"] = pl["via"]["separati"].duplicate()
				return _cod(vv, pl["via"]["chi_separa"][0])
			return Forza.codifica(vv, vv.map(func(v): return int(v[0] == "p:merry" or (v[0] == vv[vv.size() - 1][0] and not vv.any(func(x): return x[0] == "p:merry")))))
		"morti_chi":
			return tutto
		"furia_truppe":
			var s := []
			var n: int = q["max"]
			for v in vv:
				var k := mini(n, v[1])
				s.append(k)
				n -= k
			return Forza.codifica(vv, s)
	return tutto


## Al massimo n unità di un'Armata, Scelte per prime, con tutti i capi.
func _solo(f: Dictionary, n: int) -> Dictionary:
	for t in 2:
		for k in f["u"].keys():
			while Forza.unita(f) > n and f["u"].has(k) and f["u"][k][t] > 0:
				Forza.aggiungi(f, k, t, -1)
	return f
