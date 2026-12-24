extends Control
## Tutorial: prima una visita guidata del tavolo, poi una partita vera in cui ogni situazione nuova è spiegata la
## prima volta che capita, con un consiglio su che cosa scegliere.

var vista
var _visti := {}
var _box: PanelContainer
var _mira := Rect2()
var _t := 0.0

const VISITA := [
	["Benvenuto nella Terra di Mezzo", "Guiderai i [b]Popoli Liberi[/b]; il computer muove l'Ombra. Prima facciamo un giro del tavolo, poi giochi una partita vera e ti spiego ogni cosa quando serve.\nPuoi vincere portando l'Anello alla Voragine del Fato prima che la Corruzione arrivi a 12. L'Ombra vince anche con le armi, se a fine turno ha 10 Punti Vittoria.", ""],
	["La mappa", "Queste sono le tue Armate e quelle dell'Ombra. Il numero accanto a una figura dice quante unità sono. Passa il mouse su una regione, o toccala, per leggere chi c'è.\nI bordi colorati sono i confini delle [b]Nazioni[/b]. Il blu è Gondor, il verde scuro Rohan, il verde chiaro gli Elfi, il marrone i Nani, l'azzurro il Nord.", "mappa"],
	["La Compagnia", "Frodo e Sam partono da [b]Gran Burrone[/b]. La loro pedina resta qui anche quando si muovono: nessuno sa dove sono davvero. L'Ombra vede solo quanti passi hanno fatto.", "reg:rivendell"],
	["Il Tracciato della Compagnia", "Qui si contano i [b]passi[/b] della Compagnia (il segnalino con l'Anello) e la [b]Corruzione[/b] (quello rosso scuro). A 12 di Corruzione i Portatori cedono e la partita è persa.", "tracciato"],
	["La meta", "Per entrare a Mordor la Compagnia deve arrivare a [b]Minas Morgul[/b] o al [b]Morannon[/b]. Da lì restano cinque passi fino alla Voragine del Fato, segnati con le rune.", "mordor"],
	["Il Tracciato Politico", "Le Nazioni partono in alto e devono scendere fino ad «At War» (in guerra). Finché non ci arrivano non possono attaccare né reclutare con i dadi. Quelle con il segnalino [b]grigio[/b] sono passive: vanno prima svegliate.", "politica"],
	["La Caccia", "In questo riquadro finiscono i dadi con cui l'Ombra dà la caccia all'Anello: quelli che assegna di proposito e tutti gli [b]Occhi[/b] che escono. Più dadi ci sono, più è pericoloso muoversi.", "caccia"],
	["I Punti Vittoria", "L'Ombra ne fa 1 per ogni tua Città e 2 per ogni tua Roccaforte conquistata: a 10 vince. A te ne basterebbero 4, prendendo le sue.", "pv"],
	["Il pannello", "Qui a destra trovi il turno, i punti, i [b]dadi Azione[/b] di tutti e due e le scelte da fare. Il pulsante [b]Consiglio[/b] ti dice che cosa farebbe il computer al posto tuo.", "pannello"],
	["Le tue carte", "Ogni carta ha due usi: sopra l'[b]Evento[/b], che costa un dado; sotto il [b]Combattimento[/b], che si gioca in battaglia. Quelle illuminate si possono giocare con un clic. Passaci sopra per leggerle.", "mano"],
	["Si comincia", "Ogni turno: peschi due carte, puoi dichiarare la Compagnia, l'Ombra assegna dadi alla Caccia, si tirano i dadi e poi si gioca [b]un dado a testa[/b]. Cominci sempre tu.\nTi avviso io quando succede qualcosa di nuovo.", ""],
]

