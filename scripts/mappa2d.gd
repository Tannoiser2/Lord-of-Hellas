class_name Mappa2D
extends Control
## Il tabellone visto dall'alto, con le sagome originali di eroi, mostri, opliti e monumenti.
## Mouse: trascina = sposta, rotella = zoom. Tocco (iPad): un dito sposta, due dita pizzicano (zoom) e ruotano.

signal area_cliccata(r: String)

var tex_mappa: Texture2D
var tex := {}
var zoom := 1.0
var centro := Vector2(800, 800)    # punto del tabellone al centro della vista
var angolo := 0.0
var pezzi: Array = []
var pos_viste := {}                # k -> posizione attuale (per le animazioni)
var evid: Array = []
var evid_da := ""
var lampi: Array = []              # [r, tipo, t]
var tocco := ToccoMappa.new()   # gesti con le dita (uguale in tutti i giochi)
var premuto := Vector2.ZERO
var trascinato := false
var t := 0.0
var font: Font
var font_b: Font
var M: Motore

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	tex_mappa = load("res://assets/img/mappa.webp")
	resized.connect(_adatta)
	_adatta()

func _adatta() -> void:
	if size.x <= 0:
		return
	# la parte usata del tabellone (senza Troia e Atlantide) occupa x 30..1110, y 180..1560
	zoom = maxf(minf(size.x / 1110.0, size.y / 1400.0), minf(size.x / 1570.0, size.y / 1000.0))
	centro = _dentro(Vector2(575, 870))

func img(nome: String) -> Texture2D:
	if not tex.has(nome):
		var p := "res://assets/img/%s.webp" % nome
		tex[nome] = load(p) if ResourceLoader.exists(p) else null
	return tex[nome]

var file_tex := "res://assets/img/mappa.webp"

func aggiorna(m: Motore) -> void:
	M = m
	if Dati.file_mappa() != file_tex:
		file_tex = Dati.file_mappa()
		tex_mappa = load(file_tex)
	pezzi = Pezzi.elenco(m)
	queue_redraw()

func evidenzia(regioni: Array, da := "") -> void:
	evid = regioni
	evid_da = da
	queue_redraw()

func lampo(r: String, tipo: String) -> void:
	if not Dati.REGIONI.has(r):
		return
	lampi.append([r, tipo, 0.0])

func centra_su(r: String) -> void:
	if Dati.REGIONI.has(r):
		var dest := _dentro(Dati.pos(r))
		var tw := create_tween()
		tw.tween_property(self, "centro", dest, 0.6).set_trans(Tween.TRANS_SINE)

## il centro più vicino a quello chiesto che non lascia bordi vuoti intorno al tabellone
func _dentro(p: Vector2) -> Vector2:
	if absf(angolo) > 0.05 or zoom <= 0.0:
		return p
	var m := size / 2.0 / zoom
	var x := clampf(p.x, 20.0 + m.x, 1590.0 - m.x) if m.x < 785.0 else 805.0
	var y := clampf(p.y, 30.0 + m.y, 1590.0 - m.y) if m.y < 780.0 else 810.0
	return Vector2(x, y)

# spazio del tabellone <-> schermo
func a_schermo(p: Vector2) -> Vector2:
	return size / 2.0 + (p - centro).rotated(angolo) * zoom * (3200.0 / 1600.0) / 2.0

func da_schermo(s: Vector2) -> Vector2:
	return centro + ((s - size / 2.0) / (zoom * (3200.0 / 1600.0) / 2.0)).rotated(-angolo)

