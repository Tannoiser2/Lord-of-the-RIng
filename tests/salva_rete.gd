extends SceneTree
func _init(): process_frame.connect(_v, CONNECT_ONE_SHOT)
func _v():
	var n := Net.new(); root.add_child(n)
	var c := await n.salva_partita("", {"seme": 5, "mosse": [1, 2, 3]}); print("PL codice ", c)
	print("PL riletta ", await n.leggi_partita(c)); print("PL aggiorna ", await n.salva_partita(c, {"seme": 5, "mosse": [1, 2, 3, 4]}), " ", await n.leggi_partita(c)); print("PL inesistente ", await n.leggi_partita("ZZZZZZ")); quit()
