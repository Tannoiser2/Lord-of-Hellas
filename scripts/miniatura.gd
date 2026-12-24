class_name Miniatura
extends RefCounted
## Le miniature del tabellone 3D.
## 1) se esiste assets/modelli/mini/<nome>.glb (modello scolpito) si usa quello;
## 2) altrimenti la statuina si ricava dall'immagine: la sagoma viene «gonfiata» in un volume con davanti, dietro e fianchi veri.

const RIGHE := 72           # finezza della griglia
static var mesh := {}
static var scene := {}
static var mat := {}
static var basi := {}       # raggio della base di ogni modello scolpito

static func scolpita(nome: String) -> PackedScene:
	var f := "res://assets/modelli/mini/%s.glb" % nome
	if not scene.has(nome):
		scene[nome] = load(f) if ResourceLoader.exists(f) else null
	return scene[nome]

## volume alto 1, centrato in x, con i piedi a y = 0
static func gonfia(nome: String, tx: Texture2D) -> ArrayMesh:
	if mesh.has(nome):
		return mesh[nome]
	var im := tx.get_image()
	if im == null:
		return null
	im = im.duplicate()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	# il materiale: stessa immagine, ma col colore steso anche oltre il bordo (niente puntini neri sui fianchi)
	var piena := im.duplicate()
	piena.fix_alpha_edges()
	piena.generate_mipmaps()
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ImageTexture.create_from_image(piena)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.12
	sm.albedo_color = Color(1.25, 1.25, 1.25) if nome.begins_with("pedine/oplita") else Color(0.72, 0.7, 0.68)     # grigio plastica: il bianco pieno brucerebbe con la luce del tavolo
	sm.roughness = 0.9
	sm.metallic_specular = 0.1
	mat[nome] = sm
	var prop := float(im.get_width()) / im.get_height()
	var ny := 40 if nome.begins_with("pedine/") else RIGHE      # gli opliti sono tanti e piccoli: griglia più larga
	var nx := maxi(8, int(ny * prop))
	im.resize(nx, ny, Image.INTERPOLATE_BILINEAR)
	var W := nx + 3          # una cornice vuota intorno
	var H := ny + 3
	var dist := PackedFloat32Array()
	dist.resize(W * H)
	var lum := PackedFloat32Array()
	lum.resize(W * H)
	for y in ny:
		for x in nx:
			var c := im.get_pixel(x, y)
			var i := (y + 1) * W + x + 1
			dist[i] = 1e6 if c.a > 0.35 else 0.0
			lum[i] = c.get_luminance()
	# chiude i buchi di un puntino e ammorbidisce la luminosità
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			if dist[i] == 0.0 and int(dist[i - 1] > 0.0) + int(dist[i + 1] > 0.0) + int(dist[i - W] > 0.0) + int(dist[i + W] > 0.0) >= 3:
				dist[i] = 1e6
	var lm := lum.duplicate()
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			lum[i] = (lm[i] * 2.0 + lm[i - 1] + lm[i + 1] + lm[i - W] + lm[i + W]) / 6.0
	# la base tonda disegnata in prospettiva si taglia al suo centro: al suo posto c'è il disco vero
	var yc := -1
	var con_base := not nome.begins_with("monumenti/")
	var semi := 0.0
	var largo := 0
	var fondo := 0
	for y in range(int(H * 0.72), H):
		var k := 0
		for x in W:
			if dist[y * W + x] > 0.0:
				k += 1
		if k > 0:
			fondo = y
		if k > largo:
			largo = k
			yc = y
	if con_base and largo > nx * 0.42 and fondo - yc >= 2:
		semi = largo / 2.0
	else:
		yc = -1
	# distanza dal bordo (due passate)
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			if dist[i] > 0.0:
				dist[i] = minf(dist[i], minf(minf(dist[i - 1], dist[i - W]) + 1.0, minf(dist[i - W - 1], dist[i - W + 1]) + 1.414))
	for y in range(H - 2, 0, -1):
		for x in range(W - 2, 0, -1):
			var i := y * W + x
			if dist[i] > 0.0:
				dist[i] = minf(dist[i], minf(minf(dist[i + 1], dist[i + W]) + 1.0, minf(dist[i + W + 1], dist[i + W - 1]) + 1.414))
	# profilo tondo: arti sottili e torso più spesso, senza superare R
	var R := 0.13 * ny
	var z := PackedFloat32Array()
	z.resize(W * H)
	for i in W * H:
		var d := minf(dist[i], R)
		z[i] = sqrt(maxf(0.0, d * (2.0 * R - d))) * 0.62 if d > 0.0 else 0.0
	for giro in 3:
		var z2 := z.duplicate()
		for y in range(1, H - 1):
			for x in range(1, W - 1):
				var i := y * W + x
				if dist[i] > 0.0:
					z2[i] = (z[i] * 2.0 + z[i - 1] + z[i + 1] + z[i - W] + z[i + W]) / 6.0
		z = z2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := {}
	var conta := 0
	var facce := PackedInt32Array()
	var u := 1.0 / ny
	for lato in 2:
		st.set_smooth_group(lato)
		for y in range(H - 1 if yc < 0 else yc):
			for x in range(W - 1):
				var q := [y * W + x, y * W + x + 1, (y + 1) * W + x + 1, (y + 1) * W + x]
				if dist[q[0]] <= 0.0 and dist[q[1]] <= 0.0 and dist[q[2]] <= 0.0 and dist[q[3]] <= 0.0:
					continue
				var v := []
				for i in q:
					var k: int = i * 2 + lato
					if not idx.has(k):
						idx[k] = conta
						conta += 1
						var gx: int = i % W
						var gy: int = i / W
						var pz: float = z[i]
						if pz > 0.0:
							pz += (lum[i] - 0.5) * 0.9 * minf(1.0, dist[i] / 3.0)
						var py := float(ny - gy) + 0.5
						if lato == 1:
							pz = -pz * 0.85
						st.set_uv(Vector2((gx - 0.5) / nx, (gy - 0.5) / ny))
						st.add_vertex(Vector3((gx - 0.5 - nx / 2.0) * u, py * u, pz * u))
					v.append(idx[k])
				var ord := [v[0], v[1], v[2], v[0], v[2], v[3]] if lato == 0 else [v[0], v[2], v[1], v[0], v[3], v[2]]
				facce.append_array(ord)
	for i in facce:
		st.add_index(i)
	st.generate_normals()
	mesh[nome] = st.commit()
	mesh[nome].set_meta("piede", (float(ny - yc) - 0.5) * u if yc > 0 else 0.0)
	mesh[nome].set_meta("raggio", semi * u if yc > 0 else 0.0)
	return mesh[nome]

