extends SceneTree
## Vetrina delle miniature: xvfb-run godot -s tests/vetrina.gd -- file.png angolo
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ang := deg_to_rad(float(a[1]))
	root.size = Vector2i(1600, 1000)
	var m = load("res://scripts/mappa3d.gd").new()
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.4, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.84, 0.9)
	e.ambient_light_energy = 0.62
	we.environment = e
	w.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-55, 35, 0)
	l.light_energy = 0.6
	w.add_child(l)
	var nomi := []
	for d in ["eroi", "mostri"]:
		for f in DirAccess.get_files_at("res://assets/img/" + d):
			if f.ends_with(".webp") and not f.contains("plancia"):
				nomi.append(d + "/" + f.get_basename())
	if a.size() > 2:      # solo gli opliti dei sei eserciti e Tifone
		nomi = ["pedine/oplita_rosso", "pedine/oplita_blu", "pedine/oplita_verde", "pedine/oplita_giallo", "pedine/oplita_viola", "pedine/oplita_marrone", "mostri/tifone"]
	else:
		nomi.append_array(["pedine/oplita_rosso", "pedine/musa"])
	var t0 := Time.get_ticks_msec()
	for i in nomi.size():
		var n: Node3D = m._sagoma(nomi[i], 0.9, {"oplita_blu": Color(0.2, 0.35, 0.65), "oplita_verde": Color(0.2, 0.5, 0.25), "oplita_giallo": Color(0.6, 0.48, 0.15), "oplita_viola": Color(0.45, 0.25, 0.6), "oplita_marrone": Color(0.5, 0.3, 0.2)}.get(nomi[i].get_file(), Color(0.5, 0.2, 0.2)))
		n.position = Vector3((i % 7 - 3) * 1.15, 0, (i / 7 - 1.5) * 1.3)
		n.rotation.y = ang
		w.add_child(n)
	var j := 0
	for d in ["zeus_3", "atena_5", "ermes_5", "apollo_5", "ade_5", "poseidone_5", "efesto_4", "atlante_5"]:
		var n: Node3D = load("res://scripts/miniatura.gd").statua("monumenti/" + d, m._tex("monumenti/" + d), 1.3, [Color.RED, Color.DODGER_BLUE, Color.ORANGE][j % 3])
		n.position = Vector3((j - 3.5) * 1.1, 0.02, -3.6)
		n.rotation.y = ang
		w.add_child(n)
		j += 1
	for x in ["rosso", "blu", "verde", "giallo", "viola", "marrone"]:
		var n: Node3D = m._sagoma("pedine/oplita_" + x, 0.7, Color.DODGER_BLUE)
		n.position = Vector3(1.8 + (j - 8) * 0.45, 0, 1.95)
		w.add_child(n)
		j += 1
	print("ms per tutte: ", Time.get_ticks_msec() - t0)
	var c := Camera3D.new()
	c.position = Vector3(0, 5.2, 6.4)
	c.fov = 50
	w.add_child(c)
	c.look_at_from_position(c.position, Vector3(0, 0.1, 0.2))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
