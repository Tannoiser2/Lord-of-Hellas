extends SceneTree
## Le 5 fasi di un monumento: xvfb-run godot -s tests/vetrina_mon.gd -- file.png dio angolo
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var w := Node3D.new()
	root.add_child(w)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.4, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.84, 0.9)
	e.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = e
	w.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 40, 0)
	l.light_energy = 0.6
	w.add_child(l)
	for i in 5:
		var n: Node3D = Miniatura.monumento(a[1], i + 1, 2.0, Color(Dati.MONUMENTI[a[1]]["colore"]) if Dati.MONUMENTI.has(a[1]) else Color(0.8, 0.2, 0.15))
		n.position = Vector3((i - 2) * 1.45, 0, 0)
		n.rotation.y = deg_to_rad(float(a[2]))
		w.add_child(n)
	var c := Camera3D.new()
	c.fov = 34
	w.add_child(c)
	c.look_at_from_position(Vector3(0, 3.6, 8.6), Vector3(0, 0.85, 0))
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
