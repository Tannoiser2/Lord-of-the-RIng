class_name Dati
## Dati fissi del gioco: mappa, carte, personaggi, Nazioni, tessere Caccia. Letti da data/*.json.

const NAZ_PL := ["gondor", "rohan", "elfi", "nani", "nord"]
const NAZ_OM := ["sauron", "isengard", "sudest"]
const NOMI_NAZ := {"gondor": "Gondor", "rohan": "Rohan", "elfi": "Elfi", "nani": "Nani", "nord": "il Nord",
	"sauron": "Sauron", "isengard": "Isengard", "sudest": "Sudroni ed Esterling"}
## Rinforzi iniziali (regolamento, pagine 16-17): [Regolari, Scelte, Capitani]
const RISERVE := {"nani": [2, 3, 3], "elfi": [2, 4, 0], "gondor": [6, 4, 3], "nord": [6, 4, 3], "rohan": [6, 4, 3],
	"isengard": [6, 5, 0], "sauron": [8, 4, 0], "sudest": [10, 3, 0]}
const NAZGUL_RISERVA := 4
## Passi che mancano a «In guerra».
const POLITICA := {"rohan": 3, "nord": 3, "elfi": 3, "nani": 3, "gondor": 2, "sudest": 2, "sauron": 1, "isengard": 1}
const COMPAGNI := ["gandalf", "grampasso", "legolas", "gimli", "boromir", "merry", "pipino"]
const HOBBIT := ["merry", "pipino"]
## Compagni che aggiungono uno alla Forza dell'Armata («Capitano dell'Ovest»).
const CAPITANI_OVEST := ["gandalf", "grampasso", "aragorn", "legolas", "gimli", "boromir"]
## Facce dei dadi Azione. p personaggio, e esercito, r reclutamento, v evento, re reclutamento/esercito,
## w Volontà dell'Ovest, o Occhio.
const DADO_PL := ["p", "p", "r", "v", "re", "w"]
const DADO_OM := ["o", "p", "e", "r", "v", "re"]
const NOMI_DADO := {"p": "Personaggio", "e": "Esercito", "r": "Reclutamento", "v": "Evento", "re": "Reclutamento/Esercito",
	"w": "Volontà dell'Ovest", "o": "Occhio", "c": "Pesca una carta", "b": "Usa il Balrog"}
## Tessere Caccia. v: danno (99 = Occhio, 98 = dado), riv: icona Rivela, stop: icona Stop, sp: "" normale, "pl"/"om" speciale.
const TESSERE := {
	"O": {"v": 99, "riv": true, "stop": false, "sp": ""},
	"0R": {"v": 0, "riv": true, "stop": false, "sp": ""},
	"1R": {"v": 1, "riv": true, "stop": false, "sp": ""},
	"2R": {"v": 2, "riv": true, "stop": false, "sp": ""},
	"1": {"v": 1, "riv": false, "stop": false, "sp": ""},
	"2": {"v": 2, "riv": false, "stop": false, "sp": ""},
	"3": {"v": 3, "riv": false, "stop": false, "sp": ""},
	"mantelli": {"v": 0, "riv": false, "stop": false, "sp": "pl"},
	"corda": {"v": 0, "riv": false, "stop": false, "sp": "pl"},
	"fiala": {"v": -2, "riv": false, "stop": false, "sp": "pl"},
	"smeagol_aiuta": {"v": -1, "riv": false, "stop": false, "sp": "pl"},
	"tana_shelob": {"v": 98, "riv": false, "stop": true, "sp": "om"},
	"anello_mio": {"v": 99, "riv": true, "stop": true, "sp": "om"},
	"avanti": {"v": 3, "riv": false, "stop": true, "sp": "om"},
	"smeagol": {"v": 0, "riv": false, "stop": false, "sp": "sm"},
	"daccelo": {"v": 1, "riv": true, "stop": true, "sp": "om"},
}
## Espansioni: il Re Stregone e la Bocca di Sauron hanno due versioni.
const STREGONI := ["re_stregone", "re_angmar"]
## Servitori che camminano (non volano come i Nazgûl).
const A_PIEDI := ["bocca", "numenoreano", "gothmog", "balrog_moria"]
## Dadi speciali: facce. La x in fondo è la stella (il dado può essere tolto dal gioco). c pesca una carta, b usa il Balrog.
const DADI_SPECIALI := {"vilya": ["ex", "r", "v", "c", "c", "ox"], "nenya": ["px", "r", "v", "c", "c", "ox"], "narya": ["p", "r", "v", "c", "e", "o"],
	"balrog": ["px", "b", "b", "r", "c", "ox"], "gothmog": ["ex", "e", "r", "r", "c", "ox"],
	"fazpl": ["r", "r", "gp", "gp", "pr", "gr"], "fazom": ["r", "gp", "pr", "gr", "o", "w"]}