func _process(d: float) -> void:
	t += d
	var mosso := false
	for p in pezzi:
		var k: String = p["k"]
		var dest: Vector2 = p["p"]
		if not pos_viste.has(k):
			pos_viste[k] = dest
		elif pos_viste[k].distance_to(dest) > 0.5:
			pos_viste[k] = pos_viste[k].lerp(dest, minf(1.0, d * 5.0))
			mosso = true
	for l in lampi:
		l[2] += d
	lampi = lampi.filter(func(l): return l[2] < 1.4)
	if mosso or not lampi.is_empty() or not evid.is_empty():
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.08))
	var k := zoom * (3200.0 / 1600.0) / 2.0
	draw_set_transform(a_schermo(Vector2.ZERO), angolo, Vector2(k, k) * 0.5)
	draw_texture(tex_mappa, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var s := zoom      # pixel di schermo per unità del tabellone 1600
	# regioni selezionabili
	for r in evid:
		var c := a_schermo(Dati.pos(r))
		var a := 0.5 + 0.35 * sin(t * 5.0)
		draw_circle(c, 46 * s, Color(1.0, 0.85, 0.35, 0.18 * a))
		draw_arc(c, 46 * s, 0, TAU, 48, Color(1.0, 0.85, 0.35, 0.6 + 0.4 * a), maxf(2.0, 4.0 * s), true)
	if evid_da != "" and Dati.REGIONI.has(evid_da):
		draw_arc(a_schermo(Dati.pos(evid_da)), 40 * s, 0, TAU, 40, Color(0.3, 0.9, 1.0, 0.9), maxf(2.0, 3.0 * s), true)
	for l in lampi:
		if not Dati.REGIONI.has(l[0]):
			continue
		var c := a_schermo(Dati.pos(l[0]))
		var f: float = l[2] / 1.4
		var col: Color = {"battaglia": Color(1, 0.3, 0.2), "morte": Color(0.9, 0.1, 0.1), "mostro": Color(0.9, 0.3, 1.0),
			"tempio": Color(1, 0.95, 0.6), "gloria": Color(1, 0.8, 0.2), "controllo": Color(0.5, 1, 0.9), "recluta": Color(0.6, 1, 0.6)}.get(l[1], Color.WHITE)
		col.a = 0.8 * (1.0 - f)
		draw_arc(c, (20 + 70 * f) * s, 0, TAU, 40, col, 5.0 * s + 2, true)
	# pezzi (dal basso verso l'alto per sovrapporsi bene)
	var ord := pezzi.duplicate()
	ord.sort_custom(func(a, b): return a["p"].y < b["p"].y)
	for p in ord:
		_pezzo(p, s)

func _pezzo(p: Dictionary, s: float) -> void:
	var c := a_schermo(pos_viste.get(p["k"], p["p"]))
	match p["tipo"]:
		"ctrl":
			draw_circle(c + Vector2(2, 3) * s, 15 * s, Color(0, 0, 0, 0.5))
			draw_circle(c, 15 * s, p["col"].darkened(0.25))
			draw_circle(c, 11 * s, p["col"])
			draw_arc(c, 15 * s, 0, TAU, 32, Color(1, 1, 1, 0.8), 2.0 * s, true)
			draw_arc(c, 7 * s, 0, TAU, 24, Color(1, 1, 1, 0.5), 1.5 * s, true)
		"opl":
			var tx := img(p["img"])
			var h := 46.0 * s
			if tx:
				var w := h * tx.get_width() / tx.get_height()
				draw_texture_rect(tx, Rect2(c - Vector2(w / 2, h), Vector2(w, h)), false)
			_badge(c + Vector2(10, -6) * s, str(p["n"]), p["col"], s)
			if int(p["fort"]) > 0:
				draw_rect(Rect2(c + Vector2(-14, 2) * s, Vector2(28, 7) * s), Color(0.95, 0.85, 0.5))
				draw_rect(Rect2(c + Vector2(-14, 2) * s, Vector2(28, 7) * s), Color(0.2, 0.15, 0.05), false, 1.5)
		"porta":
			# Porta degli Inferi: anello viola (sigillata: con il Guerriero di Ade, una croce)
			draw_circle(c, 16 * s, Color(0.12, 0.02, 0.18, 0.9))
			draw_arc(c, 16 * s, 0, TAU, 32, Color(0.75, 0.35, 1.0), 3.0 * s, true)
			draw_arc(c, 9 * s, 0, TAU, 24, Color(0.55, 0.2, 0.85), 2.0 * s, true)
			if p["sigillo"]:
				draw_line(c + Vector2(-10, -10) * s, c + Vector2(10, 10) * s, Color(0.9, 0.85, 0.8), 3.0 * s, true)
				draw_line(c + Vector2(10, -10) * s, c + Vector2(-10, 10) * s, Color(0.9, 0.85, 0.8), 3.0 * s, true)
			var j := 0
			for x in p["op"]:
				_badge(c + Vector2(14 + j * 18, -12) * s, str(x[1]), x[0], s)
				j += 1
		"musa":
			var txm := img(p["img"])
			var hm := 52.0 * s
			draw_circle(c, 11 * s, Color(0, 0, 0, 0.45))
			draw_arc(c, 11 * s, 0, TAU, 28, p["col"], 3.0 * s, true)
			if txm:
				var wm := hm * txm.get_width() / txm.get_height()
				draw_texture_rect(txm, Rect2(c - Vector2(wm / 2, hm), Vector2(wm, hm)), false)
		"oricalco":
			# segnalino di oricalco: esagono di metallo rosso-dorato
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2.from_angle(i * TAU / 6.0 + PI / 6.0) * 13 * s)
			draw_colored_polygon(pts, Color(0.85, 0.42, 0.18))
			pts.append(pts[0])
			draw_polyline(pts, Color(1, 0.85, 0.5), 2.0 * s, true)
		"porto":
			# porto: un'ancora di bronzo su un disco scuro
			var col := Color(0.86, 0.68, 0.32)
			draw_circle(c, 17 * s, Color(0.05, 0.08, 0.12, 0.85))
			draw_arc(c, 17 * s, 0, TAU, 32, Color(0.35, 0.65, 0.85), 2.5 * s, true)
			draw_line(c + Vector2(0, -10) * s, c + Vector2(0, 10) * s, col, 3.0 * s, true)
			draw_line(c + Vector2(-6, -5) * s, c + Vector2(6, -5) * s, col, 2.5 * s, true)
			draw_arc(c + Vector2(0, -12) * s, 3 * s, 0, TAU, 16, col, 2.0 * s, true)
			draw_arc(c + Vector2(0, 2) * s, 9 * s, 0.25, PI - 0.25, 16, col, 3.0 * s, true)
		"tempio", "delfi":
			# tempio costruito: base scura con il colore di chi controlla la regione, ben visibile sulla mappa
			draw_circle(c + Vector2(0, -12) * s, 30 * s, Color(0.06, 0.06, 0.08, 0.82))
			draw_arc(c + Vector2(0, -12) * s, 30 * s, 0, TAU, 40, p.get("col", Color.WHITE), 4.0 * s, true)
			_tempio(c + Vector2(0, 6) * s, s * 1.45, p["tipo"] == "delfi")
		"eroe":
			var tx := img(p["img"])
			var h := 70.0 * s
			draw_circle(c, 14 * s, Color(0, 0, 0, 0.45))
			draw_arc(c, 14 * s, 0, TAU, 32, p["col"], 4.0 * s, true)
			if tx:
				var w := h * tx.get_width() / tx.get_height()
				draw_texture_rect(tx, Rect2(c - Vector2(w / 2, h), Vector2(w, h)), false)
		"mostro":
			var tx := img(p["img"])
			var h := 82.0 * s
			draw_circle(c, 18 * s, Color(0.4, 0, 0.5, 0.45))
			if tx:
				var w := minf(h * tx.get_width() / tx.get_height(), 110 * s)
				var hh := w * tx.get_height() / tx.get_width()
				draw_texture_rect(tx, Rect2(c - Vector2(w / 2, hh), Vector2(w, hh)), false)
			if M and M.MO.has(p["m"]):
				var sc := M.ferite_scoperte(p["m"]).size()
				var tot: int = M.MO[p["m"]]["ferite"].size()
				for i in tot:
					var x := c + Vector2((-tot / 2.0 + i + 0.5) * 9, 8) * s
					draw_rect(Rect2(x - Vector2(3.5, 3.5) * s, Vector2(7, 7) * s), Color(0.85, 0.1, 0.1) if i < tot - sc else Color(0.25, 0.25, 0.25), true)
		"impresa":
			var tx := img(p["img"])
			var r := 19.0 * s
			draw_circle(c, r + 3 * s, Color(0.55, 0.95, 0.45))
			if tx:
				# ritaglio rotondo dell'illustrazione
				var src := Rect2(tx.get_width() * 0.3, tx.get_height() * 0.45, tx.get_width() * 0.4, tx.get_width() * 0.4)
				draw_texture_rect_region(tx, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), src)
			draw_arc(c, r, 0, TAU, 32, Color(0.1, 0.2, 0.1), 2.0 * s, true)
		"monumento":
			# il monumento è una torre di 5 blocchi: quelli costruiti sono accesi nel colore del dio
			var liv: int = p["liv"]
			var colm: Color = Color(Dati.MONUMENTI[p["m"]]["colore"])
			for i in 5:
				var bw := (44.0 - i * 5.0) * s
				var bh := 11.0 * s
				var bc := c + Vector2(0, 30 - i * 12.5) * s
				var r := Rect2(bc - Vector2(bw / 2, bh / 2), Vector2(bw, bh))
				draw_rect(Rect2(r.position + Vector2(2, 2) * s, r.size), Color(0, 0, 0, 0.5))
				draw_rect(r, colm.lightened(0.15) if i < liv else Color(0.2, 0.2, 0.22, 0.75))
				draw_rect(r, Color(1, 0.92, 0.7, 0.9) if i < liv else Color(0.5, 0.5, 0.5, 0.6), false, 1.5 * s)
			_badge(c + Vector2(-34, 34) * s, "%d" % liv, Color(0.15, 0.13, 0.1), s, Color(1, 0.85, 0.4))
			var i := 0
			for col in p["sac"]:
				draw_circle(c + Vector2(-20 + i * 12, 50) * s, 5 * s, col)
				draw_arc(c + Vector2(-20 + i * 12, 50) * s, 5 * s, 0, TAU, 16, Color.WHITE, 1.2, true)
				i += 1

