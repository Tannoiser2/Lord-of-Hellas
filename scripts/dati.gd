class_name Dati
extends RefCounted
## I dati del gioco (mappa, eroi, carte), letti da assets/dati/carte.json (scritto da tools/carte.py).

const MAPPA := 1600.0          # le coordinate delle regioni sono nello spazio 1600x1600 del tabellone
static var D := {}
static var REGIONI := {}
static var TERRE := {}
static var MOSTRI := {}
static var EROI := {}
static var MONUMENTI := {}
static var ARTEFATTI := {}
static var BENEDIZIONI := {}
static var COMBATTIMENTO := {}  # id -> carta
static var ATTACCHI := {}
static var IMPRESE := {}
static var EVENTI_MOSTRO := {}
static var TEMPLI: Array = []
static var AZIONI := {}
static var ORDINE_TERRE := ["rossa", "gialla", "blu", "verde", "bronzo"]
static var ESERCITI := ["rosso", "blu", "verde", "giallo"]
static var E := {}              # espansioni (assets/dati/espansioni.json, scritto da tools/espansioni.py)
static var BASE := {}           # copia intatta dei dati della scatola base
static var PORTI: Array = []      # regioni con un porto (regola dei porti del Reworked)
static var ROTTA: Array = []      # la rotta marittima occupata da Ceto [a, b]: nessun eroe o oplita può usarla
static var REWORKED := false    # regole «Reworked» attive nella partita in corso
const ORDINE_AZIONI := ["preparazione", "caccia", "usurpazione", "tempio", "reclutamento", "marcia", "monumento"]
const ATTR := ["comando", "forza", "velocita"]
const NOMI_ATTR := {"comando": "Comando", "forza": "Forza", "velocita": "Velocità"}
const COLORI := {"rosso": Color("#c8382c"), "blu": Color("#3a7fc0"), "verde": Color("#5f9a2c"), "giallo": Color("#e0b020"),
	"viola": Color("#8a4ac8"), "marrone": Color("#7a5232")}
const NOMI_COLORI := {"rosso": "Rosso", "blu": "Blu", "verde": "Verde", "giallo": "Giallo", "viola": "Viola", "marrone": "Marrone"}
const NOMI_ARMI := {"arco": "Arco", "torcia": "Torcia", "mazza": "Mazza", "ascia": "Ascia", "lancia": "Lancia",
	"spada": "Spada", "jolly": "Arma energetica", "scudo": "Scudo"}

static func carica() -> void:
	if not D.is_empty():
		return
	var f := FileAccess.open("res://assets/dati/carte.json", FileAccess.READ)
	D = JSON.parse_string(f.get_as_text())
	BASE = D.duplicate(true)
	if FileAccess.file_exists("res://assets/dati/espansioni.json"):
		E = JSON.parse_string(FileAccess.open("res://assets/dati/espansioni.json", FileAccess.READ).get_as_text())
	_compila()

