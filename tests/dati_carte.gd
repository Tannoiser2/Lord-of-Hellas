extends SceneTree
## Quanto valgono benedizioni, artefatti e Muse: le IA le scelgono a caso, si contano le vittorie di chi le ha avute.
## godot --headless -s tests/dati_carte.gd -- partite giocatori seme file   (RW, REGOLE come in sim.gd)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ng := int(a[1])
	var conta := {}
	for p in int(a[0]):
		var m := Motore.new()
		m.finti = true
		root.add_child(m)
		var ia := IA.new()
		ia.motore = m
		ia.caso = {"benedizione": true, "artefatto": true, "musa": true}
		m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
		var gs := []
		for i in ng:
			gs.append({"nome": "IA", "tipo": "ia"})
		var reg := {"reworked": OS.get_environment("RW") == "1"}
		if OS.get_environment("REGOLE") != "":
			reg.merge(JSON.parse_string(OS.get_environment("REGOLE")), true)
		var avute := {}
		var segna := func():
			for h in m.G.size():
				for b in m.G[h]["ben"]:
					avute[str(h) + "|" + (b if b is String else str(b.get("id", "")))] = m.giro
				for x in m.G[h]["art"]:
					avute[str(h) + "|" + x["id"]] = 1
				if not m.G[h].get("musa", {}).is_empty():
					avute[str(h) + "|" + m.G[h]["musa"]["id"]] = 1
		m.inizio_turno.connect(func(_g): segna.call())
		m.partita(gs, {"seme": int(a[2]) + p, "regole": reg})
		while not m.fine and m.giro <= 40:
			await process_frame
		for k in avute:
			var c: String = k.get_slice("|", 1)
			if not conta.has(c):
				conta[c] = [0, 0]
			conta[c][0] += 1
			if m.vincitore == int(k.get_slice("|", 0)):
				conta[c][1] += 1
		m.queue_free()
	var f := FileAccess.open(a[3], FileAccess.WRITE)
	f.store_string(JSON.stringify({"ng": ng, "c": conta}))
	quit()