func _badge(c: Vector2, testo: String, col: Color, s: float, tcol := Color.WHITE) -> void:
	var r := 11.0 * s + 2
	draw_circle(c, r, Color(0, 0, 0, 0.6))
	draw_circle(c, r - 1.5, col)
	if font_b:
		var fs := int(maxf(9.0, 15.0 * s + 3))
		var w := font_b.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font_b, c + Vector2(-w / 2, fs * 0.36), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tcol)

func _tempio(c: Vector2, s: float, delfi: bool) -> void:
	var col := Color(0.95, 0.88, 0.7) if not delfi else Color(1.0, 0.85, 0.35)
	var sc := Color(0.25, 0.2, 0.12)
	var w := 30.0 * s
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.62, -w * 0.55), c + Vector2(w * 0.62, -w * 0.55), c + Vector2(0, -w * 0.95)]), col)
	draw_rect(Rect2(c + Vector2(-w * 0.55, -w * 0.55), Vector2(w * 1.1, w * 0.1)), col)
	for i in 4:
		var x := -w * 0.45 + i * w * 0.3
		draw_rect(Rect2(c + Vector2(x - w * 0.05, -w * 0.45), Vector2(w * 0.1, w * 0.4)), col)
	draw_rect(Rect2(c + Vector2(-w * 0.6, -w * 0.05), Vector2(w * 1.2, w * 0.12)), col)
	draw_rect(Rect2(c + Vector2(-w * 0.62, -w * 0.97), Vector2(w * 1.24, w * 1.06)), sc, false, 1.2)

