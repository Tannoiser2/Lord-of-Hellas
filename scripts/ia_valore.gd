class_name IAValore
extends RefCounted
## Quanto vale una posizione: probabilità di vittoria di ogni giocatore, calcolata da una serie di «tratti»
## con pesi imparati da migliaia di partite automatiche (tests/dati_ia.gd + tools/impara_ia.py -> assets/dati/ia_pesi.json).

const N := 40
static var pesi := {}

static func carica() -> void:
	if not pesi.is_empty():
		return
	var f := FileAccess.open("res://assets/dati/ia_pesi.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				pesi[k] = PackedFloat32Array(d[k])

static func gruppo(m: Motore) -> String:
	return ("rw" if m.rw() else "base") + ("2" if m.n() == 2 else "4")

## i tratti del giocatore h
static func tratti(m: Motore, h: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(N)
	var g: Dictionary = m.G[h]
	var mie := 0
	var citta := 0
	var templi := 0
	var opl := 0
	var popol := 0
	var fragili := 0
	for r in m.R:
		var o := m.op(r, h)
		opl += o
		if m.ctrl(r) == h:
			mie += 1
			citta += m.citta(r)
			popol += int(Dati.REGIONI[r]["p"])
			if m.R[r]["tempio"]:
				templi += 1
			var nem := 0
			for x in Dati.vicini(r):
				for a in m.altri_in(x, h):
					nem = maxi(nem, m.op(x, a))
			if nem > o + m.fort(r, h):
				fragili += 1
	var d := m.distanze(h)
	var presto := 1.0 - float(posmod(h - m.turno_di, m.n())) / m.n()
	var ds := int(d["signore"])
	var dp := int(d["prediletto"])
	var tr: int = g["trofei"].size()
	v[0] = 1.0 if ds <= 1 else 0.0
	v[1] = 1.0 if ds == 2 else 0.0
	v[2] = 1.0 if ds == 3 else 0.0
	v[3] = 1.0 if ds == 4 else 0.0
	v[4] = presto if ds <= 1 else 0.0
	v[5] = 1.0 if dp <= 1 else 0.0
	v[6] = 1.0 if dp == 2 else 0.0
	v[7] = 1.0 if dp == 3 else 0.0
	v[8] = presto if dp <= 1 else 0.0
	v[9] = 1.0 if tr == 1 else 0.0
	v[10] = 1.0 if tr >= 2 else 0.0
	v[11] = float(g["glorie"].size())
	v[12] = 1.0 if g["glorie"].size() == 3 else 0.0
	if not m.attivazione.is_empty():
		var rm: String = Dati.MONUMENTI[m.attivazione["mon"]]["regione"]
		if m.ctrl(rm) == h:
			v[13] = 1.0 / (1.0 + int(m.attivazione["gettoni"]))
			v[14] = m.op(rm, h) / 5.0
		elif m.op(rm, h) > 0 or Dati.vicini(rm).any(func(x): return m.op(x, h) > 0):
			v[15] = 1.0 / (1.0 + int(m.attivazione["gettoni"]))
	v[16] = mie / 5.0
	v[17] = citta / 5.0
	v[18] = templi / 3.0
	v[19] = opl / 10.0
	v[20] = popol / 10.0
	v[21] = fragili / 3.0
	var mano: Array = g["mano"]
	v[22] = mano.size() / 4.0
	var forza := 0
	for c in mano:
		if Dati.COMBATTIMENTO.has(c):
			forza += int(Dati.COMBATTIMENTO[c]["forza"])
	v[23] = forza / 8.0
	v[24] = int(g["sac"]) / 2.0
	v[25] = int(g["attr"]["comando"]) / 3.0
	v[26] = int(g["attr"]["forza"]) / 3.0
	v[27] = int(g["attr"]["velocita"]) / 3.0
	v[28] = m.infortuni(h) / 2.0
	v[29] = g["art"].size() / 3.0
	v[30] = g["ben"].size() / 2.0
	v[31] = g["usate"].size() / 4.0
	v[32] = presto
	# caccia: la migliore occasione alla portata
	var occ := 0.0
	var ferite := 0
	for mo in m.MO:
		if m.MO[mo]["reg"] == "" or m.MO[mo]["ucciso"]:
			continue
		var tot := 0
		for f in m.MO[mo]["ferite"]:
			if int(f[2]) == h:
				ferite += 1
			if int(f[2]) < 0:
				tot += 1
		if g["pos"] != "" and not g["usate"].has("caccia"):
			var dist := Dati.distanza(g["pos"], m.MO[mo]["reg"])
			var carte: float = m.attr(h, "forza") + mano.size()
			var p := clampf((carte * 0.62 - tot + 1.5) / 3.5, 0.0, 1.0)
			if dist > m.attr(h, "velocita"):
				p *= 0.4
			occ = maxf(occ, p)
	v[33] = occ
	v[34] = occ if tr >= 2 else 0.0
	v[35] = ferite / 3.0
	# usurpazione pronta: Gloria di una Terra dove non controllo tutto
	var usu := 0.0
	if not g["usate"].has("usurpazione"):
		for t in g["glorie"]:
			for r in Dati.TERRE.get(t, {"r": []})["r"]:
				if m.R.has(r) and m.ctrl(r) != h:
					usu = maxf(usu, 0.5 + (0.5 if g["pos"] != "" and Dati.distanza(g["pos"], r) <= m.attr(h, "velocita") else 0.0))
	v[36] = usu
	v[37] = usu if ds <= 2 else 0.0
	v[38] = float(g.get("mele", 0)) / 3.0 + float(g.get("ori", 0)) / 3.0 + float(g.get("pot", []).size()) / 2.0
	v[39] = 1.0 if not g["impresa"].is_empty() else 0.0
	return v

## probabilità di vittoria di g (0..1)
static func valore(m: Motore, g: int) -> float:
	if m.fine:
		return 1.0 if m.vincitore == g else 0.0
	carica()
	var w: PackedFloat32Array = pesi.get(gruppo(m), PackedFloat32Array())
	var mio := 0.0
	var tot := 0.0
	for h in m.n():
		var s := 0.0
		if w.size() == N:
			var t := tratti(m, h)
			for i in N:
				s += t[i] * w[i]
		var e := exp(clampf(s, -20.0, 20.0))
		tot += e
		if h == g:
			mio = e
	return mio / tot
