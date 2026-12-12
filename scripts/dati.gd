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
const ESERCITI := ["rosso", "blu", "verde", "giallo"]
const ORDINE_AZIONI := ["preparazione", "caccia", "usurpazione", "tempio", "reclutamento", "marcia", "monumento"]
const ATTR := ["comando", "forza", "velocita"]
const NOMI_ATTR := {"comando": "Comando", "forza": "Forza", "velocita": "Velocità"}
const COLORI := {"rosso": Color("#c8382c"), "blu": Color("#3a7fc0"), "verde": Color("#5f9a2c"), "giallo": Color("#e0b020")}
const NOMI_COLORI := {"rosso": "Rosso", "blu": "Blu", "verde": "Verde", "giallo": "Giallo"}
const NOMI_ARMI := {"arco": "Arco", "torcia": "Torcia", "mazza": "Mazza", "ascia": "Ascia", "lancia": "Lancia",
	"spada": "Spada", "jolly": "Arma energetica", "scudo": "Scudo"}

static func carica() -> void:
	if not D.is_empty():
		return
	var f := FileAccess.open("res://assets/dati/carte.json", FileAccess.READ)
	D = JSON.parse_string(f.get_as_text())
	REGIONI = D["REGIONI"]
	TERRE = D["TERRE"]
	MOSTRI = D["MOSTRI"]
	EROI = D["EROI"]
	MONUMENTI = D["MONUMENTI"]
	ARTEFATTI = D["ARTEFATTI"]
	BENEDIZIONI = D["BENEDIZIONI"]
	TEMPLI = D["TEMPLI"]
	AZIONI = D["AZIONI"]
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

static func nome(r: String) -> String:
	return REGIONI[r]["n"] if REGIONI.has(r) else r

static func vicini(r: String) -> Array:
	return REGIONI[r]["vicini"] if REGIONI.has(r) else []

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

static func entro(a: String, passi: int) -> Array:
	var vis := {a: 0}
	var coda := [a]
	while not coda.is_empty():
		var x: String = coda.pop_front()
		if vis[x] >= passi:
			continue
		for v in vicini(x):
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
