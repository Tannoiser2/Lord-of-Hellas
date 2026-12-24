class_name Pezzi
extends RefCounted
## Dove stanno le pedine sul tabellone (spazio 1600x1600): lo usano sia la mappa 2D sia quella 3D.

const BOX_MONUMENTI := {"zeus": Vector2(675, 425), "atena": Vector2(957, 968), "ermes": Vector2(118, 880)}

static func _pos_attivo(mo: String) -> Vector2:
	match str(Dati.MONUMENTI[mo]["regione"]):
		"messenia":
			return Vector2(322, 1500)
		"":
			return Vector2(80, 1540)
	return Dati.pos(Dati.MONUMENTI[mo]["regione"]) + Vector2(80, 52)

## l'elenco dei pezzi da disegnare: {k (chiave unica), tipo, img, p, s (scala), col, n, r}
static func elenco(m: Motore) -> Array:
	var l := []
	if m == null or m.R.is_empty():
		return l
	for r in m.R:
		var a := Dati.pos(r)
		var c := m.ctrl(r)
		if c >= 0:
			l.append({"k": "ctrl_" + r, "tipo": "ctrl", "p": a + Vector2(-34, -30), "col": Dati.COLORI[m.G[c]["colore"]], "r": r})
		var i := 0
		for g in m.n():
			var k := m.op(r, g)
			if k <= 0:
				continue
			l.append({"k": "op_%s_%d" % [r, g], "tipo": "opl", "img": "pedine/oplita_" + m.G[g]["colore"], "p": a + Vector2(6 + i * 30, -4),
				"n": k, "fort": m.fort(r, g), "col": Dati.COLORI[m.G[g]["colore"]], "r": r, "g": g})
			i += 1
		if m.R[r]["tempio"]:
			var delfi: bool = str(Dati.REGIONI[r]["santuario"]) == "delfi"
			var cc := m.ctrl(r)
			var colt: Color = Dati.COLORI[m.G[cc]["colore"]] if cc >= 0 and m.G[cc]["colore"] != "" else Color(0.6, 0.6, 0.6)
			l.append({"k": "tempio_" + r, "tipo": "delfi" if delfi else "tempio", "p": a + Vector2(-62, 18), "r": r, "col": colt})
	for g in m.n():
		var pos: String = m.G[g]["pos"]
		if pos == "" or m.G[g]["eroe"] == "":
			continue
		var j := m.eroi_in(pos).find(g)
		l.append({"k": "eroe_%d" % g, "tipo": "eroe", "img": "eroi/" + m.G[g]["eroe"], "p": Dati.pos(pos) + Vector2(-28 + j * 22, 26),
			"col": Dati.COLORI[m.G[g]["colore"]] if m.G[g]["colore"] != "" else Color.WHITE, "r": pos, "g": g})
	var k := 0
	for mo in m.MO:
		var r: String = m.MO[mo]["reg"]
		if r == "":
			continue
		var rotta: Array = m.MO[mo].get("rotta", [])
		if not rotta.is_empty():
			# Ceto nuota a metà della rotta marittima
			l.append({"k": "mostro_" + mo, "tipo": "mostro", "img": "mostri/" + mo, "p": (Dati.pos(rotta[0]) + Dati.pos(rotta[1])) / 2.0, "r": r, "m": mo})
			continue
		var j := m.mostri_in(r).find(mo)
		l.append({"k": "mostro_" + mo, "tipo": "mostro", "img": "mostri/" + mo, "p": Dati.pos(r) + Vector2(46 + j * 30, -40), "r": r, "m": mo})
	for q in m.slot_imprese:
		var r: String = m.regione_impresa(q)
		l.append({"k": "impresa_" + q, "tipo": "impresa", "img": "carte/" + q, "p": Dati.pos(r) + Vector2(-8, -66), "r": r, "q": q})
	var ip := 0
	for p in m.X.get("porte", []):
		var tot := []
		for h in p["op"]:
			if int(p["op"][h]) > 0:
				tot.append([Dati.COLORI[m.G[int(h)]["colore"]], int(p["op"][h])])
		l.append({"k": "porta_%d" % ip, "tipo": "porta", "p": Dati.pos(p["r"]) + Vector2(-20 + (ip % 2) * 36, 58), "r": p["r"], "sigillo": p["sigillo"], "op": tot})
		ip += 1
	for g in m.n():
		var mu: Dictionary = m.G[g].get("musa", {})
		if not mu.is_empty() and Dati.REGIONI.has(mu["reg"]):
			l.append({"k": "musa_%d" % g, "tipo": "musa", "img": "pedine/musa", "p": Dati.pos(mu["reg"]) + Vector2(30, 52), "r": mu["reg"], "col": Dati.COLORI[m.G[g]["colore"]]})
	for r in m.X.get("ori", []):
		if Dati.REGIONI.has(r):
			l.append({"k": "ori_" + r, "tipo": "oricalco", "p": Dati.pos(r) + Vector2(52, 30), "r": r})
	for r in Dati.PORTI:
		if Dati.REGIONI.has(r):
			l.append({"k": "porto_" + r, "tipo": "porto", "p": Dati.pos(r) + Vector2(-58, 34), "r": r})
	for mo in m.MON:
		l.append({"k": "mon_" + mo, "tipo": "monumento", "img": "monumenti/" + mo, "p": _pos_attivo(mo) if Dati.MONUMENTI[mo].get("attivo", false) else BOX_MONUMENTI.get(mo, BOX_MONUMENTI.get(str(Dati.MONUMENTI[mo].get("sostituisce", "zeus")), Vector2(675, 425))), "liv": int(m.MON[mo]["liv"]),
			"sac": m.MON[mo]["sac"].map(func(x): return Dati.COLORI[m.G[int(x)]["colore"]]),
			"sac_n": m.MON[mo]["sac"].map(func(x): return str(m.G[int(x)]["colore"])), "m": mo})
	return l
