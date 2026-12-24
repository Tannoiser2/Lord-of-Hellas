extends SceneTree
## Raccoglie posizioni da partite fra IA per imparare i pesi: a ogni inizio turno i tratti di tutti i giocatori e chi ha vinto.
## godot --headless -s tests/dati_ia.gd -- [partite] [giocatori] [seme] [file]   (RW=1 REGOLE=json come tests/sim.gd)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ng := int(a[1])
	var f := FileAccess.open(a[3], FileAccess.WRITE)
	var ms := int(OS.get_environment("MS")) if OS.get_environment("MS") != "" else 0
	for p in int(a[0]):
		var m := Motore.new()
		m.finti = true
		root.add_child(m)
		var ia := IA.new()
		ia.motore = m
		ia.simulazioni = ms
		m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
		var righe := []
		m.inizio_turno.connect(func(_g):
			var l := []
			for h in ng:
				l.append(Array(IAValore.tratti(m, h)))
			righe.append(l))
		var gs := []
		for i in ng:
			gs.append({"nome": "IA", "tipo": "ia"})
		var reg := {"reworked": OS.get_environment("RW") == "1"}
		if OS.get_environment("REGOLE") != "":
			reg.merge(JSON.parse_string(OS.get_environment("REGOLE")), true)
		m.partita(gs, {"seme": int(a[2]) + p, "regole": reg})
		while not m.fine and m.giro <= 60:
			await process_frame
		if m.fine and m.vincitore >= 0:
			f.store_line(JSON.stringify({"v": m.vincitore, "t": righe}))
		m.queue_free()
	quit()
