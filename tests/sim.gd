extends SceneTree
## Partite automatiche fra giocatori IA: godot --headless -s tests/sim.gd -- [partite] [giocatori]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var quante := int(args[0]) if args.size() > 0 else 4
	var ng := int(args[1]) if args.size() > 1 else 4
	var esiti := {}
	var giri := []
	for p in quante:
		var m := Motore.new()
		m.finti = true
		root.add_child(m)
		var ia := IA.new()
		ia.motore = m
		m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
		var gs := []
		for i in ng:
			gs.append({"nome": "IA %d" % (i + 1), "tipo": "ia"})
		var rw := OS.get_environment("RW") == "1"
		if args.size() > 2 and (p == 0 or args[2] == "tutto"):
			m.registro.connect(func(t, tipo): print("  ", t))
		var fatto := [false]
		m.finita.connect(func(g, c): fatto[0] = true)
		var reg := {"reworked": rw}
		if OS.get_environment("REGOLE") != "":
			reg.merge(JSON.parse_string(OS.get_environment("REGOLE")), true)
		m.partita(gs, {"seme": int(OS.get_environment("SEME")) + p if OS.get_environment("SEME") != "" else 1000 + p, "regole": reg})
		var passi := 0
		while not m.fine and passi < 200000:
			await process_frame
			passi += 1
			if m.giro > 60:
				break
		var c: String = m.vittoria if m.fine else "nessuna (giro %d)" % m.giro
		esiti[c] = esiti.get(c, 0) + 1
		giri.append(m.giro)
		print("partita %d: %s al giro %d, vince %s" % [p + 1, c, m.giro, m.chi(m.vincitore) if m.fine else "-"])
		m.queue_free()
	print("ESITI: ", esiti, " giri: ", giri)
	quit()
