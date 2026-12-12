extends SceneTree
## Prova dei gesti con le dita sulle mappe 2D e 3D:
## la rotazione segue le dita, due dita inclinano la vista 3D, la mappa non salta quando si staccano le dita.
## godot --headless --path . -s tests/prova_tocco.gd

var errori := 0

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func tocca(n: Control, i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	n._gui_input(e)

func trascina(n: Control, i: int, da: Vector2, a: Vector2) -> void:
	# a piccoli passi, come le dita vere
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		n._gui_input(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo: niente spostamento)
func gira_due(n: Control, c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			n._gui_input(e)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func _initialize() -> void:
	Dati.carica()
	var radice := Control.new()
	radice.size = Vector2(1200, 800)
	root.add_child(radice)
	await process_frame

	# ---------------------------------------------------------------- 2D
	var m2 := Mappa2D.new()
	m2.size = Vector2(1200, 800)
	radice.add_child(m2)
	await process_frame
	m2.zoom = 1.0
	m2.centro = Vector2(800, 800)
	m2.angolo = 0.0
	var c := m2.size / 2.0
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	var punto := m2.da_schermo(a)
	tocca(m2, 0, a, true)
	tocca(m2, 1, b, true)
	var a2 := ruota_intorno(c, a, 20)
	trascina(m2, 0, a, a2)
	var dove := m2.a_schermo(punto)
	controlla(dove.distance_to(a2) < 25.0, "2D: il punto sotto il dito segue la rotazione delle dita (scarto %.1f px)" % dove.distance_to(a2))
	# stacco un dito e trascino l'altro: non deve muoversi nulla
	tocca(m2, 0, a2, false)
	var prima := [m2.centro, m2.zoom, m2.angolo]
	trascina(m2, 1, b, b + Vector2(100, 60))
	controlla(m2.centro.distance_to(prima[0]) < 0.01 and is_equal_approx(m2.zoom, prima[1]) and is_equal_approx(m2.angolo, prima[2]), "2D: staccando un dito la mappa non salta")
	tocca(m2, 1, b + Vector2(100, 60), false)
	# un dito solo sposta, e il punto sotto il dito resta sotto il dito
	var p0 := c + Vector2(40, 30)
	var w0 := m2.da_schermo(p0)
	tocca(m2, 0, p0, true)
	trascina(m2, 0, p0, p0 + Vector2(120, -80))
	tocca(m2, 0, p0 + Vector2(120, -80), false)
	controlla(m2.a_schermo(w0).distance_to(p0 + Vector2(120, -80)) < 3.0, "2D: un dito trascina la mappa")
	# pizzico: le dita si allontanano, lo zoom cresce
	var z0 := m2.zoom
	tocca(m2, 0, c + Vector2(-100, 0), true)
	tocca(m2, 1, c + Vector2(100, 0), true)
	trascina(m2, 0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	tocca(m2, 0, c + Vector2(-160, 0), false)
	tocca(m2, 1, c + Vector2(100, 0), false)
	controlla(m2.zoom > z0 * 1.2, "2D: il pizzico ingrandisce")

	# ---------------------------------------------------------------- 3D
	var m3 := Mappa3D.new()
	m3.size = Vector2(1200, 800)
	radice.add_child(m3)
	await process_frame
	await process_frame
	m3._camera()
	var c3 := m3.size / 2.0
	var terra := m3.centro + Vector3(1.5, 0, 0.5)
	var scala := m3.size / Vector2(m3.vp.size)
	var s0 := m3.cam.unproject_position(terra) * scala
	var a3 := c3 + Vector2(-150, 0)
	var b3 := c3 + Vector2(150, 0)
	tocca(m3, 0, a3, true)
	tocca(m3, 1, b3, true)
	gira_due(m3, c3, a3, b3, 20)
	var s1 := m3.cam.unproject_position(terra) * scala
	var giro := (s0 - c3).angle_to(s1 - c3)
	controlla(giro > 0.05, "3D: la mappa gira nello stesso verso delle dita (%.1f gradi)" % rad_to_deg(giro))
	tocca(m3, 0, ruota_intorno(c3, a3, 20), false)
	var cam_prima := m3.cam.global_transform
	b3 = ruota_intorno(c3, b3, 20)
	trascina(m3, 1, b3, b3 + Vector2(-90, 120))
	await process_frame
	controlla(m3.cam.global_transform.origin.distance_to(cam_prima.origin) < 0.001, "3D: staccando un dito la mappa non salta")
	tocca(m3, 1, b3 + Vector2(-90, 120), false)
	# due dita che salgono insieme: cambia l'inclinazione
	var p_prima := m3.pitch
	tocca(m3, 0, c3 + Vector2(-120, 100), true)
	tocca(m3, 1, c3 + Vector2(120, 100), true)
	trascina(m3, 0, c3 + Vector2(-120, 100), c3 + Vector2(-120, 0))
	trascina(m3, 1, c3 + Vector2(120, 100), c3 + Vector2(120, 0))
	tocca(m3, 0, c3 + Vector2(-120, 0), false)
	tocca(m3, 1, c3 + Vector2(120, 0), false)
	controlla(absf(m3.pitch - p_prima) > 0.1, "3D: due dita che salgono insieme inclinano la vista (pitch %.2f -> %.2f)" % [p_prima, m3.pitch])

	print("PROVA TOCCO: ", "tutto a posto" if errori == 0 else "%d errori" % errori)
	quit(1 if errori > 0 else 0)