## ricostruisce le tabelle per la partita: scatola base, oppure Reworked con le espansioni e la mappa per il numero di giocatori
static func imposta(regole: Dictionary, n_giocatori: int) -> void:
	carica()
	ROTTA = []
	if regole.get("all_in", false):
		regole = regole.duplicate()
		for d in ["poseidone", "apollo", "ade"]:
			regole.erase("dio_" + d)
		n_giocatori = 6        # la variante All-in si gioca sempre sulla mappa grande
	D = BASE.duplicate(true)
	REWORKED = bool(regole.get("reworked", false))
	COMBATTIMENTO = {}
	ATTACCHI = {}
	IMPRESE = {}
	EVENTI_MOSTRO = {}
	ESERCITI = ["rosso", "blu", "verde", "giallo"]
	ORDINE_TERRE = ["rossa", "gialla", "blu", "verde", "bronzo"]
	if REWORKED and not E.is_empty():
		for k in E["EROI_NUOVI"]:
			D["EROI"][k] = E["EROI_NUOVI"][k]
		for k in E["MOSTRI_NUOVI"]:
			D["MOSTRI"][k] = E["MOSTRI_NUOVI"][k]
		for k in E["ARTEFATTI_NUOVI"]:
			if k != "vaso_pandora_r":
				D["ARTEFATTI"][k] = E["ARTEFATTI_NUOVI"][k]
		if D["ARTEFATTI"].has("vaso_pandora"):
			D["ARTEFATTI"]["vaso_pandora"]["testo"] = E["ARTEFATTI_NUOVI"]["vaso_pandora_r"]["testo"]
		# il Reworked toglie dal gioco alcuni artefatti neutrali e alcune benedizioni
		D["ARTEFATTI"].erase("tromba_fama")
		for b in E["BENEDIZIONI_TOLTE"]:
			D["BENEDIZIONI"].erase(b)
		for c in E["COMBATTIMENTO_NUOVE"]:
			var x: Dictionary = c.duplicate()
			x["nome"] = E["EFFETTI_NUOVI"][c["eff"]][0]
			x["testo"] = E["EFFETTI_NUOVI"][c["eff"]][1]
			x["su"] = _su_arma(c["arma"])
			D["COMBATTIMENTO"].append(x)
		for q in E["IMPRESE_NUOVE"]:
			D["IMPRESE"].append(q.duplicate(true))
		for q in D["IMPRESE"]:
			if E["PREMI_IMPRESE_REWORKED"].has(q["id"]):
				q.merge(E["PREMI_IMPRESE_REWORKED"][q["id"]], true)
			if n_giocatori < 6 and q["id"] in ["andromeda", "briseide"] or n_giocatori < 5 and q["id"] in ["graie", "persefone"]:
				q["regione"] = E["REGIONI_ALTERNATIVE"][q["id"]]
		for e in E["EVOLUZIONI_NUOVE"]:
			D["EVENTI_MOSTRO"].append(e)
		if regole.get("kronos", false):
			var cr: Dictionary = E["CRONO"].duplicate(true)
			cr["ferite"] = []
			cr["premio"] = ""
			D["MOSTRI"]["kronos"] = cr
		# addestramento di Chirone: carte che funzionano come imprese e poi come carte combattimento speciali
		if regole.get("chirone", false):
			for c in E["ADDESTRAMENTO_CHIRONE"]:
				var gr := []
				for armi in c["gradini"]:
					gr.append({"armi": armi})
				D["IMPRESE"].append({"id": c["id"], "n": "Addestramento: " + c["n"], "regione": "tessaglia", "gradini": gr, "addestramento": true, "tieni": true,
					"premio": "Tieni questa carta: è una carta combattimento in più (" + c["arma"] + ", valore " + str(c["forza"]) + ") che non conta nel limite della mano. " + c["testo"]})
				D["COMBATTIMENTO"].append({"id": c["id"], "arma": c["arma"], "forza": c["forza"], "perdite": c["perdite"], "eff": c["id"],
					"nome": c["n"], "testo": c["testo"], "su": _su_arma(c["arma"]), "addestramento": true})
		# un dio in modalità attiva, già completo in Messenia; Zeus, Atena ed Ermes lasciano il posto ad Ade, Poseidone e Apollo semplici
		var all_in: bool = regole.get("all_in", false)
		var attivo := "" if all_in else dio_attivo(regole)
		var sostituto := {"zeus": "ade", "atena": "poseidone", "ermes": "apollo"}
		regole = regole.duplicate()
		if sostituto.has(attivo):
			regole["dio_" + sostituto[attivo]] = true
		elif attivo != "":
			regole.erase("dio_" + attivo)
		# dei nuovi in modalità semplice: Poseidone al posto di Atena, Apollo al posto di Ermes, Ade al posto di Zeus
		var art_dio := {"poseidone": "tridente", "apollo": "liuto_apollo", "ade": "elmo_ade"}
		var valori := {"poseidone": [0, 2, 3, 4, 4], "apollo": [0, 1, 2, 3, 3], "ade": [0, 1, 2, 3, 3]}
		for d in ["poseidone", "apollo", "ade"]:
			if not regole.get("dio_" + d, false):
				continue
			var x: Dictionary = E["DEI"][d]
			var via: String = x["sostituisce"]
			var mon: Dictionary = D["MONUMENTI"][via].duplicate(true)
			D["MONUMENTI"].erase(via)
			var pot := [""]
			for i in range(1, 5):
				pot.append(pulito(x["poteri"][i]))
			mon["n"] = x["n"]
			mon["colore"] = x["colore"]
			mon["poteri"] = pot
			mon["valori"] = valori[d]
			mon["artefatto"] = art_dio[d]
			mon["sostituisce"] = via
			D["MONUMENTI"][d] = mon
			D["ARTEFATTI"][art_dio[d]] = E["ARTEFATTI_DEI"][art_dio[d]]
			# benedizioni: via quelle del dio sostituito, dentro quelle del nuovo
			for b in D["BENEDIZIONI"].keys():
				if D["BENEDIZIONI"][b]["dio"] == via:
					D["BENEDIZIONI"].erase(b)
			for b in E["BENEDIZIONI_NUOVE"]:
				if E["BENEDIZIONI_NUOVE"][b]["dio"] == d:
					D["BENEDIZIONI"][b] = E["BENEDIZIONI_NUOVE"][b]
		var attivi := {}
		if all_in:
			attivi = {"ade": "messenia", "efesto": "creta", "poseidone": "atlantide_nord", "apollo": "misia", "atlante": ""}
		elif attivo != "":
			attivi = {attivo: "messenia"}
		for att in attivi:
			attivo = att
			var mon := {}
			if sostituto.has(attivo):
				mon = BASE["MONUMENTI"][attivo].duplicate(true)
				for bb in BASE["BENEDIZIONI"]:
					if BASE["BENEDIZIONI"][bb]["dio"] == attivo and not E["BENEDIZIONI_TOLTE"].has(bb):
						D["BENEDIZIONI"][bb] = BASE["BENEDIZIONI"][bb].duplicate(true)
			else:
				var x: Dictionary = E["DEI"][attivo]
				mon = {"n": x["n"], "attr": "", "colore": x["colore"], "valori": [0, 0, 0, 0, 0],
					"artefatto": {"poseidone": "tridente", "apollo": "liuto_apollo", "ade": "elmo_ade", "efesto": "martello_efesto"}.get(attivo, "")}
				if mon["artefatto"] != "":
					D["ARTEFATTI"][mon["artefatto"]] = E["ARTEFATTI_DEI"][mon["artefatto"]]
				for bb in E["BENEDIZIONI_NUOVE"]:
					if E["BENEDIZIONI_NUOVE"][bb]["dio"] == attivo:
						D["BENEDIZIONI"][bb] = E["BENEDIZIONI_NUOVE"][bb]
			if attivo == "efesto":
				for re in E["RELIQUIE"]:
					D["COMBATTIMENTO"].append({"id": re["id"], "arma": re["arma"], "forza": re["forza"], "perdite": re["perdite"], "eff": re["id"],
						"nome": re["n"], "testo": re["testo"], "su": re["su"], "addestramento": true})
			mon["regione"] = attivi[att]
			mon["attivo"] = true
			mon["poteri"] = ["", "", "", "", pulito(E["DEI"][attivo]["attivo"])]
			D["MONUMENTI"][attivo] = mon
		# porti
		D["PORTI"] = []
		if regole.get("porti", false) or n_giocatori >= 5 or attivo in ["poseidone", "atlante"]:
			D["PORTI"] = E["PORTI"].duplicate()
			if n_giocatori >= 5:
				D["PORTI"].append_array(E["PORTI_5"])
			if n_giocatori >= 6:
				D["PORTI"].append_array(E["PORTI_6"])
		# mappa: Atlantide con 5 giocatori, Troade con 6
		var nuove := []
		if n_giocatori >= 5:
			nuove.append_array(E["TERRE_NUOVE"]["viola"]["regioni"])
			ESERCITI.append("viola")
			ORDINE_TERRE.append("viola")
		if n_giocatori >= 6:
			nuove.append_array(E["TERRE_NUOVE"]["marrone"]["regioni"])
			ESERCITI.append("marrone")
			ORDINE_TERRE.append("marrone")
		for t in ["viola", "marrone"]:
			if ORDINE_TERRE.has(t):
				D["TERRE"][t] = {"n": E["TERRE_NUOVE"][t]["n"], "c": "#8a4ac8" if t == "viola" else "#6a4428", "r": E["TERRE_NUOVE"][t]["regioni"]}
		for r in nuove:
			var x: Dictionary = E["REGIONI_NUOVE"][r].duplicate(true)
			x["vicini"] = []
			x["mare"] = []
			D["REGIONI"][r] = x
		for c in E["CONFINI_NUOVI"]:
			_collega(c[0], c[1], false)
		for c in E["ROTTE_NUOVE"]:
			_collega(c[0], c[1], true)
	_compila()