const CTX := {
	"dado": ["Tocca a te: scegli un'azione", "Hai questi dadi e ne usi uno per volta. La [b]spada[/b] è il Personaggio: muove la Compagnia o un'Armata con un capo. L'[b]elmo alato[/b] recluta o fa avanzare una Nazione. La [b]sfera[/b] pesca o gioca una carta. La [b]runa[/b] vale tutto.\nIn questo turno prova a muovere la Compagnia: guarda prima quanti dadi ci sono nella Caccia."],
	"dichiara": ["La Compagnia può mostrarsi", "Puoi dichiarare dove si trova: scegli una regione raggiungibile con i passi fatti. In una tua Città o Roccaforte [b]curi un punto Corruzione[/b] e svegli la Nazione. Se non serve, resta nascosta: tieni i passi per dopo."],
	"guida": ["La Guida", "La Guida è il Compagno di Livello più alto. [b]Gandalf[/b] ti fa pescare una carta in più quando ne giochi una con un dado Evento; [b]Grampasso[/b] nasconde la Compagnia con qualsiasi dado."],
	"danno": ["L'Anello pesa", "La Caccia ha fatto danno. Puoi prenderlo come [b]Corruzione[/b], oppure perdere la Guida o un Compagno a caso, che assorbe tanto danno quanto il suo Livello. All'inizio uno o due punti di Corruzione si reggono; più avanti meglio sacrificare qualcuno."],
	"rivelata": ["La Compagnia è rivelata", "Scegli dove si trova. Avvicinati a Mordor, ma evita le Roccaforti dell'Ombra: per ognuna che tocchi si pesca un'altra tessera. Per muoverti di nuovo dovrai prima nasconderti con un dado Personaggio."],
	"rinchiudi": ["In campo aperto o dentro le mura?", "Dentro la Roccaforte il nemico colpisce solo con [b]6[/b] e il suo assalto dura un round solo. Quasi sempre conviene chiudersi, soprattutto se l'Armata nemica è più grande."],
	"carta_battaglia": ["Una carta in battaglia", "Puoi giocare una carta per la sua parte bassa: non costa dadi, ma poi è scartata. Tieni per te gli Eventi importanti e usa qui le carte che non riusciresti a giocare."],
	"perdite": ["Le perdite", "Ogni colpo elimina una Regolare o trasforma una Scelta in Regolare. Le tue unità perse non tornano più: ridurre una Scelta salva la pedina."],
	"recluta": ["Reclutare", "Una Scelta, oppure due pedine fra Regolari e Capitani in due luoghi diversi. Solo le Nazioni in guerra possono farlo. Rinforza le Roccaforti minacciate."],
	"muovi_da": ["Muovere un'Armata", "Scegli da dove parte, poi dove va e quante pedine si spostano. Se la Nazione non è in guerra, non può uscire dai suoi confini verso un'altra Nazione."],
	"chi_separa": ["Separare i Compagni", "Chi lascia la Compagnia non può tornare, ma sulla mappa sveglia le Nazioni e guida le Armate. [b]Grampasso[/b] verso Minas Tirith, Dol Amroth o Pelargir può diventare [b]Aragorn[/b] e darti un dado in più."],
	"scarta_eccesso": ["Troppe carte", "In mano se ne tengono sei. Scarta quella meno utile adesso."],
	"ritirati": ["Resistere o ritirarsi?", "Il nemico continua. Ritirarsi salva le unità, ma lascia la regione. Se lì c'è una Città, l'Ombra ne guadagna il punto."],
	"entra_mordor": ["Alle porte di Mordor", "Da qui la Compagnia può entrare nel Percorso di Mordor: ogni movimento farà pescare una tessera. Servono cinque passi."],
	"anello_da": ["Un Anello Elfico", "Cambia un dado in un altro risultato, una volta per turno. Poi però l'Anello passa all'Ombra, che potrà usarlo una volta."],
}

## Passi in più della visita quando si gioca con le espansioni.
const VISITA_ESP := {
	"lome": ["I Signori della Terra di Mezzo", "Con questa espansione [b]Elrond[/b] e [b]Galadriel[/b] possono entrare in gioco con un dado Reclutamento e portarti un [b]dado speciale[/b]. L'Ombra ha il [b]Balrog[/b], [b]Gothmog[/b] e un Re Stregone che arriva molto prima.\nI tre Anelli hanno un nome: oltre a cambiare un dado, ognuno ha un'abilità del suo Custode. Nella Caccia può uscire [b]Sméagol[/b]: non fa danno e diventa la tua Guida.", ""],
	"wome": ["I Guerrieri della Terra di Mezzo", "Peschi anche da un [b]terzo mazzo[/b], quello delle Fazioni (quattro carte al massimo, a parte dalle altre sei). Le tue Fazioni sono gli [b]Ent[/b], le [b]Aquile[/b] e i [b]Morti di Dunclivo[/b]; quelle dell'Ombra i Corsari, i Dunlandiani e i Ragni.\nQuando la prima entra in gioco tiri un [b]dado Fazione[/b] in più. Le pedine non sono unità: agiscono con le carte, e in battaglia si possono chiamare al posto di una carta.", ""],
}

