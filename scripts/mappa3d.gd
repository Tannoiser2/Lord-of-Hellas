class_name Mappa3D
extends Control
## Il tabellone in 3D: la mappa stesa sul tavolo, le sagome originali in piedi (ferme, con il loro orientamento:
## non girano verso la camera), templi e Oracolo in 3D dal modulo, segnalini di controllo.
## Mouse: trascina = sposta, tasto destro = ruota/inclina, rotella = zoom. Tocco: un dito sposta, due dita zoom e rotazione.

signal area_cliccata(r: String)

const U := 0.01                     # unità 3D per unità del tabellone 1600
var vp: SubViewport
var cam: Camera3D
var radice: Node3D
var centro := Vector3(-2.2, 0, 0.7)
var dist := 13.0
var yaw := 0.0
var pitch := 0.82
var tocco := ToccoMappa.new()   # gesti con le dita (uguale in tutti i giochi)
var premuto := Vector2.ZERO
var trascinato := false
var nodi := {}                      # k -> Node3D
var mat := {}
var anelli: Array = []
var lampi: Array = []
var t := 0.0
var mesh_tempio: Mesh
var mesh_delfi: Mesh
var mesh_porto: Mesh
var mat_pietra: StandardMaterial3D
var M: Motore

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cont)
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.gui_disable_input = true
	cont.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.9)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	# luce morbida: niente bianchi bruciati
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-58, 25, 0)
	sole.light_energy = 0.45
	sole.light_color = Color(1.0, 0.96, 0.9)
	sole.shadow_enabled = true
	sole.shadow_opacity = 0.45
	vp.add_child(sole)
	var tavolo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 80)
	tavolo.mesh = pl
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.09, 0.1, 0.13)
	mt.roughness = 1.0
	tavolo.material_override = mt
	tavolo.position.y = -0.03
	vp.add_child(tavolo)
	var piano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 16)
	piano.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_texture = load(Dati.file_mappa())
	mat_mappa = mm
	mm.roughness = 1.0
	mm.metallic_specular = 0.1
	mm.albedo_color = Color(0.92, 0.92, 0.92)
	piano.material_override = mm
	vp.add_child(piano)
	radice = Node3D.new()
	vp.add_child(radice)
	mat_pietra = StandardMaterial3D.new()
	mat_pietra.albedo_texture = load("res://assets/modelli/pietra.png")
	mat_pietra.albedo_color = Color(0.9, 0.86, 0.78)
	mat_pietra.roughness = 0.9
	if ResourceLoader.exists("res://assets/modelli/tempio.obj"):
		mesh_tempio = load("res://assets/modelli/tempio.obj")
	if ResourceLoader.exists("res://assets/modelli/delfi.obj"):
		mesh_delfi = load("res://assets/modelli/delfi.obj")
	if ResourceLoader.exists("res://assets/modelli/porto.obj"):
		mesh_porto = load("res://assets/modelli/porto.obj")
	cam = Camera3D.new()
	cam.fov = 40
	vp.add_child(cam)
	_camera()

func px3(p: Vector2) -> Vector3:
	return Vector3((p.x - 800.0) * U, 0, (p.y - 800.0) * U)

func p3px(v: Vector3) -> Vector2:
	return Vector2(v.x / U + 800.0, v.z / U + 800.0)

func _tex(nome: String) -> Texture2D:
	var p := "res://assets/img/%s.webp" % nome
	return load(p) if ResourceLoader.exists(p) else null

func _mat_sagoma(nome: String) -> StandardMaterial3D:
	if not mat.has(nome):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex(nome)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
		m.metallic_specular = 0.15
		mat[nome] = m
	return mat[nome]

func _mat_col(c: Color, trasp := false) -> StandardMaterial3D:
	var k := c.to_html() + ("t" if trasp else "")
	if not mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.6
		if trasp:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat[k] = m
	return mat[k]

## una sagoma in piedi, ferma (guarda verso sud, il lato da cui si gioca), con una base colorata
func _sagoma(img: String, alt: float, base_col: Color, tinta := Color(0, 0, 0, 0)) -> Node3D:
	return Miniatura.crea(img, _tex(img), _mat_sagoma(img), alt, _mat_col(base_col), tinta)