const NOMI_SPECIALI := {"vilya": "Vilya", "nenya": "Nenya", "narya": "Narya", "balrog": "Balrog", "gothmog": "Gothmog"}
const SACCHETTO := ["O", "O", "O", "O", "0R", "0R", "1R", "1R", "1", "1", "2R", "2", "2", "3", "3", "3"]

static var _mappa := {}
static var _carte := {}
static var _per_id := {}
static var _pers := {}


static func _leggi(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


static func mappa() -> Dictionary:
	if _mappa.is_empty():
		_mappa = _leggi("res://data/mappa.json")
	return _mappa


static func regioni() -> Dictionary:
	return mappa()["regioni"]


## La carta «La via occidentale» vale come una regione, solo per la Compagnia.
const MARE := {"nome": "mare aperto", "naz": "", "ins": "", "lato": "", "pv": 0, "vicini": [], "costa": false, "c": [985.0, 1720.0]}


static func reg(r: String) -> Dictionary:
	return MARE if r == "mare" else regioni()[r]


static func nome(r: String) -> String:
	return regioni()[r]["nome"] if regioni().has(r) else ("mare aperto" if r == "mare" else r)


static func vicini(r: String) -> Array:
	return regioni()[r]["vicini"]


static func _prepara() -> void:
	if _carte.is_empty():
		_carte = _leggi("res://data/carte.json")
		for c in _carte["carte"]:
			_per_id[c["id"]] = c
		for p in _carte["personaggi"]:
			_pers[p["id"]] = p


static func carte() -> Array:
	_prepara()
	return _carte["carte"]


static func carta(id: String) -> Dictionary:
	_prepara()
	return _per_id.get(id, {})


## Tipo della carta per gli effetti che parlano di carte Personaggio, Esercito o Reclutamento: le carte Fazione non contano.
static func tipo_ev(id: String) -> String:
	var c := carta(id)
	return "" if c["mazzo"].ends_with("_f") else c["dado"]


static func combat(cb: String) -> Dictionary:
	_prepara()
	return _carte["battaglia"][cb]


static func pers(id: String) -> Dictionary:
	_prepara()
	return _pers[id]


static func e_carta(id: String) -> bool:
	_prepara()
	return _per_id.has(id)


static func e_insediamento(r: String) -> bool:
	return reg(r)["ins"] in ["villaggio", "citta", "roccaforte"]


static func altro(lato: String) -> String:
	return "om" if lato == "pl" else "pl"


static func naz_di(lato: String) -> Array:
	return NAZ_PL if lato == "pl" else NAZ_OM


## Distanza in regioni fra due luoghi (senza ostacoli), con memoria.
static var _dist := {}
static func distanze(da: String) -> Dictionary:
	if not _dist.has(da):
		var v := {da: 0}
		var q := [da]
		while not q.is_empty():
			var x: String = q.pop_front()
			for y in vicini(x):
				if not v.has(y):
					v[y] = v[x] + 1
					q.append(y)
		_dist[da] = v
	return _dist[da]


static func dist(a: String, b: String) -> int:
	return distanze(a).get(b, 99)


static func c_e_stregone(pers: Array) -> bool:
	return "re_stregone" in pers or "re_angmar" in pers


## Il risultato di un dado: «vilya:ex» vale «e».
static func base_dado(d: String) -> String:
	if d.begins_with("faz"):
		return ""
	return d.get_slice(":", 1).trim_suffix("x") if ":" in d else d


static func nome_dado(d: String) -> String:
	if d.begins_with("faz"):
		return Guerrieri.NOMI_DADO[d.get_slice(":", 1)]
	if ":" in d:
		return "%s (dado %s)" % [NOMI_DADO[base_dado(d)], NOMI_SPECIALI[d.get_slice(":", 0)]]
	return NOMI_DADO[d]