## il dio scelto per la modalità attiva (opzioni «attivo_<dio>»), "" se nessuno
static func dio_attivo(regole: Dictionary) -> String:
	for d in ["zeus", "atena", "ermes", "poseidone", "apollo", "ade", "efesto", "atlante"]:
		if regole.get("attivo_" + d, false):
			return d
	return ""

static func _collega(a: String, b: String, mare: bool) -> void:
	if not D["REGIONI"].has(a) or not D["REGIONI"].has(b):
		return
	for p in [[a, b], [b, a]]:
		var r: Dictionary = D["REGIONI"][p[0]]
		if not r["vicini"].has(p[1]):
			r["vicini"].append(p[1])
		if mare and not r["mare"].has(p[1]):
			r["mare"].append(p[1])

static func _su_arma(arma: String) -> String:
	for c in BASE["COMBATTIMENTO"]:
		if c["arma"] == arma:
			return c["su"]
	return ""

static func _compila() -> void:
	COMBATTIMENTO = {}
	ATTACCHI = {}
	IMPRESE = {}
	EVENTI_MOSTRO = {}
	REGIONI = D["REGIONI"]
	TERRE = D["TERRE"]
	MOSTRI = D["MOSTRI"]
	EROI = D["EROI"]
	MONUMENTI = D["MONUMENTI"]
	ARTEFATTI = D["ARTEFATTI"]
	BENEDIZIONI = D["BENEDIZIONI"]
	TEMPLI = D["TEMPLI"]
	AZIONI = D["AZIONI"]
	PORTI = D.get("PORTI", [])
	for c in D["COMBATTIMENTO"]:
		c["forza"] = int(c["forza"])
		c["perdite"] = int(c["perdite"])
		COMBATTIMENTO[c["id"]] = c
	for c in D["ATTACCHI"]:
		ATTACCHI[c["id"]] = c
	for q in D["IMPRESE"]:
		IMPRESE[q["id"]] = q
	for e in D["EVENTI_MOSTRO"]:
		EVENTI_MOSTRO[e["id"]] = e
	for r in REGIONI:
		REGIONI[r]["p"] = int(REGIONI[r]["p"])
		REGIONI[r]["citta"] = int(REGIONI[r]["citta"])