func _etichetta(testo: String, dim: int, col := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = testo
	l.font_size = dim
	l.pixel_size = 0.0022
	l.outline_size = 10
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.no_depth_test = false
	return l

var mat_mappa: StandardMaterial3D
var liv_visti := {}          # dio -> livello già mostrato: solo i pezzi nuovi scendono dall'alto

func aggiorna(m: Motore) -> void:
	M = m
	if mat_mappa and mat_mappa.albedo_texture and mat_mappa.albedo_texture.resource_path != Dati.file_mappa():
		mat_mappa.albedo_texture = load(Dati.file_mappa())
	var visti := {}
	for p in Pezzi.elenco(m):
		var k: String = p["k"]
		var firma := _firma(p)
		visti[k] = true
		if nodi.has(k) and nodi[k].get_meta("firma", "") != firma:
			nodi[k].queue_free()
			nodi.erase(k)
		if not nodi.has(k):
			var n := _crea(p)
			if n == null:
				continue
			n.set_meta("firma", firma)
			n.position = px3(p["p"])
			radice.add_child(n)
			nodi[k] = n
		nodi[k].set_meta("dest", px3(p["p"]))
	for k in nodi.keys():
		if not visti.has(k):
			nodi[k].queue_free()
			nodi.erase(k)

func _firma(p: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [p["tipo"], p.get("n", ""), p.get("fort", ""), p.get("liv", ""), str(p.get("sac", "")) + str(p.get("col", ""))]

func _crea(p: Dictionary) -> Node3D:
	match p["tipo"]:
		"ctrl":
			var n := Node3D.new()
			var b := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.13
			cy.bottom_radius = 0.14
			cy.height = 0.05
			b.mesh = cy
			b.material_override = _mat_col(p["col"])
			b.position.y = 0.025
			n.add_child(b)
			var a := MeshInstance3D.new()
			var cy2 := CylinderMesh.new()
			cy2.top_radius = 0.07
			cy2.bottom_radius = 0.07
			cy2.height = 0.055
			a.mesh = cy2
			a.material_override = _mat_col(Color(0.95, 0.92, 0.85))
			a.position.y = 0.03
			n.add_child(a)
			return n
		"opl":
			var n := _sagoma(p["img"], 0.36, p["col"], p["col"])
			var l := _etichetta(str(p["n"]), 120)
			l.position = Vector3(0.16, 0.4, 0.05)
			n.add_child(l)
			if int(p["fort"]) > 0:
				var f := MeshInstance3D.new()
				var bx := BoxMesh.new()
				bx.size = Vector3(0.28, 0.06, 0.1)
				f.mesh = bx
				f.material_override = _mat_col(Color(0.95, 0.85, 0.5))
				f.position = Vector3(0, 0.03, 0.1)
				n.add_child(f)
			return n
		"porta":
			var np := Node3D.new()
			var anello := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.09
			tor.outer_radius = 0.14
			anello.mesh = tor
			anello.material_override = _mat_col(Color(0.6, 0.25, 0.85) if not p["sigillo"] else Color(0.35, 0.3, 0.35))
			anello.position.y = 0.02
			np.add_child(anello)
			var j := 0
			for x in p["op"]:
				var lb := _etichetta(str(x[1]), 56)
				lb.modulate = x[0]
				lb.position = Vector3(0.15 + j * 0.14, 0.18, 0)
				np.add_child(lb)
				j += 1
			return np
		"musa":
			return _sagoma(p["img"], 0.34, p["col"], Color(0.62, 0.61, 0.6).lerp(p["col"], 0.38))
		"oricalco":
			var oc := MeshInstance3D.new()
			var cyo := CylinderMesh.new()
			cyo.top_radius = 0.1
			cyo.bottom_radius = 0.1
			cyo.height = 0.04
			cyo.radial_segments = 6
			oc.mesh = cyo
			oc.material_override = _mat_col(Color(0.85, 0.42, 0.18))
			oc.position.y = 0.02
			return oc
		"porto":
			if mesh_porto == null:
				return null
			var mp := MeshInstance3D.new()
			mp.mesh = mesh_porto
			mp.material_override = mat_pietra
			var abp := mesh_porto.get_aabb()
			var sp := 0.32 / maxf(0.001, maxf(abp.size.x, abp.size.z))
			mp.scale = Vector3(sp, sp, sp)
			mp.position.y = -abp.position.y * sp
			return mp
		"tempio", "delfi":
			var me: Mesh = mesh_delfi if p["tipo"] == "delfi" and mesh_delfi else mesh_tempio
			if me == null:
				return null
			var mi := MeshInstance3D.new()
			mi.mesh = me
			mi.material_override = mat_pietra
			var ab := me.get_aabb()
			var s := 0.42 / maxf(0.001, ab.size.y)
			mi.scale = Vector3(s, s, s)
			mi.position = Vector3(-ab.get_center().x * s, -ab.position.y * s, -ab.get_center().z * s)
			var n := Node3D.new()
			n.add_child(mi)
			return n
		"eroe":
			return _sagoma(p["img"], 0.7, p["col"], Color(0.62, 0.61, 0.6).lerp(p["col"], 0.38))
		"mostro":
			var n := _sagoma(p["img"], 1.0, Color(0.3, 0.16, 0.36))
			if M and M.MO.has(p["m"]):
				var tot: int = M.MO[p["m"]]["ferite"].size()
				var sc := M.ferite_scoperte(p["m"]).size()
				var l := _etichetta("%d/%d" % [tot - sc, tot], 90, Color(1, 0.75, 0.7))
				l.position = Vector3(0, 0.14, 0.42)
				n.add_child(l)
			return n
		"impresa":
			var n := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.2
			cy.bottom_radius = 0.2
			cy.height = 0.04
			n.mesh = cy
			var m := StandardMaterial3D.new()
			var tx := _tex(p["img"])
			if tx:
				var at := AtlasTexture.new()
				at.atlas = tx
				at.region = Rect2(tx.get_width() * 0.3, tx.get_height() * 0.45, tx.get_width() * 0.4, tx.get_width() * 0.4)
				m.albedo_texture = at
				m.uv1_scale = Vector3(1, 1, 1)
			m.albedo_color = Color(0.85, 1, 0.8)
			n.material_override = m
			n.position.y = 0.02
			var nn := Node3D.new()
			nn.add_child(n)
			return nn
		"monumento":
			# torre di 5 blocchi di pietra: quelli costruiti hanno il colore del dio
			var liv: int = p["liv"]
			var colm := Color(Dati.MONUMENTI[p["m"]]["colore"])
			var n := Node3D.new()
			var alt_m: float = {"poseidone": 1.12, "efesto": 1.2, "atlante": 1.25}.get(p["m"], 1.35)      # le statue larghe un po' più basse
			var scolpito := Miniatura.monumento(p["m"], liv, alt_m, colm)
			var prima: int = liv_visti.get(p["m"], liv)
			liv_visti[p["m"]] = liv
			var fase := "monumenti/%s_%d" % [p["m"], clampi(liv, 1, 5)]
			var stat: Node3D = scolpito if scolpito else Miniatura.statua(fase, _tex(fase), 1.25, colm) if ResourceLoader.exists("res://assets/img/%s.webp" % fase) else null
			var bs := MeshInstance3D.new()
			var bz := BoxMesh.new()
			bz.size = Vector3(0.8, 0.05, 0.36) if stat else Vector3(0.42, 0.05, 0.42)
			bs.mesh = bz
			bs.material_override = _mat_col(colm.darkened(0.15))
			bs.position.y = 0.025
			n.add_child(bs)
			if scolpito:
				bs.visible = false
				n.add_child(stat)
				if liv > prima:
					Miniatura.monta(stat, liv, alt_m)
			elif stat:
				stat.position.y = 0.045
				n.add_child(stat)
			else:
				for i in liv:
					var b := MeshInstance3D.new()
					var bx := BoxMesh.new()
					var lato := 0.42 - i * 0.05
					bx.size = Vector3(lato, 0.11, lato)
					b.mesh = bx
					b.material_override = _mat_col(colm.lightened(0.1))
					b.position.y = 0.105 + i * 0.115
					n.add_child(b)
			var l := _etichetta("Livello %d" % liv, 52, Color(1, 0.88, 0.5))
			l.position = Vector3(0, 0.06, (0.6 if scolpito else 0.32) + (0.0 if p["sac"].is_empty() else 0.36))      # davanti ai sacerdoti
			n.add_child(l)
			var i := 0
			for c in p["sac"]:
				var s := _sagoma("pedine/sacerdote_" + str(p["sac_n"][i]), 0.29, c, c)      # ogni esercito ha il suo
				s.position = Vector3(-0.36 + (i % 5) * 0.18, 0.0, (0.68 if scolpito else 0.42) + (i / 5) * 0.16)
				n.add_child(s)
				i += 1
			return n
	return null

func evidenzia(regioni: Array, da := "") -> void:
	for a in anelli:
		a.queue_free()
	anelli = []
	for r in regioni:
		anelli.append(_anello(r, Color(1, 0.85, 0.35, 0.45), 0.42))
	if da != "" and Dati.REGIONI.has(da):
		anelli.append(_anello(da, Color(0.3, 0.9, 1.0, 0.5), 0.36))

func _anello(r: String, c: Color, raggio: float) -> MeshInstance3D:
	var a := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = raggio
	tm.outer_radius = raggio + 0.06
	a.mesh = tm
	a.material_override = _mat_col(c, true).duplicate()
	a.position = px3(Dati.pos(r)) + Vector3(0, 0.03, 0)
	radice.add_child(a)
	return a

func lampo(r: String, tipo: String) -> void:
	if not Dati.REGIONI.has(r):
		return
	if not Dati.REGIONI.has(r):
		return
	var col: Color = {"battaglia": Color(1, 0.3, 0.2), "morte": Color(0.9, 0.1, 0.1), "mostro": Color(0.9, 0.3, 1.0),
		"tempio": Color(1, 0.95, 0.6), "gloria": Color(1, 0.8, 0.2), "controllo": Color(0.5, 1, 0.9), "recluta": Color(0.6, 1, 0.6)}.get(tipo, Color.WHITE)
	var a := _anello(r, Color(col.r, col.g, col.b, 0.8), 0.15)
	lampi.append([a, 0.0])

func centra_su(r: String) -> void:
	if Dati.REGIONI.has(r):
		var tw := create_tween()
		var c := px3(Dati.pos(r))
		if dist > 7.0:
			c = Vector3(clampf(c.x, -5.0, 5.0), 0, clampf(c.z, -5.0, 3.6))      # non oltre il bordo del tavolo
		tw.tween_property(self, "centro", c, 0.6).set_trans(Tween.TRANS_SINE)

func _process(d: float) -> void:
	t += d
	for k in nodi:
		var n: Node3D = nodi[k]
		var dest: Vector3 = n.get_meta("dest", n.position)
		if n.position.distance_to(dest) > 0.002:
			var p := n.position.lerp(dest, minf(1.0, d * 4.0))
			var resto := p.distance_to(dest)
			p.y = minf(0.25, resto * 0.4)
			n.position = p
		elif n.position.y != 0.0:
			n.position.y = 0.0
	for a in anelli:
		if is_instance_valid(a) and a.material_override:
			a.material_override.albedo_color.a = 0.3 + 0.25 * sin(t * 5.0)
	for l in lampi:
		l[1] += d
		var k: float = l[1] / 1.3
		l[0].scale = Vector3.ONE * (1.0 + k * 5.0)
		l[0].material_override.albedo_color.a = 0.8 * (1.0 - k)
	for l in lampi.filter(func(l): return l[1] >= 1.3):
		l[0].queue_free()
	lampi = lampi.filter(func(l): return l[1] < 1.3)
	_camera()

func _camera() -> void:
	dist = clampf(dist, 2.0, 26.0)
	pitch = clampf(pitch, 0.3, 1.5)
	centro.x = clampf(centro.x, -8.0, 8.0)
	centro.z = clampf(centro.z, -8.0, 8.0)
	cam.position = centro + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.look_at(centro, Vector3.UP)

func _sposta(rel: Vector2) -> void:
	var k := dist * 0.0016
	var destra := Vector3(cos(yaw), 0, -sin(yaw))
	var avanti := Vector3(sin(yaw), 0, cos(yaw))
	centro -= destra * rel.x * k
	centro -= avanti * rel.y * k

func _clic(p: Vector2) -> void:
	var scala := Vector2(vp.size) / size if size.x > 0 else Vector2.ONE
	var q := p * scala
	var o := cam.project_ray_origin(q)
	var dd := cam.project_ray_normal(q)
	if absf(dd.y) < 0.0001:
		return
	var hit := o + dd * (-o.y / dd.y)
	var r := Dati.regione_in(p3px(hit), 95.0)
	if r != "":
		area_cliccata.emit(r)

func _gui_input(e: InputEvent) -> void:
	var g := tocco.evento(e)
	if not g.is_empty():
		if g["clic"]:
			_clic(g["centro"])
		dist /= g["zoom"]
		yaw += g["ruota"]              # la mappa gira come le dita
		pitch += g["inclina"] * 0.004  # due dita che salgono: vista più radente
		_sposta(g["sposta"])
		_camera()
		accept_event()
		return
	if e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist *= 0.92
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist *= 1.08
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				premuto = e.position
				trascinato = false
			elif not trascinato:
				_clic(e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= e.relative.x * 0.006
			pitch += e.relative.y * 0.005
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if e.position.distance_to(premuto) > 6.0:
				trascinato = true
			_sposta(e.relative)
	elif e is InputEventMagnifyGesture:
		dist /= e.factor
	elif e is InputEventPanGesture:
		_sposta(-e.delta * 12.0)
