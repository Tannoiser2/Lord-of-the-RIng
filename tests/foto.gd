extends SceneTree
## Schermate: godot … -s tests/foto.gd -- <scena> <file> [opzioni k=v]
var A := {}
func _init():
	var u := OS.get_cmdline_user_args()
	for x in u:
		if "=" in x: A[x.get_slice("=", 0)] = x.get_slice("=", 1)
	process_frame.connect(_via, CONNECT_ONE_SHOT)
func scatto(f: String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("/home/claude/work/" + f + ".jpg", 0.88)
func _via():
	var u := OS.get_cmdline_user_args()
	var mn = load("res://scenes/Main.tscn").instantiate()
	root.add_child(mn)
	for i in 5: await process_frame
	match u[0]:
		"menu": await scatto(u[1])
		"guida":
			mn.guida(int(A.get("s", "0"))); await process_frame; mn.corrente.vai(int(A.get("s", "0")), int(A.get("p", "0")))
			for i in 5: await process_frame
			await scatto(u[1])
		"tutorial":
			mn.corrente._tutorial(); await create_timer(0.8).timeout
			var t = mn.corrente.guida_t
			for k in int(A.get("passi", "0")):
				for i in 4: await process_frame
				var bb = t._box.find_children("*", "Button", true, false); bb[0].pressed.emit()
				for i in 4: await process_frame
			await create_timer(float(A.get("att", "0.6"))).timeout
			await scatto(u[1])
		"gioco":
			# fa giocare l'IA per N decisioni, poi lascia la scelta alla persona
			var c := {"pl": A.get("pl", "persona"), "om": A.get("om", "ia"), "seme": int(A.get("seme", "5")), "ritmo": float(A.get("ritmo", "0")), "vista3d": A.get("3d", "") == "1", "opz": {"lome": A.get("lome", "") == "1", "wome": A.get("wome", "") == "1"}}
			var mm := Motore.new(); mm.prepara(c["seme"], c["opz"])
			mm.controllori = {"pl": Fino.new(int(A.get("n", "0"))), "om": null}; mm.controllori["om"] = mm.controllori["pl"]
			mm.controllori["pl"].fino_ctx = A.get("ctx", ""); mm.controllori["pl"].fino_lato = A.get("lato", "")
			if int(A.get("n", "0")) > 0:
				await mm.gioca()
				c["mosse"] = mm.controllori["pl"].prese
			mn.gioca(c)
			await create_timer(float(A.get("att", "1.5"))).timeout
			if A.has("zoom"):
				mn.corrente.mappa.vai_a(A["zoom"], 1.0); await create_timer(0.6).timeout
			if A.has("fai"): await mn.corrente.call(A["fai"]); await create_timer(0.3).timeout
			await scatto(u[1])
	quit()
class Fino:
	var n := 0; var ia := {"pl": IA.new(), "om": IA.new()}; var prese := []; var fino_ctx := ""; var fino_lato := ""
	func _init(k): n = k
	func decide(m, lato, req):
		if (fino_ctx == "" and prese.size() >= n) or (fino_ctx != "" and prese.size() >= n and req["ctx"] == fino_ctx and (fino_lato == "" or fino_lato == lato)): m.interrotto = true; return 0
		var r = ia[lato].scegli(m, lato, req); prese.append(r); return r