const CTX_ESP := {
	"scegli_narya": ["Quale Gandalf?", "Il [b]Custode di Narya[/b] ti dà un dado speciale quando è la Guida e nel turno prima hai mosso la Compagnia. Il [b]Grigio Pellegrino[/b] ti fa pescare quando giochi una carta con un dado Evento. Per cominciare va bene Narya."],
	"dado_speciale": ["I dadi speciali", "Ne puoi tenere uno solo per turno. Se è uscito un [b]Occhio[/b] sei obbligato a sceglierlo: finisce nella Caccia. La [b]stella[/b] conta solo se Gandalf il Bianco è in gioco: in quel caso perderesti il dado per sempre."],
	"quale_anello": ["Quale Anello spendere?", "L'Anello che usi passa all'Ombra e la sua abilità non c'è più. Tieni [b]Nenya[/b] se hai o avrai Galadriel, [b]Vilya[/b] se hai Elrond, [b]Narya[/b] se Gandalf andrà in una Città da svegliare."],
	"nenya": ["Nenya", "È uscito un Occhio. L'Anello di Galadriel lo annulla e lo toglie dal gioco per sempre. A Mordor vale quasi sempre la pena."],
	"marcia_ent": ["La marcia degli Ent", "Ogni attacco elimina un Ent e tira tre dadi (colpisci con 4 o più). Se svuoti [b]Orthanc[/b], Saruman è eliminato. Se finisci gli Ent di Fangorn la Fazione sparisce."],
	"marcia_morti": ["L'Armata dei Morti", "Ogni regione percorsa e ogni attacco costano un Morto. Dopo il primo attacco non ti muovi più. Alla fine l'Armata nemica colpita deve ritirarsi."],
	"faz_da": ["Muovere una Fazione", "Scegli da dove partono le pedine e poi dove vanno. Ogni pedina si muove una volta sola; premi Indietro quando hai finito."],
	"faz_altra": ["Un'altra carta Fazione", "Puoi giocare subito un'altra carta senza spendere dadi, oppure rimettere nel mazzo quelle già usate di questa Fazione."],
}

