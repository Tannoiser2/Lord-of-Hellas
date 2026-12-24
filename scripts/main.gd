extends Control
## Lords of Hellas: menu, preparazione, tavolo (mappa 2D/3D, plance, carte), partita online, guida e regolamento.

const NOTTE := Color(0.035, 0.04, 0.055)
const PIETRA := Color(0.075, 0.085, 0.11)
const PIETRA2 := Color(0.16, 0.18, 0.23)
const ORO := Color(0.86, 0.7, 0.36)
const ORO2 := Color(1.0, 0.86, 0.5)
const AZZURRO := Color(0.35, 0.82, 0.92)
const CREMA := Color(0.93, 0.9, 0.84)
const GRIGIO := Color(0.6, 0.62, 0.66)
const ROSSO := Color(0.72, 0.2, 0.16)
const VERDE := Color(0.33, 0.62, 0.3)

const ACCIAIO := Color(0.55, 0.64, 0.74)
const BIANCO := Color(0.96, 0.95, 0.92)

var font_c: Font                  # Bebas Neue, il carattere delle plance e delle carte
var eroe_sfondo := ""
var opz_vista := "reworked"       # regola opzionale aperta nella scheda
var re_bb: RegEx
var consiglio_ora = null          # la risposta suggerita dal Consigliere, per accendere la tessera giusta
var font_t: Font
var font_b: Font
var font_m: Font
var radice: Control
var strato_mappa: Control
var mappa2d: Mappa2D
var mappa3d: Mappa3D
var vista3d := false
var motore: Motore
var ia: IA
var rete: Rete
var schermo := "menu"
var sporco := true
var par := {}
var versione := 0

# preparazione
var posti_conf: Array = []        # [{nome, tipo: umano/ia/online}]
var num_giocatori := 3
var guidata := false
var consigli := true
var regole_opz := {}
var mostra_moduli := false             # regole opzionali scelte (Reworked e moduli)

## regole opzionali: [chiave, titolo, descrizione, richiede il Reworked]
const OPZIONI := [
	["reworked", "Lords of Hellas Reworked", "Le regole Reworked 1.51 dei fan: imprese segrete, mostri a livelli con il mazzo degli eventi, carte scoperte, Sfida fra eroi, vittoria del Cercatore di Gloria, caccia e movimento rivisti, nuovi eroi, mostri, carte e benedizioni.", false],
	["bonus_eroi", "Bonus iniziali degli eroi", "Con il Reworked gli eroi partono senza bonus: attiva questa opzione per tenerli.", true],
	["porti", "Porti", "Porti a Calcidica, Acarnania, Beozia, Messenia e Creta: gli eroi passano da un porto all'altro come fra regioni confinanti, la Marcia può partire da un porto verso un altro porto. Entrano in gioco la Sirena e Ceto. (Con 5-6 giocatori i porti ci sono sempre.)", true],
	["dio_poseidone", "Poseidone al posto di Atena", "Monumento di Poseidone in Attica (modalità semplice): +1 al Comando e reclutamento di opliti in una regione con un porto. Il suo mazzo di benedizioni sostituisce quello di Atena.", true],
	["dio_apollo", "Apollo al posto di Ermes", "Monumento di Apollo in Acarnania (modalità semplice): +1 alla Velocità e, a ogni livello, guarire un infortunio o uccidere un oplita nemico. Benedizioni di Apollo al posto di quelle di Ermes.", true],
	["dio_ade", "Ade al posto di Zeus", "Monumento di Ade in Tessaglia (modalità semplice): +1 alla Forza e il comando di un mostro (muoverlo, farlo attaccare). Benedizioni di Ade al posto di quelle di Zeus.", true],
	["attivo", "Un dio in modalità attiva", "Un dio già completo in Messenia, con un potere più forte (tocca il pulsante per scegliere). Zeus: Forza e carte o niente calamità. Atena: Comando e reclutamento o potenziamento. Ermes: Velocità ed esercito o il favore di un dio assente. Poseidone: flotta. Apollo: le Muse. Ade: Inferi e Porte. Efesto: Reliquie. Atlante: mele d'oro.", true],
	["oricalco", "Oricalco e costrutti", "Un segnalino di oricalco in ogni città (non Sparta né Troia): lo prende l'eroe che finisce lì il movimento. A inizio turno l'oricalco ricarica gli artefatti o attiva uno dei 3 costrutti scoperti.", true],
	["potenziamenti", "Potenziamenti dell'esercito", "Ogni colore ha 3 potenziamenti (il primo, poi uno dei due in basso). Si ottengono al posto di una benedizione nella Scelta, oppure al Costruisci Monumento da chi controlla più città.", true],
	["opportunita", "Carte Opportunità", "5 carte a disposizione di tutti: chi ha Velocità 2 o più può usarne una per turno; poi esce dal gioco.", true],
	["pandora", "Vaso di Pandora (calamità)", "A ogni Costruisci Monumento chi costruisce prende il vaso di Pandora e si rivela una calamità, che resta fino al monumento successivo. Serve Zeus in gioco.", true],
	["sparta", "Carta di Sparta", "Una delle 3 carte di Sparta, a caso, dà un potere a chi ha un oplita fortificato a Sparta (Laconia).", true],
	["kronos", "Caccia a Crono", "Con 3 trofei non si vince più: quando qualcuno ne ha 2, Crono si risveglia con 4 carte Catena (5 con 4 o più giocatori). Si caccia solo con 2 trofei; vince chi gli infligge più ferite. Le catene spezzate danno un potere da usare.", true],
	["chirone", "Chirone", "Aggiunge Chirone fra i mostri di livello II: quando compare porta le carte Addestramento, imprese che si iniziano nella sua regione mostrando le carte giuste e che danno carte combattimento speciali.", true],
	["all_in", "Tutti gli dei insieme (All-in)", "La partita più grande, ideale in 6: mappa completa con Atlantide e la Troade, tutti i moduli attivi, Zeus, Atena ed Ermes ai loro posti e, già completi, Ade in Messenia, Efesto a Creta, Poseidone ad Atlantide Nord, Apollo in Misia e Atlante con le sue mele. In 2 o 3 giocatori ognuno ha il doppio di opliti e sacerdoti e servono 4 Terre, 7 templi o la caduta di Crono.", true],
	["variante_benedizioni", "Variante della Scelta di Benedizioni", "Un unico mazzo di benedizioni: nella Scelta ognuno pesca 2 carte più una per ogni tempio che ha costruito, ne tiene una e rimette le altre in fondo.", true],
]

# partita
var posti: Array = []             # per giocatore: {tipo, nome, slot (online)}
var domande_schermo: Array = []
var sel := {}                     # stato della scelta in corso (carte selezionate, origine del movimento...)
var diario: Array = []
var mostra_diario := false
var dettaglio := -1               # giocatore aperto nel pannello di dettaglio
var zoom_carta := ""
var mostra_dei := false        # pannello con tutti i monumenti e i loro poteri
var mostro_dett := ""          # mostro aperto nella scheda (plancia, ferite, evoluzioni)
var scene_coda: Array = []        # carte da mostrare in grande
var scena_ora := {}
var scena_t := 0.0
var banner := {}
var banner_t := 0.0
var battaglia_ora := {}
var caccia_ora := {}
var mano_di := -1
var sipario := -1                 # hotseat: a chi tocca (carte coperte finché non tocca)
var ultimo_visto := -1
var foto_iniziale := {}
var salvato := {}
var replay := {}
var tavolo_pronto := false

# online
var stanza_posti := {}            # slot -> {uid, nome}
var ospite := false
var ospite_codice := ""
var ospite_nome := ""
var ospite_stato := ""
var ospite_slot := -1
var ospite_g := -1
var ospite_sala: Array = []
var eventi_host: Array = []
var seq_ev := 0
var visto_ev := -1
const SEGNALI_EV := ["annuncio", "opliti_mossi", "eroe_mosso", "mostro_mosso", "dado_mostro", "colpo", "scena", "finita"]

