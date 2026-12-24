class_name Stima
## Stima rapida di una battaglia con prove simulate, senza carte. Serve all'IA e ai consigli del tutorial.
## Risponde {vince, resto_a, resto_d}: probabilità che l'attaccante elimini il difensore e unità medie rimaste.

static var _memo := {}


## a, d: [Regolari, Scelte, Comando, bonus Forza]. tipo: campale, assedio, sortita. primo6: Città o Fortificazione.
static func battaglia(a: Array, d: Array, tipo: String, primo6 := false, n := 60) -> Dictionary:
	var k := "%s%s%s%s" % [a, d, tipo, primo6]
	if _memo.has(k):
		return _memo[k]
	var g := RandomNumberGenerator.new()
	g.seed = hash(k)
	var v := 0
	var ra := 0.0
	var rd := 0.0
	for i in n:
		var ha: int = a[0] + 2 * a[1]
		var hd: int = d[0] + 2 * d[1]
		var ea: int = a[1]
		var ed: int = d[1]
		var r := 0
		while ha > 0 and hd > 0 and r < 12:
			r += 1
			var ua := ha - ea
			var ud := hd - ed
			var sa := 6 if tipo == "assedio" or (primo6 and r == 1) else 5
			var ca := _colpi(g, mini(5, ua + a[3]), a[2], sa)
			var cd := _colpi(g, mini(5, ud + d[3]), d[2], 5)
			# si perdono prima i punti delle Regolari oltre la quinta, poi le Scelte
			hd -= ca
			ha -= cd
			ed = clampi(ed, 0, maxi(0, hd))
			ea = clampi(ea, 0, maxi(0, ha))
			if hd > 0 and ed * 2 > hd:
				@warning_ignore("integer_division")
				ed = hd / 2
			if ha > 0 and ea * 2 > ha:
				@warning_ignore("integer_division")
				ea = ha / 2
			if tipo == "assedio" and hd > 0:
				if ea <= 0:
					break
				ea -= 1
				ha -= 1
		if hd <= 0 and ha > 0:
			v += 1
		ra += maxi(0, ha - ea)
		rd += maxi(0, hd - ed)
	var out := {"vince": float(v) / n, "resto_a": ra / n, "resto_d": rd / n}
	if _memo.size() > 6000:
		_memo.clear()
	_memo[k] = out
	return out


static func _colpi(g: RandomNumberGenerator, n: int, com: int, sg: int) -> int:
	var c := 0
	for i in n:
		if g.randi_range(1, 6) >= sg:
			c += 1
	for i in mini(mini(5, com), n - c):
		if g.randi_range(1, 6) >= sg:
			c += 1
	return c