const EV := {
	"tiro_caccia": ["Il tiro di Caccia", "La Compagnia si è mossa e l'Ombra tira un dado per ogni suo dado nella Caccia. Serve un [b]6[/b]; ogni movimento già fatto nel turno aggiunge 1. Può anche ritirare qualche dado se ha Nazgûl, Armate o una Roccaforte dove si trovano i Portatori."],
	"tessera": ["Una tessera Caccia", "L'Ombra ha trovato una traccia. Il [b]numero[/b] è il danno; l'[b]Occhio[/b] vale quanti sono i successi. Se in basso c'è l'icona con i due segnalini, la Compagnia è anche rivelata."],
	"battaglia": ["Una battaglia", "Ogni Armata tira tanti dadi quante unità ha, al massimo cinque: [b]5 e 6[/b] colpiscono. Poi il Comando dei capi fa ritirare i dadi mancati. In una Città, nel primo round, l'attaccante colpisce solo con 6. Una Nazione attaccata si sveglia e avanza da sola verso la guerra."],
	"conquista": ["Un Insediamento cade", "Chi occupa un Insediamento nemico ne prende il controllo: 1 punto per una Città, 2 per una Roccaforte. Se lo riprendi, il punto torna indietro."],
	"personaggio": ["Un nuovo personaggio", "I Servitori danno all'Ombra un dado in più ciascuno. Ora che uno è apparso, anche [b]Gandalf il Bianco[/b] potrà tornare: serve un dado Volontà dell'Ovest, dopo che Gandalf il Grigio è caduto o ha lasciato la Compagnia."],
	"mordor": ["Mordor", "Ogni volta che muovi la Compagnia si pesca una tessera. L'Occhio fa tanto danno quanti sono i dadi nella Caccia. Se in un turno non ti muovi e non ti nascondi, la Corruzione sale di uno."],
	"perdita": ["Un Compagno perduto", "Ha assorbito il danno al posto di Frodo. Merry e Pipino, fuori da Mordor, tornano in gioco sulla mappa. Se la Compagnia resta senza Compagni, la guiderà Gollum."],
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	_t += dt
	if _mira.size.x > 0:
		queue_redraw()


func _draw() -> void:
	if _mira.size.x <= 0:
		return
	var g := 6.0 + 5.0 * sin(_t * 4.0)
	var r := _mira.grow(g)
	draw_rect(r, Color(0.1, 0.04, 0.0, 0.6), false, 12.0)
	draw_rect(r, Color(1.0, 0.82, 0.3), false, 6.0)


func _rett(m: String) -> Rect2:
	var mp = vista.mappa2d
	var f := func(a: Vector2, b: Vector2) -> Rect2: return Rect2(mp.pos + a * mp.K * mp.zoom, (b - a) * mp.K * mp.zoom)
	match m:
		"mappa":
			return f.call(Vector2(250, 90), Vector2(1790, 1290))
		"tracciato":
			return f.call(Vector2(968, 16), Vector2(1614, 84))
		"mordor":
			return f.call(Vector2(1425, 730), Vector2(1690, 975))
		"politica":
			return f.call(Vector2(1798, 442), Vector2(1888, 870))
		"caccia":
			return f.call(Vector2(16, 1108), Vector2(262, 1296))
		"pv":
			return f.call(Vector2(278, 1230), Vector2(806, 1296))
		"pannello":
			return vista.pan.get_global_rect()
		"mano":
			return Rect2(vista.b_mano.global_position, Vector2(minf(vista.b_mano.size.x, 700), vista.b_mano.size.y - 10))
	if m.begins_with("reg:"):
		var p: Vector2 = mp.su_schermo(m.substr(4))
		return Rect2(p - Vector2(70, 60), Vector2(140, 120))
	return Rect2()


## Mostra un riquadro; se blocca, aspetta il pulsante.
func _riquadro(tit: String, testo: String, blocca: bool, etic := "Ho capito", salta := false) -> bool:
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	_box = UI.pannello("neutro", 30)
	add_child(_box)
	var b := _box
	var v := UI.colonna(8)
	b.add_child(v)
	v.add_child(UI.titolo(tit, 31, UI.VERDE_SCURO))
	v.add_child(UI.ricco(testo, 640, 21))
	var h := UI.riga(10)
	v.add_child(h)
	var ok := UI.bottone(etic, 22)
	h.add_child(ok)
	var esito := [0]
	ok.pressed.connect(func(): esito[0] = 1)
	if salta:
		var s := UI.bottone("Salta la visita", 20, "neutro")
		s.pressed.connect(func(): esito[0] = 2)
		h.add_child(s)
	b.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(b):
		return true
	b.reset_size()
	# il riquadro sta lontano da ciò che indica
	var W: float = vista.size.x - vista.LP
	var H: float = vista.size.y
	var y = H - vista.alt_carta() - b.size.y - 20.0
	if _mira.size.x > 0 and _mira.size.x < W * 0.8 and _mira.get_center().y > H * 0.45:
		y = 110.0
	b.position = Vector2((W - b.size.x) / 2.0, y)
	if not blocca:
		ok.pressed.connect(func(): if is_instance_valid(b): b.queue_free())
		return true
	while esito[0] == 0 and is_inside_tree() and is_instance_valid(b):
		await get_tree().process_frame
	if is_instance_valid(b):
		b.queue_free()
	return esito[0] != 2


func avviso(tipo: String, d: Dictionary) -> void:
	if tipo == "inizio":
		await get_tree().process_frame
		vista.scatta()
		var visita := VISITA.duplicate()
		for e in ["wome", "lome"]:
			if vista.m.opz[e]:
				visita.insert(visita.size() - 1, VISITA_ESP[e])
		for i in visita.size():
			var x: Array = visita[i]
			_mira = _rett(x[2]) if x[2] != "" else Rect2()
			queue_redraw()
			if not await _riquadro(x[0], x[1], true, "Avanti" if i < visita.size() - 1 else "Comincia", i < visita.size() - 1):
				break
		_mira = Rect2()
		queue_redraw()
		return
	if tipo == "personaggio" and not d["pers"] in ["saruman", "re_stregone", "bocca"]:
		return
	if EV.has(tipo) and not _visti.has("ev" + tipo):
		_visti["ev" + tipo] = true
		await _riquadro(EV[tipo][0], EV[tipo][1], true)


func richiesta(_lato: String, req: Dictionary) -> void:
	var c: String = req["ctx"]
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	var testi: Array = CTX.get(c, CTX_ESP.get(c, []))
	if not testi.is_empty() and not _visti.has(c):
		_visti[c] = true
		_riquadro(testi[0], testi[1] + "\n[b]Consiglio:[/b] " + vista.consiglio(), false)