## la statuina completa: volume (o modello scolpito) e base tonda del colore del padrone
static func crea(nome: String, tx: Texture2D, mat_img: Material, alt: float, base_col: StandardMaterial3D, tinta := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new()
	var raggio := alt * 0.3
	var chi := "oplita" if nome.get_file().begins_with("oplita") else nome.get_file()
	var ps := scolpita(chi)
	if ps:
		if basi.is_empty():
			var x = JSON.parse_string(FileAccess.get_file_as_string("res://assets/modelli/mini/basi.json"))
			basi = x if x is Dictionary else {"-": 0.3}
		# i modelli sono già alti 1 e centrati sulla base; le ombre nelle pieghe sono nei colori dei vertici
		var mo := ps.instantiate() as Node3D
		var ct := tinta if tinta.a > 0.0 else Color(0.62, 0.61, 0.6)
		var kt := "scolpita" + ct.to_html()
		if not mat.has(kt):
			var sm := StandardMaterial3D.new()
			sm.albedo_color = ct
			sm.vertex_color_use_as_albedo = true
			sm.roughness = 0.75
			sm.metallic_specular = 0.25
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat[kt] = sm
		for mi in mo.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat[kt]
		mo.scale = Vector3(alt, alt, alt)
		mo.position.y = 0.03
		raggio = (0.36 if chi == "chimera" else maxf(0.28, float(basi.get(chi, 0.3)))) * alt * 1.1
		n.add_child(mo)
	elif tx:
		var me := gonfia(nome, tx)
		if me:
			var q := MeshInstance3D.new()
			q.mesh = me
			q.set_surface_override_material(0, mat.get(nome, mat_img))
			q.scale = Vector3(alt, alt, alt)
			q.position.y = 0.036 - float(me.get_meta("piede")) * alt
			n.add_child(q)
			raggio = maxf(0.06, alt * tx.get_width() / tx.get_height() * 0.32)
			if float(me.get_meta("raggio")) > 0.0:
				raggio = float(me.get_meta("raggio")) * alt * 0.88
	var b := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = raggio
	cy.bottom_radius = raggio * 1.05
	cy.height = 0.035
	b.mesh = cy
	b.material_override = base_col
	b.position.y = 0.0175
	n.add_child(b)
	return n

## la statua di un dio alla fase di costruzione liv (1-5): volume gonfiato, tinto appena col colore del dio
static func statua(nome: String, tx: Texture2D, alt: float, col: Color) -> Node3D:
	var me := gonfia(nome, tx) if tx else null
	if me == null:
		return null
	var q := MeshInstance3D.new()
	q.mesh = me
	var k := nome + "statua"
	if not mat.has(k):
		var m: StandardMaterial3D = mat[nome].duplicate()
		m.albedo_color = Color(0.78, 0.76, 0.73).lerp(col, 0.35)
		mat[k] = m
	q.set_surface_override_material(0, mat[k])
	q.scale = Vector3(alt, alt, alt)
	return q
