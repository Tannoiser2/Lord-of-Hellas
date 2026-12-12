extends SceneTree
## Prova della variante «caccia a Crono» e dell'addestramento di Chirone: godot --headless -s tests/prova_crono.gd

func _init() -> void:
	var m := Motore.new()
	m.finti = true
	root.add_child(m)
	var ia := IA.new()
	ia.motore = m
	m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
	m.registro.connect(func(t, tipo): print("  ", t))
	var gs := []
	for i in 4:
		gs.append({"nome": "IA %d" % (i + 1), "tipo": "ia"})
	m.prepara(gs, {"seme": 5, "regole": {"reworked": true, "kronos": true, "chirone": true}})
	# eroi e posizioni a mano
	var eroi := ["achille", "eracle", "elena", "perseo"]
	for g in 4:
		m.G[g]["eroe"] = eroi[g]
		m.G[g]["colore"] = Dati.ESERCITI[g]
		m.G[g]["pos"] = "tessaglia"
		m.G[g]["attr"] = {"comando": 3, "forza": 5, "velocita": 3}
	m.T = {"g": 0, "opliti": false, "eroe": false, "preghiera": false, "art": "", "speciali": 1, "fatte": 0, "ben_usate": {}, "lim": 0}
	m.metti_opliti("tessaglia", 1, 3)
	m.G[0]["trofei"] = ["ciclope", "idra"]
	await m._crono_dopo_trofeo(0)
	print("PROVA: Crono in ", m.MO["kronos"]["reg"], " catene ", m.X["kr_catene"])
	m.G[0]["pos"] = m.MO["kronos"]["reg"]
	m.G[1]["pos"] = m.MO["kronos"]["reg"]
	m.G[1]["trofei"] = ["chimera", "sfinge"]
	for i in 30:
		if m.fine:
			break
		await m.caccia(i % 2, "kronos")
		print("PROVA: dopo la caccia %d catene rimaste %d, ferite %s" % [i, m.X["kr_catene"].size(), m.X["kr_ferite"]])
		for g in 2:
			m.G[g]["inf"] = {"comando": false, "forza": false, "velocita": false}
			m.G[g]["pos"] = m.MO["kronos"]["reg"] if m.MO["kronos"]["reg"] != "" else "tessaglia"
	await m.attiva_mostro(2, "kronos")
	for id in m.G[0].get("kr_carte", []).duplicate() + m.G[1].get("kr_carte", []).duplicate():
		var g := 0 if m.G[0].get("kr_carte", []).has(id) else 1
		await m.usa_catena(g, id)
	print("PROVA: fine=%s vincitore=%d" % [m.fine, m.vincitore])
	# Chirone e addestramento
	m.MO["chirone"] = {"reg": "", "ferite": [["mazza", "", -1]], "evol": [], "ucciso": false}
	m.X["ch_mazzo"] = ["ch_impeto", "ch_calderone"]
	m.slot_imprese = []
	m.MO["chirone"]["reg"] = "attica"
	m.slot_imprese.append(m.X["ch_mazzo"].pop_back())
	print("PROVA: addestramento in ", m.impresa_in("attica"))
	m.G[2]["pos"] = "attica"
	m.G[2]["mano"] = ["c08", "c09", "c10", "c00"]
	await m.forse_inizia_impresa(2)
	print("PROVA: impresa ", m.G[2]["impresa"], " mano ", m.G[2]["mano"])
	if not m.G[2]["impresa"].is_empty() and not m.G[2]["impresa"].get("id", "").is_empty():
		m.turno_di = 2
		while not m.G[2]["impresa"].is_empty():
			await m.avanza_impresa(2)
	print("PROVA: addestramento preso ", m.G[2].get("addestr", []), " slot ", m.slot_imprese, " mano ", m.G[2]["mano"])
	quit()
