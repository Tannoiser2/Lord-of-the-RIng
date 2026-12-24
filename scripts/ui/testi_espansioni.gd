class_name TestiEspansioni
## Regolamento delle due espansioni, nello stesso formato di TestiGuida.

static func x(n: String) -> String:
	return "[img=30]res://assets/dadi/%s.webp[/img]" % n


static func p(n: String, k := 58) -> String:
	return TestiGuida.p(n, k)


static func sezioni() -> Array:
	return [
	{"t": "I Signori: regole", "p": [
"""[b]I Signori della Terra di Mezzo[/b] aggiunge i Custodi degli Anelli Elfici, Sméagol, il Balrog, Gothmog, versioni diverse del Re Stregone e della Bocca di Sauron, e tredici carte. Si attiva dal menu iniziale, da sola o insieme a «I Guerrieri».

[b]Preparazione.[/b] La carta «Il Balrog di Moria» è sostituita da «È arrivato un Balrog!»; le altre dodici si aggiungono ai mazzi. Due tessere Sméagol entrano nella Riserva di Caccia. I Popoli Liberi scelgono se usare Gandalf il Grigio normale o il [b]Custode di Narya[/b].

[b]I dadi speciali.[/b] Alcuni personaggi portano un dado proprio, che si tira con gli altri dal turno dopo la loro entrata.
%s%s%s [b]Vilya, Nenya, Narya:[/b] i Custodi (Popoli Liberi).
%s%s [b]Balrog, Gothmog:[/b] i Servitori minori (Ombra).
Se ne tiri più d'uno ne scegli [b]uno solo[/b]; gli altri tornano il turno dopo. Se fra i tuoi è uscito un Occhio devi scegliere quello: va nel riquadro della Caccia, [b]anche quando è dei Popoli Liberi[/b]. Sceglie per primo chi tira più dadi in tutto.||[b]Le facce nuove.[/b]
%s [b]Pesca:[/b] pesca una carta da uno dei tuoi mazzi.
%s [b]Usa il Balrog:[/b] vedi la pagina sul Balrog.
%s [b]Stella:[/b] se scegli una faccia con la stella, all'inizio del turno dopo il dado è tolto dal gioco per sempre quando c'è [b]Gandalf il Bianco[/b] (dadi dei Custodi) o il [b]Re Stregone[/b] (dadi dei Servitori minori).

Un dado speciale vale come gli altri per passare e per gli effetti che chiedono «un dado qualsiasi», ma gli Anelli Elfici non possono cambiarlo. Un dado sparisce anche se il suo personaggio è eliminato; quello di Gothmog anche quando entra in gioco il Capitano Nero.

[b]Gli Anelli hanno un nome.[/b] Vilya, Nenya e Narya si possono usare come sempre, per cambiare un dado, oppure per l'abilità del loro Custode, se è in gioco. In entrambi i casi l'Anello passa all'Ombra. L'abilità non conta nel limite di un Anello per turno. Quando cambi un dado scegli quale Anello spendere: se il suo Custode ti serve, tienilo da parte.""" % [x("vilya_r"), x("nenya_r"), x("narya_r"), x("balrog_b"), x("gothmog_e"), x("nenya_c"), x("balrog_b"), x("vilya_ex")],
"""%s [b]Elrond, Custode di Vilya[/b] (Livello 0, Comando 2)
Con un dado Reclutamento, se Sauron o gli Elfi sono «In guerra», entra a Gran Burrone non conquistata e porta il dado Vilya.
[b]Vilya:[/b] tieni fra quelli disponibili un dado che hai appena usato (non una Volontà dell'Ovest). Premi il pulsante Vilya prima di usarlo.
[b]La casa di Elrond:[/b] in combattimento ogni Scelta degli Elfi con lui conta anche come Capitano.

%s [b]Galadriel, Custode di Nenya[/b] (Livello 0, Comando 2)
Stesse condizioni, a Lórien; porta il dado Nenya.
[b]Nenya:[/b] quando esce una tessera Occhio normale, la annulli e se ne pesca un'altra. L'Occhio è tolto dal gioco.
[b]Valore degli Elfi:[/b] puoi reclutare a Lórien anche se è assediata.

Elrond e Galadriel non si muovono e sono tolti dal gioco se la loro Roccaforte cade. Per le carte Combattimento contano come Compagni di Livello 3.||%s [b]Gandalf, Custode di Narya[/b] (Livello 3, Comando 1)
Se è la Guida all'inizio del turno, e nel turno prima almeno un tuo dado era finito nel riquadro della Caccia, tiri il dado Narya. Nel primo turno basta che sia la Guida.
[b]Narya:[/b] se è in un Insediamento dei Popoli Liberi non conquistato, con l'Anello e un dado qualsiasi attivi quella Nazione e la porti [b]subito «In guerra»[/b].
Può tornare come Gandalf il Bianco, ma non fa pescare carte come il Grigio Pellegrino.

%s [b]Sméagol[/b] (Livello pari al Compagno più forte)
%s Quando esce una tessera Sméagol il danno è 0, la tessera è tolta dal gioco e Sméagol entra nella Compagnia: ne è [b]sempre la Guida[/b]. Conta fra i Compagni per i dadi della Caccia e può essere perduto al posto degli altri.
È scartato se si separa o se la Compagnia si dichiara in una Città o Roccaforte amica. Quando è perduto o scartato entra in gioco la carta dell'Ombra «Lo avremo». Se resta l'unico Compagno diventa Gollum.
Se Gollum è già in gioco, o Sméagol se n'è già andato, la tessera si scarta e se ne pesca un'altra.""" % [p("elrond"), p("galadriel"), p("gandalf"), p("smeagol"), TestiGuida.s("t_smeagol", 44)],
"""%s [b]Il Balrog di Moria[/b] (Comando 3)
Con un dado Reclutamento entra a Moria e porta il dado Balrog. Se Moria è dell'Ombra e non assediata, recluta lì anche un'unità di Sauron. Elfi e Nani avanzano di un passo.
All'inizio è [b]inattivo[/b]: Livello 0, non lascia Moria. Il risultato %s o «È arrivato un Balrog!» lo risveglia: diventa di Livello 2 e può muoversi. Se è già attivo, lo stesso risultato muove o fa attaccare la sua Armata, oppure muove lui solo.
[b]Fuoco e Ombra:[/b] se la Compagnia, dichiarata o rivelata, tocca la sua regione si pesca una tessera (senza Rivela). Un Occhio elimina il Balrog e la Guida; se la Guida è Gollum non succede niente.
[b]Fiamma di Udûn:[/b] +2 alla Forza della sua Armata.
[b]Per fermarlo:[/b] una Volontà dell'Ovest, o un dado Personaggio se Gandalf è nella sua regione. Se è fuori da Moria, è eliminato.

%s [b]Gothmog[/b] (Livello 3, Comando 1)
Entra a Minas Morgul se Sauron è «In guerra» e il Capitano Nero non è in gioco; porta il suo dado. Con un dado Reclutamento recluta una Regolare di Sauron nella sua Armata o ne trasforma una in Scelta.||%s [b]Il Re Stregone, Capo degli Spettri[/b] (Comando 1)
Un dado Azione in più. Può entrare presto: basta che la Compagnia non sia in una regione con una tua Roccaforte. Appare dove si trova la Compagnia.
[b]Lancia di terrore:[/b] se è con la Compagnia, quando l'Ombra gioca una carta Personaggio può pescarne un'altra.
[b]Vede e sa:[/b] se la Compagnia si dichiara lontano dalle Roccaforti amiche, può raggiungerla subito.
Più avanti può diventare il Capitano Nero (o viceversa), con un altro dado Reclutamento e le condizioni di quello. Si può cambiare [b]una volta sola[/b].

%s [b]La Bocca di Sauron, Númenóreano Nero[/b] (Livello 3, Comando 2)
In alternativa al Luogotenente: entra se i Popoli Liberi hanno almeno un Punto Vittoria o se la Compagnia è a Mordor.
[b]Conoscenza malvagia:[/b] prolunga un assalto di un round, una volta per azione, senza ridurre una Scelta.
[b]Grande stregoneria:[/b] una volta per turno un dado Reclutamento muove o fa attaccare la sua Armata.

Il Balrog, Gothmog e il Capo degli Spettri [b]non[/b] permettono l'entrata di Gandalf il Bianco. La Bocca, Gothmog e il Balrog attivo camminano: il loro Livello è il numero di regioni.""" % [p("balrog"), x("balrog_b"), p("gothmog"), p("re_angmar"), p("numenoreano")],
"""[b]Consigli per i Popoli Liberi[/b]
Porta «In guerra» gli Elfi, o aspetta che lo faccia Sauron, e metti subito in gioco [b]Galadriel[/b] o [b]Elrond[/b]: un dado in più ogni turno vale molto più di due rinforzi.
Con due Custodi in gioco tiri due dadi e ne scegli uno, ma raddoppi il rischio dell'Occhio.
Tieni l'Anello [b]Nenya[/b] per Mordor: lì un Occhio fa tanto danno quanti sono i dadi nella Caccia.
Usa [b]Vilya[/b] su un dado Personaggio per muovere la Compagnia una volta in più, o su un Reclutamento quando ti servono due azioni di Diplomazia.
Prima di chiamare [b]Gandalf il Bianco[/b] ricorda che da quel momento le stelle tolgono i dadi dei Custodi.
[b]Sméagol[/b] è uno scudo in più. Con lui come Guida evita di dichiararti nelle Città amiche se non devi togliere molta Corruzione.||[b]Consigli per l'Ombra[/b]
Il [b]Capo degli Spettri[/b] può entrare già nei primi turni: un dado in più da subito. Diventa Capitano Nero solo quando le Nazioni dei Popoli Liberi sono già sveglie.
Il [b]Balrog[/b] accanto a Lórien è un ottimo comandante d'assedio, ma il suo arrivo fa avanzare gli Elfi e i Nani.
Con il Re Stregone in gioco evita le facce con la stella: perderesti il dado.
[b]Gothmog[/b] tiene viva l'Armata di Minas Morgul un'unità alla volta, senza lasciare il fronte.
Quando Sméagol è la Guida, «Non torneremo indietro» trasforma le sue tessere in due punti di Corruzione."""]},

	{"t": "I Guerrieri: regole", "p": [
"""[b]I Guerrieri della Terra di Mezzo[/b] aggiunge sei [b]Fazioni[/b], tre per parte, con 8 pedine ciascuna. Non sono unità: non combattono da sole, non possono essere attaccate, non occupano le regioni e non contano nel limite di 10. Si muovono e agiscono solo con le carte e i dadi Fazione.

[b]Il terzo mazzo.[/b] Ogni giocatore ha un mazzo [b]Fazione[/b] di 20 carte e ne pesca una a turno, in più alle altre due. In mano se ne tengono al massimo [b]quattro[/b], che non contano fra le sei normali. Si giocano con il dado indicato, con un dado Evento o con il dado Fazione. Quando il mazzo finisce si rimescolano gli scarti. Un dado Evento può anche pescare da qui.

[b]Entrare in gioco.[/b] All'inizio nessuna Fazione è in gioco. Quando la sua condizione è vera, un dado Reclutamento (o un Recluta del dado Fazione) la fa entrare con le pedine iniziali. Le carte che dicono «o aggiungilo alla preparazione» si possono giocare prima: le pedine arriveranno insieme alle altre.

[b]Pedine perse.[/b] Quelle dei Popoli Liberi non tornano più; quelle dell'Ombra si possono reclutare di nuovo.||[b]Il dado Fazione.[/b] Dal turno dopo l'entrata della tua prima Fazione tiri un dado in più. Vale solo per le Fazioni; si toglie se non ne hai più nessuna. Conta per passare, ma non si può cambiare con gli Anelli.
%s%s [b]Recluta[/b] pedine di una Fazione, o falla entrare in gioco
%s%s [b]Gioca o pesca[/b] una carta Fazione
%s%s [b]Gioca o recluta[/b]
%s%s [b]Pesca o recluta[/b]
%s [b]A scelta[/b] (solo Ombra)
%s [b]Occhio[/b] (solo Ombra): va nel riquadro della Caccia

[b]Chiamate alla battaglia.[/b] Ogni Fazione ha due carte speciali. In ogni round di una battaglia abbastanza vicina puoi giocarne una [b]al posto[/b] di una carta Combattimento. Non si scartano: alla fine del round tornano a disposizione. Quando sono possibili le trovi fra le scelte.

[b]Carte sostituite.[/b] Escono dai mazzi le tre carte degli Ent, «Arrivano le Aquile!», «Gwaihir», «I Morti di Dunclivo», «I Corsari di Umbar», «La furia dei Dunlandiani» e «La tana di Shelob». Entrano nove carte nuove.""" % [x("fazpl_r"), x("fazom_r"), x("fazpl_gp"), x("fazom_gp"), x("fazpl_pr"), x("fazom_pr"), x("fazpl_gr"), x("fazom_gr"), x("fazom_w"), x("fazom_o")],
"""%s [b]I Morti di Dunclivo[/b]
Quando: Grampasso o Aragorn è a Erech, in una regione adiacente, a Edoras, al Fosso di Helm o nell'Ovestfalda.
Partenza: 2 a Erech. Grampasso e i Compagni che vuoi li raggiungono e formano l'[b]Armata dei Morti[/b], che sta sempre tutta insieme e non è un'Armata dei Popoli Liberi.
Reclutano: 1 nell'Armata dei Morti.
Con «Spettri di paura» ogni regione percorsa costa un Morto; poi ogni attacco a un'Armata adiacente ne costa un altro: tre dadi, colpiscono con 4 o più. Alla fine il nemico deve ritirarsi.
Fine: se i Morti finiscono o se Grampasso se ne va (pulsante «Lascia i Morti»).

%s [b]Le Aquile dei Monti Nebbiosi[/b]
Quando: la Compagnia non è più a Gran Burrone, oppure Gandalf il Bianco è in gioco.
Partenza: 2 al Nido delle Aquile. Reclutano: 1 al Nido.
Volano ovunque. Si chiamano in battaglia entro quattro regioni.||%s [b]Gli Ent di Fangorn[/b]
Quando: Saruman è in gioco e un Compagno o la Compagnia è a Fangorn.
Partenza: 2 a Fangorn, il [b]Bosco degli Ent[/b]. Reclutano: 1 nel Bosco.
Con «La marcia degli Ent» ogni Ent del Bosco può avanzare in una regione vicina a un altro Ent (formano una catena), oppure essere eliminato per attaccare un'Armata vicina: tre dadi, colpiscono con 4 o più. Puoi continuare finché ne hai.
Se gli Ent svuotano Orthanc o vi entrano, [b]Saruman è eliminato[/b].
Fine: se a Fangorn non ci sono più Ent, o non c'è più un Compagno.

%s [b]Barbalbero[/b]
Con Gandalf il Bianco in gioco e un Compagno a Fangorn, entra a Fangorn con un dado Reclutamento. Dà +1 alla Forza quando si combatte a Fangorn, a Orthanc o in Rohan. Dopo la prima marcia degli Ent si muove di due regioni.""" % [p("morti"), p("aquile_f"), p("ent"), p("barbalbero")],
"""%s [b]I Corsari di Umbar[/b]
Quando: Sudroni ed Esterling sono «In guerra».
Partenza: 3 a Umbar. Reclutano: 1 a Umbar. Al massimo 5 per regione.
Navigano solo lungo le coste occidentali, nelle regioni di Gondor (tranne Erech) e a Osgiliath, anche dove ci sono Armate nemiche.
«Navi di gran pescaggio» trasporta le Armate: due unità per ogni Corsaro.
Fine: se i Popoli Liberi conquistano Umbar.

%s [b]I Dunlandiani[/b]
Quando: Saruman è in gioco.
Partenza: 2 in ogni Dunland dell'Ombra. Reclutano: 1 in ogni Dunland, oppure 1 con un'Armata dell'Ombra in Isengard o Rohan. Al massimo 3 per regione.
Da soli si muovono di due regioni.
Fine: se i Popoli Liberi controllano entrambi i Dunland.

%s [b]I Ragni, progenie di Shelob[/b]
Quando: la Compagnia non è più a Gran Burrone.
Partenza e reclutamento: 1 a Dol Guldur e 1 a Minas Morgul.
Da soli si muovono di due regioni, non dove ci sono Armate o Insediamenti dei Popoli Liberi.
Con «Cose malvagie» e «Figli di Ungoliant» colpiscono la Compagnia se sono nella sua regione.
Fine: se non ci sono più Ragni.||[b]Con le Armate dell'Ombra.[/b] Quando un'Armata si muove, avanza o assedia, le Fazioni nella stessa regione possono seguirla: ti viene chiesto quante. Nella ritirata Dunlandiani e Ragni seguono sempre l'Armata, e se è distrutta cadono con lei. I Corsari possono restare e non cadono.

[b]«Ben custoditi».[/b] Finché è sul tavolo, le Fazioni dei Popoli Liberi non entrano nelle regioni con una Roccaforte dell'Ombra, non attaccano le Armate che vi si trovano e non si possono chiamare in battaglia lì.

[b]«La via occidentale».[/b] La carta vale come una regione di mare, unita ai Porti Grigi e alle coste di Gondor. La Compagnia può attraversarla, o dichiararsi lì. Finché è ai Porti Grigi o in mare e ha fatto al massimo un passo, l'Ombra non può pescare tessere Caccia.

[b]Insieme a «I Signori».[/b] Le due espansioni si possono usare insieme: valgono tutte le regole di entrambe, e ogni parte può avere un dado speciale e un dado Fazione nello stesso turno.""" % [p("corsari"), p("dunlandiani"), p("ragni")],
"""[b]Consigli per i Popoli Liberi[/b]
Gli [b]Ent[/b] sono l'arma migliore contro Saruman. Porta un Compagno a Fangorn e aspettalo lì: appena Saruman entra, chiamali. Con tre o quattro Ent e una marcia puoi togliere all'Ombra un dado per tutta la partita.
I [b]Morti[/b] vogliono Grampasso vicino a Erech. Da lì proteggono Pelargir e Dol Amroth, dove Grampasso può anche diventare Aragorn.
Le [b]Aquile[/b] costano poco: «Sollevati e portati lontano» e «Barche veloci» sono passi in più della Compagnia.
Non spendere l'ultimo Ent o l'ultimo Morto se non è decisivo: la Fazione sparisce, e forse anche il dado.
Usa le Chiamate alla battaglia che terminano lo scontro per salvare una Roccaforte assediata.||[b]Consigli per l'Ombra[/b]
I [b]Dunlandiani[/b] entrano con Saruman e rendono più dura ogni battaglia in Rohan: annullano colpi con «Popolo feroce» e attaccano come Regolari con «Morte ai Forgoil!».
I [b]Ragni[/b] vanno tenuti vicino alla strada della Compagnia: una regione di distanza basta per colpirla quando serve.
I [b]Corsari[/b] minacciano Dol Amroth e Pelargir. Carica un'Armata a Umbar prima di giocare «Navi di gran pescaggio».
Gioca «Ben custoditi» se hai una grande Armata a Orthanc e gli Ent si stanno radunando.
Il dado Fazione ha un Occhio su sei: aiuta la Caccia senza costarti un dado."""]},
	{"t": "Carte dei Signori", "carte": ["set:lome"]},
	{"t": "Carte dei Guerrieri", "carte": ["set:wome"]},
	]