# ------------------------------------------------------------------ input
func _clic(pos: Vector2) -> void:
	var p := da_schermo(pos)
	var r := Dati.regione_in(p, 95.0)
	if r != "":
		area_cliccata.emit(r)

func _limita() -> void:
	zoom = clampf(zoom, minf(size.x / 1600.0, size.y / 1600.0) * 0.8, 4.0)
	centro.x = clampf(centro.x, 0, 1600)
	centro.y = clampf(centro.y, 100, 1600)
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	var g := tocco.evento(e)
	if not g.is_empty():
		if g["clic"]:
			_clic(g["centro"])
		# il punto della mappa sotto le dita resta sotto le dita (zoom e rotazione attorno al centro del gesto)
		var prima := da_schermo(g["centro"] - g["sposta"])
		zoom *= g["zoom"]
		angolo += g["ruota"]
		_limita()
		centro += prima - da_schermo(g["centro"])
		_limita()
		accept_event()
		return
	if e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			var prima := da_schermo(e.position)
			zoom *= 1.1
			centro += prima - da_schermo(e.position)
			_limita()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			var prima := da_schermo(e.position)
			zoom /= 1.1
			centro += prima - da_schermo(e.position)
			_limita()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				premuto = e.position
				trascinato = false
			elif not trascinato:
				_clic(e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if e.position.distance_to(premuto) > 6.0:
				trascinato = true
			centro -= e.relative.rotated(-angolo) / zoom
			_limita()
		elif e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			angolo += e.relative.x * 0.005
			queue_redraw()
	elif e is InputEventMagnifyGesture:
		zoom *= e.factor
		_limita()
	elif e is InputEventPanGesture:
		centro += e.delta.rotated(-angolo) * 8.0 / zoom
		_limita()
