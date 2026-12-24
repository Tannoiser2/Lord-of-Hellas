extends Control
## Lords of Hellas: menu, preparazione, tavolo (mappa 2D/3D, plance, carte), partita online, guida e regolamento.

const NOTTE := Color(0.055, 0.065, 0.09)
const PIETRA := Color(0.11, 0.125, 0.16)
const PIETRA2 := Color(0.16, 0.18, 0.23)
const ORO := Color(0.86, 0.7, 0.36)
const ORO2 := Color(1.0, 0.86, 0.5)
const AZZURRO := Color(0.35, 0.82, 0.92)
const CREMA := Color(0.93, 0.9, 0.84)
const GRIGIO := Color(0.6, 0.62, 0.66)
const ROSSO := Color(0.72, 0.2, 0.16)
const VERDE := Color(0.33, 0.62, 0.3)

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
	get_viewport().size_changed.connect(func(): sporco = true)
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
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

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
	var r := _rtl(p, bb, fs, x, y, w, h, col)
	r.fit_content = true
	while fs > fs_min:
		r.add_theme_font_size_override("normal_font_size", fs)
		r.add_theme_font_size_override("bold_font_size", fs)
		var alt := r.get_content_height()
		if alt <= 0:
			# il calcolo arriva dopo l'impaginazione: stima con il numero di caratteri
			var per_riga := maxf(8.0, w / (fs * 0.52))
			alt = int(ceil(Dati.pulito(bb).length() / per_riga) * fs * 1.35)
		if alt <= h:
			break
		fs -= 1
	r.fit_content = false
	r.size = Vector2(w, h)
	return r

func _btn(p: Control, t: String, fs: int, x: float, y: float, w: float, h: float, cb: Callable, attivo := true, col := PIETRA2, f: Font = null) -> Button:
	var b := Button.new()
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = true
	b.text = t
	b.custom_minimum_size = Vector2(w, h)
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.add_theme_font_override("font", f if f else font_m)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", ORO2)
	b.add_theme_color_override("font_pressed_color", ORO2)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.58))
	b.add_theme_stylebox_override("normal", _stile(col, ORO.darkened(0.3), 2, 9))
	b.add_theme_stylebox_override("hover", _stile(col.lightened(0.12), ORO2, 2, 9))
	b.add_theme_stylebox_override("pressed", _stile(col.darkened(0.2), ORO2, 3, 9))
	b.add_theme_stylebox_override("disabled", _stile(Color(0.13, 0.14, 0.17), Color(0.3, 0.3, 0.33), 1, 9))
	b.add_theme_stylebox_override("focus", _stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 9))
	b.disabled = not attivo
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		rete.suono("tocca")
		cb.call())
	p.add_child(b)
	return b

## rilascio del dito o del tasto sinistro (i clic simulati dal tocco si ignorano: il tocco vale già)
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
	var l := _et(p, t, fs, ORO2, x, y, w, font_t, true)
	l.add_theme_constant_override("outline_size", 10)
	return l

