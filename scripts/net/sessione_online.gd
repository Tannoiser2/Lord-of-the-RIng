class_name SessioneOnline
extends Node
## Partita online. Ogni decisione del motore diventa una mossa numerata nel database (acts/0, acts/1, …). I due
## dispositivi fanno girare lo stesso motore con lo stesso seme e applicano le stesse mosse nello stesso ordine: la
## partita è identica e in rete viaggiano solo le scelte. Se un giocatore tace per un minuto, al suo posto gioca l'IA
## del dispositivo che ha creato la stanza, finché non rientra.

const POSTI := {"pl": 0, "om": 1}

var rete: Net
var codice := ""
var mio := "pl"
var ruolo := "ospite"
var n := 0
var arretrati: Array = []
var recupero := false
var assente := false
var vivo := true
var vista
var locale
var ia := IA.new()


func prepara(p_rete: Net, p_codice: String, p_mio: String, p_ruolo: String, p_arretrati: Array) -> void:
	rete = p_rete
	codice = p_codice
	mio = p_mio
	ruolo = p_ruolo
	arretrati = p_arretrati
	recupero = not arretrati.is_empty()


func _exit_tree() -> void:
	vivo = false


func decide(m: Motore, lato: String, req: Dictionary) -> int:
	if n < arretrati.size():
		var a: Dictionary = arretrati[n]
		n += 1
		return int(a.get("v", 0))
	if recupero:
		recupero = false
		vista.rete_stato("Sei di nuovo in partita.")
	if lato == mio:
		var r: int = await locale.decide(m, lato, req)
		return await _pubblica(lato, r)
	if ruolo == "host" and assente:
		var st := await rete.seat(codice, POSTI[lato])
		if not st.is_empty() and not st.get("away", false):
			assente = false
		else:
			await get_tree().create_timer(0.5).timeout
			return await _pubblica(lato, ia.scegli(m, lato, req))
	return await _aspetta(m, lato, req)


func _pubblica(lato: String, r: int) -> int:
	var a := {"s": POSTI[lato], "v": r}
	while vivo:
		if await rete.post_act(codice, n, a):
			n += 1
			return r
		var ex := await rete.get_act(codice, n)
		if not ex.is_empty() and not ex.has("_err"):
			n += 1
			return int(ex.get("v", 0))
		vista.rete_stato("Rete non raggiungibile, riprovo… (%s)" % rete.last_error)
		await get_tree().create_timer(2.0).timeout
	return r


func _aspetta(m: Motore, lato: String, req: Dictionary) -> int:
	var mio_n := n
	var t0 := Time.get_ticks_msec()
	var ultimo = null
	var visto := t0
	var giri := 0
	vista.rete_attesa(lato)
	while vivo:
		var a := await rete.get_act(codice, mio_n)
		if not vivo:
			break
		if not a.is_empty() and not a.has("_err"):
			n = mio_n + 1
			return int(a.get("v", 0))
		var ora := Time.get_ticks_msec()
		if ruolo == "host" and giri % 10 == 5:
			var st := await rete.seat(codice, POSTI[lato])
			if not st.is_empty():
				var s = st.get("seen", null)
				if s != ultimo:
					ultimo = s
					visto = ora
				if st.get("away", false) or (ora - visto > 45000 and ora - t0 > 60000):
					await rete.set_away(codice, POSTI[lato], true)
					assente = true
					vista.rete_stato("L'altro giocatore non risponde: per ora gioca l'IA.")
					return await _pubblica(lato, ia.scegli(m, lato, req))
		giri += 1
		await get_tree().create_timer(0.35 if giri < 25 else 1.0).timeout
	return ia.scegli(m, lato, req)


func battito() -> void:
	while vivo:
		rete.heartbeat(codice, POSTI[mio])
		await get_tree().create_timer(6.0).timeout


func chiudi() -> void:
	if ruolo == "host":
		rete.set_status(codice, "over")
	rete.remember_room("")
