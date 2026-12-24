extends SceneTree
## Un'IA esperta contro le altre a priorità, a turno in ogni posto: quante ne vince?
## godot --headless -s tests/sfida_ia.gd -- [partite] [giocatori] [simulazioni] [seme]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ng := int(a[1])
	var vinte := 0
	var tot := 0
	var come := {}
	var ms := 0
	var turni := 0
	for p in int(a[0]):
		var forte := p % ng
		var m := Motore.new()
		m.finti = true
		root.add_child(m)
		var ia := IA.new()
		ia.motore = m
		ia.livelli = {forte: int(a[2])}
		m.domanda.connect(func(g, d): ia.rispondi_dopo(g, d))
		var c := [0]
		m.inizio_turno.connect(func(g): c[0] += 1 if g == forte else 0)
		var gs := []
		for i in ng:
			gs.append({"nome": "IA", "tipo": "ia"})
		var reg := {"reworked": OS.get_environment("RW") == "1"}
		if OS.get_environment("REGOLE") != "":
			reg.merge(JSON.parse_string(OS.get_environment("REGOLE")), true)
		var t := Time.get_ticks_msec()
		m.partita(gs, {"seme": int(a[3]) + p, "regole": reg})
		while not m.fine and m.giro <= 60:
			await process_frame
		ms += Time.get_ticks_msec() - t
		turni += c[0]
		tot += 1
		if m.vincitore == forte:
			vinte += 1
			come[m.vittoria] = come.get(m.vittoria, 0) + 1
		m.queue_free()
	print("ESPERTA %d/%d = %d%% (caso %d%%)  %s  ms per turno %d" % [vinte, tot, 100 * vinte / tot, 100 / ng, come, ms / maxi(1, turni)])
	quit()
