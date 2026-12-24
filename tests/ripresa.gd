extends SceneTree
## Salva (JSON) e riprende ogni partita a ogni inizio turno dal giro 2 in poi, poi la finisce: godot --headless -s tests/ripresa.gd -- partite giocatori   (REGOLE)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var esiti := {}
	for p in int(a[0]):
		var reg := {"reworked": true}
		if OS.get_environment("REGOLE") != "":
			reg.merge(JSON.parse_string(OS.get_environment("REGOLE")), true)
		var st := ""
		var volte := 0
		while volte < 12:
			var m := Motore.new()
			m.finti = true
			root.add_child(m)
			var ia := IA.new()
			ia.motore = m
			m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
			var box := ["", 0]
			m.inizio_turno.connect(func(_g):
				box[1] += 1
				if box[1] == 5 and volte < 11:
					box[0] = JSON.stringify(m.foto()))
			if st == "":
				var gs := []
				for i in int(a[1]):
					gs.append({"nome": "IA", "tipo": "ia"})
				m.partita(gs, {"seme": 500 + p, "regole": reg})
			else:
				m.riprendi(JSON.parse_string(st))
			while not m.fine and m.giro <= 60 and box[0] == "":
				await process_frame
			var fine := m.fine
			var v := m.vittoria
			m.queue_free()
			await process_frame
			st = box[0]
			volte += 1
			if fine:
				esiti[v] = esiti.get(v, 0) + 1
				break
	print("RIPRESE: ", esiti)
	quit()
