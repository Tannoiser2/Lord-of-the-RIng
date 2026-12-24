class_name TestiGuida
## Il regolamento completo in italiano, diviso in sezioni e pagine a due colonne ("||" separa le colonne).

static func d(l: String, x: String) -> String:
	return "[img=28]res://assets/dadi/%s_%s.webp[/img]" % [l, x]


static func s(x: String, k := 28) -> String:
	return "[img=%d]res://assets/segnalini/%s.webp[/img]" % [k, x]


static func p(x: String, k := 60) -> String:
	return "[img=%d]res://assets/pedine/%s.webp[/img]" % [k, x]


static func sezioni() -> Array:
	return [
	{"t": "Il gioco in breve", "p": [
"""[b]La Guerra dell'Anello[/b] racconta tutta la guerra per la Terra di Mezzo. Un giocatore guida i [b]Popoli Liberi[/b] (Gondor, Rohan, gli Elfi, i Nani e il Nord) e la Compagnia dell'Anello; l'altro guida l'[b]Ombra[/b] (Sauron, Isengard, Sudroni ed Esterling).

[b]Come si vince.[/b] Ci sono due guerre nello stesso momento: quella delle Armate e quella dell'Anello.

%s [b]Popoli Liberi, con l'Anello:[/b] la Compagnia arriva alla Voragine del Fato con meno di 12 punti Corruzione.
%s [b]Ombra, con l'Anello:[/b] la Corruzione arriva a 12.
%s [b]Ombra, con le armi:[/b] alla fine di un turno ha almeno 10 Punti Vittoria.
%s [b]Popoli Liberi, con le armi:[/b] alla fine di un turno hanno almeno 4 Punti Vittoria (e l'Ombra ne ha meno di 10).

Le vittorie con l'Anello valgono subito, in qualunque momento. Quelle militari si controllano solo a fine turno, prima quella dell'Ombra.||[b]I Punti Vittoria.[/b] Si guadagnano occupando gli Insediamenti che appartenevano al nemico: una [b]Città[/b] vale 1 punto, una [b]Roccaforte[/b] ne vale 2. Se il nemico la riprende, i punti si perdono. I Villaggi non danno punti, ma servono per reclutare.

[b]L'idea di fondo.[/b] L'Ombra ha più dadi, più truppe e le sue perdite tornano fra i rinforzi: col tempo vince quasi sempre la guerra delle Armate. I Popoli Liberi perdono per sempre ogni unità eliminata, ma ogni passo della Compagnia avvicina la distruzione dell'Anello. Ogni dado che l'Ombra mette nella Caccia è un dado in meno per le Armate, e viceversa.

[b]Un turno[/b] ha sei fasi: 1) si recuperano i dadi e si pescano due carte; 2) fase della Compagnia; 3) l'Ombra assegna dadi alla Caccia; 4) si tirano i dadi Azione; 5) si gioca un dado alla volta, a turno, cominciando dai Popoli Liberi; 6) si controlla la vittoria.""" % [s("nascosta"), s("corruzione"), s("pv_om"), s("pv_pl")]]},

	{"t": "La mappa e le Nazioni", "p": [
"""[b]Regioni.[/b] La mappa è divisa in 105 regioni. Due regioni sono adiacenti se hanno un confine in comune, bianco o segnato da un fiume. La [b]linea nera spessa[/b] è una catena di monti che non si attraversa: se copre tutto il confine, le due regioni non sono adiacenti. Mari e laghi non sono regioni.

[b]Regione libera.[/b] Per te una regione è libera se non contiene un'Armata nemica né un Insediamento controllato dal nemico. Una regione con una Roccaforte nemica che stai assediando per te è libera.

[b]Insediamenti e fortificazioni[/b]
[b]Villaggio:[/b] solo per reclutare.
[b]Città:[/b] si recluta, vale 1 Punto Vittoria, aiuta chi difende nel primo round.
[b]Roccaforte:[/b] si recluta, vale 2 punti, i difensori possono chiudersi dentro e resistere a un assedio.
[b]Fortificazione[/b] (Osgiliath e Guadi dell'Isen): aiuta chi difende nel primo round; non si recluta e non vale punti.

[b]Controllo.[/b] Un Insediamento passa a chi lo occupa con un'Armata, e resta suo anche se poi l'Armata se ne va. Si dice «non conquistato» se è in mano al padrone di partenza, anche se assediato.||[b]Le Nazioni[/b]
%s Gondor   %s Rohan   %s Elfi   %s Nani   %s il Nord
%s Sauron   %s Isengard   %s Sudroni ed Esterling

[b]Il Tracciato Politico[/b] (a destra sulla mappa) dice quanto manca a ogni Nazione per entrare in guerra. Rohan, il Nord, gli Elfi e i Nani partono a tre passi; Gondor e i Sudroni a due; Sauron e Isengard a uno.

[b]Finché una Nazione non è «In guerra»:[/b]
le sue unità non possono attaccare;
non può reclutare con i dadi (con le carte sì);
le sue truppe non possono entrare nei confini di altre Nazioni, nemmeno amiche.
Se attaccate, però, si difendono normalmente.

[b]Attiva o passiva.[/b] Le Nazioni dell'Ombra e gli Elfi sono attive dall'inizio (segnalino blu o rosso). Le altre sono passive (segnalino grigio) e [b]non possono fare l'ultimo passo[/b] verso «In guerra» finché non diventano attive.""" % [s("naz_gondor"), s("naz_rohan"), s("naz_elfi"), s("naz_nani"), s("naz_nord"), s("naz_sauron"), s("naz_isengard"), s("naz_sudest")],
"""[b]Una Nazione dei Popoli Liberi diventa attiva quando[/b]
è attaccata: un'Armata con sue unità è bersaglio di un attacco;
l'Ombra entra in una sua regione o conquista un suo Insediamento;
la Compagnia si dichiara in una sua Città o Roccaforte;
un Compagno che può attivarla finisce il movimento in una sua Città o Roccaforte non conquistata. Il simbolo in basso sulla sua carta dice quale Nazione: Gandalf, Aragorn, Merry e Pipino possono attivarle tutte.

[b]Come avanza una Nazione[/b]
con un dado Reclutamento, usato per la Diplomazia: un passo;
ogni volta che una sua Armata è attaccata: un passo;
ogni volta che un suo Insediamento è conquistato: un passo;
con alcune carte e alcune abilità dei Compagni.

Nel pannello delle azioni la Diplomazia è la fila di emblemi: un clic sull'emblema fa avanzare quella Nazione.||[b]Le pedine[/b]
%s [b]Regolari[/b]: il grosso delle truppe.
%s [b]Scelte[/b]: valgono due colpi, perché al primo diventano Regolari.
%s [b]Capitani[/b] (solo Popoli Liberi): danno Comando; devono sempre stare con un'Armata.
%s [b]Nazgûl[/b]: i capi dell'Ombra; volano ovunque, anche da soli.
%s [b]Compagni[/b] e [b]Servitori[/b]: personaggi unici, con la loro carta.

[b]Un'Armata[/b] è l'insieme delle unità di una parte in una regione, di qualsiasi Nazione. Può avere al massimo [b]dieci[/b] unità; dentro una Roccaforte assediata [b]cinque[/b]. Quelle in più tornano fra i rinforzi. Capitani, Nazgûl e personaggi non contano nel limite.

[b]Perdite.[/b] Le unità dei Popoli Liberi eliminate sono perse per sempre. Quelle dell'Ombra (e i Nazgûl) tornano fra i rinforzi e si possono reclutare di nuovo. I personaggi eliminati non tornano.""" % [p("gondor_r", 40), p("gondor_e", 46), p("rohan_c", 46), p("nazgul", 50), p("gandalf", 34)]]},

	{"t": "I dadi Azione", "p": [
"""Ogni azione costa un dado. I Popoli Liberi ne hanno [b]quattro[/b], più uno per Aragorn e uno per Gandalf il Bianco. L'Ombra ne ha [b]sette[/b], più uno per Saruman, uno per il Re Stregone e uno per la Bocca di Sauron. I dadi nuovi (o persi) contano dal turno dopo.

%s%s [b]Personaggio.[/b] Muovi o attacca con un'Armata che ha un capo; gioca una carta Personaggio. [i]Popoli Liberi:[/i] muovi la Compagnia, nascondila se è rivelata, separa dei Compagni, muovi tutti i Compagni sulla mappa. [i]Ombra:[/i] muovi tutti i Nazgûl e i Servitori.

%s [b]Esercito.[/b] Muovi fino a due Armate diverse, oppure attacca con una, oppure gioca una carta Esercito.

%s%s [b]Reclutamento.[/b] Diplomazia (una Nazione avanza di un passo), oppure recluta rinforzi, oppure gioca una carta Reclutamento, oppure (Ombra) metti in gioco un Servitore.

%s%s [b]Reclutamento/Esercito.[/b] A scelta, uno dei due.||%s%s [b]Evento.[/b] Pesca una carta da uno dei tuoi due mazzi, oppure gioca una carta qualsiasi della tua mano.

%s [b]Volontà dell'Ovest[/b] (solo Popoli Liberi). Vale come qualsiasi altro risultato; è anche l'unico dado che mette in gioco Gandalf il Bianco e Aragorn.

%s [b]Occhio[/b] (solo Ombra). Non si usa: va subito nel riquadro della Caccia e la rende più pericolosa.

[b]Passare.[/b] Chi ha meno dadi dell'avversario può passare invece di agire.

%s [b]Gli Anelli Elfici.[/b] I Popoli Liberi ne hanno tre. Una volta per turno, prima di agire, puoi usarne uno per cambiare un tuo dado in un altro risultato (non in Volontà dell'Ovest). L'Anello usato passa all'Ombra, che può usarlo allo stesso modo una volta sola: poi esce dal gioco. L'Ombra può anche cambiare un dado in Occhio, ma nessuno può cambiare un Occhio.""" % [d("pl", "p"), d("om", "p"), d("om", "e"), d("pl", "r"), d("om", "r"), d("pl", "re"), d("om", "re"), d("pl", "v"), d("om", "v"), d("pl", "w"), d("om", "o"), s("anello_0")],
"""[b]Reclutare con un dado[/b]
Solo Nazioni «In guerra», solo in loro Insediamenti che controlli, liberi e non assediati. Con un dado puoi mettere:
due Regolari, oppure
due Capitani (Popoli Liberi) o due Nazgûl (Ombra), oppure
un Regolare e un Capitano o Nazgûl, oppure
una Scelta.
Le due pedine vanno in [b]due Insediamenti diversi[/b] e possono essere di Nazioni diverse. I Nazgûl entrano nelle Roccaforti di Sauron. Se una pedina non è fra i rinforzi non si può reclutare.

[b]Con le carte[/b] si recluta anche se la Nazione non è in guerra, e anche in una Roccaforte assediata.||[b]Muovere le Armate[/b]
Un'Armata si sposta di [b]una regione[/b] e puoi dividerla: scegli quante pedine partono. Può entrare in una regione senza unità nemiche; se c'è un Insediamento nemico vuoto, lo conquista.
Con il dado Esercito muovi due Armate diverse; la stessa pedina non si muove due volte con lo stesso dado.
Con il dado Personaggio muovi una sola Armata, che deve portare con sé un capo (Capitano, Compagno, Nazgûl o Servitore).
I Capitani non possono restare soli: se l'Armata lascia la regione, vanno con lei.

[b]Muovere i personaggi[/b] (dado Personaggio)
I [b]Compagni[/b] sulla mappa si muovono tutti, ognuno fino al suo Livello; un gruppo si muove col Livello più alto. Ignorano le Armate nemiche, ma si fermano entrando in una regione con una Roccaforte dell'Ombra, e non entrano né escono da una Roccaforte assediata.
I [b]Nazgûl[/b] e il Re Stregone volano in qualsiasi regione, tranne dove c'è una Roccaforte dei Popoli Liberi non assediata. La [b]Bocca di Sauron[/b] si muove di tre regioni. [b]Saruman[/b] non lascia mai Orthanc."""]},

	{"t": "Le carte", "p": [
"""Ogni giocatore ha due mazzi da 24 carte: [b]Personaggio[/b] e [b]Strategia[/b]. All'inizio del turno pesca una carta da ognuno. In mano se ne tengono al massimo [b]sei[/b]: quelle in più si scartano subito.

[b]Ogni carta ha due usi:[/b]
[b]sopra, l'Evento:[/b] si gioca come azione, con un dado Evento oppure con il dado indicato dal simbolo in alto a destra (Personaggio, Esercito o Reclutamento);
[b]sotto, il Combattimento:[/b] si gioca in battaglia, senza dadi. Il numero in basso a sinistra è l'iniziativa.
Dopo l'uso la carta è scartata, qualunque dei due effetti sia stato scelto.

Il testo in [b]grassetto[/b] è la condizione: se non è vera la carta non si può giocare. Se un effetto non si può applicare per intero, si applica quanto è possibile.||[b]Carte «sul tavolo».[/b] Alcune carte restano in gioco finché non succede quello che dicono, o finché la condizione è vera. Le vedi in piccolo accanto alla tua mano: passaci sopra (o toccale) per leggerle.

[b]In questa versione[/b] le carte sono i comandi: quelle che puoi giocare adesso sono illuminate. Un clic le gioca con il dado mostrato nell'angolo. Passa il mouse su una carta per vederla grande. Su iPad il primo tocco la ingrandisce, il secondo la gioca.

[b]Tessere speciali.[/b] Otto carte Personaggio mettono in gioco una tessera Caccia speciale: finisce nella riserva quando la Compagnia entra a Mordor.
%s %s %s %s  dei Popoli Liberi
%s %s %s %s  dell'Ombra""" % [s("t_mantelli", 54), s("t_corda", 54), s("t_smeagol_aiuta", 54), s("t_fiala", 54), s("t_daccelo", 54), s("t_avanti", 54), s("t_tana_shelob", 54), s("t_anello_mio", 54)]]},

	{"t": "La battaglia", "p": [
"""[b]Chi può attaccare.[/b] Un'Armata con unità di Nazioni «In guerra», contro un'Armata nemica in una regione adiacente. Puoi lasciare indietro delle pedine (la retroguardia): non partecipano. Chi difende combatte con tutto.

[b]Forza[/b] = numero di unità: tanti dadi, al massimo [b]cinque[/b].
[b]Comando[/b] = Capitani o Nazgûl, più il Comando dei personaggi: tanti dadi mancati che puoi ritirare, al massimo cinque.

[b]Ogni round[/b]
1. Chi attacca, poi chi difende, può giocare una carta Combattimento.
2. Tiro di Combattimento: ogni [b]5 o 6[/b] è un colpo.
3. Tiro di Comando: ritiri i dadi mancati, fino al tuo Comando.
4. Si tolgono le perdite, prima chi attacca.
5. Chi attacca decide se continuare; se continua, chi difende può ritirarsi in una regione adiacente libera.

L'1 è sempre un fallimento e il 6 sempre un colpo, qualunque modificatore ci sia.||[b]Le perdite.[/b] Per ogni colpo elimini una Regolare oppure trasformi una Scelta in Regolare. Con due colpi puoi eliminare una Scelta intera. Se tutte le unità sono eliminate, cadono anche Capitani, Nazgûl e personaggi che erano con loro.

[b]Fine della battaglia.[/b] Se chi difende è distrutto o si ritira, chi attacca può avanzare nella regione con tutta o parte dell'Armata.

[b]Città e Fortificazioni.[/b] Nel [b]primo round[/b] chi attacca colpisce solo con 6. Dal secondo round con 5 o 6, come sempre.

[b]Iniziativa.[/b] Le carte con numero più basso agiscono per prime; a parità, prima quella di chi difende.

[b]Capitani dell'Ovest.[/b] Gandalf, Grampasso, Aragorn, Legolas, Gimli e Boromir aggiungono uno alla Forza dell'Armata, oltre a dare Comando (sempre al massimo cinque dadi)."""
,
"""[b]Le Roccaforti e gli assedi[/b]
Quando un'Armata in una regione con una propria Roccaforte è attaccata, all'inizio di ogni round può combattere [b]in campo aperto[/b], come in una battaglia normale, oppure [b]chiudersi nella Roccaforte[/b]. Se si chiude, la battaglia finisce, l'attaccante può entrare nella regione e comincia l'[b]assedio[/b].

Dentro restano al massimo cinque unità; Capitani e personaggi non contano. L'assediante controlla la regione, ma [b]non[/b] la Roccaforte: i punti arrivano solo quando gli assediati sono eliminati.

[b]L'assalto.[/b] Chi assedia può attaccare la Roccaforte con un dado Esercito, o Personaggio se ha un capo:
colpisce [b]solo con 6[/b], in ogni round, mentre chi difende colpisce con 5 o 6;
l'assalto dura [b]un solo round[/b]. Per farne un altro, chi attacca deve trasformare una sua Scelta in Regolare, e così per ogni round in più.||[b]Gli assediati[/b]
non possono ritirarsi né muoversi;
possono ricevere rinforzi solo dalle carte;
possono fare una [b]sortita[/b]: attaccare gli assedianti come in campo aperto. Se poi la sortita si interrompe, tornano dentro.

[b]Rompere l'assedio.[/b] Un'altra Armata amica può attaccare gli assedianti da fuori: è una battaglia normale. Se gli assedianti sono distrutti o si ritirano, la Roccaforte è libera.

[b]Consigli per l'Ombra[/b]
Porta almeno due Scelte e due Nazgûl a ogni assedio: le Scelte allungano l'assalto e il Comando fa ritirare i dadi mancati.
Non lasciare un assedio a metà: ogni turno in più è un turno in più per la Compagnia.

[b]Consigli per i Popoli Liberi[/b]
Chiudersi conviene quasi sempre: un nemico che colpisce solo con 6 perde dadi e tempo.
Le Scelte e un Capitano dentro la Roccaforte valgono più di dieci Regolari in campo aperto."""]},

	{"t": "La Compagnia", "p": [
"""La Compagnia parte da Gran Burrone con [b]Frodo e Sam[/b] e sette Compagni: Gandalf, Grampasso, Legolas, Gimli, Boromir, Merry e Pipino.

[b]Il segreto.[/b] La miniatura dei Portatori resta ferma all'ultima posizione conosciuta. Quando muovi la Compagnia avanza solo il segnalino %s sul Tracciato: dice [b]quanti passi[/b] ha fatto, non dove. Il posto vero lo scegli tu quando la dichiari o quando viene rivelata.

[b]Muovere la Compagnia[/b] (dado Personaggio): un passo in più sul Tracciato, poi l'Ombra fa il tiro di Caccia. Il dado usato finisce nel riquadro della Caccia e rende più pericolosi i passi successivi dello stesso turno. Puoi muoverla più volte per turno, ma solo se è nascosta.

[b]Nasconderla[/b] (dado Personaggio): se è stata rivelata, torna nascosta. Non si muove, ma dal dado dopo può farlo.||[b]Fase della Compagnia[/b] (inizio di ogni turno). Se è nascosta e ha fatto almeno un passo, puoi [b]dichiararla[/b]: sposti i Portatori di un numero di regioni non superiore ai passi fatti, e il Tracciato torna a zero. Se finisce in una Città o Roccaforte dei Popoli Liberi non conquistata:
[b]cura un punto Corruzione[/b];
[b]attiva quella Nazione[/b].
Il percorso non può passare per i confini neri, ma ignora le Armate nemiche.

[b]La Guida.[/b] È il Compagno di Livello più alto; a parità scegli tu, e puoi cambiarla nella fase della Compagnia. La sua carta mostra un'abilità speciale:
[b]Gandalf[/b]: dopo aver giocato una carta con un dado Evento, ne peschi un'altra dello stesso tipo.
[b]Grampasso[/b]: nascondi la Compagnia con un dado qualsiasi.
[b]Merry[/b] e [b]Pipino[/b]: si separano per ridurre di uno il danno della Caccia.
[b]Gollum[/b]: guida i Portatori rimasti soli; le tessere normali con un numero non li rivelano.""" % s("nascosta"),
"""[b]Separare i Compagni[/b] (dado Personaggio)
Scegli uno o più Compagni: lasciano la Compagnia insieme e si spostano di tante regioni quanti sono i passi sul Tracciato più il Livello più alto del gruppo. Chi si separa non può tornare.

Perché farlo: un Compagno attiva le Nazioni, guida le Armate, dà Comando e un dado in più. E due di loro diventano molto più forti.

%s [b]Aragorn, Erede di Isildur[/b]
Se Grampasso è a Minas Tirith, Dol Amroth o Pelargir, non conquistata, un dado Volontà dell'Ovest lo trasforma in Aragorn: Comando 2 e [b]un dado Azione in più[/b].

%s [b]Gandalf il Bianco[/b]
Se Gandalf il Grigio è caduto o ha lasciato la Compagnia, e almeno un Servitore è entrato in gioco, un dado Volontà dell'Ovest lo riporta: al posto del Grigio, oppure a Fangorn o in una Roccaforte degli Elfi. Dà [b]un dado in più[/b] e può annullare il Comando dei Nazgûl in una battaglia.||[b]Le abilità sulla mappa[/b]
[b]Legolas[/b] in una Roccaforte degli Elfi, [b]Gimli[/b] a Erebor, [b]Boromir[/b] in una Città o Roccaforte di Gondor: un dado [b]qualsiasi[/b] fa avanzare la loro Nazione.

[b]Tutti i Compagni fuori.[/b] Meno Compagni nella Compagnia vuol dire meno dadi che l'Ombra può mettere nella Caccia (al massimo quanti sono i Compagni, almeno uno sempre), ma anche meno scudi contro il danno.

[b]A Mordor.[/b] Se all'inizio di un turno i passi bastano per arrivare al [b]Morannon[/b] o a [b]Minas Morgul[/b], la Compagnia può dichiararsi lì ed entrare nel Percorso di Mordor. Da quel momento:
le tessere speciali in gioco finiscono nella riserva, insieme agli Occhi già pescati;
ogni volta che muovi la Compagnia si pesca [b]sempre una tessera[/b], senza tiro di Caccia;
servono [b]cinque passi[/b] per la Voragine del Fato;
se in un turno non provi a muoverti né a nasconderti, la Corruzione sale di uno;
chi si separa a Mordor è perduto.""" % [p("aragorn", 70), p("bianco", 60)]]},

	{"t": "La Caccia all'Anello", "p": [
"""[b]I dadi nella Caccia.[/b] Prima del tiro dei dadi Azione l'Ombra ne mette alcuni nel riquadro della Caccia: al massimo quanti sono i Compagni ancora nella Compagnia (uno si può sempre), e almeno uno se nel turno prima la Compagnia si è mossa. Poi si aggiungono tutti gli Occhi usciti dal tiro.

[b]Il tiro di Caccia.[/b] Ogni volta che la Compagnia si muove (fuori da Mordor) l'Ombra tira un dado per ogni suo dado nel riquadro, al massimo cinque. Ogni [b]6[/b] è un successo. Aggiungi 1 a ogni dado per ogni dado dei Popoli Liberi già nel riquadro, cioè per ogni movimento già fatto in quel turno. L'1 è sempre un fallimento.

[b]I ritiri.[/b] L'Ombra può ritirare un dado mancato per ognuna di queste cose nella regione dove si trovano i Portatori: una Roccaforte controllata dall'Ombra, una o più unità dell'Ombra, uno o più Nazgûl. Al massimo tre.

Se c'è almeno un successo, l'Ombra pesca una [b]tessera Caccia[/b].||[b]Le tessere[/b]
%s %s %s il numero è il danno.
%s [b]Occhio[/b]: il danno è pari ai successi del tiro; a Mordor, a tutti i dadi nel riquadro della Caccia.
%s l'icona [b]Rivela[/b] in basso: la Compagnia è rivelata.
%s tessere speciali dei Popoli Liberi: il danno zero o negativo cura Corruzione.
%s tessere speciali dell'Ombra: l'icona [b]Stop[/b] ferma la Compagnia. A Mordor non avanza di passo. Quella con il dado fa un danno pari a un tiro.

[b]Il danno.[/b] I Popoli Liberi decidono come assorbirlo:
[b]usare l'Anello[/b]: tanti punti Corruzione quanto il danno;
[b]perdere la Guida[/b] o [b]un Compagno a caso[/b]: assorbe tanto danno quanto il suo Livello, il resto diventa Corruzione. Il Compagno è eliminato.
Alcune carte sul tavolo e l'abilità degli Hobbit riducono il danno.

[b]Rivelata.[/b] I Popoli Liberi spostano i Portatori fin dove possono essere arrivati (non in una propria Città o Roccaforte) e il Tracciato torna a zero. Per ogni Roccaforte dell'Ombra toccata lungo la strada l'Ombra pesca un'altra tessera. Finché è rivelata, la Compagnia non può muoversi: prima va nascosta.""" % [s("t_1", 44), s("t_2", 44), s("t_3", 44), s("t_O", 44), s("t_1R", 44), s("t_fiala", 44), s("t_avanti", 44)]]},

	{"t": "I Servitori dell'Ombra", "p": [
"""I Servitori entrano in gioco con un dado Reclutamento. Ognuno dà [b]un dado Azione in più[/b] dal turno dopo. Se muoiono non tornano.

%s [b]Saruman[/b] (Comando 1)
Quando: Isengard è «In guerra» e Orthanc non è conquistata.
Dove: a Orthanc, da cui non si muove mai.
[b]La voce di Saruman:[/b] con un dado Reclutamento recluta una Regolare in ogni Insediamento di Isengard, oppure trasforma due Regolari di Orthanc in Scelte.
[b]Servi della Bianca Mano:[/b] ogni Scelta di Isengard conta anche come capo, per muovere e per il Comando.

%s [b]Il Re Stregone[/b] (Comando 2)
Quando: Sauron e almeno una Nazione dei Popoli Liberi sono «In guerra».
Dove: con un'Armata dell'Ombra che ha almeno un'unità di Sauron.
Quando entra [b]attiva tutte le Nazioni dei Popoli Liberi[/b]: scegli bene il momento.
[b]Negromante:[/b] se giochi una carta Combattimento nel primo round di una sua battaglia, ne peschi un'altra dello stesso tipo. Si muove come un Nazgûl.||%s [b]La Bocca di Sauron[/b] (Livello 3, Comando 2)
Quando: la Compagnia è sul Percorso di Mordor, oppure tutte le Nazioni dei Popoli Liberi sono «In guerra».
Dove: in una regione con una Roccaforte di Sauron non conquistata.
[b]Messaggero della Torre Oscura:[/b] una volta per turno un dado Reclutamento vale come un dado Esercito.

[b]Le pedine di partenza[/b]
[b]Gondor:[/b] Minas Tirith 3 Regolari, 1 Scelta, 1 Capitano; Dol Amroth 3; Osgiliath 2; Pelargir 1.
[b]Rohan:[/b] Edoras 1 e 1 Scelta; Guadi dell'Isen 2 e 1 Capitano; Fosso di Helm 1.
[b]Elfi:[/b] Porti Grigi 1, 1 Scelta, 1 Capitano; Gran Burrone 2 Scelte, 1 Capitano; Reame Boscoso 1, 1 Scelta, 1 Capitano; Lórien 1, 2 Scelte, 1 Capitano.
[b]Nani:[/b] Erebor 1, 2 Scelte, 1 Capitano; Ered Luin 1; Colli Ferrosi 1.
[b]Nord:[/b] Brea 1; Carrock 1; Dale 1, 1 Capitano; Colli del Nord 1 Scelta; la Contea 1.
[b]Isengard:[/b] Orthanc 4 e 1 Scelta; i due Dunland 1 ciascuno.
[b]Sauron:[/b] Barad-dûr 4, 1 Scelta, 1 Nazgûl; Dol Guldur 5, 1 Scelta, 1 Nazgûl; Minas Morgul 5, 1 Nazgûl; Morannon 5, 1 Nazgûl; Gorgoroth 3; Moria, Monte Gundabad e Nurn 2.
[b]Sudroni ed Esterling:[/b] Vicino Harad, Lontano Harad e Rhûn Meridionale 3 e 1 Scelta; Umbar 3; Rhûn Settentrionale 2.""" % [p("saruman", 56), p("re_stregone", 74), p("bocca", 60)]]},

	{"t": "Casi particolari", "p": [
"""[b]Battaglia[/b]
Le unità di Nazioni non in guerra restano obbligatoriamente nella retroguardia quando un'Armata attacca.
Se una battaglia comincia per effetto di una carta, le Nazioni attaccate si attivano e avanzano come al solito.
Rinunciare al Comando di una pedina vuol dire che per quel round non conta; non si può rinunciare a un Comando già annullato.
Gli attacchi aggiuntivi delle carte non hanno il tiro di Comando e le loro perdite si tolgono subito.
Se per ridurre una Scelta non ci sono Regolari disponibili (fra i caduti o i rinforzi), la Scelta è eliminata.
Un'Armata che si ritira lascia indietro chi ha Livello 0: Saruman resta sempre a Orthanc.
I personaggi da soli in una regione non sono mai coinvolti in una battaglia.
Un'Armata assediata che riceve più di cinque unità toglie subito quelle in più.

[b]Conquista[/b]
Un Insediamento conquistato non serve più al vecchio padrone per reclutare, né a chi lo ha preso.
Un'Armata che con una carta attraversa più regioni conquista gli Insediamenti nemici vuoti lungo la strada.||[b]Compagnia e Caccia[/b]
Una Compagnia ferma in una Città o Roccaforte amica può dichiararsi di nuovo a ogni turno e curare un punto ogni volta, se non è rivelata.
Una Roccaforte dell'Ombra toccata più volte lungo la strada conta una volta sola quando la Compagnia è rivelata.
Le tessere pescate per una Roccaforte non contano successi: un Occhio non fa danno.
Se la riserva di Caccia finisce, si rimettono dentro tutte le tessere normali già usate.
Le tessere speciali si usano una volta sola.
Merry o Pipino, eliminati fuori da Mordor, tornano subito in gioco come se si fossero appena separati.
La Corruzione non scende mai sotto zero.

[b]Dadi[/b]
Un Compagno o un Servitore perduto toglie il suo dado dal turno dopo.
Il dado usato per muovere la Compagnia va nella Caccia anche se la Compagnia viene rivelata.
Un dado si può scartare senza fare nulla.

[b]Fine partita[/b]
Se la Compagnia raggiunge la Voragine del Fato e nello stesso momento la Corruzione arriva a 12, vince l'Ombra."""]},

	{"t": "Strategie: Popoli Liberi", "p": [
"""[b]Il ritmo è tutto.[/b] La Compagnia ha bisogno di una dozzina di passi per arrivare al Morannon o a Minas Morgul e di cinque a Mordor. Muovila quasi ogni turno, una o due volte: i passi dopo il secondo nello stesso turno sono molto rischiosi, perché ogni dado già usato aggiunge 1 al tiro di Caccia.

[b]Guarda il riquadro della Caccia[/b] prima di muovere. Con uno o due dadi vai tranquillo. Con quattro o cinque usa i dadi per altro e aspetta il turno dopo.

[b]Rivelata? Nascondila subito[/b], anche a costo di un dado prezioso. Con Grampasso come Guida basta un dado qualsiasi: è il motivo per cui molti lo scelgono dal primo turno.

[b]I Compagni sono scudi[/b], ma anche generali. Perdere un Compagno di Livello 2 per assorbire 2 danni è spesso meglio di 2 punti Corruzione, soprattutto se la Corruzione è già alta. Gli Hobbit assorbono gli ultimi danni a Mordor.

[b]Fermati a riposare[/b] quando passi da Lórien o da una Città: la dichiarazione cura un punto e attiva la Nazione. Non dichiararti senza motivo: perdi i passi in più.||[b]Gandalf il Bianco e Aragorn[/b] valgono un dado l'uno, per tutto il resto della partita: passare da quattro a sei dadi cambia tutto. Separa Grampasso quando può arrivare in poche mosse a Minas Tirith, Dol Amroth o Pelargir. Gandalf il Grigio può cadere per la Compagnia: tornerà Bianco appena appare un Servitore.

[b]La politica.[/b] Rohan e Gondor sono i primi bersagli: portali in guerra per primi. Una Nazione attaccata avanza da sola, quindi spendi la Diplomazia dove l'Ombra non è ancora arrivata. Gli Elfi sono già attivi: bastano tre passi.

[b]Le Roccaforti.[/b] Non difendere tutto. Rinforza Minas Tirith, il Fosso di Helm, Lórien e Dol Amroth prima che siano assediate; un Capitano per Roccaforte fa ritirare i dadi mancati. Fuori dalle mura ritirati verso la Roccaforte più vicina.

[b]Quattro punti bastano.[/b] Se l'Ombra lascia sguarnite due Roccaforti (spesso Moria, Dol Guldur, Umbar o Orthanc) una sortita può vincere la partita. Anche solo la minaccia tiene fermi molti Orchi.

[b]Le carte in battaglia.[/b] «Esploratori» salva un'Armata condannata; «Luce del giorno» e «Tenebra degli Ucorni» dimezzano i dadi dell'Ombra."""]},

	{"t": "Strategie: Ombra", "p": [
"""[b]Prima la politica.[/b] Nei primi due turni porta in guerra Isengard, poi Sauron, poi i Sudroni. Appena Isengard è in guerra metti in gioco [b]Saruman[/b]: è il dado in più che arriva prima. Il [b]Re Stregone[/b] dà un altro dado ma attiva tutte le Nazioni nemiche: aspetta che Gondor e Rohan siano già attive o che serva davvero in battaglia.

[b]Scegli due fronti[/b] e portali fino in fondo. Dieci punti si fanno in molti modi:
[b]il Sud:[/b] Pelargir, Minas Tirith, Dol Amroth (5 punti);
[b]Rohan:[/b] Edoras e il Fosso di Helm (3 punti);
[b]il Nord-est:[/b] Dale, Erebor e Reame Boscoso (5 punti);
[b]gli Elfi:[/b] Lórien e Gran Burrone (4 punti).
Isengard contro Rohan e Sauron contro Gondor o Dale è l'apertura più solida.

[b]Colpisci presto.[/b] Le Nazioni passive e poco difese costano pochissimo nei primi turni. Ogni turno perso è un Capitano o una Scelta in più dietro le mura.

[b]Gli assedi vogliono Scelte e Comando.[/b] Un'Armata di otto Regolari senza Nazgûl può restare turni interi davanti a una Roccaforte. Con due Scelte e due o tre Nazgûl cade in uno o due assalti.||[b]Quanti dadi nella Caccia?[/b] All'inizio uno o due bastano: gli Occhi fanno il resto. Di più se la Compagnia corre, o quando entra a Mordor: lì ogni Occhio pescato fa tanto danno quanti sono i dadi nel riquadro.

[b]Un Nazgûl sui Portatori[/b] vale un ritiro in ogni tiro di Caccia. Se la Compagnia è rivelata vicino a una tua Roccaforte o a un'Armata, i ritiri diventano due o tre.

[b]Le tessere speciali[/b] giocate prima che la Compagnia entri a Mordor valgono moltissimo: hanno l'icona Stop, e ogni passo perso è un turno in più di guerra.

[b]Le due minacce insieme.[/b] Con la Corruzione a 7 o 8 i Popoli Liberi rallentano, curano, sacrificano Compagni: intanto le tue Armate avanzano. Con 7 o 8 Punti Vittoria sono costretti a correre: la Caccia diventa mortale.

[b]Non lasciare case vuote.[/b] Bastano due Roccaforti dell'Ombra perse per consegnare la vittoria. Tieni almeno un'unità dove un'Armata nemica può arrivare in due mosse.

[b]Le perdite non contano[/b], il tempo sì: le tue unità tornano fra i rinforzi. Se puoi scambiare cinque Orchi con due Scelte di Gondor, fallo."""]},

	{"t": "Comandi e online", "p": [
"""[b]La mappa in 2D[/b]
Trascina per spostarla, rotellina per ingrandire. Su iPad: un dito sposta, due dita ingrandiscono e spostano.

[b]Il tavolo in 3D[/b]
Trascina per spostarlo, tasto destro per ruotare e inclinare, rotellina per avvicinarti. Su iPad: un dito sposta; due dita pizzicano per avvicinare, girano per ruotare, e se scorrono insieme in su o in giù inclinano il tavolo.
«Vista 3D» e «Vista 2D» si cambiano in ogni momento; «Tutta la mappa» rimette l'inquadratura di partenza.

[b]Giocare[/b]
Nel pannello a destra ci sono tutte le azioni possibili; il simbolo accanto è il dado che verrà usato. Se clicchi un dado vedi solo le sue azioni.
Clicca una tua Armata sulla mappa per muoverla o attaccare subito da lì.
Le regioni che puoi scegliere sono illuminate.
Le carte illuminate si giocano con un clic.
Passa il mouse (o tocca) una regione per leggere chi c'è, di chi è e quanto dista dalla Compagnia.||[b]Salvataggi[/b]
La partita si salva da sola su questo dispositivo a ogni decisione: dal menu iniziale premi «Continua».
Da «Menu», durante la partita, puoi salvarla anche online: ricevi un [b]codice di sei lettere[/b] con cui riprenderla su un altro dispositivo («Riprendi con un codice»). Da quel momento il salvataggio online si aggiorna da solo.

[b]Giocare online[/b]
Da «Gioca online» uno dei due crea la stanza, sceglie la sua parte e dà il codice di quattro lettere all'altro. Se chiudi la pagina puoi rientrare con lo stesso codice. Se un giocatore sparisce per più di un minuto, il computer gioca al posto suo finché non torna.

[b]Due persone sullo stesso schermo[/b]
Nel menu metti «Persona» da entrambe le parti: il gioco avvisa quando passare il dispositivo e nasconde le carte.

[b]Contro il computer[/b]
Il computer non bara: non guarda la tua mano, né le carte e le tessere coperte. «Facile» sceglie con meno precisione, «Esperto» gioca al meglio. Il pulsante [b]Consiglio[/b] ti dice che cosa farebbe lui al posto tuo.

[b]Il replay[/b]
A fine partita «Rivedi la partita» ripercorre tutta la guerra di seguito, senza fermarsi."""]},
	{"t": "Personaggi", "carte": ["personaggi"]},
	{"t": "Carte dei Popoli Liberi", "carte": ["pl_p", "pl_s"]},
	{"t": "Carte dell'Ombra", "carte": ["om_p", "om_s"]},
	]


## Le carte di un gruppo, a pagine di dodici.
static func pagine_carte(gruppi: Array) -> Array:
	var cc := []
	for g in gruppi:
		if g == "personaggi":
			for x in Dati._carte["personaggi"]:
				if x["set"] == "base":
					cc.append(x["id"])
		elif g.begins_with("set:"):
			for x in Dati._carte["personaggi"] + Dati.carte():
				if x["set"] == g.substr(4):
					cc.append(x["id"])
		else:
			for x in Dati.carte():
				if x["mazzo"] == g and x["set"] == "base":
					cc.append(x["id"])
	var out := []
	for i in range(0, cc.size(), 12):
		out.append(cc.slice(i, i + 12))
	return out
