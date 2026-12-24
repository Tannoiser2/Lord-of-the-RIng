extends SceneTree
## Gesti a due dita sul tavolo 3D e sulla mappa 2D: la mappa segue le dita e non salta quando si staccano.
func _init(): process_frame.connect(_v, CONNECT_ONE_SHOT)
func t(i, p, giu): var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = giu; root.push_input(e, true)
func d(i, p, r): var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = r; root.push_input(e, true)
func due(a0: Vector2, b0: Vector2, a1: Vector2, b1: Vector2, arco := 0.0):
	t(0, a0, true); t(1, b0, true); await process_frame
	var pa := a0; var pb := b0
	for i in range(1, 13):
		var k := i / 12.0; var na := a0.lerp(a1, k); var nb := b0.lerp(b1, k)
		if arco != 0.0:
			var c := (a0 + b0) / 2; na = c + (a0 - c).rotated(arco * k); nb = c + (b0 - c).rotated(arco * k)
		d(0, na, na - pa); d(1, nb, nb - pb); pa = na; pb = nb; await process_frame
	return [pa, pb]
func _v():
	var mn = load("res://scenes/Main.tscn").instantiate(); root.add_child(mn); await process_frame
	mn.gioca({"pl": "persona", "om": "ia", "seme": 3, "ritmo": 0.0, "vista3d": true})
	for i in 40: await process_frame
	var g = mn.corrente; var tv = g.tavolo; var P := Vector2(600, 450)
	var q := func(r): return tv.cam.unproject_position(tv._p3(tv.MAPPA.centro(r)))
	var v0: Vector2 = q.call("minas_tirith") - q.call("edoras"); var y0 = tv.yaw
	var pp = await due(P - Vector2(120, 0), P + Vector2(120, 0), P, P, 0.6)
	var v1: Vector2 = q.call("minas_tirith") - q.call("edoras")
	print("PL rotazione dita +0.60 rad, mappa ", snappedf(v0.angle_to(v1), 0.01), " (stesso segno = segue le dita)")
	var s0 := [tv.yaw, tv.incl, tv.dist, tv.perno.position]
	t(0, pp[0], false); await process_frame; d(1, pp[1] + Vector2(3, 2), Vector2(3, 2)); t(1, pp[1] + Vector2(3, 2), false); await process_frame; await process_frame
	print("PL distacco: ", "fermo" if s0 == [tv.yaw, tv.incl, tv.dist, tv.perno.position] else "SALTA")
	var i0: float = tv.incl; pp = await due(P - Vector2(90, 0), P + Vector2(90, 0), P + Vector2(-90, -100), P + Vector2(90, -100)); print("PL inclina: ", snappedf(tv.incl - i0, 0.01), " giro ", snappedf(tv.yaw - s0[0], 0.01)); t(0, pp[0], false); t(1, pp[1], false)
	var d0: float = tv.dist; pp = await due(P - Vector2(60, 0), P + Vector2(60, 0), P - Vector2(120, 0), P + Vector2(120, 0)); print("PL pizzico: distanza x", snappedf(tv.dist / d0, 0.01)); t(0, pp[0], false); t(1, pp[1], false); await process_frame
	g.cambia_vista(); await process_frame
	var mp = g.mappa2d; var z0: float = mp.zoom; pp = await due(P - Vector2(60, 0), P + Vector2(60, 0), P - Vector2(120, 0), P + Vector2(120, 0)); print("PL 2D pizzico x", snappedf(mp.zoom / z0, 0.01)); var p0 = mp.pos; t(1, pp[1], false); await process_frame; t(0, pp[0], false); await process_frame; print("PL 2D distacco ", "fermo" if p0 == mp.pos else "SALTA"); quit()
