# La Guerra dell'Anello

Versione digitale in italiano di *War of the Ring* (seconda edizione), in Godot 4.7: https://tannoiser2.github.io/Lord-of-the-RIng/

- Due parti, Popoli Liberi e Ombra: persona o computer, sullo stesso schermo oppure online.
- Espansioni a scelta dal menu: «I Signori della Terra di Mezzo» (`scripts/core/signori.gd`) e «I Guerrieri della Terra di Mezzo» (`scripts/core/guerrieri.gd`). Non c'è la variante facoltativa «Il Consiglio di Gran Burrone».
- Tutte le carte tradotte e ridisegnate sulla grafica originale (`tools/disegna_carte.py`).
- Mappa 2D e tavolo 3D con le miniature, comandi per mouse e tocco.
- Tutorial guidato, regolamento completo, strategie, consigli dell'IA, replay continuo.
- Salvataggio automatico sul dispositivo e online con codice (Firebase, `guerraanello/partite`).

## Com'è fatto

- `scripts/core`: motore delle regole. Una partita è un seme più l'elenco delle scelte: salvataggi, online e replay usano solo quello.
- `scripts/core/ia.gd`: il computer; non legge mai le carte dell'avversario. `stima.gd` simula le battaglie.
- `scripts/ui`: interfaccia. `scripts/net`: stanze e salvataggi online.
- `tests`: partite a caso (`casuale.gd`), IA contro IA (`sim.gd`), partite dall'interfaccia (`umano.gd`), online su un finto Firebase (`online_play.gd`, `firebase_mock.py`).

## Pubblicare

Actions, «Pubblica», Run workflow; oppure un commit su `main` con `[pubblica]` nel messaggio.

Il gioco da tavolo è di Roberto Di Meglio, Marco Maggi e Francesco Nepitello (Ares Games). I materiali originali appartengono ai rispettivi titolari.