## dimensione di una carta (rapporto 496x693) che entra in w x h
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
	var sf := _img(radice, "mappa_piccola", 0, 0, w, h, Callable(), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	sf.modulate = Color(scuro, scuro, scuro + 0.04)

func _menu(w: float, h: float) -> void:
	_sfondo(w, h, 0.42)
	var cw := minf(560.0, w * 0.86)
	var x := (w - cw) / 2.0
	var y := h * 0.07
	_titolo(radice, "LORDS OF HELLAS", int(minf(86.0, w / 11.0)), 0, y, w)
	y += minf(86.0, w / 11.0) * 1.35
	_et(radice, "Eroi, eserciti, mostri e monumenti degli dei nella Grecia dei secoli bui", int(minf(24.0, w / 36.0)), CREMA, 0, y, w, font_b, true)
	y += 56
	var bh := clampf(h * 0.075, 52.0, 72.0)
	var passo := bh + 14
	_btn(radice, "Nuova partita", 28, x, y, cw, bh, func():
		guidata = false
		schermo = "nuova"
		sporco = true, true, ROSSO.darkened(0.15), font_m)
	y += passo
	_btn(radice, "Partita guidata (impara a giocare)", 24, x, y, cw, bh, func():
		guidata = true
		_inizia_guidata(), true, Color(0.15, 0.32, 0.38))
	y += passo
	if not salvato.is_empty():
		_btn(radice, "Riprendi la partita salvata", 24, x, y, cw, bh, _riprendi, true, Color(0.2, 0.3, 0.2))
		y += passo
	_btn(radice, "Entra in una partita online", 24, x, y, cw, bh, func():
		schermo = "entra"
		sporco = true)
	y += passo
	_btn(radice, "Regolamento e guida", 24, x, y, cw, bh, func():
		_apri_regole(0))
	y += passo
	if rete.web:
		_btn(radice, "Schermo intero", 20, x + cw * 0.2, y, cw * 0.6, bh * 0.75, func(): rete.schermo_intero())
	_et(radice, "Conversione digitale del gioco di Adam Kwapiński (Awaken Realms). Grafica del modulo TTS, testi in italiano.", 15, GRIGIO, 0, h - 34, w, font_b, true)

# ------------------------------------------------------------------ preparazione
func _nuova(w: float, h: float) -> void:
	_sfondo(w, h, 0.3)
	var cw := minf(820.0, w * 0.94)
	var x := (w - cw) / 2.0
	var y := h * 0.05
	_titolo(radice, "Nuova partita", int(minf(56.0, w / 16.0)), 0, y, w)
	y += 80
	_et(radice, "Quanti eroi al tavolo?", 24, CREMA, x, y, cw * 0.5, font_m)
	var max_g := 6 if regole_opz.get("reworked", false) else 4
	if num_giocatori > max_g:
		num_giocatori = max_g
	var passo_b := minf(92.0, (cw * 0.5) / (max_g - 1))
	for i in range(2, max_g + 1):
		var k := i
		_btn(radice, str(i), 26, x + cw * 0.5 + (i - 2) * passo_b, y - 6, passo_b - 10, 50, func():
			num_giocatori = k
			sporco = true, true, ROSSO if num_giocatori == i else PIETRA2)
	y += 64
	var rh := clampf(h * 0.085, 54.0, 76.0 if num_giocatori <= 4 else 64.0)
	for i in num_giocatori:
		var k := i
		var c: Dictionary = posti_conf[i]
		_pan(radice, x, y, cw, rh, Color(0.1, 0.11, 0.15, 0.92), ORO.darkened(0.5), 1)
		var le := LineEdit.new()
		le.text = c["nome"]
		le.max_length = 16
		le.position = Vector2(x + 12, y + (rh - 48) / 2)
		le.size = Vector2(cw * 0.36, 48)
		le.add_theme_font_size_override("font_size", 22)
		le.text_changed.connect(func(t): posti_conf[k]["nome"] = t)
		radice.add_child(le)
		var tipi := [["umano", "Persona qui"], ["ia", "Computer"], ["online", "Online"]]
		var bx := x + cw * 0.39
		var bw := (cw * 0.6 - 24) / 3.0
		for tp in tipi:
			var t: String = tp[0]
			_btn(radice, tp[1], 19, bx, y + (rh - 48) / 2, bw - 6, 48, func():
				posti_conf[k]["tipo"] = t
				sporco = true, true, Color(0.55, 0.38, 0.12) if c["tipo"] == t else PIETRA2)
			bx += bw
		y += rh + 8
	y += 6
	_et(radice, "Persona qui: gioca su questo schermo (anche in più persone, a turno). Computer: un avversario artificiale. Online: un amico che entra da un altro computer, tablet o telefono con il codice della stanza.", 17, GRIGIO, x, y, cw, font_b, false)
	y += 72
	var cb := CheckBox.new()
	cb.text = "Consigliere: spiegazioni e suggerimenti durante il turno"
	cb.button_pressed = consigli
	cb.position = Vector2(x, y)
	cb.add_theme_font_size_override("font_size", 20)
	cb.toggled.connect(func(v): consigli = v)
	radice.add_child(cb)
	y += 54
	var attive := []
	for o in OPZIONI:
		if o[0] == "attivo":
			if str(regole_opz.get("attivo", "")) != "" and regole_opz.get("reworked", false):
				attive.append("%s attivo" % str(regole_opz["attivo"]).capitalize())
		elif regole_opz.get(o[0], false) and (not o[3] or regole_opz.get("reworked", false)):
			attive.append(o[1])
	_btn(radice, "Regole opzionali", 21, x, y, 260, 52, func():
		schermo = "opzioni"
		sporco = true, true, PIETRA2, font_m)
	_et(radice, ("Attive: " + ", ".join(attive)) if not attive.is_empty() else "Nessuna: si gioca con la scatola base.", 17, ORO if not attive.is_empty() else GRIGIO, x + 276, y + 2, cw - 276, font_b, false, true, 50)
	y += 64
	var umani := 0
	var online := 0
	for i in num_giocatori:
		if posti_conf[i]["tipo"] != "ia":
			umani += 1
		if posti_conf[i]["tipo"] == "online":
			online += 1
	_btn(radice, "Indietro", 22, x, h - 92, cw * 0.22, 62, func():
		schermo = "menu"
		sporco = true)
	var esp: bool = regole_opz.get("ia", "esperta") == "esperta"
	_btn(radice, "Computer: esperto" if esp else "Computer: facile", 20, x + cw * 0.24, h - 92, cw * 0.28, 62, func():
		regole_opz["ia"] = "facile" if esp else "esperta"
		_salva_opzioni()
		sporco = true, true, PIETRA2, font_m)
	var testo := "INIZIA" if online == 0 else "APRI LA STANZA ONLINE"
	_btn(radice, testo, 28 if cw > 700 else 22, x + cw * 0.54, h - 92, cw * 0.46, 62, func():
		if online > 0:
			_apri_sala()
		else:
			_inizia_partita(), online == 0 or rete.web, ROSSO, font_m)
	if umani == 0:
		_et(radice, "Tutti al computer: guarderai la partita fra gli avversari artificiali.", 18, AZZURRO, x, h - 128, cw, font_b)
	if online > 0 and not rete.web:
		_et(radice, "La partita online funziona nella versione web (GitHub Pages).", 18, Color(1, 0.6, 0.5), x, h - 128, cw, font_b)

func _opzioni(w: float, h: float) -> void:
	_sfondo(w, h, 0.25)
	var col := 2 if w >= h else 1
	var cw := minf(1400.0 if col == 2 else 1000.0, w * 0.96)
	var x0 := (w - cw) / 2.0
	var y0 := h * 0.03
	_titolo(radice, "Regole opzionali", int(minf(46.0, w / 20.0)), 0, y0, w)
	y0 += 64
	var rw: bool = regole_opz.get("reworked", false)
	var righe := ceili(OPZIONI.size() / float(col))
	var rh := (h - y0 - 100) / righe
	var lw := (cw - (col - 1) * 12) / col
	for idx in OPZIONI.size():
		var o: Array = OPZIONI[idx]
		var k: String = o[0]
		var attiva: bool = regole_opz.get(k, false) if k != "attivo" else str(regole_opz.get("attivo", "")) != ""
		var ok: bool = not o[3] or rw
		var x := x0 + (idx / righe) * (lw + 12)
		var y := y0 + (idx % righe) * rh
		_pan(radice, x, y, lw, rh - 6, Color(0.1, 0.11, 0.15, 0.92) if ok else Color(0.08, 0.08, 0.1, 0.7), ORO if attiva and ok else ORO.darkened(0.6), 2 if attiva and ok else 1)
		var bh := minf(46.0, rh - 18)
		if k == "attivo":
			var dei := ["", "zeus", "atena", "ermes", "poseidone", "apollo", "ade", "efesto", "atlante"]
			var nomi := {"": "No", "zeus": "Zeus", "atena": "Atena", "ermes": "Ermes", "poseidone": "Poseid.", "apollo": "Apollo", "ade": "Ade", "efesto": "Efesto", "atlante": "Atlante"}
			var cur := str(regole_opz.get("attivo", ""))
			_btn(radice, nomi.get(cur, "No"), 17, x + 8, y + (rh - 6 - bh) / 2, 70, bh, func():
				regole_opz["attivo"] = dei[(dei.find(cur) + 1) % dei.size()]
				_salva_opzioni()
				sporco = true, ok, ROSSO if attiva else PIETRA2, font_m)
		else:
			_btn(radice, "Sì" if attiva else "No", 20, x + 8, y + (rh - 6 - bh) / 2, 70, bh, func():
				regole_opz[k] = not regole_opz.get(k, false)
				_salva_opzioni()
				sporco = true, ok, ROSSO if attiva else PIETRA2, font_m)
		_et(radice, o[1], 19, ORO if ok else GRIGIO, x + 88, y + 3, lw - 96, font_m, false, false)
		_rtl_adatta(radice, o[2] if ok else o[2] + " (serve il Reworked)", 15, x + 88, y + 28, lw - 96, rh - 38, CREMA if ok else GRIGIO, 10)
	_btn(radice, "Fatto", 24, (w - 260) / 2, h - 80, 260, 58, func():
		schermo = "nuova"
		sporco = true, true, ROSSO, font_m)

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
	if regole_opz.get("ia", "esperta") == "esperta":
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
var L_W := 330.0
var R_W := 400.0
var TOP := 54.0
var BOT := 210.0

func _misure(w: float, h: float) -> void:
	L_W = clampf(w * 0.17, 250.0, 340.0)
	R_W = clampf(w * 0.215, 300.0, 430.0)
	TOP = clampf(h * 0.05, 44.0, 56.0)
	BOT = clampf(h * 0.205, 150.0, 240.0)

func _tavolo(w: float, h: float) -> void:
	_misure(w, h)
	var mx := L_W
	var mw := w - L_W - R_W
	var mh := h - TOP - BOT
	mappa2d.position = Vector2(mx, TOP)
	mappa2d.size = Vector2(mw, mh)
	if not tavolo_pronto:
		tavolo_pronto = true
		mappa2d._adatta()
	if mappa3d:
		mappa3d.position = Vector2(mx, TOP)
		mappa3d.size = Vector2(mw, mh)
		mappa3d.visible = vista3d
	mappa2d.visible = not vista3d
	if motore == null or motore.G.is_empty():
		_pan(radice, 0, 0, w, TOP, NOTTE)
		_et(radice, "Preparazione del tavolo...", 22, CREMA, 0, 10, w, font_m, true)
		return
	_barra(w)
	_giocatori(0, TOP, L_W, h - TOP)
	_pannello_destro(w - R_W, TOP, R_W, h - TOP)
	_mano(mx, h - BOT, mw, BOT)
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
		_finestra_battaglia(mx, TOP, mw, mh)
	if not caccia_ora.is_empty():
		_finestra_caccia(mx, TOP, mw, mh)
	if not d.is_empty() and _mia(d) and d.get("tipo", "") == "scelta" and d.get("carte", false):
		_scelta_carte(mx, TOP, mw, mh, d)
	elif not d.is_empty() and _mia(d) and d.get("tipo", "") == "scelta" and d.get("cosa", "") == "eroe":
		_scelta_eroe(mx, TOP, mw, mh, d)
	if not scena_ora.is_empty():
		_mostra_scena(mx, TOP, mw, mh)
	if not banner.is_empty():
		var bw := minf(mw * 0.9, 760.0)
		var p := _pan(radice, mx + (mw - bw) / 2, TOP + 18, bw, 96, Color(0.04, 0.05, 0.08, 0.88), ORO, 2, 14)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_et(p, banner["t"], 34, ORO2, 0, 8, bw, font_t, true, false)
		_et(p, banner["s"], 20, CREMA, 0, 58, bw, font_b, true, false)
	if motore.fine:
		_finestra_fine(mx, TOP, mw, mh)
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

func _mia(d: Dictionary) -> bool:
	if ospite:
		return int(d.get("g", -1)) == ospite_g
	var g := int(d.get("g", -1))
	return g >= 0 and g < posti.size() and posti[g]["tipo"] == "umano"

# ------------------------------------------------------------------ barra in alto
func _barra(w: float) -> void:
	_pan(radice, 0, 0, w, TOP, Color(0.04, 0.05, 0.07), Color(0, 0, 0, 0), 0, 0)
	var g = motore.turno_di
	var testo := "Giro %d  -  turno di %s" % [motore.giro, motore.chi(g)] if motore.G[g]["eroe"] != "" else "Scelta degli eroi"
	_et(radice, testo, 22, ORO2, 14, (TOP - 30) / 2, L_W + 200, font_m, false, false)
	var ult := ""
	for i in range(diario.size() - 1, -1, -1):
		if diario[i][1] != "carta":
			ult = diario[i][0]
			break
	var bw := 96.0
	var bx := w - bw * 4 - 46
	_et(radice, ult, 18, CREMA, L_W + 230, (TOP - 26) / 2, maxf(100.0, bx - L_W - 240), font_b, false, false)
	var bh := TOP - 12
	_btn(radice, "2D" if vista3d else "3D", 18, bx, 6, bw, bh, _cambia_vista)
	_btn(radice, "Diario", 18, bx + bw + 8, 6, bw, bh, func():
		mostra_diario = not mostra_diario
		sporco = true)
	_btn(radice, "Regole", 18, bx + (bw + 8) * 2, 6, bw, bh, func(): _apri_regole(0))
	_btn(radice, "Menu", 18, bx + (bw + 8) * 3, 6, bw, bh, func():
		schermo = "menu"
		sporco = true)

func _cambia_vista() -> void:
	vista3d = not vista3d
	if vista3d and mappa3d == null:
		mappa3d = Mappa3D.new()
		strato_mappa.add_child(mappa3d)
		mappa3d.area_cliccata.connect(_regione_cliccata)
		mappa3d.aggiorna(motore)
	sporco = true

# ------------------------------------------------------------------ i giocatori (colonna a sinistra)
func _giocatori(x: float, y: float, w: float, h: float) -> void:
	_pan(radice, x, y, w, h, Color(0.07, 0.08, 0.11), Color(0, 0, 0, 0), 0, 0)
	var n = motore.n()
	var bh = (h - 8) / n
	for g in n:
		_scheda(g, x + 6, y + 4 + g * bh, w - 12, bh - 6)

func _scheda(g: int, x: float, y: float, w: float, h: float) -> void:
	var G: Dictionary = motore.G[g]
	var col: Color = Dati.COLORI.get(G["colore"], GRIGIO)
	var attivo = motore.turno_di == g
	var p := _pan(radice, x, y, w, h, Color(0.1, 0.115, 0.15), col if attivo else col.darkened(0.55), 3 if attivo else 2, 10)
	p.gui_input.connect(func(e):
		if _tocco(e):
			dettaglio = g
			sporco = true)
	var fh := minf(h - 12, 150.0)
	var fw := minf(w * 0.3, fh * 0.75)
	if G["eroe"] != "":
		_img(p, "eroi/" + G["eroe"], 4, 6, fw, fh)
	var tx := fw + 10
	var tw := w - tx - 6
	var nome_eroe = Dati.EROI[G["eroe"]]["n"] if G["eroe"] != "" else "?"
	var fs := int(clampf(minf(h / 9.0, (w - fw - 16) / 9.5), 12.0, 22.0))
	_et(p, nome_eroe, fs + 4, col.lightened(0.35), tx, 4, tw, font_m, false, false)
	var tipo := {"umano": "", "ia": " (computer)", "online": " (online)"}.get(posti[g]["tipo"] if g < posti.size() else "ia", "")
	_et(p, G["nome"] + tipo, fs - 2, GRIGIO, tx, 4 + fs * 1.45, tw, font_b, false, false)
	# attributi
	var ay := 4 + fs * 2.75
	var aw := tw / 3.0
	var i := 0
	for a in Dati.ATTR:
		var ferito: bool = G["inf"][a]
		var v = motore.attr(g, a)
		var b := _pan(p, tx + i * aw, ay, aw - 4, fs * 2.2, Color(0.5, 0.1, 0.1) if ferito else Color(0.16, 0.18, 0.23), Color(0, 0, 0, 0), 0, 6)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_et(b, {"comando": "COM", "forza": "FOR", "velocita": "VEL"}[a], fs - 5, GRIGIO, 0, 0, aw - 4, font_m, true, false)
		_et(b, str(v) + ("" if not ferito else " (%d)" % motore.base(g, a)), fs + 1, CREMA, 0, fs * 0.75, aw - 4, font_m, true, false)
		i += 1
	var ry := ay + fs * 2.4
	var righe := [
		"Opliti %d (riserva %d)" % [motore.sul_tabellone(g), motore.riserva(g)],
		"Sacerdoti %d  Carte %d" % [int(G["sac"]), G["mano"].size() if not G.has("nmano") else int(G["nmano"])],
		"Regioni %d  Terre %d" % [motore.regioni_di(g).size(), motore.terre_di(g).size()],
		"Templi %d/%d  Mostri %d/3" % [motore.templi_di(g), motore.soglia_templi(), G["trofei"].size()],
	]
	for t in righe:
		if ry + fs * 1.3 > h - 4:
			break
		_et(p, t, fs - 4, CREMA, tx, ry, tw, font_b, false, false)
		ry += fs * 1.15
	# gloria, artefatti, benedizioni: piccoli segni in basso
	var iy := maxf(ry + 2, fh + 8)
	if iy + 26 < h:
		var ix := 6.0
		for t in G["glorie"]:
			_img(p, "segnalini/gloria_" + t, ix, iy, 26, 26)
			ix += 28
		for m in G["trofei"]:
			_img(p, "mostri/" + m, ix, iy - 4, 30, 30)
			ix += 30
		var extra := "%d art. / %d bened." % [G["art"].size(), G["ben"].size()]
		if int(G.get("ori", 0)) > 0:
			extra += " / %d oricalco" % int(G["ori"])
		if int(G.get("mele", 0)) > 0:
			extra += " / %d mele" % int(G["mele"])
		if motore.X.has("inferi"):
			extra += " / inferi %d" % int(motore.X["inferi"].get(g, 0))
		if not G.get("pot", []).is_empty():
			extra += " / %d potenz." % G["pot"].size()
		if G["impresa"].size() > 0:
			extra = "Impresa: %s (%d)" % [Dati.IMPRESE[G["impresa"]["id"]]["n"], int(G["impresa"]["gr"]) + 1]
		_et(p, extra, fs - 5, ORO, ix + 4, iy + 2, w - ix - 10, font_b, false, false)
	# azioni speciali usate

# ------------------------------------------------------------------ colonna a destra
func _pannello_destro(x: float, y: float, w: float, h: float) -> void:
	_pan(radice, x, y, w, h, Color(0.07, 0.08, 0.11), Color(0, 0, 0, 0), 0, 0)
	var d := domanda_attiva()
	var info_h := clampf(h * 0.36, 240.0, 370.0)
	var qh := h - info_h - 10
	var qy := y + 6
	if consigli and not d.is_empty() and _mia(d) and not ospite:
		var ch := clampf(qh * 0.34, 120.0, 260.0)
		_consigliere(x + 6, qy, w - 12, ch, d)
		qy += ch + 8
		qh -= ch + 8
	_domanda_pannello(x + 6, qy, w - 12, qh, d)
	_info(x + 6, y + h - info_h - 4, w - 12, info_h)

func _info(x: float, y: float, w: float, h: float) -> void:
	var p := _pan(radice, x, y, w, h, Color(0.09, 0.1, 0.13), ORO.darkened(0.6), 1, 10)
	# i mostri sulla mappa: tocca per vedere la plancia, le ferite e le evoluzioni
	_et(p, "Mostri", 17, Color(0.85, 0.6, 1.0), 8, 2, 80, font_m)
	var mm = motore.mostri_in_gioco()
	var ms := minf(54.0, (w - 90) / maxf(1, mm.size()) - 4)
	var i := 0
	for m in mm:
		var mk: String = m
		var bx := 86 + i * (ms + 4)
		var b := _pan(p, bx, 2, ms, ms, Color(0.16, 0.12, 0.2), Color(0.6, 0.35, 0.8), 2, 8)
		b.gui_input.connect(func(e):
			if _tocco(e):
				mostro_dett = mk
				sporco = true)
		_img(b, "mostri/" + m, 2, 2, ms - 4, ms - 4)
		var fatte := 0
		for f in motore.MO[m]["ferite"]:
			if int(f[2]) >= 0:
				fatte += 1
		_et(b, "%d/%d" % [fatte, motore.MO[m]["ferite"].size()], 12, CREMA, 0, ms - 17, ms - 3, font_m, true, false)
		i += 1
	if mm.is_empty():
		_et(p, "nessun mostro sulla mappa", 15, GRIGIO, 90, 6, w - 100)
	var y0 := 2 + 54 + 4
	_et(p, "Imprese", 17, ORO2, 8, y0, w * 0.6, font_m)
	var rw = motore.rw()
	var cw := _carta_dim((w * 0.6 - 20) / 3.0, (h - y0) * (0.33 if rw else 0.5))
	# la carta Tempio di questa partita (quali templi danno la Scelta di Benedizioni, premio dell'Oracolo)
	var tx0 := 8 + 3 * (cw.x + 4) + 6
	var tw := w - tx0 - 8
	_et(p, "Templi %d/%d" % [motore.templi_fatti, motore.max_templi], 17, Color(1, 0.92, 0.6), tx0, y0, tw, font_m, false, false)
	if not motore.carta_tempio.is_empty():
		var ct: String = "tempio_" + str(motore.carta_tempio["id"])
		var th := minf(cw.y, tw * 496.0 / 693.0)
		_img(p, "carte/" + ct, tx0, y0 + 24, tw, th, func():
			zoom_carta = ct
			sporco = true)
	i = 0
	for q in motore.slot_imprese:
		var qq: String = q
		_img(p, "carte/" + q, 8 + i * (cw.x + 4), y0 + 24, cw.x, cw.y, func():
			zoom_carta = qq
			sporco = true)
		i += 1
	if motore.slot_imprese.is_empty():
		_et(p, "nessuna impresa sul tabellone", 15, GRIGIO, 8, y0 + 28, w - 16)
	var my := y0 + 24 + cw.y + 6
	if rw:
		# carte scoperte: eventi, combattimento, artefatti neutrali (più le imprese segrete ancora nel mazzo)
		if not motore.mazzo_q.is_empty():
			_et(p, "+%d coperte" % motore.mazzo_q.size(), 14, GRIGIO, 84, y0 + 3, 110, font_b, false, false)
		_et(p, "Scoperte", 17, AZZURRO, 8, my, w - 16, font_m, false, false)
		var mod := _carte_moduli()
		if not mod.is_empty():
			_btn(p, "Carte dei moduli (%d)" % mod.size(), 14, w - 190, my - 2, 182, 24, func():
				mostra_moduli = true
				sporco = true, true, PIETRA2, font_m)
		var sc := []
		for e in motore.ev_scoperti:
			sc.append(e)
		for c in motore.scop_c:
			sc.append(c)
		for a in motore.scop_art:
			sc.append(a)
		var sw := minf((w - 16) / 6.0 - 4, (h - my - 24) * 0.42 * 496.0 / 693.0)
		var sh := sw * 693.0 / 496.0
		var k := 0
		for c in sc:
			var cc: String = c
			_img(p, "carte/" + c, 8 + k * (sw + 4), my + 22, sw, sh, func():
				zoom_carta = cc
				sporco = true)
			k += 1
		my += 22 + sh + 6
	# i monumenti: fino a 4 in una riga con il potere, di più in due righe con solo nome e livello (toccando si legge tutto)
	var nm: int = motore.MON.size()
	var due := nm > 4
	var per_riga: int = ceili(nm / 2.0) if due else maxi(3, nm)
	var mw := (w - 16) / float(per_riga)
	var mh := (h - my - 8) / (2.0 if due else 1.0)
	i = 0
	for m in motore.MON.keys():
		var liv := int(motore.MON[m]["liv"])
		var bx := 8 + (i % per_riga) * mw
		var b := _pan(p, bx, my + (i / per_riga) * mh, mw - 6, mh - (4 if due else 0), Color(0.13, 0.14, 0.18), Color(Dati.MONUMENTI[m]["colore"]), 2, 8)
		b.gui_input.connect(func(e):
			if _tocco(e):
				mostra_dei = true
				sporco = true)
		var att: bool = Dati.MONUMENTI[m].get("attivo", false)
		if due:
			_et(b, Dati.MONUMENTI[m]["n"], 14, CREMA, 0, 1, mw - 6, font_m, true, false)
			_et(b, "attivo" if att else "%d/5" % liv, 13, GRIGIO, 0, 17, mw - 6, font_b, true, false)
		else:
			var tit := "%s %d/5" % [Dati.MONUMENTI[m]["n"], liv] if not att else str(Dati.MONUMENTI[m]["n"])
			_et(b, tit, 15 if nm <= 3 and str(Dati.MONUMENTI[m]["n"]).length() <= 6 else 12, CREMA, 0, 3, mw - 6, font_m, true, false)
			var pot: String = Dati.MONUMENTI[m]["poteri"][liv - 1] if liv > 1 else ("Solo +1 all'attributo." if nm <= 3 else "Solo +1")
			if att and pot.length() > 60:
				pot = "Attivo: tocca per leggere il potere."
			var rp := _rtl_adatta(b, "[center]" + pot + "[/center]", 13, 4, 22, mw - 14, mh - 26, GRIGIO, 9)
			rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		i += 1

## tutti i monumenti con i poteri di ogni livello
func _dei_dettaglio(w: float, h: float) -> void:
	var p := _pan(radice, 0, 0, w, h, Color(0.02, 0.03, 0.05, 0.96), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			mostra_dei = false
			sporco = true)
	_titolo(p, "I monumenti", 36, 0, 10, w)
	var nm: int = motore.MON.size()
	var col: int = (4 if nm > 4 else nm) if w >= h else (2 if nm > 3 else 1)
	var righe := ceili(nm / float(col))
	var cw := (w - 24) / col
	var ch := (h - 76) / righe
	var i := 0
	for m in motore.MON.keys():
		var liv := int(motore.MON[m]["liv"])
		var D: Dictionary = Dati.MONUMENTI[m]
		var b := _pan(p, 12 + (i % col) * cw, 66 + (i / col) * ch, cw - 10, ch - 10, Color(0.1, 0.11, 0.15), Color(D["colore"]), 2, 10)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_et(b, D["n"], 24, ORO2, 0, 6, cw - 10, font_m, true, false)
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
		var rt := _rtl_adatta(b, "\n".join(t), 19, 12, 40, cw - 34, ch - 60, CREMA, 11)
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		i += 1

func _consigliere(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var p := _pan(radice, x, y, w, h, Color(0.06, 0.16, 0.19), AZZURRO.darkened(0.3), 2, 10)
	_et(p, "Il Consigliere", 17, AZZURRO, 10, 4, w - 20, font_m, false, false)
	var t := Guida.spiega(motore, d)
	var bb := t
	if d.get("tipo", "") == "turno" and ia.simulazioni > 0 and not ospite:
		ia.pensa_consiglio(int(d["g"]), d["id"], func(): sporco = true)
		if ia.pensa(int(d["g"])):
			_rtl_adatta(p, bb + "\n[color=#ffe08a]Sto provando le mosse possibili...[/color]", 17, 10, 28, w - 20, h - 34)
			return
	var fatte: Dictionary = ia.piano.get(int(d["g"]), {}).get("fatte", {}).duplicate()
	var sug = ia.decidi(int(d["g"]), d)
	if ia.piano.has(int(d["g"])):
		ia.piano[int(d["g"])]["fatte"] = fatte        # è solo un consiglio: non conta come mossa fatta
	var st := Guida.descrivi(motore, d, sug)
	if st != "":
		bb += "\n[color=#ffe08a]Consiglio: %s[/color]" % st
	var bh := 40.0 if st != "" else 0.0
	_rtl_adatta(p, bb, 17, 10, 28, w - 20, h - 34 - bh)
	if st != "":
		_btn(p, "Fai come consiglia", 16, w - 210, h - 44, 200, 38, func(): rispondi(sug), true, Color(0.12, 0.3, 0.34))

# ------------------------------------------------------------------ la domanda in corso
func _domanda_pannello(x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var p := _pan(radice, x, y, w, h, Color(0.1, 0.11, 0.15), ORO.darkened(0.3), 2, 10)
	if d.is_empty() or not _mia(d):
		var chi := ""
		if not d.is_empty():
			chi = motore.nome(int(d["g"]))
		else:
			for id in motore.aperte:
				chi = motore.nome(int(motore.aperte[id]["g"]))
				break
		_et(p, "Attendi..." if chi == "" else "Sta decidendo %s..." % chi, 22, ORO2, 12, 12, w - 24, font_m)
		var righe := []
		for r in diario.slice(maxi(0, diario.size() - 40)):
			righe.append(("[color=#ffe08a]%s[/color]" if r[1] in ["turno", "titolo"] else "%s") % r[0])
		var rt := _rtl(p, "\n".join(righe), 16, 12, 50, w - 24, h - 60)
		rt.scroll_active = true
		rt.scroll_following = true
		rt.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
		rt.get_v_scroll_bar().mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	var tipo: String = d.get("tipo", "")
	var tfs := 19
	if tipo != "turno":
		_rtl_adatta(p, "[b]%s[/b]" % d.get("t", ""), tfs, 10, 8, w - 20, 84)
	var yy := 96.0
	var ah := h - yy - 8
	match tipo:
		"turno":
			_q_turno(p, 8, 8, w - 16, h - 16, d)
		"scelta":
			if d.get("carte", false) or d.get("cosa", "") == "eroe":
				_et(p, "Tocca la tua scelta al centro dello schermo.", 18, GRIGIO, 10, yy, w - 20)
			else:
				_q_scelta(p, 8, yy, w - 16, ah, d)
		"regione":
			_q_regione(p, 8, yy, w - 16, ah, d)
		"numero":
			_q_numero(p, 8, yy, w - 16, ah, d)
		"carte":
			_q_carte(p, 8, yy, w - 16, ah, d)
		"mossa_opliti":
			_q_mossa(p, 8, yy, w - 16, ah, d)
		"battaglia", "sfida_gioca":
			_q_battaglia(p, 8, yy, w - 16, ah, d)
		"caccia":
			_q_caccia(p, 8, yy, w - 16, ah, d)
		"difesa":
			_q_difesa(p, 8, yy, w - 16, ah, d)

func _q_scelta(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var opz: Array = d["opz"]
	var n := opz.size()
	var bh := clampf((h - 6 * n) / maxf(1, n), 40.0, 78.0)
	for o in opz:
		var k = o["k"]
		var t: String = o["n"]
		if o.has("d") and str(o["d"]) != "":
			t += "\n" + str(o["d"])
		var fs := 18 if not o.has("d") else 15
		var col := Color(0.35, 0.12, 0.1) if k == "no" else PIETRA2
		if Dati.COLORI.has(str(k)):
			col = Color(Dati.COLORI[str(k)]).darkened(0.35)
		_btn(p, t, fs, x, y, w, bh, func(): rispondi(k), true, col)
		y += bh + 6

func _q_numero(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var mn := int(d.get("min", 0))
	var mx := int(d.get("max", 1))
	var n := mx - mn + 1
	var col := mini(5, n)
	var bw := (w - (col - 1) * 6) / col
	for v in range(mn, mx + 1):
		var i := v - mn
		var vv := v
		_btn(p, str(v), 26, x + (i % col) * (bw + 6), y + (i / col) * 66, bw, 60, func(): rispondi(vv))

func _q_regione(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	_et(p, "Tocca la regione o sceglila qui:", 15, GRIGIO, x, y, w, font_b, false, false)
	y += 30
	var regs: Array = d["regioni"].duplicate()
	regs.sort_custom(func(a, b): return Dati.nome(a) < Dati.nome(b))
	var col := 2 if regs.size() > 6 else 1
	var righe := ceili(regs.size() / float(col))
	var extra := 52.0 if d.get("annulla", false) else 0.0
	var bh := clampf((h - 50 - extra) / maxf(1, righe) - 5, 26.0, 52.0)
	var bw := (w - (col - 1) * 6) / col
	for i in regs.size():
		var r: String = regs[i]
		_btn(p, Dati.nome(r), 15 if bh < 36 else 18, x + (i % col) * (bw + 6), y + (i / col) * (bh + 5), bw, bh, func(): rispondi(r))
	if d.get("annulla", false):
		_btn(p, "Annulla / resta qui", 17, x, p.size.y - 54, w, 44, func(): rispondi(""), true, Color(0.35, 0.12, 0.1))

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
	if not sel.has("da"):
		_et(p, "1. Tocca sulla mappa la regione da cui partono gli opliti (evidenziate).", 16, GRIGIO, x, y, w)
		y += 50
		var fonti := []
		for m in mosse:
			if not fonti.has(m["da"]):
				fonti.append(m["da"])
		var bw := (w - 6) / 2.0
		var bh := clampf((h - 120) / ceilf(fonti.size() / 2.0) - 5, 30.0, 48.0)
		for i in fonti.size():
			var r: String = fonti[i]
			_btn(p, "%s (%d)" % [Dati.nome(r), motore.op(r, int(d["g"]))], 16, x + (i % 2) * (bw + 6), y + (i / 2) * (bh + 5), bw, bh, func():
				sel = {"da": r}
				sporco = true)
	else:
		var da: String = sel["da"]
		_et(p, "Da %s. 2. Tocca la regione di arrivo:" % Dati.nome(da), 16, AZZURRO, x, y, w)
		y += 30
		var dest := mosse.filter(func(m): return m["da"] == da)
		if sel.has("a"):
			var m := {}
			for x2 in dest:
				if x2["a"] == sel["a"]:
					m = x2
			var mx := mini(int(m.get("max", 1)), int(d["budget"]))
			_et(p, "Verso %s: quanti opliti?" % Dati.nome(sel["a"]), 18, ORO2, x, y, w, font_m)
			y += 34
			var col := mini(5, mx)
			var bw := (w - (col - 1) * 6) / col
			for v in range(1, mx + 1):
				var vv := v
				_btn(p, str(v), 24, x + ((v - 1) % col) * (bw + 6), y + ((v - 1) / col) * 60, bw, 54, func():
					rispondi({"da": da, "a": sel["a"], "n": vv}))
			y += ceili(mx / float(col)) * 60 + 6
		else:
			var bw := (w - 6) / 2.0
			var i := 0
			for m in dest:
				var a: String = m["a"]
				var t := Dati.nome(a) if Dati.REGIONI.has(a) else ("Entra in città (fortifica)" if a == "fortezza" else "Esci dalla città")
				if Dati.REGIONI.has(a) and not motore.altri_in(a, int(d["g"])).is_empty():
					t += " - battaglia"
				_btn(p, t, 14, x + (i % 2) * (bw + 6), y + (i / 2) * 42, bw, 38, func():
					if Dati.REGIONI.has(a):
						sel["a"] = a
						sporco = true
					else:
						rispondi({"da": da, "a": a, "n": 1}))
				i += 1
			y += ceili(i / 2.0) * 42 + 6
		_btn(p, "Cambia regione di partenza", 15, x, p.size.y - 104, w, 42, func():
			sel = {}
			sporco = true)
	_btn(p, "Fine movimento", 18, x, p.size.y - 54, w, 46, func(): rispondi({"fine": true}), true, Color(0.35, 0.12, 0.1))

func _q_carte(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var scelte: Array = sel.get("carte", [])
	var mn := int(d.get("min", 0))
	var mx := int(d.get("max", 1))
	_et(p, "Tocca le carte nella tua mano (in basso). Scelte: %d (da %d a %d)." % [scelte.size(), mn, mx], 17, GRIGIO, x, y, w)
	_btn(p, "Conferma", 22, x, p.size.y - 60, w, 50, func(): rispondi(scelte.duplicate()), scelte.size() >= mn and scelte.size() <= mx, ROSSO)

func _q_battaglia(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	if d.get("tipo", "") == "sfida_gioca":
		_et(p, "Tocca una carta della mano per giocarla: nella Sfida conta solo il suo valore. Ognuno deve giocarne almeno una e non più della sua Velocità.", 16, GRIGIO, x, y, w)
	else:
		_et(p, "Tocca una carta della mano per giocarla (quelle illuminate). Il difensore gioca per primo; chi passa non gioca più.", 16, GRIGIO, x, y, w)
	_btn(p, "PASSO", 26, x, p.size.y - 64, w, 54, func(): rispondi("passo"), not d.get("obbligo", false), Color(0.35, 0.12, 0.1))

func _q_caccia(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var colpi: Array = d["colpi"]
	_et(p, "Tocca una carta della mano per colpire con quell'arma, oppure scegli un colpo:", 15, GRIGIO, x, y, w)
	y += 44
	var bh := clampf((h - 120) / maxf(1, colpi.size()) - 4, 26.0, 44.0)
	var visti := {}
	for c in colpi:
		var chiave := str(c["i"]) + str(c["carte"])
		if visti.has(chiave):
			continue
		visti[chiave] = true
		var f: Array = motore.MO[d["m"]]["ferite"][int(c["i"])]
		var pr: String = {"": "", "P": " (premio sacerdote)", "A": " (premio artefatto)"}[f[1]]
		var cc = c
		_btn(p, "Ferita %s%s: %s" % [Dati.NOMI_ARMI[f[0]], pr, " + ".join(c["carte"].map(func(k): return Dati.COMBATTIMENTO[k]["nome"]))], 13, x, y, w, bh, func(): rispondi(cc))
		y += bh + 4
		if y > p.size.y - 110:
			break
	var t := "Basta: tocca al mostro" if int(d["fatte"]) > 0 else "Non posso ferire (la caccia finisce)"
	_btn(p, t, 18, x, p.size.y - 58, w, 50, func(): rispondi({"basta": true}), true, Color(0.35, 0.12, 0.1))

func _q_difesa(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var scelte: Array = sel.get("carte", [])
	var tot := 0
	for c in scelte:
		tot += int(Dati.COMBATTIMENTO[c]["forza"])
	var sch: bool = sel.get("schivata", false)
	if sch:
		tot += int(d["vel"])
	var scudo = scelte.size() == 1 and Dati.COMBATTIMENTO[scelte[0]]["arma"] == "scudo"
	_et(p, "Tocca le carte per difenderti: totale %d su %d.%s" % [tot, int(d["forza"]), " Lo scudo para tutto ma costa 1 infortunio." if scudo else ""], 17, ORO2 if tot >= int(d["forza"]) or scudo else GRIGIO, x, y, w, font_m)
	if d.get("schivata", false):
		var cb := CheckBox.new()
		cb.text = "Schivata avanzata (+%d)" % int(d["vel"])
		cb.button_pressed = sch
		cb.position = Vector2(x, y + 60)
		cb.toggled.connect(func(v):
			sel["schivata"] = v
			sporco = true)
		p.add_child(cb)
	var ok = not scelte.is_empty() and (tot >= int(d["forza"]) or scudo)
	_btn(p, "Mi difendo", 22, x, p.size.y - 116, w, 52, func():
		var r := {"carte": scelte.duplicate()}
		if sch:
			r["schivata"] = true
		rispondi(r), ok, VERDE.darkened(0.3))
	_btn(p, "Non mi difendo", 20, x, p.size.y - 58, w, 50, func(): rispondi({}), true, Color(0.35, 0.12, 0.1))

func _q_turno(p: Control, x: float, y: float, w: float, h: float, d: Dictionary) -> void:
	var opz: Array = d["opz"]
	var g := int(d["g"])
	var gruppi := {"normale": [], "ben": [], "art": [], "carta": [], "speciale": []}
	for o in opz:
		gruppi[o["gruppo"]].append(o)
	var fs := 17
	_et(p, "Azioni normali (nell'ordine: preghiera, eroe, opliti, sfida)" if motore.rw() else "Azioni normali (in qualsiasi ordine, una volta ciascuna)", 15, ORO2, x, y, w, font_m)
	y += 26
	var altre = gruppi["normale"] + gruppi["ben"] + gruppi["carta"]
	var bw := (w - 6) / 2.0
	var bh := 44.0
	if altre.is_empty():
		_et(p, "Nessuna azione normale rimasta.", 15, GRIGIO, x, y, w)
		y += 26
	for i in altre.size():
		var o: Dictionary = altre[i]
		var k: String = o["k"]
		_btn(p, o["n"], 15, x + (i % 2) * (bw + 6), y + (i / 2) * (bh + 5), bw, bh, func():
			rispondi({"a": k.get_slice(":", 0), "k": k.get_slice(":", 1)}))
	y += ceili(altre.size() / 2.0) * (bh + 5) + 4
	if not gruppi["art"].is_empty():
		_et(p, "Artefatti carichi", 15, ORO2, x, y, w, font_m)
		y += 24
		var aw := minf(78.0, (w - 6 * 4) / 5.0)
		var i := 0
		for o in gruppi["art"]:
			var k: String = o["k"]
			var a := k.get_slice(":", 1)
			_img(p, "carte/" + a, x + i * (aw + 6), y, aw, aw * 1.5, func():
				rispondi({"a": "art", "k": a}))
			i += 1
		y += aw * 1.5 + 6
	_et(p, "Azione speciale (una, chiude il turno)", 15, ORO2, x, y, w, font_m)
	y += 26
	var sp: Array = gruppi["speciale"]
	var resto := h - (y - 8) - 4
	var sh := clampf(resto / ceilf(sp.size() / 2.0) - 5, 34.0, 64.0)
	for i in sp.size():
		var o: Dictionary = sp[i]
		var k: String = o["k"]
		var ok := str(o.get("no", "")) == ""
		var bx := x + (i % 2) * (bw + 6)
		var by := y + (i / 2) * (sh + 5)
		var b := _btn(p, "" if not ok else str(o["n"]), 16, bx, by, bw, sh, func():
			rispondi({"a": "speciale", "k": k.get_slice(":", 1)}), ok, Color(0.42, 0.14, 0.1) if k.ends_with("monumento") else Color(0.18, 0.2, 0.27))
		if not ok:
			# azione non disponibile: nome e motivo, piccolo, dentro il riquadro
			_et(b, str(o["n"]), 15, Color(0.62, 0.62, 0.66), 4, 3, bw - 8, font_m, true, false)
			if sh >= 44:
				_et(b, str(o["no"]), 12, Color(0.5, 0.5, 0.54), 4, 23, bw - 8, font_b, true, true, sh - 26).clip_text = true

# ------------------------------------------------------------------ la mano (in basso)
func _mano(x: float, y: float, w: float, h: float) -> void:
	_pan(radice, x, y, w, h, Color(0.06, 0.07, 0.09), Color(0, 0, 0, 0), 0, 0)
	var g := mano_di
	if ospite:
		g = ospite_g
	if g < 0:
		for i in posti.size():
			if posti[i]["tipo"] == "umano":
				g = i
				break
	if g < 0 or g >= motore.n():
		_et(radice, "Partita fra computer.", 18, GRIGIO, x + 12, y + 12, w)
		return
	var G: Dictionary = motore.G[g]
	var d := domanda_attiva()
	var mia := not d.is_empty() and _mia(d) and int(d["g"]) == g
	var tipo: String = d.get("tipo", "") if mia else ""
	_et(radice, "Carte combattimento di %s (%d/%d)" % [motore.chi(g), G["mano"].size(), motore.limite_mano(g)], 15, ORO2, x + 10, y + 2, w - 20, font_m, false, false)
	var ch := h - 30
	var cd := _carta_dim(ch, ch)
	var n: int = G["mano"].size()
	var spazio := (w - 20) / maxf(1, n)
	var passo := minf(cd.x + 8, spazio)
	var cx := x + 10
	var scelte: Array = sel.get("carte", [])
	for c in G["mano"]:
		var cc: String = c
		var giocabile := false
		match tipo:
			"battaglia", "sfida_gioca":
				giocabile = d["carte"].has(c)
			"caccia":
				for col in d["colpi"]:
					if col["carte"] == [c]:
						giocabile = true
			"carte", "difesa":
				giocabile = d.get("carte", G["mano"]).has(c)
		var su := scelte.has(c)
		var r := _img(radice, "carte/" + c, cx, y + 26 - (14 if su else 0), cd.x, cd.y, func(): _tocca_carta(cc))
		if tipo in ["battaglia", "sfida_gioca", "caccia"] and not giocabile:
			r.modulate = Color(0.45, 0.45, 0.48)
		if su or (giocabile and tipo in ["battaglia", "sfida_gioca", "caccia"]):
			var b := Panel.new()
			b.position = Vector2(-3, -3)
			b.size = cd + Vector2(6, 6)
			b.add_theme_stylebox_override("panel", _stile(Color(0, 0, 0, 0), ORO2 if su else AZZURRO, 3, 10))
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.add_child(b)
		cx += passo
	# artefatti e benedizioni del giocatore, a destra della mano (piccoli)
	var ax := x + 10 + n * passo + 16
	var aw := cd.y * 0.42
	for a in G["art"]:
		if ax + aw > x + w - 8:
			break
		var aa: String = a["id"]
		var im := _img(radice, "carte/" + aa, ax, y + 26, aw, aw * 1.5, func():
			zoom_carta = aa
			sporco = true)
		if not a["carico"]:
			im.modulate = Color(0.4, 0.4, 0.4)
		ax += aw + 6
	for b in G["ben"]:
		if ax + aw * 1.4 > x + w - 8:
			break
		var bb: String = b
		_img(radice, "carte/" + bb, ax, y + 26 + aw * 0.4, aw * 1.4, aw, func():
			zoom_carta = bb
			sporco = true)
		ax += aw * 1.4 + 6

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
	var bw := minf(w * 0.96, 760.0)
	var bh := minf(h * 0.42, 300.0)
	var bx := x + (w - bw) / 2
	var by := y + h - bh - 10
	var p := _pan(radice, bx, by, bw, bh, Color(0.05, 0.05, 0.07, 0.9), ROSSO, 2, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r: String = B["r"]
	_et(p, ("Sfida fra eroi in %s" if B.get("sfida", false) else "Battaglia in %s") % Dati.nome(r), 24, ORO2, 0, 6, bw, font_t, true, false)
	var d := domanda_attiva()
	var lati := [[int(B["att"]), "Attacca", B.get("ga", []), B.get("fa", {})], [int(B["dif"]), "Difende", B.get("gd", []), B.get("fd", {})]]
	if not d.is_empty() and d.get("tipo", "") in ["battaglia", "sfida_gioca"]:
		lati[0][2] = d["mie"] if int(d["g"]) == int(B["att"]) else d["sue"]
		lati[1][2] = d["mie"] if int(d["g"]) == int(B["dif"]) else d["sue"]
		lati[0][3] = {"f": d["fa"]}
		lati[1][3] = {"f": d["fd"]}
	for i in 2:
		var g: int = lati[i][0]
		var lx := 10 + i * bw / 2
		var col: Color = Dati.COLORI.get(motore.G[g]["colore"], GRIGIO)
		_img(p, "eroi/" + motore.G[g]["eroe"], lx, 44, 70, 100)
		_et(p, "%s - %s" % [lati[i][1], motore.chi(g)], 18, col.lightened(0.3), lx + 76, 44, bw / 2 - 90, font_m, false, false)
		if B.get("sfida", false):
			_et(p, "Forza dell'eroe: %d" % motore.attr(g, "forza"), 17, CREMA, lx + 76, 70, bw / 2 - 90)
		else:
			_et(p, "Opliti: %d" % motore.op(r, g), 17, CREMA, lx + 76, 70, bw / 2 - 90)
		if not lati[i][3].is_empty():
			_et(p, "Forza: %d" % int(lati[i][3]["f"]), 26, ORO2, lx + 76, 96, bw / 2 - 90, font_m)
		var cw := _carta_dim(60, bh - 160)
		var j := 0
		for c in lati[i][2]:
			_img(p, "carte/" + c, lx + j * (cw.x + 4), 150, cw.x, cw.y)
			j += 1
	if B.has("fine"):
		_et(p, "Vince %s!" % motore.chi(int(B["fine"]["vin"])), 30, ORO2, 0, bh - 46, bw, font_t, true, false)

func _finestra_caccia(x: float, y: float, w: float, h: float) -> void:
	var C := caccia_ora
	if not C.has("m"):
		return
	var m: String = C["m"]
	var bw := minf(w * 0.7, 620.0)
	var th := bw * 788.0 / 1182.0
	var bx := x + 10
	var by := y + 10
	var p := _pan(radice, bx, by, bw, th + 70, Color(0.05, 0.05, 0.07, 0.92), Color(0.7, 0.3, 0.9), 2, 12)
	_img(p, "mostri/plancia_" + m, 0, 0, bw, th, func():
		mostro_dett = m
		sporco = true)
	var fer: Array = motore.MO[m]["ferite"]
	var fw := minf(56.0, (bw - 20) / maxf(1, fer.size()) - 4)
	var i := 0
	for f in fer:
		var fx := 10 + i * (fw + 4)
		var b := _pan(p, fx, th + 6, fw, fw, Color(0.15, 0.15, 0.18), Color(0.4, 0.6, 1.0) if f[1] == "P" else (Color(1, 0.85, 0.3) if f[1] == "A" else Color(0.5, 0.15, 0.15)), 2, 6)
		_img(b, "icone/" + f[0], 3, 3, fw - 6, fw - 6)
		if int(f[2]) >= 0:
			var seg := _pan(b, 0, 0, fw, fw, Color(Dati.COLORI[motore.G[int(f[2])]["colore"]], 0.75), Color(1, 1, 1), 2, 6)
			_et(seg, "X", int(fw * 0.6), Color.WHITE, 0, fw * 0.12, fw, font_m, true, false)
		i += 1
	if C.has("fine"):
		var es := "Mostro ucciso!" if C["fine"]["esito"] == "successo" else "Caccia finita"
		_et(p, es, 26, ORO2, 0, th * 0.4, bw, font_t, true, false)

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
	var p := _pan(radice, x, y, w, h, Color(0.03, 0.04, 0.06, 0.9), Color(0, 0, 0, 0), 0, 0)
	_titolo(p, d["t"], 28, 0, 10, w)
	var opz: Array = d["opz"]
	var n := opz.size()
	var cw := (w - 30) / n - 10
	for i in n:
		var o: Dictionary = opz[i]
		var k = o["k"]
		var cx := 15 + i * (cw + 10)
		var b := _pan(p, cx, 70, cw, h - 90, Color(0.1, 0.11, 0.15), ORO.darkened(0.3), 2, 12)
		b.gui_input.connect(func(e):
			if _tocco(e):
				rispondi(k))
		var ih := (h - 90) * 0.42
		_img(b, "eroi/" + str(k), 0, 8, cw, ih)
		_et(b, o["n"], 26, ORO2, 0, ih + 12, cw, font_t, true, false)
		_rtl_adatta(b, "[b]Abilità:[/b] %s\n[b]Bonus iniziale:[/b] %s\n[color=#8fd8e6]%s[/color]" % [o["d"], o["bonus"], o["consiglio"]], 17, 10, ih + 52, cw - 20, h - 90 - ih - 60)

func _mostra_scena(x: float, y: float, w: float, h: float) -> void:
	var s := scena_ora
	match s.get("tipo", ""):
		"carta", "attacco":
			var img := str(s["img"])
			var oriz := Dati.BENEDIZIONI.has(img)
			var cd := _carta_dim(minf(w * 0.4, 340.0), h * 0.62, oriz)
			if oriz:
				cd = Vector2(minf(w * 0.5, 480.0), minf(w * 0.5, 480.0) * 496.0 / 693.0)
			var p := _img(radice, "carte/" + img, x + (w - cd.x) / 2, y + (h - cd.y) / 2 - 20, cd.x, cd.y)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if s.get("tipo") == "attacco":
				_et(radice, "Forza dell'attacco: %d" % int(s["f"]), 30, Color(1, 0.5, 0.4), x, y + (h + cd.y) / 2 - 10, w, font_t, true, false)
		"dado":
			var sz := 150.0
			var p := _pan(radice, x + (w - 320) / 2, y + h * 0.3, 320, sz + 70, Color(0.05, 0.05, 0.07, 0.92), Color(0.7, 0.3, 0.9), 2, 12)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_img(p, "mostri/" + str(s["m"]), 10, 10, sz * 0.8, sz)
			_img(p, "segnalini/dado_" + str(s["f"]), 170, 20, 130, 130)
			_et(p, Dati.MOSTRI[s["m"]]["n"] + ": " + {"muovi": "si muove", "azione": "attacca", "niente": "niente", "scelta": "muove o attacca"}[s["f"]], 20, CREMA, 0, sz + 22, 320, font_m, true, false)

func _finestra_fine(x: float, y: float, w: float, h: float) -> void:
	var bw := minf(w * 0.9, 640.0)
	var p := _pan(radice, x + (w - bw) / 2, y + h * 0.2, bw, 300, Color(0.04, 0.05, 0.08, 0.95), ORO, 3, 16)
	var g = motore.vincitore
	if g < 0:
		_titolo(p, "Il cielo crolla!", 40, 0, 20, bw)
		_et(p, "Atlante cede e nessuno ha il suo bonus: perdono tutti.", 22, CREMA, 0, 84, bw, font_m, true)
		_et(p, "Dopo %d giri." % motore.giro, 20, GRIGIO, 0, 120, bw, font_b, true)
	else:
		_titolo(p, "%s vince!" % motore.chi(g), 40, 0, 20, bw)
		_et(p, Motore.NOMI_VITTORIE.get(motore.vittoria, ""), 24, CREMA, 0, 84, bw, font_m, true)
		_et(p, "%s (%s) dopo %d giri." % [motore.nome(g), motore.chi(g), motore.giro], 20, GRIGIO, 0, 120, bw, font_b, true)
	_btn(p, "Rivedi la partita", 22, 30, 200, bw / 2 - 45, 64, _avvia_replay, not foto_iniziale.is_empty())
	_btn(p, "Menu", 22, bw / 2 + 15, 200, bw / 2 - 45, 64, func():
		schermo = "menu"
		sporco = true)

func _dettaglio(w: float, h: float) -> void:
	var g := dettaglio
	var G: Dictionary = motore.G[g]
	var p := _pan(radice, 0, 0, w, h, Color(0.02, 0.03, 0.05, 0.94), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			dettaglio = -1
			sporco = true)
	var pw := minf(w * 0.6, (h - 290) * 1653.0 / 1182.0)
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
	_et(p, "%s - %s" % [motore.chi(g), G["nome"]], 28, ORO2, tx, 20, w - tx - 20, font_t)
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
	_et(p, "\n".join(righe), 18, CREMA, tx, 66, w - tx - 20)
	var y := ph + 40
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
	_et(p, "Tocca per chiudere", 16, GRIGIO, 0, h - 30, w, font_b, true)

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
	var p := _pan(radice, 0, 0, w, h, Color(0.02, 0.03, 0.05, 0.95), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			mostro_dett = ""
			sporco = true)
	var pw := minf(w * 0.62, (h - 220) * 1182.0 / 788.0)
	var ph := pw * 788.0 / 1182.0
	_img(p, "mostri/plancia_" + m, 20, 20, pw, ph)
	var tx := pw + 40
	var tw := w - tx - 20
	_titolo(p, Dati.MOSTRI[m]["n"], 40, tx, 20, tw)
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
	_et(p, "\n".join(righe), 20, CREMA, tx, 84, tw)
	# evoluzioni con regola nuova: le loro carte
	var ev := []
	for e in Dati.EVENTI_MOSTRO.values():
		if e["mostro"] == m and e["evolve"].has("regola") and M["evol"].has(e["evolve"]["regola"]):
			ev.append(e["id"])
	if not ev.is_empty():
		_et(p, "Evoluzioni in gioco", 20, Color(0.85, 0.6, 1.0), tx, 300, tw, font_m)
		var cd := _carta_dim(minf(170.0, tw / 2.0), h - 360)
		var i := 0
		for e in ev:
			var ee: String = e
			_img(p, "carte/" + e, tx + i * (cd.x + 10), 334, cd.x, cd.y, func():
				zoom_carta = ee
				sporco = true)
			i += 1
	# striscia delle ferite
	var fer: Array = M["ferite"]
	var fw := minf(96.0, (pw - 20) / maxf(1, fer.size()) - 8)
	var i := 0
	for f in fer:
		var fx := 20 + i * (fw + 8)
		var b := _pan(p, fx, ph + 40, fw, fw, Color(0.15, 0.15, 0.18), Color(0.4, 0.6, 1.0) if f[1] == "P" else (Color(1, 0.85, 0.3) if f[1] == "A" else Color(0.5, 0.15, 0.15)), 3, 8)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_img(b, "icone/" + f[0], 5, 5, fw - 10, fw - 10)
		if int(f[2]) >= 0:
			var seg := _pan(b, 0, 0, fw, fw, Color(Dati.COLORI[motore.G[int(f[2])]["colore"]], 0.75), Color(1, 1, 1), 2, 8)
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_et(seg, "X", int(fw * 0.6), Color.WHITE, 0, fw * 0.12, fw, font_m, true, false)
		_et(p, Dati.NOMI_ARMI[f[0]], 14, GRIGIO, fx - 6, ph + 44 + fw, fw + 12, font_b, true, false)
		i += 1
	_et(p, "Tocca per chiudere", 16, GRIGIO, 0, h - 30, w, font_b, true)

func _diario(w: float, h: float) -> void:
	var dw := minf(w * 0.5, 720.0)
	var p := _pan(radice, w - R_W - dw - 10, TOP + 8, dw, h - TOP - BOT - 16, Color(0.03, 0.04, 0.06, 0.95), ORO.darkened(0.3), 2, 10)
	_et(p, "Diario della partita", 20, ORO2, 12, 6, dw - 120, font_m)
	_btn(p, "Chiudi", 16, dw - 100, 6, 90, 34, func():
		mostra_diario = false
		sporco = true)
	var fs := 16
	var righe := int((p.size.y - 50) / (fs * 1.35))
	var parti := diario.slice(maxi(0, diario.size() - righe))
	var yy := 46.0
	for r in parti:
		var col := CREMA
		match r[1]:
			"turno", "titolo": col = ORO2
			"battaglia", "morte": col = Color(1, 0.6, 0.5)
			"mostro", "caccia": col = Color(0.9, 0.65, 1.0)
			"ben", "art", "impresa": col = AZZURRO
		_et(p, r[0], fs, col, 12, yy, dw - 24, font_b, false, false)
		yy += fs * 1.35

## carte dei moduli opzionali in gioco: [id, didascalia]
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
	var p := _pan(radice, 0, 0, w, h, Color(0, 0, 0, 0.85), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			mostra_moduli = false
			sporco = true)
	var l := _carte_moduli()
	_titolo(p, "Carte dei moduli", 40, 0, 20, w)
	if l.is_empty():
		return
	var col := mini(l.size(), 5)
	var righe := ceili(l.size() / float(col))
	var cw := minf((w - 40) / col - 12, ((h - 120) / righe - 40) * 0.7)
	var chh := cw / 0.7
	var x0 := (w - col * (cw + 12)) / 2
	for i in l.size():
		var id: String = l[i][0]
		var x := x0 + (i % col) * (cw + 12)
		var y := 90 + (i / col) * (chh + 40)
		if id == "":
			_et(p, l[i][1], 22, ORO2, x, y + chh * 0.4, cw, font_m, true, true)
			continue
		_img(p, "carte/" + id, x, y, cw, chh, func():
			mostra_moduli = false
			zoom_carta = id
			sporco = true)
		_et(p, l[i][1], 15, ORO2, x, y + chh + 4, cw, font_m, true, false)

func _zoom(w: float, h: float) -> void:
	var p := _pan(radice, 0, 0, w, h, Color(0, 0, 0, 0.82), Color(0, 0, 0, 0), 0, 0)
	p.gui_input.connect(func(e):
		if _tocco(e):
			zoom_carta = ""
			sporco = true)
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
	var p := _pan(radice, L_W, h - BOT, w - L_W - R_W, BOT, Color(0.04, 0.05, 0.07, 0.98), ORO, 2, 0)
	_et(p, "Tocca a %s (%s): tocca qui per vedere le tue carte." % [motore.chi(sipario), motore.nome(sipario)], 22, ORO2, 20, BOT / 2 - 20, p.size.x - 40, font_m, true)
	p.gui_input.connect(func(e):
		if _tocco(e):
			sipario = -1
			sporco = true)

# ================================================================== replay finale (continuo, senza pause)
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
	var lw := clampf(w * 0.24, 220.0, 340.0)
	_titolo(radice, "Regolamento", 30, 0, 10, lw)
	var bh := clampf((h - 140) / pagine.size() - 4, 26.0, 46.0)
	for i in pagine.size():
		var k := i
		_btn(radice, pagine[i]["t"], 15 if bh < 36 else 17, 10, 64 + i * (bh + 4), lw - 20, bh, func():
			pagina_regole = k
			sporco = true, true, ROSSO.darkened(0.2) if i == pagina_regole else PIETRA2)
	if get_meta("torna", "") == "guidata":
		_btn(radice, "Inizia la partita guidata", 18, 10, h - 62, lw - 20, 52, func():
			set_meta("torna", "menu")
			_inizia_partita(), true, Color(0.15, 0.32, 0.38))
		_pagina_regole(w, h, lw, pagine)
		return
	_btn(radice, "Torna", 20, 10, h - 62, lw - 20, 52, func():
		schermo = get_meta("torna", "menu")
		if schermo == "regole":
			schermo = "menu"
		sporco = true)
	_pagina_regole(w, h, lw, pagine)

func _pagina_regole(w: float, h: float, lw: float, pagine: Array) -> void:
	var pg: Dictionary = pagine[pagina_regole]
	var x := lw + 20
	var cw := w - x - 20
	_titolo(radice, pg["t"], 34, x, 12, cw)
	var img_w := 0.0
	if pg.has("img"):
		img_w = minf(cw * 0.34, 420.0)
		var tx := _tex(pg["img"])
		if tx:
			var ih := img_w * tx.get_height() / tx.get_width()
			_img(radice, pg["img"], x + cw - img_w, 70, img_w, minf(ih, h - 160))
	_rtl_adatta(radice, pg["c"], 21, x, 70, cw - img_w - (20 if img_w > 0 else 0), h - 150)
	if pagina_regole < pagine.size() - 1:
		_btn(radice, "Avanti", 20, w - 220, h - 62, 200, 52, func():
			pagina_regole += 1
			sporco = true, true, ROSSO.darkened(0.2))
	if pagina_regole > 0:
		_btn(radice, "Indietro", 20, w - 440, h - 62, 200, 52, func():
			pagina_regole -= 1
			sporco = true)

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
	_titolo(radice, "Stanza online", 48, 0, y, w)
	y += 76
	if rete.codice == "":
		_et(radice, "Apro la stanza...", 24, CREMA, x, y, cw, font_m, true)
		return
	_et(radice, "Codice della stanza: %s" % rete.codice, 34, ORO2, x, y, cw, font_t, true)
	y += 60
	_et(radice, "Chi gioca online apre questo link (o il gioco e «Entra in una partita online» con il codice):", 18, CREMA, x, y, cw, font_b, true)
	y += 54
	_et(radice, rete.url_casa, 17, AZZURRO, x, y, cw, font_b, true)
	y += 34
	_btn(radice, "Copia il link", 20, x + cw / 2 - 150, y, 300, 50, func(): rete.copia(rete.url_casa))
	y += 70
	var attesi := posti_conf.slice(0, num_giocatori).filter(func(p): return p["tipo"] == "online").size()
	_et(radice, "Giocatori online entrati: %d di %d" % [stanza_posti.size(), attesi], 22, CREMA, x, y, cw, font_m, true)
	y += 40
	for s in stanza_posti:
		_et(radice, "- " + str(stanza_posti[s]["nome"]), 20, ORO2, x, y, cw, font_b, true)
		y += 32
	_btn(radice, "Indietro", 22, x, h - 90, 200, 60, func():
		schermo = "nuova"
		sporco = true)
	_btn(radice, "INIZIA LA PARTITA", 26, x + cw - 380, h - 90, 380, 60, _inizia_online, stanza_posti.size() >= attesi, ROSSO)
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
	_titolo(radice, "Partita online", int(minf(60.0, w / 12.0)), 0, y, w)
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
	var le_c := LineEdit.new()
	le_c.placeholder_text = "Codice della stanza (4 lettere)"
	le_c.text = ospite_codice
	le_c.max_length = 4
	le_c.position = Vector2(x, y)
	le_c.size = Vector2(bw, 60)
	le_c.add_theme_font_size_override("font_size", 28)
	le_c.alignment = HORIZONTAL_ALIGNMENT_CENTER
	radice.add_child(le_c)
	y += 74
	var le_n := LineEdit.new()
	le_n.placeholder_text = "Il tuo nome"
	le_n.text = ospite_nome
	le_n.max_length = 16
	le_n.position = Vector2(x, y)
	le_n.size = Vector2(bw, 60)
	le_n.add_theme_font_size_override("font_size", 28)
	le_n.alignment = HORIZONTAL_ALIGNMENT_CENTER
	radice.add_child(le_n)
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
			if cosa == "3d":
				_cambia_vista()
		"regole":
			_apri_regole(int(par.get("pagina", "0")))
		"nuova":
			schermo = "nuova"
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
	if par.has("scatta"):
		await get_tree().create_timer(1.0 if par.has("dettaglio") or par.has("mostro") else float(par.get("dopo", "3"))).timeout
		sporco = true
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(par["scatta"]))
		get_tree().quit()