## la mappa da usare: con Atlantide (5 giocatori) o anche con la Troade (6)
static func file_mappa() -> String:
	if REGIONI.has("troia"):
		return "res://assets/img/mappa_6.webp"
	if REGIONI.has("atlantide_nord"):
		return "res://assets/img/mappa_5.webp"
	return "res://assets/img/mappa.webp"

static func nome(r: String) -> String:
	return REGIONI[r]["n"] if REGIONI.has(r) else r

static func vicini(r: String) -> Array:
	if not REGIONI.has(r):
		return []
	if not ROTTA.is_empty() and ROTTA.has(r):
		var altra: String = ROTTA[1] if ROTTA[0] == r else ROTTA[0]
		return REGIONI[r]["vicini"].filter(func(x): return x != altra)
	return REGIONI[r]["vicini"]

## come vicini(), ma senza badare a Ceto (i mostri non sono fermati)
static func vicini_tutti(r: String) -> Array:
	return REGIONI[r]["vicini"] if REGIONI.has(r) else []

## tutte le rotte marittime [a, b]
static func rotte() -> Array:
	var l := []
	for a in REGIONI:
		for b in REGIONI[a].get("mare", []):
			if a < b:
				l.append([a, b])
	return l

static func confinano(a: String, b: String) -> bool:
	return vicini(a).has(b)

static func terra(r: String) -> String:
	return REGIONI[r]["terra"]

static func pos(r: String) -> Vector2:
	var a: Array = REGIONI[r]["a"]
	return Vector2(float(a[0]), float(a[1]))

## la regione più vicina a un punto del tabellone (spazio 1600), "" se troppo lontana
static func regione_in(p: Vector2, raggio := 110.0) -> String:
	var meglio := ""
	var dm := raggio
	for r in REGIONI:
		var d := pos(r).distance_to(p)
		if d < dm:
			dm = d
			meglio = r
	return meglio

## distanza in passi tra due regioni (BFS)
static func distanza(a: String, b: String) -> int:
	if a == b:
		return 0
	var vis := {a: 0}
	var coda := [a]
	while not coda.is_empty():
		var x: String = coda.pop_front()
		for v in vicini(x):
			if not vis.has(v):
				vis[v] = vis[x] + 1
				if v == b:
					return vis[v]
				coda.append(v)
	return 99

## con_porti: gli eroi passano da un porto a qualsiasi altro porto come se fossero confinanti
static func entro(a: String, passi: int, con_porti := false) -> Array:
	var vis := {a: 0}
	var coda := [a]
	while not coda.is_empty():
		var x: String = coda.pop_front()
		if vis[x] >= passi:
			continue
		var vv: Array = vicini(x)
		if con_porti and PORTI.has(x):
			vv = vv + PORTI
		for v in vv:
			if not vis.has(v):
				vis[v] = vis[x] + 1
				coda.append(v)
	return vis.keys()

static func img_carta(id: String) -> String:
	return "res://assets/img/carte/%s.webp" % id

## «Usa **due** carte» -> BBCode con il grassetto
static func bb(t: String) -> String:
	var parti := t.split("**")
	var s := ""
	for i in parti.size():
		s += ("[b]%s[/b]" % parti[i]) if i % 2 == 1 else parti[i]
	return s

static func pulito(t: String) -> String:
	return t.replace("**", "")

## offusca un testo con una chiave (uid + codice della stanza): non è crittografia, evita i segreti in chiaro. Uguale a web/js/rete.js
static func vela(testo: String, chiave: String) -> String:
	var b := testo.to_utf8_buffer()
	var k := (chiave if chiave != "" else "x").to_utf8_buffer()
	var o := PackedByteArray()
	o.resize(b.size())
	for i in b.size():
		o[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 255)
	return Marshalls.raw_to_base64(o)

static func svela(velato: String, chiave: String) -> String:
	var b := Marshalls.base64_to_raw(velato)
	var k := (chiave if chiave != "" else "x").to_utf8_buffer()
	for i in b.size():
		b[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 255)
	return b.get_string_from_utf8()