func _ready() -> void:
	Dati.carica()
	font_t = load("res://assets/font/CinzelDecorative-Bold.ttf")
	font_c = load("res://assets/font/BebasNeue-Regular.ttf")
	font_b = load("res://assets/font/Kanit-Regular.ttf")
	font_m = load("res://assets/font/Kanit-SemiBold.ttf")
	var th := Theme.new()
	th.default_font = font_b
	th.default_font_size = 20
	theme = th
	strato_mappa = Control.new()
	strato_mappa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strato_mappa)
	mappa2d = Mappa2D.new()
	mappa2d.font = font_b
	mappa2d.font_b = font_m
	strato_mappa.add_child(mappa2d)
	mappa2d.area_cliccata.connect(_regione_cliccata)
	radice = Control.new()
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radice)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	par = rete.parametri()
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			par[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			par[a] = "1"
	var s := rete.carica("loh_salvato") if rete.web else _leggi_file("user://salvato.json")
	if s != "":
		var d = JSON.parse_string(s)
		if d is Dictionary and d.has("stato"):
			salvato = d
	var ro := rete.carica("loh_regole") if rete.web else _leggi_file("user://regole.json")
	if ro != "":
		var d = JSON.parse_string(ro)
		if d is Dictionary:
			regole_opz = d
	posti_conf = []
	for i in 6:
		posti_conf.append({"nome": "Giocatore %d" % (i + 1) if i == 0 else "Avversario %d" % i, "tipo": "umano" if i == 0 else "ia"})
	if par.has("s"):
		ospite_codice = str(par["s"]).to_upper().left(4)
		ospite_nome = rete.carica("loh_nome")
		schermo = "entra"
	if rete.web:
		rete.inizia()
	get_window().size_changed.connect(func():
		_adatta_scala()
		sporco = true)
	_adatta_scala()
	if par.has("prova"):
		_prova.call_deferred(str(par["prova"]))
	if par.has("sala_prova") or par.has("entra_subito"):
		_prova_online.call_deferred()

func _leggi_file(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.open(p, FileAccess.READ).get_as_text()

func _scrivi_file(p: String, t: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(t)

func _process(d: float) -> void:
	if scena_t > 0.0:
		scena_t -= d
		if scena_t <= 0.0:
			scena_ora = {}
			if not scene_coda.is_empty():
				scena_ora = scene_coda.pop_front()
				scena_t = 1.7
			sporco = true
	if banner_t > 0.0:
		banner_t -= d
		if banner_t <= 0.0:
			banner = {}
			sporco = true
	if not replay.is_empty():
		_passo_replay(d)
	# finestre di battaglia o caccia rimaste aperte (per esempio online, se un evento di chiusura si è perso)
	if (not battaglia_ora.is_empty() or not caccia_ora.is_empty()) and Time.get_ticks_msec() - int(get_meta("scena_t", 0)) > 9000:
		var dq := domanda_attiva()
		if dq.is_empty() or not (dq.get("tipo", "") in ["battaglia", "sfida_gioca", "caccia", "difesa"]):
			battaglia_ora = {}
			caccia_ora = {}
			sporco = true
	if sporco:
		sporco = false
		ridisegna()

# ================================================================== mattoncini dell'interfaccia
func W() -> float:
	return get_viewport_rect().size.x

func H() -> float:
	return get_viewport_rect().size.y

func _stile(bg: Color, bordo := Color(0, 0, 0, 0), spessore := 0, raggio := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.corner_detail = 1            # angoli tagliati, come sulle plance del gioco
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

## un riquadro a 9 pezzi della grafica (cornice, pannello, neon, targa...)

func _pan(p: Control, x: float, y: float, w: float, h: float, bg := PIETRA, bordo := Color(0, 0, 0, 0), sp := 0, rag := 10) -> Panel:
	var n := Panel.new()
	n.position = Vector2(x, y)
	n.size = Vector2(w, h)
	n.add_theme_stylebox_override("panel", _stile(bg, bordo, sp, rag))
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(n)
	return n

func _et(p: Control, t: String, fs: int, col: Color, x: float, y: float, w: float, f: Font = null, centro := false, a_capo := true, h := 0.0) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if a_capo else TextServer.AUTOWRAP_OFF
	if not a_capo:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
	l.text = t
	l.custom_minimum_size = Vector2(w, 0)
	l.add_theme_font_override("font", f if f else font_b)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4 if fs >= 20 else 2)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if a_capo else TextServer.AUTOWRAP_OFF
	if not a_capo:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	p.add_child(l)
	return l

func _rtl(p: Control, bb: String, fs: int, x: float, y: float, w: float, h: float, col := CREMA) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = bb
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.custom_minimum_size = Vector2(w, 0)
	r.scroll_active = false
	r.fit_content = false
	r.add_theme_font_override("normal_font", font_b)
	r.add_theme_font_override("bold_font", font_m)
	r.add_theme_font_size_override("normal_font_size", fs)
	r.add_theme_font_size_override("bold_font_size", fs)
	r.add_theme_color_override("default_color", col)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	return r

## il testo più grande possibile che entra nel riquadro
func _rtl_adatta(p: Control, bb: String, fs_max: int, x: float, y: float, w: float, h: float, col := CREMA, fs_min := 11) -> RichTextLabel:
	var fs := fs_max
	var testo := _senza_bb(bb)
	var f: Font = font_m if bb.begins_with("[b]") else font_b
	while fs > fs_min and f.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, w - 2, fs).y * 1.02 > h:
		fs -= 1
	return _rtl(p, bb, fs, x, y, w, h, col)

func _senza_bb(t: String) -> String:
	if re_bb == null:
		re_bb = RegEx.new()
		re_bb.compile("\\[/?[a-z]+(=[^\\]]*)?\\]")
	return re_bb.sub(t, "", true)

func _btn(p: Control, t: String, fs: int, x: float, y: float, w: float, h: float, cb: Callable, attivo := true, col := PIETRA2, f: Font = null, ico := "") -> Button:
	var b := Button.new()
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = true
	b.text = t
	b.custom_minimum_size = Vector2(w, h)
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	var ff: Font = f if f else font_c
	var lato_i := minf(h - 14, 34.0) if ico != "" else 0.0
	if ff == font_c:
		fs = int(fs * 1.18)
		var lim := w - 22 - (lato_i + 10 if ico != "" else 0.0)
		var tw := font_c.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > lim and h < fs * 2.5:
			fs = maxi(12, int(fs * lim / tw))
	b.add_theme_font_override("font", ff)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", BIANCO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", ORO2)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.52, 0.56))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_constant_override("line_spacing", -4)
	var neutro := col.s < 0.35 or col.v < 0.2
	var c := Color(0.55, 0.64, 0.74) if neutro else _vivo(col)
	b.add_theme_stylebox_override("normal", _stile_targa(c))
	b.add_theme_stylebox_override("hover", _stile_targa(c.lightened(0.35)))
	b.add_theme_stylebox_override("pressed", _stile_targa(c, "targa_giu"))
	b.add_theme_stylebox_override("disabled", _stile_targa(Color(0.24, 0.26, 0.3)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if ico != "":
		for k in ["normal", "hover", "pressed", "disabled"]:
			(b.get_theme_stylebox(k) as StyleBoxTexture).content_margin_left = lato_i + 16 if t != "" else 0.0
		_ico(b, ico, 11 if t != "" else (w - lato_i) / 2.0, (h - lato_i) / 2.0, lato_i, BIANCO if attivo else Color(0.45, 0.47, 0.5))
	b.disabled = not attivo
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		rete.suono("tocca")
		cb.call())
	p.add_child(b)
	return b

## tessera di un'azione: icona a sinistra, nome in grande e una riga di spiegazione (o il motivo per cui non si può)

func _tocco(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		return not e.pressed
	return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION

func _tex(nome: String) -> Texture2D:
	if nome == "carte/vaso_pandora" and Dati.REWORKED:
		nome = "carte/vaso_pandora_r"
	var p := "res://assets/img/%s.webp" % nome
	return load(p) if ResourceLoader.exists(p) else null

func _img(p: Control, nome: String, x: float, y: float, w: float, h: float, cb := Callable(), modo := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = modo
	r.texture = _tex(nome)
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cb.is_valid():
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.gui_input.connect(func(e):
			if _tocco(e):
				cb.call())
	p.add_child(r)
	return r

func _titolo(p: Control, t: String, fs: int, x: float, y: float, w: float) -> Label:
	var l := _et(p, t, fs, ORO2, x, y, w, font_t, true, false)
	l.add_theme_constant_override("outline_size", 10)
	var tw := font_t.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > w - 8:
		l.add_theme_font_size_override("font_size", maxi(14, int(fs * (w - 8) / tw)))
	return l

## velo scuro a tutto schermo con la X per chiudere: ogni scheda si chiude nello stesso modo

func _carta_dim(w: float, h: float, oriz := false) -> Vector2:
	var r := 693.0 / 496.0 if not oriz else 496.0 / 693.0
	var cw := w
	var ch := cw * r
	if ch > h:
		ch = h
		cw = ch / r
	return Vector2(cw, ch)

# ================================================================== disegno degli schermi
func ridisegna() -> void:
	for c in radice.get_children():
		c.queue_free()
	var w := W()
	var h := H()
	radice.size = Vector2(w, h)
	strato_mappa.visible = schermo == "tavolo"
	if schermo != "tavolo":
		mappa2d.evidenzia([])
	match schermo:
		"menu":
			_menu(w, h)
		"nuova":
			_nuova(w, h)
		"opzioni":
			_opzioni(w, h)
		"regole":
			_regole(w, h)
		"entra":
			_entra(w, h)
		"sala":
			_sala(w, h)
		"tavolo":
			_tavolo(w, h)

func _sfondo(w: float, h: float, scuro := 0.35) -> void:
	if eroe_sfondo == "":
		var l := ["achille", "elena", "eracle", "perseo", "ettore", "odisseo", "cassandra", "cleito"]
		eroe_sfondo = l[randi() % l.size()] if not par.has("prova") else "achille"
	var a := _arte(radice, "ui/eroe_" + eroe_sfondo, 0, 0, w, h)
	a.modulate = Color(scuro, scuro, scuro + 0.03)
	_sfuma(radice, 0, h * 0.6, w, h * 0.4, Color(0, 0, 0, 0), Color(0.01, 0.015, 0.025, 0.85))

func _menu(w: float, h: float) -> void:
	var vert := w < h
	if vert:
		_sfondo(w, h, 1.0)
	else:
		# l'eroe a destra, i comandi a sinistra
		_pan(radice, 0, 0, w, h, Color(0.012, 0.016, 0.026), Color(0, 0, 0, 0), 0, 0)
		if eroe_sfondo == "":
			_sfondo(w, h, 0.0)
		_arte(radice, "ui/eroe_" + eroe_sfondo, w * 0.3, 0, w * 0.7, h)
	if vert:
		_sfuma(radice, 0, 0, w, h * 0.25, Color(0.01, 0.015, 0.025, 0.85), Color(0, 0, 0, 0))
		_sfuma(radice, 0, h * 0.35, w, h * 0.65, Color(0, 0, 0, 0), Color(0.01, 0.015, 0.025, 0.95))
	else:
		_sfuma(radice, w * 0.3 - 1, 0, w * 0.34, h, Color(0.012, 0.016, 0.026), Color(0.012, 0.016, 0.026, 0), true)
		_sfuma(radice, 0, h * 0.7, w, h * 0.3, Color(0, 0, 0, 0), Color(0.012, 0.016, 0.026, 0.8))
	var cw := minf(560.0, w * 0.86)
	var x := (w - cw) / 2.0 if vert else w * 0.05
	var voci := 4 + int(not salvato.is_empty()) + int(rete.web)
	var bh := clampf((h * (0.42 if vert else 0.6)) / voci - 12, 50.0, 74.0)
	var th := clampf(h * 0.24, 150.0, 220.0)
	var y := (h - th - 26 - voci * (bh + 12) - 34) * (0.8 if vert else 0.5)
	if vert:
		y = h * 0.05
	var t := _cornice(radice, x, y, cw, th, AZZURRO)
	_titolo(t, "Lords", int(th * 0.3), 20, th * 0.10, cw - 40)
	_titolo(t, "of Hellas", int(th * 0.3), 20, th * 0.40, cw - 40)
	_et(t, "Eroi, eserciti, mostri e monumenti degli dei", 18, CREMA, 20, th * 0.76, cw - 40, font_b, true, false)
	y += th + 26
	if vert:
		y = h - voci * (bh + 12) - 50
	var fa := func(testo: String, ico: String, col: Color, cb: Callable) -> void:
		_btn(radice, testo, 25, x, y, cw, bh, cb, true, col, null, ico)
	var elenco := []
	if not salvato.is_empty():
		elenco.append(["Riprendi la partita", "si", Color(0.25, 0.75, 0.45), _riprendi])
	elenco.append(["Nuova partita", "sfida", ROSSO, func():
		guidata = false
		schermo = "nuova"
		sporco = true])
	elenco.append(["Partita guidata: impara a giocare", "consiglio", AZZURRO, func():
		guidata = true
		_inizia_guidata()])
	elenco.append(["Entra in una partita online", "online", PIETRA2, func():
		schermo = "entra"
		sporco = true])
	elenco.append(["Regolamento", "regole", PIETRA2, func(): _apri_regole(0)])
	if rete.web:
		elenco.append(["Schermo intero", "mappa", PIETRA2, func(): rete.schermo_intero()])
	for e in elenco:
		_btn(radice, e[0], 24, x, y, cw, bh, e[3], true, e[2], null, e[1])
		y += bh + 12
	_et(radice, "Dal gioco di Adam Kwapiński (Awaken Realms). Testi in italiano.", 14, Color(0.7, 0.72, 0.76), x, h - 28, cw, font_b, vert, false)

# ------------------------------------------------------------------ preparazione

func _nuova(w: float, h: float) -> void:
	_sfondo(w, h, 0.45)
	var cw := minf(1040.0, w - 32)
	var x := (w - cw) / 2.0
	var chh := minf(h - 32, 390.0 + num_giocatori * 78.0)
	var p := _cornice(radice, x, (h - chh) / 2.0, cw, chh, ORO)
	var iw := cw - 56
	x = 28.0
	var y := 26.0
	_titolo(p, "Nuova partita", 44, x, y, iw)
	y += 70
	var max_g := 6 if regole_opz.get("reworked", false) else 4
	if num_giocatori > max_g:
		num_giocatori = max_g
	_et(p, "Quanti eroi al tavolo?", 28, BIANCO, x, y + 8, iw * 0.42, font_c, false, false)
	var voci := []
	for i in range(2, max_g + 1):
		voci.append([str(i), str(i)])
	_scelta_voci(p, voci, str(num_giocatori), x + iw * 0.42, y, iw * 0.58, 50, 25, func(k): num_giocatori = int(k))
	y += 64
	var basso := 214.0
	var rh := clampf((chh - y - basso) / num_giocatori - 8, 50.0, 72.0)
	var cols := [Color(0.85, 0.25, 0.2), Color(0.25, 0.55, 0.95), Color(0.35, 0.75, 0.35), Color(0.95, 0.8, 0.25), Color(0.65, 0.4, 0.9), Color(0.65, 0.45, 0.3)]
	for i in num_giocatori:
		var k := i
		var c: Dictionary = posti_conf[i]
		var q := _quadro(p, x, y, iw, rh, cols[i], 0.55)
		_et(q, str(i + 1), 28, cols[i], 6, (rh - 34) / 2, 34, font_c, true, false)
		var le := _campo(q, c["nome"], "Nome", 44, (rh - 42) / 2, iw * 0.34 - 44, 42, 20, 16)
		le.text_changed.connect(func(t): posti_conf[k]["nome"] = t)
		_scelta_voci(q, [["umano", "Qui", "persona"], ["ia", "Computer", "computer"], ["online", "Online", "online"]], c["tipo"], iw * 0.36, (rh - 44) / 2, iw * 0.64 - 6, 44, 19, func(t): posti_conf[k]["tipo"] = t)
		y += rh + 8
	y = chh - basso + 6
	var mz := (iw - 16) / 2.0
	_et(p, "Avversari al computer", 21, CREMA, x, y, mz, font_c, false, false)
	_scelta_voci(p, [["facile", "Facile"], ["esperta", "Esperto"]], str(regole_opz.get("ia", "esperta")), x, y + 28, mz, 46, 20, func(k):
		regole_opz["ia"] = k
		_salva_opzioni())
	_et(p, "Consigliere: spiega e suggerisce", 21, CREMA, x + mz + 16, y, mz, font_c, false, false)
	_scelta_voci(p, [["si", "Acceso"], ["no", "Spento"]], "si" if consigli else "no", x + mz + 16, y + 28, mz + 6, 46, 20, func(k): consigli = k == "si")
	y += 84
	var attive := []
	for o in OPZIONI:
		if o[0] == "attivo":
			if str(regole_opz.get("attivo", "")) != "" and regole_opz.get("reworked", false):
				attive.append("%s attivo" % str(regole_opz["attivo"]).capitalize())
		elif regole_opz.get(o[0], false) and (not o[3] or regole_opz.get("reworked", false)):
			attive.append(o[1])
	var umani := 0
	var online := 0
	for i in num_giocatori:
		if posti_conf[i]["tipo"] != "ia":
			umani += 1
		if posti_conf[i]["tipo"] == "online":
			online += 1
	var nota := ("Regole attive: " + ", ".join(attive)) if not attive.is_empty() else "Si gioca con la scatola base."
	var cn := ORO2 if not attive.is_empty() else GRIGIO
	if online > 0 and not rete.web:
		nota = "La partita online funziona nella versione web."
		cn = Color(1, 0.6, 0.5)
	elif umani == 0:
		nota = "Tutti al computer: guarderai la partita. " + nota
	_rtl_adatta(p, nota, 16, x, y, iw, 26, cn, 10)
	y = chh - 88
	_btn(p, "Menu", 21, x, y, iw * 0.2, 60, func():
		schermo = "menu"
		sporco = true, true, PIETRA2, null, "indietro")
	_btn(p, "Regole opzionali", 21, x + iw * 0.2 + 10, y, iw * 0.34 - 10, 60, func():
		schermo = "opzioni"
		sporco = true, true, PIETRA2, null, "impresa")
	_btn(p, "Inizia" if online == 0 else "Apri la stanza", 28, x + iw * 0.54 + 10, y, iw * 0.46 - 10, 60, func():
		if online > 0:
			_apri_sala()
		else:
			_inizia_partita(), online == 0 or rete.web, ROSSO)

func _opzioni(w: float, h: float) -> void:
	_sfondo(w, h, 0.4)
	var vert := w < h
	var cw := minf(1360.0, w - 24)
	var chh := h - 24
	var p := _cornice(radice, (w - cw) / 2.0, 12, cw, chh, ORO)
	_titolo(p, "Regole opzionali", 38, 28, 24, cw - 56)
	var y0 := 86.0
	var dw := cw - 56 if vert else cw * 0.4       # la scheda che spiega la regola scelta
	var dh := 330.0 if vert else chh - y0 - 28
	var lw := cw - 56 if vert else cw - dw - 68
	var lh := chh - y0 - dh - 40 if vert else dh
	var rw: bool = regole_opz.get("reworked", false)
	var col := 2
	var righe := ceili((OPZIONI.size() - 1) / float(col))
	# il Reworked in cima, da solo: tutte le altre dipendono da lui
	var rh := lh / (righe + 1)
	for idx in OPZIONI.size():
		var o: Array = OPZIONI[idx]
		var k: String = o[0]
		var ok: bool = not o[3] or rw
		var attiva: bool = regole_opz.get(k, false) if k != "attivo" else str(regole_opz.get("attivo", "")) != ""
		var x := 28.0
		var y := y0
		var tw := lw
		if idx > 0:
			tw = lw / col - 5
			x += ((idx - 1) / righe) * (lw / col + 2)
			y += (1 + (idx - 1) % righe) * rh
		var scelta := opz_vista == k
		var q := _quadro(p, x, y, tw, rh - 7, ORO if scelta else (Color(0.25, 0.75, 0.45) if attiva and ok else ACCIAIO), 1.0 if scelta or (attiva and ok) else 0.35)
		q.gui_input.connect(func(e):
			if _tocco(e):
				opz_vista = k
				sporco = true)
		var bh := minf(42.0, rh - 19)
		var fs := 21 if idx > 0 else 26
		var nw := font_c.get_string_size(o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if nw > tw - 104:
			fs = maxi(14, int(fs * (tw - 104) / nw))
		_et(q, o[1], fs, BIANCO if ok else Color(0.45, 0.47, 0.5), 14, (rh - 7 - fs * 1.2) / 2.0, tw - 98, font_c, false, false)
		if k == "attivo" and attiva:
			_btn(q, str(regole_opz["attivo"]).capitalize(), 15, tw - 84, (rh - 7 - bh) / 2.0, 74, bh, func():
				opz_vista = k
				sporco = true, ok, Color(0.25, 0.75, 0.45))
		else:
			_interruttore(q, attiva, tw - 84, (rh - 7 - bh) / 2.0, 74, bh, func():
				opz_vista = k
				if k != "attivo":
					regole_opz[k] = not regole_opz.get(k, false)
					_salva_opzioni(), ok)
	# la scheda
	var dx := 28.0 if vert else cw - dw - 28
	var dy := chh - dh - 28 if vert else y0
	var s := _quadro(p, dx, dy, dw, dh, ORO)
	var o := []
	for z in OPZIONI:
		if z[0] == opz_vista:
			o = z
	var ok2: bool = not o[3] or rw
	_targhetta(s, o[1], 27, 14, 14, dw - 28, 42, ORO)
	_rtl_adatta(s, o[2], 23, 22, 70, dw - 44, dh - 70 - (150 if opz_vista == "attivo" else 84), CREMA, 13)
	if not ok2:
		_et(s, "Serve prima il Reworked.", 20, Color(1, 0.65, 0.5), 22, dh - 118, dw - 44, font_c, true, false)
	if opz_vista == "attivo":
		var dei := [["", "Nessuno"], ["zeus", "Zeus"], ["atena", "Atena"], ["ermes", "Ermes"], ["poseidone", "Poseidone"], ["apollo", "Apollo"], ["ade", "Ade"], ["efesto", "Efesto"], ["atlante", "Atlante"]]
		var bw := (dw - 28) / 3.0
		var bh := 24.0 if dh < 300 else 38.0
		for i in dei.size():
			var kk: String = dei[i][0]
			_btn(s, dei[i][1], 17, 14 + (i % 3) * bw, dh - 74 - 3 * (bh + 4) + (i / 3) * (bh + 4) + 60, bw - 6, bh, func():
				regole_opz["attivo"] = kk
				_salva_opzioni()
				sporco = true, ok2, Color(0.25, 0.75, 0.45) if str(regole_opz.get("attivo", "")) == kk else PIETRA2)
	_btn(p, "Fatto", 22, 24, 22, 150, 52, func():
		schermo = "nuova"
		sporco = true, true, PIETRA2, null, "indietro")

# ================================================================== il tavolo
var RG := Rect2()      # i giocatori
var RM := Rect2()      # la mappa
var RD := Rect2()      # la decisione in corso
var RS := Rect2()      # la striscia delle carte
var TOP := 50.0

func _salva_opzioni() -> void:
	var t := JSON.stringify(regole_opz)
	if rete.web:
		rete.salva("loh_regole", t)
	else:
		_scrivi_file("user://regole.json", t)

func _regole_partita() -> Dictionary:
	var r := {}
	if not regole_opz.get("reworked", false):
		return r
	for o in OPZIONI:
		if o[0] != "attivo" and regole_opz.get(o[0], false):
			r[o[0]] = true
	if r.get("all_in", false):
		# l'All-in vuole tutto: i moduli si accendono, i sostituti dei monumenti no
		for k in ["porti", "oricalco", "potenziamenti", "opportunita", "pandora", "sparta", "kronos", "chirone", "variante_benedizioni"]:
			r[k] = true
		for k in ["dio_poseidone", "dio_apollo", "dio_ade"]:
			r.erase(k)
		return r
	if str(regole_opz.get("attivo", "")) != "":
		r["attivo_" + str(regole_opz["attivo"])] = true
	return r

func _inizia_partita(conf: Array = []) -> void:
	if conf.is_empty():
		conf = []
		for i in num_giocatori:
			var c: Dictionary = posti_conf[i].duplicate()
			if str(c["nome"]).strip_edges() == "":
				c["nome"] = "Giocatore %d" % (i + 1)
			conf.append(c)
	posti = conf
	_nuovo_motore()
	var gs := []
	for c in posti:
		gs.append({"nome": c["nome"], "tipo": c["tipo"]})
	schermo = "tavolo"
	diario = []
	sporco = true
	var opz := {}
	if guidata:
		opz["seme"] = 7
	if par.has("seme"):
		opz["seme"] = int(par["seme"])
	opz["regole"] = _regole_partita()
	if par.has("rw"):
		opz["regole"]["reworked"] = true
	if par.has("opz"):
		for k in str(par["opz"]).split(","):
			opz["regole"][k] = true
	motore.partita(gs, opz)

func _nuovo_motore() -> void:
	if motore:
		motore.queue_free()
	motore = Motore.new()
	add_child(motore)
	ia = IA.new()
	ia.motore = motore
	if regole_opz.get("ia", "esperta") == "esperta" and not par.has("facile"):
		ia.simulazioni = 150
		ia.tempo_ms = 1600
	motore.domanda.connect(_domanda)
	motore.registro.connect(_registro)
	motore.annuncio.connect(_annuncio)
	motore.cambiato.connect(_cambiato)
	motore.colpo.connect(func(r, tipo):
		mappa2d.lampo(r, tipo)
		if mappa3d:
			mappa3d.lampo(r, tipo)
		if tipo == "battaglia":
			rete.suono("spari")
		elif tipo == "mostro":
			rete.suono("tamburo"))
	motore.scena.connect(_scena)
	motore.dado_mostro.connect(func(m, f):
		_scena("dado", {"m": m, "f": f}))
	motore.finita.connect(func(g, c):
		rete.suono("fine")
		rete.salva("loh_salvato", "") if rete.web else _scrivi_file("user://salvato.json", "")
		salvato = {}
		sporco = true)
	motore.inizio_turno.connect(_inizio_turno)
	motore.pronta.connect(func(): foto_iniziale = motore.foto().duplicate(true))
	motore.lento = 0.8
	domande_schermo = []
	sel = {}
	dettaglio = -1
	battaglia_ora = {}
	caccia_ora = {}
	replay = {}
	if not ospite:
		_registra_eventi()

func _riprendi() -> void:
	if salvato.is_empty():
		return
	posti = salvato.get("posti", [])
	guidata = false
	_nuovo_motore()
	foto_iniziale = salvato.get("iniziale", {})
	schermo = "tavolo"
	diario = salvato.get("diario", [])
	sporco = true
	var online := posti.any(func(p): return p["tipo"] == "online")
	if online:
		rete.avvia(str(salvato.get("codice", "")))
	motore.riprendi(salvato["stato"])

func _inizio_turno(g: int) -> void:
	if ospite:
		return
	# salvataggio a ogni inizio turno (in locale e, nel browser, anche su Firebase)
	var d := {"stato": motore.foto(), "posti": posti, "iniziale": foto_iniziale, "diario": diario.slice(maxi(0, diario.size() - 60)),
		"codice": rete.codice, "quando": Time.get_datetime_string_from_system()}
	var t := JSON.stringify(d)
	salvato = d
	if rete.web:
		rete.salva("loh_salvato", t)
		rete.salva_remoto(t)
	else:
		_scrivi_file("user://salvato.json", t)
	if posti[g]["tipo"] == "umano":
		rete.suono("turno")

# ------------------------------------------------------------------ eventi del motore
func _domanda(g: int, d: Dictionary) -> void:
	var tipo := str(posti[g]["tipo"]) if g < posti.size() else "ia"
	if ospite:
		return
	if tipo == "ia" or par.has("auto"):
		ia.rispondi_dopo(g, d)
		return
	if tipo == "online":
		versione += 1
		_pubblica()
		return
	domande_schermo.append(d)
	if domande_schermo.size() == 1:
		_nuova_domanda(d)
	sporco = true

func _nuova_domanda(d: Dictionary) -> void:
	sel = {}
	var g := int(d["g"])
	if posti.filter(func(p): return p["tipo"] == "umano").size() > 1 and mano_di != g:
		sipario = g
	mano_di = g
	if d.get("tipo", "") == "regione":
		_centra_regioni(d["regioni"])

func domanda_attiva() -> Dictionary:
	while not domande_schermo.is_empty() and not motore.aperte.has(int(domande_schermo[0]["id"])):
		domande_schermo.pop_front()
		if not domande_schermo.is_empty():
			_nuova_domanda(domande_schermo[0])
	return domande_schermo[0] if not domande_schermo.is_empty() else {}

func rispondi(v: Variant) -> void:
	var d := domanda_attiva()
	if d.is_empty():
		return
	rete.suono("carta")
	if ospite:
		rete.atto(ospite_slot, "r", Dati.vela(JSON.stringify({"q": d["id"], "v": v}), rete.uid + ":" + rete.codice))
		domande_schermo.pop_front()
	else:
		domande_schermo.pop_front()
		motore.rispondi(int(d["id"]), v)
	sel = {}
	if not domande_schermo.is_empty():
		_nuova_domanda(domande_schermo[0])
	sporco = true

func _registro(t: String, tipo: String) -> void:
	diario.append([t, tipo])
	if diario.size() > 400:
		diario.pop_front()
	sporco = true

func _annuncio(t: String, s: String) -> void:
	banner = {"t": t, "s": s}
	banner_t = 1.6
	sporco = true

func _cambiato() -> void:
	versione += 1
	mappa2d.aggiorna(motore)
	if mappa3d:
		mappa3d.aggiorna(motore)
	sporco = true
	_pubblica()

func _scena(tipo: String, d: Dictionary) -> void:
	if tipo in ["battaglia", "forze", "caccia", "carta", "attacco"]:
		set_meta("scena_t", Time.get_ticks_msec())
	match tipo:
		"carta", "attacco":
			var x := d.duplicate()
			x["tipo"] = tipo
			if scena_ora.is_empty():
				scena_ora = x
				scena_t = 1.9 if tipo == "attacco" else 1.6
			else:
				scene_coda.append(x)
		"dado":
			var x := d.duplicate()
			x["tipo"] = "dado"
			if scena_ora.is_empty():
				scena_ora = x
				scena_t = 1.1
			else:
				scene_coda.append(x)
		"battaglia":
			battaglia_ora = d.duplicate()
			_centra_regioni([d["r"]])
		"forze":
			battaglia_ora.merge(d, true)
		"fine_battaglia":
			battaglia_ora["fine"] = d
			get_tree().create_timer(1.6).timeout.connect(func():
				battaglia_ora = {}
				sporco = true)
		"caccia":
			caccia_ora = d.duplicate()
		"fine_caccia":
			caccia_ora["fine"] = d
			get_tree().create_timer(1.6).timeout.connect(func():
				caccia_ora = {}
				sporco = true)
	sporco = true

func _centra_regioni(regs: Array) -> void:
	if regs.size() == 1:
		mappa2d.centra_su(regs[0])
		if mappa3d:
			mappa3d.centra_su(regs[0])

# ================================================================== il tavolo

func _misure(w: float, h: float) -> void:
	TOP = 50.0
	if w >= h:
		var lw := clampf(w * 0.175, 212.0, 290.0)
		var rw := clampf(w * 0.27, 330.0, 440.0)
		var bot := clampf(h * 0.215, 160.0, 250.0)
		RG = Rect2(0, TOP, lw, h - TOP)
		RM = Rect2(lw, TOP, w - lw - rw, h - TOP - bot)
		RD = Rect2(w - rw, TOP, rw, h - TOP - bot)
		RS = Rect2(lw, h - bot, w - lw, bot)
	else:
		var gh := 172.0
		var bot := clampf(h * 0.13, 150.0, 190.0)
		var dh := clampf(h * 0.3, 380.0, 520.0)
		RG = Rect2(0, TOP, w, gh)
		RM = Rect2(0, TOP + gh, w, h - TOP - gh - bot - dh)
		RD = Rect2(0, h - bot - dh, w, dh)
		RS = Rect2(0, h - bot, w, bot)

func _tavolo(w: float, h: float) -> void:
	_misure(w, h)
	var mx := RM.position.x
	var my := RM.position.y
	var mw := RM.size.x
	var mh := RM.size.y
	mappa2d.position = RM.position
	if mappa2d.size != RM.size:
		mappa2d.size = RM.size
		tavolo_pronto = false
	if not tavolo_pronto:
		tavolo_pronto = true
		mappa2d._adatta()
	if mappa3d:
		mappa3d.position = RM.position
		mappa3d.size = RM.size
		mappa3d.visible = vista3d
	mappa2d.visible = not vista3d
	if motore == null or motore.G.is_empty():
		_sfondo(w, h, 0.4)
		_titolo(radice, "Preparazione del tavolo...", 34, 0, h * 0.45, w)
		return
	for r in [RG, RD, RS]:
		var f := _pan(radice, r.position.x, r.position.y, r.size.x, r.size.y, NOTTE, Color(0, 0, 0, 0), 0, 0)
		f.mouse_filter = Control.MOUSE_FILTER_STOP
	_pan(radice, mx, my, mw, mh, Color(0, 0, 0, 0), Color(0.02, 0.02, 0.03), 2, 0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra(w)
	_giocatori()
	var hud := _sopra_mappa()
	_pannello_destro()
	_striscia()
	# regioni da evidenziare per la domanda in corso
	var d := domanda_attiva()
	var evid := []
	var da := ""
	if not d.is_empty() and _mia(d):
		match d.get("tipo", ""):
			"regione":
				evid = d["regioni"]
				da = str(d.get("da", ""))
			"mossa_opliti":
				if sel.has("da"):
					da = sel["da"]
					for m in d["mosse"]:
						if m["da"] == da and Dati.REGIONI.has(m["a"]):
							evid.append(m["a"])
				else:
					for m in d["mosse"]:
						if not evid.has(m["da"]):
							evid.append(m["da"])
	mappa2d.evidenzia(evid, da)
	if mappa3d:
		mappa3d.evidenzia(evid, da)
	# finestre sopra la mappa
	if not battaglia_ora.is_empty():
		_finestra_battaglia(mx, my, mw, mh)
	if not caccia_ora.is_empty():
		_finestra_caccia(mx, my, mw, mh)
	if not d.is_empty() and _mia(d) and d.get("tipo", "") == "scelta" and d.get("carte", false):
		_scelta_carte(mx, my, mw, mh, d)
	elif not d.is_empty() and _mia(d) and d.get("tipo", "") == "scelta" and d.get("cosa", "") == "eroe":
		_scelta_eroe(mx, my, mw, mh, d)
	if not scena_ora.is_empty():
		if battaglia_ora.is_empty():
			_mostra_scena(mx, my + hud, mw, mh - hud)
		else:
			# durante una battaglia la carta giocata compare sopra il riquadro, senza coprire i due eroi
			_mostra_scena(mx, my, mw, mh - minf(mh * 0.5, 320.0) - 8)
	if not banner.is_empty() and not motore.fine and scena_ora.is_empty() and battaglia_ora.is_empty() and caccia_ora.is_empty():
		var bw := minf(mw * 0.86, 620.0)
		var bx := mx + (mw - bw) / 2
		var by := my + hud + 10
		# turni e azioni: una targa sottile, per non coprire la mappa; gli annunci importanti hanno la cornice
		var bt: String = banner["t"]
		var bs: String = banner["s"]
		var nomi: Array = Dati.EROI.values().map(func(e): return e["n"])
		if bs.begins_with("Giro") or nomi.has(bs):
			var q := Control.new()
			q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			radice.add_child(q)
			var tw := minf(bw, 440.0)
			_targhetta(q, bt if bs.begins_with("Giro") else "%s: %s" % [bs, bt], 27, mx + (mw - tw) / 2, my + (8 if hud < 70 and mw > 900 else hud + 8), tw, 44, Dati.COLORI.get(motore.G[motore.turno_di]["colore"], ORO))
		else:
			var p := _cornice(radice, bx, by, bw, 104 if bs != "" else 82, ORO)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_titolo(p, bt, 30, 20, 16, bw - 40)
			if bs != "":
				_et(p, bs, 18, CREMA, 20, 60, bw - 40, font_b, true, false)
	if motore.fine:
		_finestra_fine(mx, my, mw, mh)
	if dettaglio >= 0:
		_dettaglio(w, h)
	if mostra_diario:
		_diario(w, h)
	if mostro_dett != "":
		_mostro_dettaglio(w, h)
	if mostra_dei:
		_dei_dettaglio(w, h)
	if mostra_moduli:
		_moduli(w, h)
	if zoom_carta != "":
		_zoom(w, h)
	if sipario >= 0 and not ospite:
		_sipario(w, h)

# ------------------------------------------------------------------ barra in alto

func _mia(d: Dictionary) -> bool:
	if ospite:
		return int(d.get("g", -1)) == ospite_g
	var g := int(d.get("g", -1))
	return g >= 0 and g < posti.size() and posti[g]["tipo"] == "umano"

# ------------------------------------------------------------------ barra in alto
func _barra(w: float) -> void:
	var b := _img(radice, "ui/barra", 0, 0, w, TOP, Callable(), TextureRect.STRETCH_TILE)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var vert := w < H()
	var g = motore.turno_di
	var col: Color = Dati.COLORI.get(motore.G[g]["colore"], GRIGIO)
	var bh := TOP - 8
	_targhetta(radice, "Giro %d" % maxi(1, motore.giro), 24, 6, 6, 118, TOP - 14, ORO)
	var testo: String = "Turno di %s" % motore.chi(g) if motore.G[g]["eroe"] != "" else "Scelta degli eroi"
	var x := 134.0
	_et(radice, testo, 26, col.lightened(0.45), x, (TOP - 32) / 2, 250, font_c, false, false)
	# i pulsanti: solo icona dove lo spazio è poco
	var stretto := w < 1250
	var voci := [["2D" if vista3d else "3D", "mappa" if vista3d else "cubo", _cambia_vista],
		["Diario", "diario", func():
			mostra_diario = not mostra_diario
			sporco = true],
		["Regole", "regole", func(): _apri_regole(0)],
		["Menu", "menu", func():
			schermo = "menu"
			sporco = true]]
	var bw := 54.0 if vert else (100.0 if stretto else 112.0)
	var bx := w - voci.size() * (bw + 5) - 3
	for i in voci.size():
		_btn(radice, "" if vert else voci[i][0], 17, bx + i * (bw + 5), 4, bw, bh, voci[i][2], true, PIETRA2, null, voci[i][1])
	var ult := ""
	for i in range(diario.size() - 1, -1, -1):
		if diario[i][1] != "carta":
			ult = diario[i][0]
			break
	x += minf(250.0, font_c.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 22)
	_et(radice, ult, 16, CREMA, x, (TOP - 24) / 2, maxf(60.0, bx - x - 12), font_b, false, false)

func _cambia_vista() -> void:
	vista3d = not vista3d
	if vista3d and mappa3d == null:
		mappa3d = Mappa3D.new()
		strato_mappa.add_child(mappa3d)
		mappa3d.area_cliccata.connect(_regione_cliccata)
		mappa3d.aggiorna(motore)
	sporco = true

# ------------------------------------------------------------------ i giocatori

func _giocatori() -> void:
	var n = motore.n()
	var vert := RG.size.x > RG.size.y * 1.5
	if vert:
		var bw = (RG.size.x - 6) / n
		for g in n:
			_scheda(g, 4 + g * bw, RG.position.y + 3, bw - 4, RG.size.y - 6)
	else:
		var bh = (RG.size.y - 6) / n
		for g in n:
			_scheda(g, 4, RG.position.y + 3 + g * bh, RG.size.x - 6, minf(bh - 4, 330.0))

func _scheda(g: int, x: float, y: float, w: float, h: float) -> void:
	var G: Dictionary = motore.G[g]
	var col: Color = Dati.COLORI.get(G["colore"], GRIGIO)
	var attivo = motore.turno_di == g
	var p := _quadro(radice, x, y, w, h, col, 1.0 if attivo else 0.45)
	p.gui_input.connect(func(e):
		if _tocco(e):
			dettaglio = g
			sporco = true)
	var r := clampf((h - 22) / 6.4, 17.0, 27.0)         # altezza di una riga di dati
	var righe := 4 if h >= r * 4 + 70 else 3
	var ah := h - 16 - righe * (r + 5)
	# il volto dell'eroe con il nome
	if G["eroe"] != "":
		var a := _arte(p, "ui/eroe_" + G["eroe"], 7, 7, w - 14, ah)
		if not attivo:
			a.modulate = Color(0.62, 0.62, 0.66)
	_sfuma(p, 7, 7 + ah * 0.3, w - 14, ah * 0.7, Color(0, 0, 0, 0), Color(0.03, 0.035, 0.05, 0.95))
	_pan(p, 7, 7, 5, ah, col, Color(0, 0, 0, 0), 0, 0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := int(clampf(ah * 0.42, 19.0, 34.0))
	var nome_eroe = Dati.EROI[G["eroe"]]["n"] if G["eroe"] != "" else "Da scegliere"
	var tipo: String = {"umano": "", "ia": "computer", "online": "online"}.get(posti[g]["tipo"] if g < posti.size() else "ia", "")
	var chi_gioca: String = G["nome"]
	_et(p, nome_eroe, fs, BIANCO, 18, 7 + ah - fs * 1.2 - (15 if ah > 44 else 0), w - 26, font_c, false, false)
	if ah > 44:
		_et(p, chi_gioca, 13, col.lightened(0.55), 18, 7 + ah - 19, w - 46, font_b, false, false)
	if tipo != "":
		_ico(p, "computer" if tipo == "computer" else "online", w - 30, 11, 18, Color(1, 1, 1, 0.8))
	# riga 1: gli attributi, con le icone della plancia; rosso = infortunio
	var ry := 7 + ah + 4
	var cw := (w - 14) / 3.0
	var i := 0
	for a in Dati.ATTR:
		var ferito: bool = G["inf"][a]
		if ferito:
			_pan(p, 7 + i * cw + 1, ry - 1, cw - 2, r + 2, Color(0.55, 0.08, 0.06), Color(1, 0.35, 0.25), 1, 5).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dato(p, a, str(motore.attr(g, a)), 7 + i * cw, ry, cw, r, BIANCO)
		i += 1
	ry += r + 5
	# riga 2: a che punto è verso la vittoria (terre, templi, mostri); oro = manca uno solo
	_pan(p, 9, ry - 2, w - 18, r + 4, Color(0.86, 0.7, 0.36, 0.13), Color(0.86, 0.7, 0.36, 0.4), 1, 5).mouse_filter = Control.MOUSE_FILTER_IGNORE
	i = 0
	for v in [["terra", motore.terre_di(g).size(), motore.soglia_terre()], ["tempio", motore.templi_di(g), motore.soglia_templi()], ["mostro", G["trofei"].size(), 3]]:
		var vicino: bool = int(v[1]) >= int(v[2]) - 1 and int(v[1]) > 0
		_dato(p, v[0], "%d/%d" % [v[1], v[2]], 7 + i * cw, ry, cw, r, ORO2 if vicino else CREMA, ORO)
		i += 1
	ry += r + 6
	# riga 3: opliti sulla mappa e in riserva, sacerdoti, carte
	var mano: int = G["mano"].size() if not G.has("nmano") else int(G["nmano"])
	_dato(p, "oplita", "%d+%d" % [motore.sul_tabellone(g), motore.riserva(g)], 7, ry, cw * 1.24, r)
	_dato(p, "sacerdote", str(int(G["sac"])), 7 + cw * 1.24, ry, cw * 0.88, r)
	_dato(p, "carta", str(mano), 7 + cw * 2.12, ry, cw * 0.88, r)
	ry += r + 5
	if righe < 4:
		return
	# riga 4: gloria, impresa in corso, artefatti, benedizioni
	var ix := 9.0
	for t in G["glorie"]:
		_img(p, "segnalini/gloria_" + t, ix, ry - 1, r + 2, r + 2)
		ix += r + 3
	var extra := []
	if G["impresa"].size() > 0:
		extra.append("%s (%d)" % [Dati.IMPRESE[G["impresa"]["id"]]["n"], int(G["impresa"]["gr"]) + 1])
	if G["art"].size() > 0:
		extra.append("%d artefatt%s" % [G["art"].size(), "o" if G["art"].size() == 1 else "i"])
	if G["ben"].size() > 0:
		extra.append("%d benedizion%s" % [G["ben"].size(), "e" if G["ben"].size() == 1 else "i"])
	if int(G.get("ori", 0)) > 0:
		extra.append("%d oricalco" % int(G["ori"]))
	if int(G.get("mele", 0)) > 0:
		extra.append("%d mele" % int(G["mele"]))
	if motore.X.has("inferi"):
		extra.append("inferi %d" % int(motore.X["inferi"].get(g, 0)))
	if not G.get("pot", []).is_empty():
		extra.append("%d potenz." % G["pot"].size())
	_et(p, ", ".join(extra), 13, ORO2, ix + 2, ry + (r - 18) / 2, w - ix - 12, font_b, false, false)

# ------------------------------------------------------------------ sopra la mappa: mostri e dei, sempre a portata

func _pannello_destro() -> void:
	var d := domanda_attiva()
	var r := RD.grow(-4)
	consiglio_ora = null
	if consigli and not d.is_empty() and _mia(d) and not ospite:
		if r.size.x > r.size.y * 1.3:
			var cw := r.size.x * 0.36
			_consigliere(r.position.x, r.position.y, cw, r.size.y, d)
			r = Rect2(r.position.x + cw + 6, r.position.y, r.size.x - cw - 6, r.size.y)
		else:
			var ch := clampf(r.size.y * 0.27, 128.0, 220.0)
			_consigliere(r.position.x, r.position.y, r.size.x, ch, d)
			r = Rect2(r.position.x, r.position.y + ch + 6, r.size.x, r.size.y - ch - 6)
	_domanda_pannello(r.position.x, r.position.y, r.size.x, r.size.y, d)

func _dei_dettaglio(w: float, h: float) -> void:
	var p := _velo(w, h, func(): mostra_dei = false)
	_titolo(p, "I monumenti", 36, 70, 14, w - 140)
	var nm: int = motore.MON.size()
	var col: int = (4 if nm > 4 else nm) if w >= h else (2 if nm > 3 else 1)
	var righe := ceili(nm / float(col))
	var cw := (w - 24) / col
	var ch := (h - 86) / righe
	var i := 0
	for m in motore.MON.keys():
		var liv := int(motore.MON[m]["liv"])
		var D: Dictionary = Dati.MONUMENTI[m]
		var b := _cornice(p, 12 + (i % col) * cw, 76 + (i / col) * ch, cw - 10, ch - 10, Color(D["colore"]))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# la statua com'è adesso, sullo sfondo del riquadro
		var im := "monumenti/%s_%d" % [m, clampi(liv, 1, 5)]
		var alto := ch > 520.0            # se c'è posto la statua sta sotto il testo, in piena luce; altrimenti dietro, in ombra
		var sw := cw - 60 if alto else minf(cw * 0.42, 230.0)
		var sh := ch - 400 if alto else ch - 60
		var st := _img(b, im if _tex(im) else "monumenti/%s_5" % m, 25.0 if alto else cw - 20 - sw, ch - 38 - sh, sw, sh)
		st.modulate = Color(Color.WHITE.lerp(_vivo(Color(D["colore"])), 0.3), 1.0 if alto else 0.35)
		_targhetta(b, "%s  %s" % [D["n"], "attivo" if D.get("attivo", false) else "%d/5" % liv], 26, 24, 22, cw - 58, 40, Color(D["colore"]))
		var t := []
		if m == "atlante" and motore.opzione("all_in"):
			t.append("Fuori dal tabellone, dà solo mele d'oro: manda opliti dai porti e dalla Messenia; al Costruisci Monumento chi ha più sacerdoti da lui prende una mela in più.")
		elif D.get("attivo", false):
			t.append("[b]Attivo, già completo[/b] in %s." % Dati.nome(D["regione"]))
			t.append(D["poteri"][4])
		else:
			t.append("In %s. Ogni preghiera dà +1 %s." % [Dati.nome(D["regione"]), Dati.NOMI_ATTR[D["attr"]]])
			for l in range(1, 6):
				var pot: String = D["poteri"][l - 1] if l > 1 else "solo +1 all'attributo"
				t.append(("[color=#ffe08a]Livello %d (adesso): %s[/color]" if l == liv else "Livello %d: %s") % [l, pot])
		var conta := {}
		for g in motore.MON[m]["sac"]:
			conta[int(g)] = conta.get(int(g), 0) + 1
		for g in conta:
			t.append("Sacerdoti di %s: %d" % [motore.chi(g), conta[g]])
		var rt := _rtl_adatta(b, "\n".join(t), 19, 28, 72, cw - 66, (290.0 if ch > 520.0 else ch - 110), CREMA, 11)
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		i += 1

func _consigliere(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var p := _quadro(radice, x, y, w, h, AZZURRO, 0.8)
	_ico(p, "consiglio", 12, 9, 22, AZZURRO)
	_et(p, "Il Consigliere", 21, AZZURRO, 40, 8, w - 50, font_c, false, false)
	var t := Guida.spiega(motore, d)
	if d.get("tipo", "") == "turno" and motore.giro > 1 and t.contains("\nAi tuoi obiettivi"):
		t = t.substr(t.find("\nAi tuoi obiettivi") + 1)      # le regole del turno si spiegano nel primo giro, poi basta il punto della situazione
	if d.get("tipo", "") == "turno" and ia.simulazioni > 0:
		ia.pensa_consiglio(int(d["g"]), d["id"], func(): sporco = true)
		if ia.pensa(int(d["g"])):
			_rtl_adatta(p, "[color=#ffe08a]Sto provando le mosse possibili...[/color]\n" + t, 17, 14, 38, w - 28, h - 50)
			return
	var fatte: Dictionary = ia.piano.get(int(d["g"]), {}).get("fatte", {}).duplicate()
	var sug = ia.decidi(int(d["g"]), d)
	if ia.piano.has(int(d["g"])):
		ia.piano[int(d["g"])]["fatte"] = fatte        # è solo un consiglio: non conta come mossa fatta
	var st := Guida.descrivi(motore, d, sug)
	if st == "":
		_rtl_adatta(p, t, 17, 14, 38, w - 28, h - 50)
		return
	consiglio_ora = sug
	_rtl_adatta(p, t, 17, 14, 36, w - 28, h - 92)
	var bw := 104.0
	_rtl_adatta(p, "[color=#ffe08a][b]%s[/b][/color]" % st, 17, 14, h - 50, w - bw - 34, 42)
	_btn(p, "Fai così", 17, w - bw - 10, h - 52, bw, 42, func(): rispondi(sug), true, AZZURRO)

## il consiglio coincide con questa risposta?

func _domanda_pannello(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	if d.is_empty() or not _mia(d):
		var g := -1
		if not d.is_empty():
			g = int(d["g"])
		else:
			for id in motore.aperte:
				g = int(motore.aperte[id]["g"])
				break
		var c: Color = Dati.COLORI.get(motore.G[g if g >= 0 else motore.turno_di]["colore"], ACCIAIO)
		var q := _cornice(radice, x, y, w, h, c)
		_targhetta(q, "Diario" if g < 0 else "Decide %s" % motore.chi(g), 23, 26, 22, w - 52, 36, c)
		_righe_diario(q, 26, 66, w - 52, h - 90)
		return
	var col: Color = Dati.COLORI.get(motore.G[int(d["g"])]["colore"], ORO)
	var p := _cornice(radice, x, y, w, h, col)
	var tipo: String = d.get("tipo", "")
	var ix := 24.0
	var iw := w - 48
	if tipo == "turno":
		_q_turno(p, ix, 20, iw, h - 40, d)
		return
	var th := clampf(h * 0.2, 52.0, 84.0)
	_rtl_adatta(p, "[b]%s[/b]" % d.get("t", ""), 21, ix, 22, iw, th)
	var yy := 22 + th + 6
	var ah := h - yy - 22
	match tipo:
		"scelta":
			if d.get("carte", false) or d.get("cosa", "") == "eroe":
				_et(p, "Tocca la tua scelta sopra la mappa.", 18, GRIGIO, ix, yy, iw)
			else:
				_q_scelta(p, ix, yy, iw, ah, d)
		"regione":
			_q_regione(p, ix, yy, iw, ah, d)
		"numero":
			_q_numero(p, ix, yy, iw, ah, d)
		"carte":
			_q_carte(p, ix, yy, iw, ah, d)
		"mossa_opliti":
			_q_mossa(p, ix, yy, iw, ah, d)
		"battaglia", "sfida_gioca":
			_q_battaglia(p, ix, yy, iw, ah, d)
		"caccia":
			_q_caccia(p, ix, yy, iw, ah, d)
		"difesa":
			_q_difesa(p, ix, yy, iw, ah, d)

## le ultime righe del diario che entrano nello spazio (le più recenti in basso)

func _q_scelta(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var opz: Array = d["opz"]
	var n := opz.size()
	var con_d := opz.any(func(o): return str(o.get("d", "")) != "")
	var col := 1
	if n > 6 or (w > 480 and n > 3):
		col = 2
	var righe := ceili(n / float(col))
	var bh := clampf(h / maxf(1, righe) - 6, 34.0, 96.0 if con_d else 58.0)
	var bw := (w - (col - 1) * 6) / col
	for i in n:
		var o: Dictionary = opz[i]
		var k = o["k"]
		var c := ROSSO.darkened(0.1) if str(k) in ["no", "rifiuta"] else PIETRA2
		if Dati.COLORI.has(str(k)):
			c = Color(Dati.COLORI[str(k)])
		var ic: String = {"guarisci": "preparazione", "carta": "carta", "recluta": "oplita", "si": "si", "no": "chiudi"}.get(str(k), "")
		_tessera(p, ic, str(o["n"]), str(o.get("d", "")), x + (i % col) * (bw + 6), y + (i / col) * (bh + 6), bw, bh, c, func(): rispondi(k), true, _consigliato(k))

func _q_numero(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var mn := int(d.get("min", 0))
	var mx := int(d.get("max", 1))
	var n := mx - mn + 1
	var col := mini(5, n)
	var bw := minf((w - (col - 1) * 6) / col, 130.0)
	var bh := clampf(h / ceilf(n / float(col)) - 6, 40.0, 70.0)
	for v in range(mn, mx + 1):
		var i := v - mn
		var vv := v
		_tessera(p, "", str(v), "", x + (i % col) * (bw + 6), y + (i / col) * (bh + 6), bw, bh, ORO if v == mx else PIETRA2, func(): rispondi(vv), true, _consigliato(vv))

func _q_regione(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	_et(p, "Tocca la regione sulla mappa, oppure:", 16, GRIGIO, x, y, w, font_b, false, false)
	y += 26
	h -= 26
	var regs: Array = d["regioni"].duplicate()
	regs.sort_custom(func(a, b): return Dati.nome(a) < Dati.nome(b))
	var extra := 52.0 if d.get("annulla", false) else 0.0
	var col := 1 if regs.size() <= 5 and w < 480 else (2 if w < 480 else 3)
	var righe := ceili(regs.size() / float(col))
	while (h - extra) / maxf(1, righe) < 32.0 and col < 4:
		col += 1
		righe = ceili(regs.size() / float(col))
	var bh := clampf((h - extra) / maxf(1, righe) - 5, 24.0, 52.0)
	var bw := (w - (col - 1) * 6) / col
	for i in regs.size():
		var r: String = regs[i]
		var c: Color = PIETRA2
		if Dati.REGIONI[r].has("terra") and Dati.TERRE.has(Dati.REGIONI[r]["terra"]):
			c = Color(Dati.TERRE[Dati.REGIONI[r]["terra"]].get("colore", "#8899aa"))
		_tessera(p, "", Dati.nome(r), "", x + (i % col) * (bw + 6), y + (i / col) * (bh + 5), bw, bh, c, func(): rispondi(r), true, _consigliato(r))
	if d.get("annulla", false):
		_btn(p, "Annulla / resta qui", 18, x, y + h - 48, w, 46, func(): rispondi(""), true, ROSSO, null, "chiudi")

func _regione_cliccata(r: String) -> void:
	var d := domanda_attiva()
	if d.is_empty() or not _mia(d):
		return
	match d.get("tipo", ""):
		"regione":
			if d["regioni"].has(r):
				rispondi(r)
		"mossa_opliti":
			if sel.has("da"):
				var ok := false
				for m in d["mosse"]:
					if m["da"] == sel["da"] and m["a"] == r:
						ok = true
				if ok:
					sel["a"] = r
				elif r == sel["da"]:
					sel = {}
				else:
					for m in d["mosse"]:
						if m["da"] == r:
							sel = {"da": r}
			else:
				for m in d["mosse"]:
					if m["da"] == r:
						sel = {"da": r}
			sporco = true

func _q_mossa(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var mosse: Array = d["mosse"]
	var giu := y + h
	if not sel.has("da"):
		_targhetta(p, "1. Da dove partono?", 20, x, y, w, 30, ORO)
		y += 36
		var fonti := []
		for m in mosse:
			if not fonti.has(m["da"]):
				fonti.append(m["da"])
		var bw := (w - 6) / 2.0
		var bh := clampf((giu - 56 - y) / ceilf(fonti.size() / 2.0) - 5, 26.0, 50.0)
		for i in fonti.size():
			var r: String = fonti[i]
			_tessera(p, "oplita", "%s (%d)" % [Dati.nome(r), motore.op(r, int(d["g"]))], "", x + (i % 2) * (bw + 6), y + (i / 2) * (bh + 5), bw, bh, PIETRA2, func():
				sel = {"da": r}
				sporco = true, true, consiglio_ora is Dictionary and str(consiglio_ora.get("da", "")) == r)
	else:
		var da: String = sel["da"]
		var dest := mosse.filter(func(m): return m["da"] == da)
		if sel.has("a"):
			var m := {}
			for x2 in dest:
				if x2["a"] == sel["a"]:
					m = x2
			var mx := mini(int(m.get("max", 1)), int(d["budget"]))
			_targhetta(p, "3. Quanti? %s - %s" % [Dati.nome(da), Dati.nome(sel["a"])], 20, x, y, w, 30, ORO)
			y += 38
			var col := mini(5, mx)
			var bw := (w - (col - 1) * 6) / col
			var bh := clampf((giu - 104 - y) / ceilf(mx / float(col)) - 6, 34.0, 62.0)
			for v in range(1, mx + 1):
				var vv := v
				_tessera(p, "", str(v), "", x + ((v - 1) % col) * (bw + 6), y + ((v - 1) / col) * (bh + 6), bw, bh, ORO if v == mx else PIETRA2, func():
					rispondi({"da": da, "a": sel["a"], "n": vv}))
		else:
			_targhetta(p, "2. Da %s verso dove?" % Dati.nome(da), 20, x, y, w, 30, ORO)
			y += 36
			var bw := (w - 6) / 2.0
			var bh := clampf((giu - 104 - y) / ceilf(dest.size() / 2.0) - 5, 26.0, 50.0)
			for i in dest.size():
				var a: String = dest[i]["a"]
				var reg := Dati.REGIONI.has(a)
				var lotta: bool = reg and not motore.altri_in(a, int(d["g"])).is_empty()
				var t := Dati.nome(a) if reg else ("Entra in città" if a == "fortezza" else "Esci dalla città")
				_tessera(p, "sfida" if lotta else ("" if reg else "citta"), t, "", x + (i % 2) * (bw + 6), y + (i / 2) * (bh + 5), bw, bh, ROSSO if lotta else PIETRA2, func():
					if reg:
						sel["a"] = a
						sporco = true
					else:
						rispondi({"da": da, "a": a, "n": 1}))
		_btn(p, "Cambia partenza", 17, x, giu - 98, w, 44, func():
			sel = {}
			sporco = true, true, PIETRA2, null, "indietro")
	_btn(p, "Fine movimento", 19, x, giu - 48, w, 46, func(): rispondi({"fine": true}), true, ROSSO, null, "si")

func _q_carte(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var scelte: Array = sel.get("carte", [])
	var mn := int(d.get("min", 0))
	var mx := int(d.get("max", 1))
	_et(p, "Tocca le carte nella tua mano.", 18, CREMA, x, y, w)
	_et(p, "%d scelte (%s)" % [scelte.size(), ("da %d a %d" % [mn, mx]) if mn != mx else "servono %d" % mn], 26, ORO2, x, y + 28, w, font_c, false, false)
	_btn(p, "Conferma", 22, x, y + h - 58, w, 56, func(): rispondi(scelte.duplicate()), scelte.size() >= mn and scelte.size() <= mx, Color(0.25, 0.75, 0.45), null, "si")

func _q_battaglia(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	if d.get("tipo", "") == "sfida_gioca":
		_rtl_adatta(p, "Tocca una carta della mano per giocarla: nella Sfida conta solo il suo valore. Ognuno deve giocarne almeno una e non più della sua Velocità.", 18, x, y, w, h - 70)
	else:
		_rtl_adatta(p, "Tocca una carta [b]illuminata[/b] della mano per giocarla. Il difensore gioca per primo; chi passa non gioca più. In parità vince il difensore.", 18, x, y, w, h - 70)
	_btn(p, "Passo", 26, x, y + h - 58, w, 56, func(): rispondi("passo"), not d.get("obbligo", false), ROSSO)

func _q_caccia(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var colpi: Array = d["colpi"]
	_et(p, "Tocca una carta della mano per colpire, oppure:", 16, GRIGIO, x, y, w, font_b, false, false)
	y += 26
	h -= 26
	var visti := {}
	var l := []
	for c in colpi:
		var chiave := str(c["i"]) + str(c["carte"])
		if not visti.has(chiave):
			visti[chiave] = true
			l.append(c)
	var col := 2 if l.size() > 5 and w > 480 else 1
	var bh := clampf((h - 60) / maxf(1, ceilf(l.size() / float(col))) - 4, 30.0, 52.0)
	var bw := (w - (col - 1) * 6) / col
	for i in l.size():
		var by := y + (i / col) * (bh + 4)
		if by + bh > y + h - 54:
			break
		var cc: Dictionary = l[i]
		var f: Array = motore.MO[d["m"]]["ferite"][int(cc["i"])]
		var b := _tessera(p, "", " + ".join(cc["carte"].map(func(k): return Dati.COMBATTIMENTO[k]["nome"])), {"": "", "P": "Premio: 1 sacerdote", "A": "Premio: 1 artefatto"}[f[1]], x + (i % col) * (bw + 6), by, bw, bh, {"": ROSSO, "P": Color(0.3, 0.6, 1.0), "A": ORO}[f[1]], func(): rispondi(cc))
		# l'arma della ferita al posto dell'icona
		for n in b.get_children():
			if n is Label or n is RichTextLabel:
				n.position.x += bh
				n.size.x -= bh
				n.custom_minimum_size.x -= bh
		_img(b, "icone/" + f[0], 8, 6, bh - 12, bh - 12)
	var t := "Basta: tocca al mostro" if int(d["fatte"]) > 0 else "Non posso ferire (la caccia finisce)"
	_btn(p, t, 18, x, y + h - 50, w, 48, func(): rispondi({"basta": true}), true, ROSSO)

func _q_difesa(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var scelte: Array = sel.get("carte", [])
	var tot := 0
	for c in scelte:
		tot += int(Dati.COMBATTIMENTO[c]["forza"])
	var sch: bool = sel.get("schivata", false)
	if sch:
		tot += int(d["vel"])
	var scudo = scelte.size() == 1 and Dati.COMBATTIMENTO[scelte[0]]["arma"] == "scudo"
	var ok = not scelte.is_empty() and (tot >= int(d["forza"]) or scudo)
	_et(p, "Difesa %d su %d" % [tot, int(d["forza"])], 32, Color(0.5, 1, 0.6) if ok else ORO2, x, y, w, font_c, false, false)
	_et(p, "Lo scudo para tutto ma costa 1 infortunio." if scudo else "Tocca le carte della mano per difenderti.", 16, GRIGIO, x, y + 38, w, font_b, false, false)
	if d.get("schivata", false):
		_btn(p, "Schivata avanzata (+%d): %s" % [int(d["vel"]), "sì" if sch else "no"], 17, x, y + 64, w, 40, func():
			sel["schivata"] = not sch
			sporco = true, true, Color(0.25, 0.75, 0.45) if sch else PIETRA2, null, "velocita")
	_btn(p, "Mi difendo", 22, x, y + h - 112, w, 54, func():
		var r := {"carte": scelte.duplicate()}
		if sch:
			r["schivata"] = true
		rispondi(r), ok, Color(0.25, 0.75, 0.45), null, "si")
	_btn(p, "Non mi difendo", 19, x, y + h - 52, w, 48, func(): rispondi({}), true, ROSSO, null, "chiudi")

const ICO_AZIONI := {"opliti": "oplita", "eroe": "velocita", "impresa": "impresa", "cura": "preparazione", "preghiera": "sacerdote", "talos": "mostro", "sfida": "sfida",
	"risurrezione": "oplita", "sigilla": "sacerdote", "apri_porta": "sfida", "atlante": "oplita", "aiuto_atlante": "forza", "mela": "preparazione", "rosso2": "mostro"}
const ICO_SPECIALI := {"preparazione": "preparazione", "caccia": "caccia", "usurpazione": "usurpazione", "tempio": "tempio", "reclutamento": "reclutamento", "marcia": "marcia", "monumento": "monumento"}
# i colori del regolamento: blu = eserciti, rosso = mostri e caccia, giallo = movimento e controllo delle regioni
const COL_SPECIALI := {"preparazione": Color(0.55, 0.64, 0.74), "caccia": Color(0.85, 0.2, 0.15), "usurpazione": Color(0.95, 0.75, 0.25), "tempio": Color(0.95, 0.75, 0.25), "reclutamento": Color(0.25, 0.55, 0.95), "marcia": Color(0.25, 0.55, 0.95), "monumento": Color(0.85, 0.2, 0.15)}
const BREVI := {"preparazione": "Guarisci, pesca, recluta: 2 scelte", "caccia": "Affronta un mostro qui", "usurpazione": "Con la Gloria prendi la regione", "tempio": "Santuario tuo: +1 sacerdote", "reclutamento": "2 opliti per città, 4 a Sparta", "marcia": "Sposta un intero esercito", "monumento": "Chiude il giro: tutti riprendono le azioni, poi mostri ed evento"}

func _q_turno(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var opz: Array = d["opz"]
	var gruppi := {"normale": [], "ben": [], "art": [], "carta": [], "speciale": []}
	for o in opz:
		gruppi[o["gruppo"]].append(o)
	var altre = gruppi["normale"] + gruppi["ben"] + gruppi["carta"]
	var sp: Array = gruppi["speciale"]
	var largo := w > 480
	var arte: Array = gruppi["art"]
	# in orizzontale le due parti stanno affiancate, altrimenti una sopra l'altra
	var col := 2
	var wn := w * 0.4 if largo else w
	var ws := w * 0.6 - 12 if largo else w
	var rs := ceili((sp.size() - 1) / float(col)) + 1
	var rn := ceili(altre.size() / float(1 if largo else col))
	var ha := 0.0
	if not arte.is_empty():
		ha = 88.0
	var bs: float
	var bn: float
	if largo:
		bs = clampf((h - 40) / rs - 6, 30.0, 74.0)
		bn = clampf((h - 40 - ha) / maxf(1, rn) - 6, 26.0, 56.0)
	else:
		var u := (h - 80 - ha) / (rs * 1.15 + rn)
		bn = clampf(u - 6, 26.0, 52.0)
		bs = clampf((h - 80 - ha - rn * (bn + 6)) / rs - 6, 30.0, 72.0)
	_targhetta(p, "1. Azioni normali" + (" (in quest'ordine)" if motore.rw() else ""), 21, x, y, wn, 32, AZZURRO)
	var yy := y + 38
	if altre.is_empty():
		_et(p, "Nessuna rimasta: scegli l'azione speciale.", 15, GRIGIO, x + 4, yy, wn - 8, font_b, false, false)
		yy += 24
	var cn := 1 if largo else col
	var bw := (wn - (cn - 1) * 6) / cn
	for i in altre.size():
		var o: Dictionary = altre[i]
		var k: String = o["k"]
		var v := {"a": k.get_slice(":", 0), "k": k.get_slice(":", 1)}
		_tessera(p, ICO_AZIONI.get(v["k"], "carta" if v["a"] == "carta" else "gloria") if v["a"] != "normale" or ICO_AZIONI.has(v["k"]) else "gloria", o["n"], "", x + (i % cn) * (bw + 6), yy + (i / cn) * (bn + 6), bw, bn, AZZURRO if v["a"] == "normale" else ORO, func(): rispondi(v), true, _consigliato(v))
	yy += rn * (bn + 6)
	# gli artefatti carichi: le carte stesse sono i comandi
	if not arte.is_empty():
		var aw := minf(58.0, (wn - 6 * 5) / 6.0)
		var i := 0
		for o in arte:
			var a: String = str(o["k"]).get_slice(":", 1)
			var im := _img(p, "carte/" + a, x + i * (aw + 6), yy, aw, 82, func(): rispondi({"a": "art", "k": a}))
			if _consigliato({"a": "art", "k": a}):
				_nove(im, "neon_p", -6, -6, aw + 12, 94, 24, AZZURRO)
			i += 1
		yy += ha
	var xs := x
	if largo:
		xs = x + wn + 12
		yy = y
	else:
		yy = maxf(yy, y + h - 38 - rs * (bs + 6))
	_targhetta(p, "2. Azione speciale: chiude il turno", 21, xs, yy, ws, 32, ROSSO)
	yy += 38
	bw = (ws - 6) / 2.0
	var i := 0
	var tutte := sp.filter(func(o): return not str(o["k"]).ends_with(":monumento")) + sp.filter(func(o): return str(o["k"]).ends_with(":monumento"))
	for o in tutte:
		var k: String = str(o["k"]).get_slice(":", 1)
		var ok := str(o.get("no", "")) == ""
		var v := {"a": "speciale", "k": k}
		var ultimo := k == "monumento"
		var by := yy + (i / col) * (bs + 6) if not ultimo else yy + (rs - 1) * (bs + 6)
		_tessera(p, ICO_SPECIALI.get(k, ""), str(o["n"]), BREVI.get(k, "") if ok else str(o["no"]), xs + (0.0 if ultimo else (i % col) * (bw + 6)), by, ws if ultimo else bw, bs, COL_SPECIALI.get(k, PIETRA2), func(): rispondi(v), ok, _consigliato(v))
		i += 1

# ------------------------------------------------------------------ la striscia in basso: la mia mano, le mie carte, le carte in tavola

func _mano(x: float, y: float, w: float, h: float, cd: Vector2) -> void:
	var g := mano_di
	if ospite:
		g = ospite_g
	if g < 0:
		for i in posti.size():
			if posti[i]["tipo"] == "umano":
				g = i
				break
	if g < 0 or g >= motore.n():
		_targhetta(radice, "Partita fra computer", 18, x, y + 3, minf(w, 260), 25)
		return
	var G: Dictionary = motore.G[g]
	var col: Color = Dati.COLORI.get(G["colore"], ACCIAIO)
	var d := domanda_attiva()
	var mia := not d.is_empty() and _mia(d) and int(d["g"]) == g
	var tipo: String = d.get("tipo", "") if mia else ""
	var gioca := tipo in ["battaglia", "sfida_gioca", "caccia", "difesa", "carte"]
	var n: int = G["mano"].size()
	var altre: int = G["art"].size() + G["ben"].size() + G["tenute"].size()
	# la mano prende quello che le serve, il resto va alle carte personali
	var alt_w := 0.0
	if altre > 0:
		var serve: float = (G["art"].size() + G["tenute"].size()) * (cd.x + 6) + G["ben"].size() * (cd.y + 6)
		alt_w = minf(serve, maxf(w * 0.42, w - maxf(190.0, n * (cd.x + 6)) - 24))
	var mw := w - alt_w - (12 if altre > 0 else 0)
	var passo := minf(cd.x + 6, (mw - cd.x) / maxf(1, n - 1)) if n > 1 else cd.x + 6
	var usata := maxf(150.0, (n - 1) * passo + cd.x)
	_targhetta(radice, "La tua mano %d/%d" % [n, motore.limite_mano(g)] if posti.filter(func(p): return p["tipo"] == "umano").size() <= 1 else "Mano di %s %d/%d" % [motore.chi(g), n, motore.limite_mano(g)], 18, x, y + 3, minf(mw, maxf(usata, 190.0)), 25, ORO if gioca else col)
	var scelte: Array = sel.get("carte", [])
	var cx := x
	for c in G["mano"]:
		var cc: String = c
		var giocabile := false
		match tipo:
			"battaglia", "sfida_gioca":
				giocabile = d["carte"].has(c)
			"caccia":
				for co in d["colpi"]:
					if co["carte"] == [c]:
						giocabile = true
			"carte", "difesa":
				giocabile = d.get("carte", G["mano"]).has(c)
		var su := scelte.has(c)
		var r := _img(radice, "carte/" + c, cx, y + 32 - (16 if su else 0), cd.x, cd.y, func(): _tocca_carta(cc))
		if gioca and not giocabile:
			r.modulate = Color(0.4, 0.4, 0.43)
		if su or (giocabile and gioca):
			_nove(r, "neon_p", -7, -7, cd.x + 14, cd.y + 14, 24, ORO2 if su else AZZURRO)
		cx += passo
	if n == 0:
		_et(radice, "Nessuna carta combattimento.", 15, GRIGIO, x + 4, y + 38, 200, font_b)
	if altre == 0:
		return
	# artefatti, benedizioni e imprese che tengo
	var ax := x + w - alt_w
	if n * (cd.x + 6) + alt_w + 24 < w:
		ax = x + maxf(usata, 190.0) + 18
	_targhetta(radice, "I tuoi poteri", 18, ax, y + 3, maxf(130.0, minf(alt_w, 260.0)), 25, AZZURRO)
	var pezzi := []
	for a in G["art"]:
		pezzi.append([a["id"], cd.x, a["carico"]])
	for b in G["ben"]:
		pezzi.append([b, cd.y, true])
	for q in G["tenute"]:
		pezzi.append([q, cd.x, true])
	var tot := 0.0
	for z in pezzi:
		tot += z[1] + 6
	var k := minf(1.0, alt_w / tot)
	for z in pezzi:
		var id: String = z[0]
		var pw: float = z[1] * k
		var im := _img(radice, "carte/" + id, ax, y + 32, pw, cd.y * (k if k < 1.0 else 1.0), func():
			zoom_carta = id
			sporco = true)
		if not z[2]:
			im.modulate = Color(0.4, 0.4, 0.4)
		ax += pw + 6 * k

# ------------------------------------------------------------------ finestre sopra la mappa

func _tocca_carta(c: String) -> void:
	var d := domanda_attiva()
	if d.is_empty() or not _mia(d):
		zoom_carta = c
		sporco = true
		return
	match d.get("tipo", ""):
		"battaglia", "sfida_gioca":
			if d["carte"].has(c):
				rispondi(c)
			else:
				zoom_carta = c
		"caccia":
			for col in d["colpi"]:
				if col["carte"] == [c]:
					rispondi(col)
					return
			zoom_carta = c
		"carte", "difesa":
			var l: Array = sel.get("carte", [])
			if l.has(c):
				l.erase(c)
			elif d.get("tipo") == "difesa" or l.size() < int(d.get("max", 1)):
				l.append(c)
			sel["carte"] = l
		_:
			zoom_carta = c
	sporco = true

# ------------------------------------------------------------------ finestre sopra la mappa
func _finestra_battaglia(x: float, y: float, w: float, h: float) -> void:
	var B := battaglia_ora
	if not B.has("att"):
		return
	var bw := minf(w - 16, 780.0)
	var bh := minf(h * 0.5, 320.0)
	var p := _cornice(radice, x + (w - bw) / 2, y + h - bh - 8, bw, bh, ROSSO)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r: String = B["r"]
	var d := domanda_attiva()
	var lati := [[int(B["att"]), "Attacca", B.get("ga", []), B.get("fa", {})], [int(B["dif"]), "Difende", B.get("gd", []), B.get("fd", {})]]
	if not d.is_empty() and d.get("tipo", "") in ["battaglia", "sfida_gioca"]:
		lati[0][2] = d["mie"] if int(d["g"]) == int(B["att"]) else d["sue"]
		lati[1][2] = d["mie"] if int(d["g"]) == int(B["dif"]) else d["sue"]
		lati[0][3] = {"f": d["fa"]}
		lati[1][3] = {"f": d["fd"]}
	var lw := bw / 2 - 26
	var ah := (bh - 74) * 0.52
	var fa: int = int(lati[0][3].get("f", 0))
	var fd: int = int(lati[1][3].get("f", 0))
	for i in 2:
		var g: int = lati[i][0]
		var lx := 20 + i * (lw + 12)
		var col: Color = Dati.COLORI.get(motore.G[g]["colore"], GRIGIO)
		_arte(p, "ui/eroe_" + motore.G[g]["eroe"], lx, 56, lw, ah)
		_sfuma(p, lx, 56, lw, ah, Color(col, 0.05), Color(0.02, 0.02, 0.03, 0.9))
		_pan(p, lx, 56, lw, ah, Color(0, 0, 0, 0), col, 2, 8).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_et(p, "%s: %s" % [lati[i][1], motore.chi(g)], 24, BIANCO, lx + 12, 56 + ah - 56, lw - 90, font_c, false, false)
		_dato(p, "forza" if B.get("sfida", false) else "oplita", str(motore.attr(g, "forza") if B.get("sfida", false) else motore.op(r, g)), lx + 12, 56 + ah - 28, 66, 24)
		if not lati[i][3].is_empty():
			var vince := fa > fd if i == 0 else fd >= fa
			_et(p, str(int(lati[i][3]["f"])), 64, ORO2 if vince else Color(0.75, 0.76, 0.8), lx + lw - 86, 56 + ah - 80, 78, font_c, true, false)
		var cw := _carta_dim(90, bh - ah - 82)
		var j := 0
		for c in lati[i][2]:
			_img(p, "carte/" + c, lx + j * minf(cw.x + 4, lw / maxf(1, lati[i][2].size())), 60 + ah + 2, cw.x, cw.y)
			j += 1
	_targhetta(p, ("Sfida in %s" if B.get("sfida", false) else "Battaglia in %s") % Dati.nome(r), 24, bw * 0.2, 16, bw * 0.6, 36, ROSSO)
	if B.has("fine"):
		var f := _cornice(p, bw * 0.15, bh * 0.36, bw * 0.7, 84, ORO)
		_titolo(f, "Vince %s!" % motore.chi(int(B["fine"]["vin"])), 32, 20, 18, bw * 0.7 - 40)

func _finestra_caccia(x: float, y: float, w: float, h: float) -> void:
	var C := caccia_ora
	if not C.has("m"):
		return
	var m: String = C["m"]
	var fer: Array = motore.MO[m]["ferite"]
	var bw := minf(w - 16, 660.0)
	bw = minf(bw, (h - 100) * 1182.0 / 788.0)
	var th := bw * 788.0 / 1182.0
	var p := _pan(radice, x + (w - bw) / 2, y + 8, bw, th + 78, Color(0.05, 0.02, 0.03, 0.95), Color(0.85, 0.22, 0.16), 2, 14)
	_img(p, "mostri/plancia_" + m, 0, 0, bw, th, func():
		mostro_dett = m
		sporco = true)
	_ferite(p, fer, 12, th + 8, bw - 24, 62)
	if C.has("fine"):
		var f := _cornice(p, bw * 0.15, th * 0.38, bw * 0.7, 84, ORO)
		_titolo(f, "Mostro ucciso!" if C["fine"]["esito"] == "successo" else "Caccia finita", 32, 20, 18, bw * 0.7 - 40)

## la striscia delle ferite di un mostro: arma che serve, premio (bordo blu = sacerdote, giallo = artefatto), chi le ha già inflitte

func _scelta_carte(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var p := _pan(radice, x, y, w, h, Color(0.03, 0.04, 0.06, 0.86), Color(0, 0, 0, 0), 0, 0)
	_rtl_adatta(p, "[center][b]%s[/b][/center]" % d["t"], 24, 20, 14, w - 40, 70)
	var opz: Array = d["opz"]
	var n := opz.size()
	var oriz := false
	for o in opz:
		if Dati.BENEDIZIONI.has(str(o.get("img", ""))):
			oriz = true
	var col := mini(n, 4 if not oriz else 3)
	var righe := ceili(n / float(col))
	var cw := (w - 40) / col - 12
	var chh := (h - 110) / righe - 12
	var cd := _carta_dim(cw, chh, oriz)
	if oriz:
		cd = Vector2(minf(cw, chh * 693.0 / 496.0), minf(cw, chh * 693.0 / 496.0) * 496.0 / 693.0)
	var ox := x + (w - col * (cd.x + 12)) / 2.0 - x
	for i in n:
		var o: Dictionary = opz[i]
		var k = o["k"]
		var cx := ox + (i % col) * (cd.x + 12)
		var cy := 96 + (i / col) * (cd.y + 12)
		_img(p, "carte/" + str(o.get("img", k)), cx, cy, cd.x, cd.y, func(): rispondi(k))

func _scelta_eroe(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var p := _pan(radice, x, y, w, h, Color(0.02, 0.025, 0.04, 0.95), Color(0, 0, 0, 0), 0, 0)
	_titolo(p, d["t"], 30, 0, 10, w)
	var opz: Array = d["opz"]
	var n := opz.size()
	var col := n if n <= 4 else ceili(n / 2.0)
	if w / col < 180:
		col = 2
	var righe := ceili(n / float(col))
	var cw := (w - 16) / col - 8
	var chh := (h - 64) / righe - 8
	for i in n:
		var o: Dictionary = opz[i]
		var k = o["k"]
		var b := _quadro(p, 8 + (i % col) * (cw + 8), 58 + (i / col) * (chh + 8), cw, chh, AZZURRO if _consigliato(k) else ORO, 1.0 if _consigliato(k) else 0.6)
		b.gui_input.connect(func(e):
			if _tocco(e):
				rispondi(k))
		var ih := chh * (0.44 if righe == 1 else 0.36)
		_arte(b, "ui/eroe_" + str(k), 7, 7, cw - 14, ih)
		_sfuma(b, 7, 7 + ih * 0.5, cw - 14, ih * 0.5, Color(0, 0, 0, 0), Color(0.03, 0.035, 0.05, 0.95))
		_et(b, o["n"], int(clampf(cw / 6.0, 24.0, 42.0)), BIANCO, 16, 7 + ih - clampf(cw / 6.0, 24.0, 42.0) * 1.2, cw - 32, font_c, false, false)
		_rtl_adatta(b, "[color=#ffe08a][b]Abilità[/b][/color]\n%s\n[color=#ffe08a][b]Bonus iniziale[/b][/color]\n%s\n[color=#8fd8e6]%s[/color]" % [o["d"], o["bonus"], o["consiglio"]], 18, 14, ih + 14, cw - 28, chh - ih - 24)

func _mostra_scena(x: float, y: float, w: float, h: float) -> void:
	var s := scena_ora
	match s.get("tipo", ""):
		"carta", "attacco":
			var img := str(s["img"])
			var oriz := Dati.BENEDIZIONI.has(img)
			var cd := _carta_dim(minf(w * 0.44, 380.0), h * (0.74 if battaglia_ora.is_empty() else 0.94), oriz)
			if oriz:
				cd = Vector2(minf(w * 0.5, 480.0), minf(w * 0.5, 480.0) * 496.0 / 693.0)
			var p := _img(radice, "carte/" + img, x + (w - cd.x) / 2, y + (h - cd.y) / 2 - (20 if s.get("tipo") == "attacco" else 0), cd.x, cd.y)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if s.get("tipo") == "attacco":
				_targhetta(radice, "Forza dell'attacco: %d" % int(s["f"]), 28, x + (w - 360) / 2, y + (h + cd.y) / 2 - 14, 360, 46, ROSSO)
		"dado":
			var sz := 150.0
			var p := _pan(radice, x + (w - 320) / 2, y + h * 0.3, 320, sz + 70, Color(0.05, 0.05, 0.07, 0.92), Color(0.7, 0.3, 0.9), 2, 12)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_img(p, "mostri/" + str(s["m"]), 10, 10, sz * 0.8, sz)
			_img(p, "segnalini/dado_" + str(s["f"]), 170, 20, 130, 130)
			_et(p, Dati.MOSTRI[s["m"]]["n"] + ": " + {"muovi": "si muove", "azione": "attacca", "niente": "niente", "scelta": "muove o attacca"}[s["f"]], 20, CREMA, 0, sz + 22, 320, font_m, true, false)

func _finestra_fine(x: float, y: float, w: float, h: float) -> void:
	var bw := minf(w - 20, 660.0)
	var bh := minf(h - 20, 520.0)
	var p := _cornice(radice, x + (w - bw) / 2, y + (h - bh) / 2, bw, bh, ORO)
	var g = motore.vincitore
	var ah := bh - 236
	if g < 0:
		_titolo(p, "Il cielo crolla!", 44, 24, bh * 0.2, bw - 48)
		_et(p, "Atlante cede e nessuno ha il suo bonus: perdono tutti.", 22, CREMA, 24, bh * 0.38, bw - 48, font_m, true)
	else:
		_arte(p, "ui/eroe_" + motore.G[g]["eroe"], 20, 20, bw - 40, ah + 40)
		_sfuma(p, 20, 20 + ah * 0.4, bw - 40, ah * 0.6 + 40, Color(0, 0, 0, 0), Color(0.03, 0.035, 0.05, 1))
		_titolo(p, "%s vince!" % motore.chi(g), 46, 24, ah - 4, bw - 48)
		_et(p, Motore.NOMI_VITTORIE.get(motore.vittoria, ""), 30, BIANCO, 24, ah + 58, bw - 48, font_c, true, false)
		_et(p, "%s, dopo %d giri" % [motore.nome(g), motore.giro], 18, GRIGIO, 24, ah + 96, bw - 48, font_b, true, false)
	_btn(p, "Rivedi la partita", 22, 28, bh - 92, bw / 2 - 34, 62, _avvia_replay, not foto_iniziale.is_empty(), AZZURRO, null, "mappa")
	_btn(p, "Menu", 22, bw / 2 + 6, bh - 92, bw / 2 - 34, 62, func():
		schermo = "menu"
		sporco = true, true, PIETRA2, null, "menu")

func _dettaglio(w: float, h: float) -> void:
	var g := dettaglio
	var G: Dictionary = motore.G[g]
	var p := _velo(w, h, func(): dettaglio = -1)
	var pw := minf(w * 0.6 if w >= h else w - 90, (h - 290) * 1653.0 / 1182.0)
	var ph := pw * 602.0 / 1653.0
	if G["eroe"] != "":
		_img(p, "eroi/plancia_" + G["eroe"], 20, 20, pw, ph)
	# sotto, la plancia dell'esercito con i segnalini: azioni usate, sacerdoti, attributi
	# le due plance si incastrano come sul tavolo: la parte alta della plancia dell'esercito
	# entra nell'incavo in basso a destra della plancia dell'eroe (496 px sulla scala originale)
	var k := pw / 1653.0
	var ah := pw * 686.0 / 1653.0
	_plancia_armata(p, g, 20, 20 + 496.0 * k, pw, ah)
	ph = 496.0 * k + ah
	var tx := pw + 40
	var vd := w < h
	if vd:
		tx = 20.0
	var sq := _quadro(p, tx, 20 if not vd else ph + 34, w - tx - 20, (h - 40 if h - 40 < ph else ph) if not vd else 330.0, Dati.COLORI.get(G["colore"], ORO), 0.7)
	sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targhetta(sq, motore.chi(g) + ("" if motore.chi(g) == str(G["nome"]) else " - " + str(G["nome"])), 26, 14, 14, w - tx - 20 - (28 if vd else 84), 42, Dati.COLORI.get(G["colore"], ORO))
	var righe := []
	for a in Dati.ATTR:
		righe.append("%s: %d%s" % [Dati.NOMI_ATTR[a], motore.base(g, a), " (infortunio: vale 1)" if G["inf"][a] else ""])
	righe.append("Sacerdoti nella riserva: %d (totale con quelli sui monumenti: %d/4)" % [int(G["sac"]), motore.sacerdoti_tot(g)])
	righe.append("Regioni controllate: %s" % ", ".join(motore.regioni_di(g).map(func(r): return Dati.nome(r))))
	righe.append("Segnalini Gloria: %s" % (", ".join(G["glorie"].map(func(t): return Dati.TERRE[t]["n"])) if not G["glorie"].is_empty() else "nessuno"))
	righe.append("Mostri uccisi: %s" % (", ".join(G["trofei"].map(func(m): return Dati.MOSTRI[m]["n"])) if not G["trofei"].is_empty() else "nessuno"))
	righe.append("Azioni speciali usate in questo giro: %s" % (", ".join(G["usate"].keys().map(func(a): return Dati.AZIONI[a]["n"])) if not G["usate"].is_empty() else "nessuna"))
	if int(G.get("ori", 0)) > 0:
		righe.append("Oricalco: %d" % int(G["ori"]))
	var testi_pot: Array = Dati.E.get("POTENZIAMENTI", {}).get(G["colore"], [])
	for i in G.get("pot", []):
		if int(i) < testi_pot.size():
			righe.append("Potenziamento: %s" % Dati.pulito(testi_pot[int(i)]))
	_rtl_adatta(sq, "\n".join(righe), 19, 18, 68, sq.size.x - 36, sq.size.y - 82, CREMA, 11).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var y := ph + 40 if not vd else ph + 380
	var cw := _carta_dim(150, h - y - 40)
	var x := 20.0
	for a in G["art"]:
		_img(p, "carte/" + a["id"], x, y, cw.x, cw.y).modulate = Color.WHITE if a["carico"] else Color(0.45, 0.45, 0.45)
		x += cw.x + 10
	for b in G["ben"]:
		_img(p, "carte/" + b, x, y, cw.y * 1.4, cw.y)
		x += cw.y * 1.4 + 10
	for q in G["tenute"]:
		_img(p, "carte/" + q, x, y, cw.x, cw.y)
		x += cw.x + 10

## la plancia dell'esercito con i segnalini sopra (coordinate della plancia originale, 1653 x 686)
func _plancia_armata(p: Control, g: int, x: float, y: float, w: float, h: float) -> void:
	var G: Dictionary = motore.G[g]
	var col := str(G["colore"])
	if col == "":
		return
	_img(p, "armate/plancia_" + col, x, y, w, h, Callable(), TextureRect.STRETCH_SCALE)
	var k := w / 1653.0
	var tinta: Color = Dati.COLORI.get(col, GRIGIO)
	var celle := {"preparazione": Rect2(80, 155, 192, 233), "caccia": Rect2(275, 155, 203, 233), "usurpazione": Rect2(482, 155, 206, 233),
		"tempio": Rect2(80, 392, 192, 238), "reclutamento": Rect2(275, 392, 203, 238), "marcia": Rect2(482, 392, 206, 238)}
	for a in celle:
		if not G["usate"].has(a):
			continue
		var r: Rect2 = celle[a]
		# segnalino «azione usata» al centro della casella, come sul tavolo
		var d := minf(r.size.x, r.size.y) * 0.62 * k
		var c := Vector2(x, y) + (r.position + r.size / 2) * k
		_img(p, "segnalini/azione_usata", c.x - d / 2, c.y - d / 2, d, d)
	# sacerdoti nella riserva: i primi spazi accesi
	var xs := [605.0, 713.0, 821.0, 929.0]
	for i in 4:
		if i >= int(G["sac"]):
			continue
		var d := 70.0 * k
		var c := Vector2(x, y) + Vector2(xs[i], 72) * k
		var sg := _pan(p, c.x - d / 2, c.y - d / 2, d, d, Color(tinta.lightened(0.25), 0.55), Color(1, 1, 0.9, 0.9), 2, int(d / 2))
		sg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# attributi: il segnalino sul valore attuale (rosso se c'è un infortunio)
	var cx := {"comando": 1108.0, "forza": 1308.0, "velocita": 1510.0}
	for a in cx:
		var v := clampi(motore.attr(g, a), 1, 5)
		var cy := 510.0 - (v - 1) * 106.5
		var d := 118.0 * k
		var c := Vector2(x, y) + Vector2(cx[a], cy) * k
		var ferito: bool = G["inf"][a]
		var sg := _pan(p, c.x - d / 2, c.y - d / 2, d, d, Color(0, 0, 0, 0), Color(1, 0.35, 0.3) if ferito else ORO2, maxi(3, int(9 * k)), int(d / 2))
		sg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ferito and motore.base(g, a) != v:
			var b := clampi(motore.base(g, a), 1, 5)
			var c2 := Vector2(x, y) + Vector2(cx[a], 510.0 - (b - 1) * 106.5) * k
			var s2 := _pan(p, c2.x - d / 2, c2.y - d / 2, d, d, Color(0, 0, 0, 0), Color(ORO2, 0.45), maxi(2, int(5 * k)), int(d / 2))
			s2.mouse_filter = Control.MOUSE_FILTER_IGNORE

## scheda di un mostro: la sua plancia grande, le ferite (fatte e da fare, con i premi) e le evoluzioni in gioco
func _mostro_dettaglio(w: float, h: float) -> void:
	var m := mostro_dett
	var M: Dictionary = motore.MO[m]
	var p := _velo(w, h, func(): mostro_dett = "")
	var pw := minf(w * 0.62 if w >= h else w - 90, (h - 220) * 1182.0 / 788.0)
	var ph := pw * 788.0 / 1182.0
	_img(p, "mostri/plancia_" + m, 20, 20, pw, ph)
	var tx := pw + 40
	var tw := w - tx - 20
	if w < h:
		tx = 20.0
		tw = w - 40
	var gy := 20.0 if w >= h else ph + 190.0
	_titolo(p, Dati.MOSTRI[m]["n"], 40, tx, gy, tw - (60 if w >= h else 0))
	var dove: String = Dati.nome(M["reg"]) if M["reg"] != "" else "non è sulla mappa"
	if not M.get("rotta", []).is_empty():
		dove = "rotta marittima " + motore.nome_rotta(M["rotta"])
	var righe := ["Si trova in: " + dove]
	var fatte := 0
	for f in M["ferite"]:
		if int(f[2]) >= 0:
			fatte += 1
	righe.append("Ferite: %d fatte su %d" % [fatte, M["ferite"].size()])
	var chi := {}
	for f in M["ferite"]:
		if int(f[2]) >= 0:
			chi[int(f[2])] = chi.get(int(f[2]), 0) + 1
	for g in chi:
		righe.append("  %d da %s" % [chi[g], motore.chi(g)])
	righe.append("Bordo blu: premio sacerdote. Bordo giallo: premio artefatto.")
	_et(p, "\n".join(righe), 20, CREMA, tx, gy + 64, tw)
	# evoluzioni con regola nuova: le loro carte
	var ev := []
	for e in Dati.EVENTI_MOSTRO.values():
		if e["mostro"] == m and e["evolve"].has("regola") and M["evol"].has(e["evolve"]["regola"]):
			ev.append(e["id"])
	if not ev.is_empty():
		_targhetta(p, "Evoluzioni in gioco", 22, tx, gy + 290, minf(tw, 360), 34, ROSSO)
		var cd := _carta_dim(minf(190.0, tw / 2.0), h - gy - 360)
		var i := 0
		for e in ev:
			var ee: String = e
			_img(p, "carte/" + e, tx + i * (cd.x + 10), gy + 334, cd.x, cd.y, func():
				zoom_carta = ee
				sporco = true)
			i += 1
	_ferite(p, M["ferite"], 20, ph + 44, pw, 96.0)
	var nx := 20.0
	var fw := minf(96.0, pw / maxf(1, M["ferite"].size()) - 5)
	for f in M["ferite"]:
		_et(p, Dati.NOMI_ARMI[f[0]], 17, GRIGIO, nx - 4, ph + 48 + fw, fw + 8, font_c, true, false)
		nx += fw + 5

func _diario(w: float, h: float) -> void:
	var p := _velo(w, h, func(): mostra_diario = false, 0.6)
	var dw := minf(w - 40, 820.0)
	var q := _cornice(p, (w - dw) / 2, TOP + 10, dw, h - TOP - 30, ORO)
	_targhetta(q, "Diario della partita", 28, dw * 0.2, 24, dw * 0.6, 42, ORO)
	_righe_diario(q, 32, 80, dw - 64, h - TOP - 30 - 108)

## tutte le carte che valgono per tutti: imprese, tempio, carte scoperte e moduli. [id, didascalia, gruppo]

func _carte_moduli() -> Array:
	var l := []
	var X: Dictionary = motore.X
	if X.get("cal", "") != "":
		l.append([X["cal"], "Calamità in corso"])
	if X.has("sparta"):
		l.append([X["sparta"], "Carta di Sparta"])
	for c in X.get("scop_co", []):
		l.append([c, "Costrutto (%d oricalco)" % int(Motore.dati_di("COSTRUTTI", c)["costo"])])
	for c in X.get("opp", []):
		l.append([c, "Opportunità"])
	for c in X.get("muse_scop", []):
		l.append([c, "Musa scoperta (Apollo)"])
	for g in motore.n():
		var mu: Dictionary = motore.G[g].get("musa", {})
		if not mu.is_empty():
			l.append([mu["id"], "Musa di %s" % motore.chi(g)])
	for c in X.get("rel_scop", []):
		l.append([c, "Reliquia scoperta (Efesto)"])
	if X.has("atlante_op"):
		l.append(["", "Atlante: %d mele nel giardino%s" % [int(X.get("mele", 0)), (", sovraccarico %d" % int(X["sovraccarico"])) if int(X.get("sovraccarico", -1)) >= 0 else ""]])
	return l

func _moduli(w: float, h: float) -> void:
	var p := _velo(w, h, func(): mostra_moduli = false)
	var l := _carte_tavola()
	_titolo(p, "Carte in tavola", 38, 70, 14, w - 140)
	if l.is_empty():
		return
	# quante colonne fanno le carte più grandi
	var best := 0.0
	var col := 1
	for c in range(1, l.size() + 1):
		var ww := minf((w - 30) / c - 12, ((h - 90) / ceilf(l.size() / float(c)) - 36) * 0.716)
		if ww > best:
			best = ww
			col = c
	var cw := best
	var chh := cw / 0.716
	var x0 := (w - col * (cw + 12)) / 2
	for i in l.size():
		var id: String = l[i][0]
		var x := x0 + (i % col) * (cw + 12)
		var y := 80 + (i / col) * (chh + 36)
		if id == "":
			_et(p, l[i][1], 22, ORO2, x, y + chh * 0.35, cw, font_m, true, true)
			continue
		_img(p, "carte/" + id, x, y, cw, chh, func():
			mostra_moduli = false
			zoom_carta = id
			sporco = true)
		_et(p, l[i][1], 19, ORO2, x, y + chh + 4, cw, font_c, true, false)

func _zoom(w: float, h: float) -> void:
	var p := _velo(w, h, func(): zoom_carta = "")
	var nome := zoom_carta
	var path := "carte/" + nome
	if nome.begins_with("plancia_"):
		path = "mostri/" + nome
	var tx := _tex(path)
	if tx:
		var r := minf(w * 0.9 / tx.get_width(), h * 0.85 / tx.get_height())
		var s := Vector2(tx.get_width(), tx.get_height()) * r
		_img(p, path, (w - s.x) / 2, (h - s.y) / 2, s.x, s.y)
		# carta Tempio Reworked: il premio dell'Oracolo di questa partita si scrive nel riquadro vuoto
		if nome.begins_with("tempio_tr") and not motore.premio_oracolo.is_empty():
			var x0 := (w - s.x) / 2
			var y0 := (h - s.y) / 2
			var rt := _rtl_adatta(p, "[center]" + Dati.bb(motore.premio_oracolo["testo"]) + "[/center]", 40, x0 + s.x * 0.43, y0 + s.y * 0.68, s.x * 0.5, s.y * 0.23)
			rt.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _sipario(w: float, h: float) -> void:
	var p := _velo(w, h, func(): sipario = -1, 0.88)
	var bw := minf(w - 40, 680.0)
	var g := sipario
	var col: Color = Dati.COLORI.get(motore.G[g]["colore"], ORO)
	var q := _cornice(p, (w - bw) / 2, h * 0.28, bw, 300, col)
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	_titolo(q, "Tocca a %s" % motore.chi(g), 42, 24, 40, bw - 48)
	_et(q, "Passa lo schermo a %s." % motore.nome(g), 22, CREMA, 24, 118, bw - 48, font_b, true)
	_btn(q, "Vedi le tue carte", 24, bw * 0.2, 196, bw * 0.6, 64, func():
		sipario = -1
		sporco = true, true, col, null, "carta")

func _avvia_replay() -> void:
	if foto_iniziale.is_empty():
		return
	var ombra = Motore.new()
	ombra.finti = true
	add_child(ombra)
	ombra.applica_foto(foto_iniziale.duplicate(true))
	replay = {"m": ombra, "i": 0, "t": 0.0, "l": motore.storia.duplicate()}
	mappa2d.aggiorna(ombra)
	if mappa3d:
		mappa3d.aggiorna(ombra)
	_annuncio("Replay della partita", "%d mosse" % replay["l"].size())

func _passo_replay(d: float) -> void:
	replay["t"] += d
	var ogni := 0.22
	while replay["t"] >= ogni and replay["i"] < replay["l"].size():
		replay["t"] -= ogni
		var e: Dictionary = replay["l"][replay["i"]]
		replay["i"] += 1
		var m: Motore = replay["m"]
		match e["t"]:
			"op":
				m.metti_opliti(e["da"], int(e["g"]), -int(e["n"]))
				m.metti_opliti(e["a"], int(e["g"]), int(e["n"]))
			"rec":
				m.metti_opliti(e["r"], int(e["g"]), int(e["n"]))
			"morte":
				m.metti_opliti(e["r"], int(e["g"]), -int(e["n"]))
				mappa2d.lampo(e["r"], "morte")
			"ctrl":
				m.R[e["r"]]["ctrl"] = int(e["g"])
			"tempio":
				m.R[e["r"]]["tempio"] = true
			"eroe":
				m.G[int(e["g"])]["pos"] = e["a"]
			"mo":
				m.MO[e["m"]]["reg"] = e["a"]
			"mon":
				m.MON[e["m"]]["liv"] = int(m.MON[e["m"]]["liv"]) + 1
			"bat":
				mappa2d.lampo(e["r"], "battaglia")
				if mappa3d:
					mappa3d.lampo(e["r"], "battaglia")
		mappa2d.aggiorna(m)
		if mappa3d:
			mappa3d.aggiorna(m)
	if replay["i"] >= replay["l"].size():
		replay["m"].queue_free()
		replay = {}
		mappa2d.aggiorna(motore)
		if mappa3d:
			mappa3d.aggiorna(motore)

# ================================================================== regolamento e guida
var pagina_regole := 0

func _apri_regole(p: int) -> void:
	pagina_regole = p
	set_meta("torna", schermo)
	schermo = "regole"
	sporco = true

func _regole(w: float, h: float) -> void:
	_pan(radice, 0, 0, w, h, NOTTE, Color(0, 0, 0, 0), 0, 0)
	var pagine := Regole.pagine()
	var vert := w < h
	# tre capitoli: guida, regole della scatola, Reworked
	var cap := {"guida": [], "base": [], "rw": []}
	for i in pagine.size():
		var t: String = pagine[i]["t"]
		if t.begins_with("Reworked"):
			cap["rw"].append(i)
		elif i == 0 or t.begins_with("Guida") or t in ["Strategie", "La versione digitale"]:
			cap["guida"].append(i)
		else:
			cap["base"].append(i)
	var ora := "guida"
	for k in cap:
		if cap[k].has(pagina_regole):
			ora = k
	var bar := 64.0
	_img(radice, "ui/barra", 0, 0, w, bar, Callable(), TextureRect.STRETCH_TILE)
	var gui: bool = get_meta("torna", "") == "guidata"
	_btn(radice, "Indietro" if not gui else "Menu", 20, 8, 7, 150, 50, func():
		schermo = get_meta("torna", "menu") if not gui else "menu"
		if schermo == "regole":
			schermo = "menu"
		sporco = true, true, PIETRA2, null, "indietro")
	var vw := minf(w - 176 - (300 if gui else 0), 640.0)
	_scelta_voci(radice, [["guida", "Guida"], ["base", "Regole base"], ["rw", "Reworked"]], ora, 170, 7, vw, 50, 20, func(k): pagina_regole = cap[k][0])
	if gui:
		_btn(radice, "Inizia la partita", 21, w - 288, 7, 280, 50, func():
			set_meta("torna", "menu")
			_inizia_partita(), true, ROSSO, null, "sfida")
	var l: Array = cap[ora]
	var lw := clampf(w * 0.23, 230.0, 330.0)
	var pr := Rect2(lw + 6, bar + 6, w - lw - 12, h - bar - 12)
	if vert:
		# in verticale l'indice sta sopra la pagina, su tre colonne
		var c := 3
		var rr := ceili(l.size() / float(c))
		for i in l.size():
			var k: int = l[i]
			_btn(radice, _titolo_breve(pagine[k]["t"]), 15, 6 + (i % c) * (w - 10) / c, bar + 6 + (i / c) * 44, (w - 10) / c - 5, 40, func():
				pagina_regole = k
				sporco = true, true, ORO if k == pagina_regole else PIETRA2)
		pr = Rect2(6, bar + 10 + rr * 44, w - 12, h - bar - 16 - rr * 44)
	else:
		var bh := clampf((h - bar - 10) / l.size() - 4, 30.0, 54.0)
		for i in l.size():
			var k: int = l[i]
			_btn(radice, _titolo_breve(pagine[k]["t"]), 18 if bh > 38 else 16, 6, bar + 8 + i * (bh + 4), lw - 6, bh, func():
				pagina_regole = k
				sporco = true, true, ORO if k == pagina_regole else PIETRA2)
	_pagina_regole(pr, pagine)

func _pagina_regole(r: Rect2, pagine: Array) -> void:
	var pg: Dictionary = pagine[pagina_regole]
	var w := r.size.x
	var h := r.size.y
	var p := _cornice(radice, r.position.x, r.position.y, w, h, ORO)
	_targhetta(p, pg["t"], 28, 30, 24, w - 60, 46, ORO)
	var x := 36.0
	var cw := w - 72
	var img_w := 0.0
	if pg.has("img"):
		var tx := _tex(pg["img"])
		if tx:
			img_w = minf(cw * 0.32, 380.0)
			var ih := minf(img_w * tx.get_height() / tx.get_width(), h - 180)
			_img(p, pg["img"], x + cw - img_w, 88, img_w, ih)
	_rtl_adatta(p, pg["c"], 22, x, 88, cw - img_w - (24 if img_w > 0 else 0), h - 88 - 92, CREMA, 12)
	if pagina_regole < pagine.size() - 1:
		_btn(p, "Avanti", 20, w - 28 - 190, h - 80, 190, 54, func():
			pagina_regole += 1
			sporco = true, true, ROSSO)
	if pagina_regole > 0:
		_btn(p, "Precedente", 20, 28, h - 80, 190, 54, func():
			pagina_regole -= 1
			sporco = true)
	_et(p, "%d di %d" % [pagina_regole + 1, pagine.size()], 22, GRIGIO, w / 2 - 80, h - 66, 160, font_c, true, false)

func _inizia_guidata() -> void:
	# partita guidata: 2 giocatori (tu contro il computer), consigliere sempre acceso, prima le pagine della guida
	consigli = true
	num_giocatori = 2
	posti_conf[0] = {"nome": "Tu", "tipo": "umano"}
	posti_conf[1] = {"nome": "Computer", "tipo": "ia"}
	_apri_regole(0)
	set_meta("torna", "guidata")

# ================================================================== partita online
func _apri_sala() -> void:
	stanza_posti = {}
	schermo = "sala"
	rete.avvia("")
	sporco = true

func _sala(w: float, h: float) -> void:
	_sfondo(w, h, 0.3)
	var cw := minf(760.0, w * 0.92)
	var x := (w - cw) / 2
	var y := h * 0.06
	_cornice(radice, x - 36, y - 22, cw + 72, h - 26 - y + 22, AZZURRO).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo(radice, "Stanza online", 48, 0, y, w)
	y += 76
	if rete.codice == "":
		_et(radice, "Apro la stanza...", 24, CREMA, x, y, cw, font_m, true)
		return
	_et(radice, "Codice della stanza", 22, GRIGIO, x, y, cw, font_c, true, false)
	_et(radice, " ".join(rete.codice.split("")), 76, ORO2, x, y + 18, cw, font_c, true, false)
	y += 124
	_et(radice, "Chi gioca online apre questo link (o il gioco e «Entra in una partita online» con il codice):", 18, CREMA, x, y, cw, font_b, true)
	y += 54
	_et(radice, rete.url_casa, 17, AZZURRO, x, y, cw, font_b, true)
	y += 34
	_btn(radice, "Copia il link", 20, x + cw / 2 - 150, y, 300, 50, func(): rete.copia(rete.url_casa), true, AZZURRO, null, "online")
	y += 70
	var attesi := posti_conf.slice(0, num_giocatori).filter(func(p): return p["tipo"] == "online").size()
	_et(radice, "Giocatori online entrati: %d di %d" % [stanza_posti.size(), attesi], 22, CREMA, x, y, cw, font_m, true)
	y += 40
	for s in stanza_posti:
		_et(radice, "- " + str(stanza_posti[s]["nome"]), 20, ORO2, x, y, cw, font_b, true)
		y += 32
	_btn(radice, "Indietro", 22, x, h - 116, 200, 60, func():
		schermo = "nuova"
		sporco = true)
	_btn(radice, "INIZIA LA PARTITA", 26, x + cw - 380, h - 116, 380, 60, _inizia_online, stanza_posti.size() >= attesi, ROSSO)
	_pubblica_sala()

func _pubblica_sala() -> void:
	var l := []
	for s in stanza_posti:
		l.append({"s": s, "n": stanza_posti[s]["nome"]})
	rete.stato({"v": versione, "fase": "sala", "g": l})

func _inizia_online() -> void:
	var conf := []
	var slots := stanza_posti.keys()
	slots.sort()
	var j := 0
	for i in num_giocatori:
		var c: Dictionary = posti_conf[i].duplicate()
		if c["tipo"] == "online" and j < slots.size():
			c["slot"] = slots[j]
			c["uid"] = stanza_posti[slots[j]]["uid"]
			c["nome"] = stanza_posti[slots[j]]["nome"]
			j += 1
		elif c["tipo"] == "online":
			c["tipo"] = "ia"
		conf.append(c)
	_inizia_partita(conf)

func _registra_eventi() -> void:
	eventi_host = []
	for sg in motore.get_signal_list():
		var nome: String = sg["name"]
		if not SEGNALI_EV.has(nome):
			continue
		var n: int = sg["args"].size()
		var f: Callable
		match n:
			0: f = func(): _rec(nome, [])
			1: f = func(a): _rec(nome, [a])
			2: f = func(a, b): _rec(nome, [a, b])
			3: f = func(a, b, c): _rec(nome, [a, b, c])
			4: f = func(a, b, c, d): _rec(nome, [a, b, c, d])
			_: continue
		motore.connect(nome, f)

func _rec(nome: String, args: Array) -> void:
	seq_ev += 1
	eventi_host.append({"n": seq_ev, "s": nome, "a": JSON.from_native(args)})
	if eventi_host.size() > 24:
		eventi_host.pop_front()

func _pubblica() -> void:
	if ospite or not rete.web or rete.codice == "" or motore == null or motore.G.is_empty():
		return
	if not posti.any(func(p): return p["tipo"] == "online"):
		return
	var seg := {}
	var slot := {}
	for g in posti.size():
		if posti[g]["tipo"] != "online":
			continue
		var s := int(posti[g]["slot"])
		var x := {"mano": motore.G[g]["mano"], "dom": motore.domande_di(g)}
		seg[str(g)] = Dati.vela(JSON.stringify(x), str(posti[g]["uid"]) + ":" + rete.codice)
		slot[str(g)] = s
	var pend := {}
	for g in motore.n():
		if not motore.domande_di(g).is_empty():
			pend[str(g)] = true
	var gp := []
	for x in posti:
		gp.append({"tipo": x["tipo"], "slot": x.get("slot", -1), "nome": x["nome"]})
	var ult := []
	for r in diario.slice(maxi(0, diario.size() - 12)):
		ult.append(r)
	rete.stato({"v": versione, "fase": "gioco", "F": JSON.from_native(motore.foto_pubblica()), "seg": seg, "slot": slot,
		"pend": pend, "gp": gp, "log": ult, "E": eventi_host, "T": JSON.from_native(motore.T)})

func _evento(e: Dictionary) -> void:
	match e.get("e", ""):
		"pronto":
			var s := str(e.get("salvato", ""))
			if s != "" and salvato.is_empty():
				var d = JSON.parse_string(s)
				if d is Dictionary and d.has("stato"):
					salvato = d
			sporco = true
		"stanza":
			if schermo == "sala":
				_pubblica_sala()
			sporco = true
		"posto":
			var s := int(e.get("s", -1))
			if s < 0 or str(e.get("uid", "")) == "":
				return
			stanza_posti[s] = {"uid": str(e["uid"]), "nome": str(e.get("nome", "?")).left(16)}
			if motore != null and schermo == "tavolo":
				# rientro in una partita ripresa
				for g in posti.size():
					if posti[g]["tipo"] == "online" and str(posti[g].get("uid", "")) == str(e["uid"]):
						posti[g]["slot"] = s
				_pubblica()
			rete.suono("tocca")
			sporco = true
		"via":
			stanza_posti.erase(int(e.get("s", -1)))
			sporco = true
		"atto":
			_atto(int(e.get("s", -1)), str(e.get("k", "")), str(e.get("v", "")))
		"seduto":
			ospite_slot = int(e.get("slot", -1))
			ospite_stato = "seduto"
			rete.salva("loh_nome", ospite_nome)
			sporco = true
		"errore_stanza":
			ospite_stato = "errore:" + str(e.get("msg", ""))
			sporco = true
		"cacciato":
			if ospite:
				ospite_stato = "errore:Chi ospita ti ha tolto dalla partita."
				schermo = "entra"
				sporco = true
		"gioco":
			if ospite:
				_gioco_ospite(str(e.get("d", "")))

func _normalizza(v):
	if v is float and v == floor(v):
		return int(v)
	if v is Array:
		return v.map(func(x): return _normalizza(x))
	if v is Dictionary:
		var r := {}
		for k in v:
			r[k] = _normalizza(v[k])
		return r
	return v

func _atto(slot: int, k: String, v: String) -> void:
	if motore == null or k != "r":
		return
	var g := -1
	for i in posti.size():
		if posti[i]["tipo"] == "online" and int(posti[i].get("slot", -1)) == slot:
			g = i
	if g < 0:
		return
	var d = JSON.parse_string(Dati.svela(v, str(posti[g]["uid"]) + ":" + rete.codice))
	if not (d is Dictionary):
		return
	var id := int(d.get("q", -1))
	if motore.aperte.has(id) and int(motore.aperte[id]["g"]) == g:
		motore.rispondi(id, _normalizza(d.get("v")))

func _entra(w: float, h: float) -> void:
	_sfondo(w, h, 0.3)
	var bw := minf(620.0, w * 0.9)
	var x := (w - bw) / 2.0
	var y := h * 0.08
	_cornice(radice, x - 36, y - 24, bw + 72, minf(h - y, 640.0), AZZURRO).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo(radice, "Partita online", int(minf(50.0, w / 14.0)), x, y, bw)
	y += 90
	_et(radice, "Vedi il tavolo qui e decidi qui. La partita la tiene aperta chi ospita.", 20, CREMA, x, y, bw, font_b, true)
	y += 70
	if ospite_stato == "seduto":
		_et(radice, "Sei al tavolo nella stanza %s. Aspetta che chi ospita inizi la partita." % rete.codice, 24, ORO2, x, y, bw, font_m, true)
		y += 80
		for g in ospite_sala:
			_et(radice, "- " + str(g.get("n", "")), 20, CREMA, x, y, bw, font_b, true)
			y += 32
		return
	var le_c := _campo(radice, ospite_codice, "Codice della stanza (4 lettere)", x, y, bw, 60, 28, 4, true)
	y += 74
	var le_n := _campo(radice, ospite_nome, "Il tuo nome", x, y, bw, 60, 28, 16, true)
	y += 80
	if ospite_stato.begins_with("errore:"):
		_et(radice, ospite_stato.substr(7), 22, Color(1, 0.6, 0.5), x, y, bw, font_b, true)
		y += 40
	elif ospite_stato == "entro":
		_et(radice, "Mi collego...", 22, CREMA, x, y, bw, font_b, true)
		y += 40
	if not rete.web:
		_et(radice, "La partita online funziona nella versione web (GitHub Pages).", 20, Color(1, 0.6, 0.5), x, y, bw, font_b, true)
		y += 40
	_btn(radice, "ENTRA", 30, x, y, bw, 70, func():
		ospite_codice = le_c.text.strip_edges().to_upper()
		ospite_nome = le_n.text.strip_edges()
		if ospite_codice.length() != 4 or ospite_nome == "":
			ospite_stato = "errore:Scrivi il codice della stanza e il tuo nome."
			sporco = true
			return
		ospite = true
		ospite_stato = "entro"
		visto_ev = -1
		rete.entra(ospite_codice, ospite_nome)
		sporco = true, rete.web and ospite_stato != "entro", ROSSO)
	y += 90
	_btn(radice, "Menu", 22, x, y, 200, 56, func():
		ospite = false
		ospite_stato = ""
		schermo = "menu"
		sporco = true)

## chi gioca online: arriva lo stato della partita e si rimette il tavolo come lo vede chi ospita
func _gioco_ospite(testo: String) -> void:
	var d = JSON.parse_string(testo)
	if not (d is Dictionary):
		return
	if str(d.get("fase", "")) == "sala":
		ospite_sala = d.get("g", [])
		sporco = true
		return
	if not d.has("F"):
		return
	var io_g := -1
	var slots: Dictionary = d.get("slot", {})
	for k in slots:
		if int(slots[k]) == ospite_slot:
			io_g = int(k)
	var seg := {}
	if io_g >= 0 and d.get("seg", {}).has(str(io_g)):
		var x = JSON.parse_string(Dati.svela(str(d["seg"][str(io_g)]), rete.uid + ":" + rete.codice))
		if x is Dictionary:
			seg = _normalizza(x)
	if motore == null or schermo != "tavolo":
		_nuovo_motore()
		schermo = "tavolo"
		posti = []
		for x in d.get("gp", []):
			posti.append({"tipo": str(x.get("tipo", "ia")), "nome": str(x.get("nome", "")), "slot": int(x.get("slot", -1))})
	ospite_g = io_g
	mano_di = io_g
	var foto = _normalizza(JSON.to_native(d["F"]))
	if not (foto is Dictionary):
		return
	motore.applica_foto(foto)
	var t = JSON.to_native(d.get("T", {}))
	if t is Dictionary:
		motore.T = _normalizza(t)
	if io_g >= 0:
		motore.G[io_g]["mano"] = seg.get("mano", [])
	motore.aperte = {}
	var mie := []
	for q in seg.get("dom", []):
		if q is Dictionary:
			motore.aperte[int(q["id"])] = q
			mie.append(q)
	var nuove := []
	for q in mie:
		if not domande_schermo.any(func(v): return int(v["id"]) == int(q["id"])):
			nuove.append(q)
	domande_schermo = domande_schermo.filter(func(v): return motore.aperte.has(int(v["id"])))
	domande_schermo.append_array(nuove)
	if not nuove.is_empty():
		_nuova_domanda(domande_schermo[0])
		rete.suono("turno")
	diario = []
	for r in d.get("log", []):
		diario.append(r)
	var ev: Array = d.get("E", [])
	if visto_ev < 0:
		for e in ev:
			visto_ev = maxi(visto_ev, int(e["n"]))
		visto_ev = maxi(visto_ev, 0)
	else:
		for e in ev:
			if int(e["n"]) <= visto_ev:
				continue
			visto_ev = int(e["n"])
			var a = JSON.to_native(e["a"])
			if a is Array:
				motore.callv("emit_signal", [str(e["s"])] + a)
	mappa2d.aggiorna(motore)
	if mappa3d:
		mappa3d.aggiorna(motore)
	sporco = true

# ================================================================== prove automatiche (online e screenshot)
## prova della partita online nel browser: ?sala_prova=1 (chi ospita, posto 1 online e gli altri al computer)
## e ?s=CODICE&entra_subito&nome=... (chi entra; con autotu risponde da solo come farebbe il computer)
func _prova_online() -> void:
	if par.has("sala_prova"):
		num_giocatori = int(par.get("giocatori", "3"))
		posti_conf[0] = {"nome": "Ospite", "tipo": "online"}
		for i in range(1, 4):
			posti_conf[i] = {"nome": "Computer %d" % i, "tipo": "ia"}
		while rete.web and not rete.pronto_rete():
			await get_tree().create_timer(0.3).timeout
		_apri_sala()
		while stanza_posti.is_empty():
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(1.0).timeout
		_inizia_online()
		if par.has("lento"):
			motore.lento = float(par["lento"])
		return
	ospite_nome = str(par.get("nome", "Ospite"))
	while rete.web and not rete.pronto_rete():
		await get_tree().create_timer(0.3).timeout
	ospite = true
	ospite_stato = "entro"
	visto_ev = -1
	rete.entra(ospite_codice, ospite_nome)
	sporco = true
	if par.has("autotu"):
		var attesa := float(par["autotu"])
		while true:
			await get_tree().create_timer(attesa).timeout
			var d := domanda_attiva()
			if d.is_empty() or motore == null:
				continue
			var v = ia.decidi(int(d["g"]), d)
			rispondi(v)


func _prova(cosa: String) -> void:
	await get_tree().process_frame
	match cosa:
		"menu":
			pass
		"umano":
			posti_conf[0] = {"nome": "Stefano", "tipo": "umano"}
			num_giocatori = int(par.get("n", "3"))
			_inizia_partita()
			# risposte automatiche fino al passo richiesto, poi resta ferma sulla domanda
			var passi := int(par.get("passi", "0"))
			if par.has("veloce"):
				motore.lento = 0.0
			while passi > 0 and not motore.fine:
				await get_tree().create_timer(0.4 if not par.has("veloce") else 0.01).timeout
				var d := domanda_attiva()
				if d.is_empty():
					continue
				sporco = true
				await get_tree().process_frame
				await get_tree().process_frame
				rispondi(ia.decidi(int(d["g"]), d))
				passi -= 1
			print("PROVA: fine=%s giro=%d vincitore=%d %s" % [motore.fine, motore.giro, motore.vincitore, motore.vittoria])
		"tavolo", "3d", "battaglia", "caccia":
			posti_conf[0] = {"nome": "Stefano", "tipo": "umano"}
			num_giocatori = int(par.get("n", "4"))
			while posti_conf.size() < num_giocatori:
				posti_conf.append({"nome": "Avversario %d" % posti_conf.size(), "tipo": "ia"})
			par["auto"] = "1"
			_inizia_partita()
			if par.has("veloce"):
				motore.lento = 0.0
			if cosa == "3d":
				_cambia_vista()
		"regole":
			_apri_regole(int(par.get("pagina", "0")))
		"nuova":
			schermo = "nuova"
			sporco = true
		"entra":
			schermo = "entra"
			sporco = true
		"opzioni":
			regole_opz["reworked"] = true
			schermo = "opzioni"
			sporco = true
	if par.has("dettaglio"):
		await get_tree().create_timer(float(par.get("dopo", "3")) - 1.0).timeout
		dettaglio = int(par["dettaglio"])
		sporco = true
	if par.has("dei"):
		await get_tree().create_timer(float(par.get("dopo", "3")) - 1.0).timeout
		mostra_dei = true
		sporco = true
	if par.has("mostro"):
		await get_tree().create_timer(float(par.get("dopo", "3")) - 1.0).timeout
		var mm = motore.mostri_in_gioco()
		if not mm.is_empty():
			mostro_dett = mm[0]
		sporco = true
	if par.has("vicino"):
		# prova del montaggio di un monumento: vicino=zeus livello=5 dopo=<istante dell'animazione>
		await get_tree().create_timer(3.0).timeout
		get_tree().paused = false
		var dm := str(par["vicino"])
		if dm != "tutti":
			motore.MON[dm]["liv"] = int(par.get("livello", "5")) - 1
		mappa3d.aggiorna(motore)
		if dm != "tutti":
			mappa3d.centro = mappa3d.nodi["mon_" + dm].position
			mappa3d.dist = 4.6
			mappa3d.pitch = 0.5
		else:
			mappa3d.centro = Vector3(-0.6, 0, 0.6)
			mappa3d.dist = 15.5
			mappa3d.pitch = 0.8
		await get_tree().create_timer(0.5).timeout
		for z in motore.MON:
			if dm == "tutti" or z == dm:
				motore.MON[z]["liv"] = int(par.get("livello", "5"))
				if par.has("sacerdoti"):
					while motore.G.any(func(x): return not Dati.COLORI.has(x["colore"])):
						await get_tree().process_frame
					motore.MON[z]["sac"] = range(motore.G.size()).slice(-5)
		mappa3d.aggiorna(motore)
	if par.has("attendi"):
		# aspetta una battaglia, una caccia o la fine prima di scattare
		for i in 4000:
			await get_tree().create_timer(0.05).timeout
			if (par["attendi"] == "battaglia" and battaglia_ora.has("fa")) or (par["attendi"] == "caccia" and not caccia_ora.is_empty()) or (par["attendi"] == "fine" and motore.fine):
				break
	if par.has("scatta"):
		await get_tree().create_timer(1.0 if par.has("dettaglio") or par.has("mostro") else float(par.get("dopo", "3"))).timeout
		sporco = true
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(par["scatta"]))
		get_tree().quit()

func _nove(p: Control, nome: String, x: float, y: float, w: float, h: float, m: int, col := Color.WHITE) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = _tex("ui/" + nome)
	n.patch_margin_left = m
	n.patch_margin_right = m
	n.patch_margin_top = m
	n.patch_margin_bottom = m
	n.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.position = Vector2(x, y)
	n.size = Vector2(w, h)
	n.modulate = col
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(n)
	return n

## colore vivo a partire da uno scuro: serve per le linee al neon e per tingere le targhe
func _vivo(c: Color, v := 0.95) -> Color:
	var mx := maxf(c.r, maxf(c.g, c.b))
	if mx < 0.01:
		return Color(v, v, v)
	return Color(c.r * v / mx, c.g * v / mx, c.b * v / mx)

## plancia: cornice di metallo consumato con la linea luminosa del colore dato. Il contenuto sta fra 20 e w - 20
func _cornice(p: Control, x: float, y: float, w: float, h: float, col := ACCIAIO) -> Control:
	var c := Control.new()
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(c)
	_nove(c, "cornice", 0, 0, w, h, 36)
	_nove(c, "neon", 0, 0, w, h, 36, _vivo(col))
	return c

## pannello leggero con linea luminosa sottile. Il contenuto sta fra 10 e w - 10
func _quadro(p: Control, x: float, y: float, w: float, h: float, col := ACCIAIO, luce := 1.0) -> Control:
	var c := Control.new()
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(c)
	_nove(c, "pannello", 0, 0, w, h, 24)
	_nove(c, "neon_p", 0, 0, w, h, 24, Color(_vivo(col), luce))
	return c

## targhetta di sezione, come «Attacco speciale» sulle plance dei mostri
func _targhetta(p: Control, t: String, fs: int, x: float, y: float, w: float, h: float, col := ACCIAIO) -> Label:
	var n := NinePatchRect.new()
	n.texture = _tex("ui/titolo")
	n.patch_margin_left = 30
	n.patch_margin_right = 30
	n.patch_margin_top = 0
	n.patch_margin_bottom = 0
	# la targa è alta 96: si scala per avere sempre le punte giuste
	var k := h / 96.0
	n.position = Vector2(x, y)
	n.size = Vector2(w / k, 96)
	n.scale = Vector2(k, k)
	n.modulate = _vivo(col)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(n)
	var fw := font_c.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if fw > w - h * 0.6:
		fs = maxi(12, int(fs * (w - h * 0.6) / fw))
	var l := _et(p, t, fs, BIANCO, x, y + (h - fs * 1.2) / 2.0, w, font_c, true, false)
	return l

func _ico(p: Control, nome: String, x: float, y: float, s: float, col := BIANCO) -> TextureRect:
	var r := _img(p, "ui/ico_" + nome, x, y, s, s)
	r.modulate = col
	return r

## icona e valore affiancati, centrati nello spazio dato
func _dato(p: Control, ico: String, t: String, x: float, y: float, w: float, h: float, col := BIANCO, col_i := Color(0.75, 0.78, 0.82)) -> void:
	var fs := int(h * 0.86)
	var tw := font_c.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while tw + h + 3 > w and fs > 10:
		fs -= 1
		tw = font_c.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var s := minf(h, w - tw - 3)
	var x0 := x + (w - s - 3 - tw) / 2.0
	_ico(p, ico, x0, y + (h - s) / 2.0, s, col_i)
	_et(p, t, fs, col, x0 + s + 3, y + (h - fs * 1.2) / 2.0, tw + 6, font_c, false, false)

func _stile_targa(col: Color, nome := "targa") -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _tex("ui/" + nome)
	s.set_texture_margin_all(18)
	s.modulate_color = col
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s

func _tessera(p: Control, ico: String, nome: String, desc: String, x: float, y: float, w: float, h: float, col: Color, cb: Callable, attivo := true, luce := false) -> Button:
	var b := _btn(p, "", 10, x, y, w, h, cb, attivo, col)
	var lato_i := clampf(h - 14, 18.0, minf(44.0, w * 0.22))
	var tx := 10.0
	if ico != "":
		_ico(b, ico, 9, (h - lato_i) / 2.0, lato_i, BIANCO if attivo else Color(0.42, 0.44, 0.48))
		tx = lato_i + 14
	var tw := w - tx - 7
	var fs := int(clampf(h * 0.42, 17.0, 25.0))
	var con_d := desc != "" and h >= 46
	if con_d:
		fs = mini(fs, 22)
	var lw := font_c.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if lw > tw - 6:
		fs = maxi(13, int(fs * (tw - 6) / lw))
	var c := BIANCO if attivo else Color(0.55, 0.57, 0.61)
	var dh := h - fs * 1.15 - 8
	if con_d:
		_et(b, nome, fs, c, tx, 4, tw, font_c, false, false)
		_rtl_adatta(b, desc, 15, tx, 4 + fs * 1.15, tw, dh, Color(0.82, 0.84, 0.88) if attivo else Color(0.55, 0.56, 0.6), 9)
	else:
		_et(b, nome, fs, c, tx, (h - fs * 1.2) / 2.0, tw, font_c, false, false)
	if luce:
		_nove(b, "neon_p", -6, -6, w + 12, h + 12, 24, AZZURRO)
	return b

func _velo(w: float, h: float, chiudi: Callable, scuro := 0.965) -> Control:
	var p := _pan(radice, 0, 0, w, h, Color(0.02, 0.025, 0.04, scuro), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			chiudi.call()
			sporco = true)
	var b := _btn(p, "", 20, w - 66, 12, 54, 54, func():
		chiudi.call()
		sporco = true, true, ROSSO, null, "chiudi")
	b.z_index = 5
	return p

## dove sta il volto in ogni illustrazione (da 0 a 1)
const VOLTI := {"achille": Vector2(0.46, 0.2), "cassandra": Vector2(0.35, 0.17), "cleito": Vector2(0.28, 0.2), "elena": Vector2(0.49, 0.22), "eracle": Vector2(0.39, 0.15), "ettore": Vector2(0.47, 0.18), "odisseo": Vector2(0.31, 0.12), "perseo": Vector2(0.25, 0.26)}

## illustrazione che riempie il riquadro senza deformarsi (alto: tiene la parte alta, cioè il volto)
func _arte(p: Control, nome: String, x: float, y: float, w: float, h: float, alto := 0.42) -> TextureRect:
	var tx := _tex(nome)
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tx:
		var iw := float(tx.get_width())
		var ih := float(tx.get_height())
		var k := maxf(w / iw, h / ih)
		var a := AtlasTexture.new()
		a.atlas = tx
		var rw := w / k
		var rh := h / k
		var fu: Vector2 = VOLTI.get(nome.trim_prefix("ui/eroe_"), Vector2(0.42, 0.2))
		# il volto resta sempre nel riquadro: a metà in larghezza, un po' sopra la metà in altezza
		a.region = Rect2(clampf(fu.x * iw - rw * 0.5, 0, iw - rw), clampf(fu.y * ih - rh * alto, 0, ih - rh), rw, rh)
		r.texture = a
	p.add_child(r)
	return r

func _sfuma(p: Control, x: float, y: float, w: float, h: float, da: Color, a: Color, orizz := false) -> void:
	var g := Gradient.new()
	g.set_color(0, da)
	g.set_color(1, a)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(1, 0) if orizz else Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)

func _campo(p: Control, t: String, segnaposto: String, x: float, y: float, w: float, h: float, fs: int, mx: int, centro := false) -> LineEdit:
	var le := LineEdit.new()
	le.text = t
	le.placeholder_text = segnaposto
	le.max_length = mx
	le.position = Vector2(x, y)
	le.size = Vector2(w, h)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT
	le.add_theme_font_override("font", font_m)
	le.add_theme_font_size_override("font_size", fs)
	le.add_theme_color_override("font_color", BIANCO)
	var s := _stile(Color(0.02, 0.025, 0.035, 0.9), ACCIAIO.darkened(0.35), 1, 7)
	s.content_margin_left = 12
	le.add_theme_stylebox_override("normal", s)
	var s2 := s.duplicate()
	s2.border_color = AZZURRO
	s2.set_border_width_all(2)
	le.add_theme_stylebox_override("focus", s2)
	p.add_child(le)
	return le

## scelta fra più voci affiancate: quella attiva è accesa. voci: [[chiave, testo, icona], ...]
func _scelta_voci(p: Control, voci: Array, ora: String, x: float, y: float, w: float, h: float, fs: int, cb: Callable) -> void:
	var bw := w / voci.size()
	for i in voci.size():
		var k: String = voci[i][0]
		_btn(p, voci[i][1], fs, x + i * bw, y, bw - 6, h, func():
			cb.call(k)
			sporco = true, true, ORO if ora == k else PIETRA2, null, voci[i][2] if voci[i].size() > 2 else "")

func _interruttore(p: Control, acceso: bool, x: float, y: float, w: float, h: float, cb: Callable, attivo := true) -> void:
	_btn(p, "Sì" if acceso else "No", 18, x, y, w, h, func():
		cb.call()
		sporco = true, attivo, Color(0.25, 0.75, 0.45) if acceso else PIETRA2)

# la grandezza dei comandi segue lo schermo: computer, tablet e telefono, in orizzontale e in verticale
func _adatta_scala() -> void:
	var s := Vector2(get_window().size)
	if s.x < 10 or s.y < 10:
		return
	var dpr := maxf(1.0, DisplayServer.screen_get_scale()) if rete and rete.web else 1.0
	var css := s / dpr
	var v: Vector2i
	if s.x >= s.y:
		var h := 900.0 if css.y >= 560 else 720.0
		var w := h * s.x / s.y
		if w < 1180.0:
			w = 1180.0
			h = w * s.y / s.x
		v = Vector2i(int(w), int(h))
	else:
		var w := 900.0 if css.x >= 560 else 720.0
		v = Vector2i(int(w), int(w * s.y / s.x))
	if get_window().content_scale_size != v:
		get_window().content_scale_size = v

# ================================================================== disegno degli schermi
func _sopra_mappa() -> float:
	var mm = motore.mostri_in_gioco()
	var dei: Array = motore.MON.keys()
	var s := 52.0
	var spazio := RM.size.x - 16
	var una: bool = (mm.size() + dei.size()) * (s + 4) + 20 <= spazio
	var y := RM.position.y + 6
	var x := RM.position.x + 8
	for m in mm:
		var mk: String = m
		var b := _pan(radice, x, y, s, s, Color(0.1, 0.03, 0.04, 0.88), Color(0.85, 0.22, 0.16), 2, 9)
		b.gui_input.connect(func(e):
			if _tocco(e):
				mostro_dett = mk
				sporco = true)
		_img(b, "mostri/" + m, 3, 2, s - 6, s - 14)
		var fatte := 0
		var tot: int = motore.MO[m]["ferite"].size()
		for f in motore.MO[m]["ferite"]:
			if int(f[2]) >= 0:
				fatte += 1
		# le ferite: una tacca per ognuna, accese quelle già fatte
		var tw := (s - 10) / maxf(1, tot)
		for i in tot:
			_pan(b, 5 + i * tw, s - 9, maxf(2.0, tw - 2), 5, Color(1, 0.4, 0.25) if i < fatte else Color(0.35, 0.2, 0.2), Color(0, 0, 0, 0), 0, 0).mouse_filter = Control.MOUSE_FILTER_IGNORE
		x += s + 4
	if not una:
		y += s + 4
	x = RM.position.x + RM.size.x - 8 - dei.size() * (s + 4)
	for m in dei:
		var liv := clampi(int(motore.MON[m]["liv"]), 0, 5)
		var cd := Color(Dati.MONUMENTI[m]["colore"])
		var b := _pan(radice, x, y, s, s, Color(0.03, 0.05, 0.08, 0.88), cd, 2, 9)
		b.gui_input.connect(func(e):
			if _tocco(e):
				mostra_dei = true
				sporco = true)
		_img(b, "monumenti/" + str(m) if _tex("monumenti/" + str(m)) else "monumenti/%s_5" % m, 3, 2, s - 6, s - 14).modulate = Color.WHITE.lerp(_vivo(cd), 0.35)
		for i in 5:
			_pan(b, 5 + i * (s - 10) / 5.0, s - 9, (s - 10) / 5.0 - 2, 5, _vivo(cd) if i < liv else Color(0.2, 0.22, 0.26), Color(0, 0, 0, 0), 0, 0).mouse_filter = Control.MOUSE_FILTER_IGNORE
		x += s + 4
	return y + s - RM.position.y

# ------------------------------------------------------------------ la decisione in corso, con il Consigliere
func _consigliato(v) -> bool:
	if consiglio_ora == null:
		return false
	if v is Dictionary and consiglio_ora is Dictionary:
		return str(v.get("a", "?")) == str(consiglio_ora.get("a", "")) and str(v.get("k", "?")) == str(consiglio_ora.get("k", ""))
	return typeof(v) == typeof(consiglio_ora) and v == consiglio_ora

func _righe_diario(p: Control, x: float, y: float, w: float, h: float) -> void:
	var fs := 15
	var c := Control.new()
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	var yy := h
	for i in range(diario.size() - 1, -1, -1):
		var r: Array = diario[i]
		var titolo: bool = r[1] in ["turno", "titolo"]
		var f: Font = font_m if titolo else font_b
		var alt := f.get_multiline_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, w, fs).y + 4
		yy -= alt
		if yy < 0:
			break
		_et(c, r[0], fs, _col_diario(r[1]), 0, yy, w, f)

func _col_diario(t: String) -> Color:
	match t:
		"turno", "titolo": return ORO2
		"battaglia", "morte": return Color(1, 0.62, 0.52)
		"mostro", "caccia": return Color(1, 0.75, 0.5)
		"ben", "art", "impresa", "preghiera": return AZZURRO
	return CREMA

func _striscia() -> void:
	var x := RS.position.x
	var y := RS.position.y
	var w := RS.size.x
	var ch := RS.size.y - 38
	var cd := _carta_dim(ch, ch)
	# a destra: imprese e templi
	var nq: int = motore.slot_imprese.size()
	var tw := cd.x * 1.4
	var stretto := w < 1000
	var qw := cd.x if not stretto else cd.x * 0.82
	var gw := maxf(1, nq) * (qw + 6) + tw + 14
	var gx := x + w - gw
	var rw = motore.rw()
	_targhetta(radice, "Imprese" + (" (+%d)" % motore.mazzo_q.size() if rw and not motore.mazzo_q.is_empty() else ""), 18, gx, y + 3, maxf(1, nq) * (qw + 6) - 6, 25, Color(0.35, 0.8, 0.45))
	for i in nq:
		var qq: String = motore.slot_imprese[i]
		_img(radice, "carte/" + qq, gx + i * (qw + 6), y + 32, qw, ch, func():
			zoom_carta = qq
			sporco = true)
	if nq == 0:
		_et(radice, "nessuna", 15, GRIGIO, gx, y + 40, qw, font_b, true, false)
	var tx := gx + maxf(1, nq) * (qw + 6) + 4
	_targhetta(radice, "Templi %d/%d" % [motore.templi_fatti, motore.max_templi], 18, tx, y + 3, tw, 25, ORO)
	if not motore.carta_tempio.is_empty():
		var ct: String = "tempio_" + str(motore.carta_tempio["id"])
		_img(radice, "carte/" + ct, tx, y + 32, tw, tw * 496.0 / 693.0, func():
			zoom_carta = ct
			sporco = true)
	var ry := y + 32 + tw * 496.0 / 693.0 + 5
	_btn(radice, "Carte in tavola", 15, tx, ry, tw, maxf(28.0, y + RS.size.y - 6 - ry), func():
		mostra_moduli = true
		sporco = true, true, AZZURRO if rw else PIETRA2)
	var mia := _mano_di()
	var occ := 200.0
	if mia >= 0:
		var Gm: Dictionary = motore.G[mia]
		occ = maxf(200.0, Gm["mano"].size() * (cd.x + 6)) + (Gm["art"].size() + Gm["tenute"].size()) * (cd.x + 6) + Gm["ben"].size() * (cd.y + 6) + 30
	var libero := gx - x - 18 - occ
	var sc: Array = _carte_tavola().filter(func(z): return z[0] != "" and str(z[1]).contains("scopert")) if rw else []
	if sc.size() > 0 and libero > sc.size() * cd.x * 0.36:
		var pw := minf(cd.x, libero / sc.size() - 6)
		var sx := gx - 12 - sc.size() * (pw + 6)
		_targhetta(radice, "Scoperte", 18, sx, y + 3, sc.size() * (pw + 6) - 6, 25, AZZURRO)
		for i in sc.size():
			var id: String = sc[i][0]
			_img(radice, "carte/" + id, sx + i * (pw + 6), y + 32, pw, pw * 693.0 / 496.0, func():
				zoom_carta = id
				sporco = true)
		gx = sx
	_mano(x + 8, y, gx - x - 18, RS.size.y, cd)

func _mano_di() -> int:
	if ospite:
		return ospite_g
	if mano_di >= 0:
		return mano_di
	for i in posti.size():
		if posti[i]["tipo"] == "umano":
			return i
	return -1

func _ferite(p: Control, fer: Array, x: float, y: float, w: float, mx: float) -> void:
	var fw := minf(mx, w / maxf(1, fer.size()) - 5)
	var i := 0
	for f in fer:
		var b := _pan(p, x + i * (fw + 5), y, fw, fw, Color(0.06, 0.06, 0.08), Color(0.35, 0.65, 1.0) if f[1] == "P" else (Color(1, 0.85, 0.3) if f[1] == "A" else Color(0.6, 0.15, 0.12)), 3, 8)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_img(b, "icone/" + f[0], 5, 5, fw - 10, fw - 10)
		if int(f[2]) >= 0:
			var seg := _pan(b, 0, 0, fw, fw, Color(Dati.COLORI[motore.G[int(f[2])]["colore"]], 0.78), Color(1, 1, 1), 2, 8)
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ico(seg, "chiudi", fw * 0.2, fw * 0.2, fw * 0.6)
		i += 1

func _carte_tavola() -> Array:
	var l := []
	for q in motore.slot_imprese:
		l.append([q, "Impresa"])
	if not motore.carta_tempio.is_empty():
		l.append(["tempio_" + str(motore.carta_tempio["id"]), "Carta Tempio"])
	if motore.rw():
		for e in motore.ev_scoperti:
			l.append([e, "Evento scoperto"])
		for c in motore.scop_c:
			l.append([c, "Combattimento scoperta"])
		for a in motore.scop_art:
			l.append([a, "Artefatto scoperto"])
	return l + _carte_moduli()

func _titolo_breve(t: String) -> String:
	return t.trim_prefix("Reworked: ").trim_prefix("Guida: ").capitalize() if false else (t.trim_prefix("Reworked: ").trim_prefix("Guida: "))

