class_name Motore
extends Node
## Le regole di Lords of Hellas (scatola base). Il motore gira come una coroutine: quando serve una decisione
## emette «domanda» per un giocatore e aspetta la risposta (IA, schermo o giocatore online) con rispondi().

signal domanda(g: int, d: Dictionary)
signal risposta_arrivata
signal registro(testo: String, tipo: String)
signal annuncio(titolo: String, sotto: String)
signal cambiato
signal opliti_mossi(g: int, da: String, a: String, n: int)
signal eroe_mosso(g: int, da: String, a: String)
signal mostro_mosso(m: String, da: String, a: String)
signal dado_mostro(m: String, faccia: String)
signal colpo(r: String, tipo: String)               # lampo su una regione: "battaglia", "morte", "mostro", "tempio", "gloria"
signal scena(tipo: String, dati: Dictionary)        # "battaglia", "caccia", "carta", "attacco", "fine_battaglia", "fine_caccia"
signal finita(g: int, condizione: String)
signal inizio_turno(g: int)
signal pronta

const MAX_OPLITI := 15
const MAX_SACERDOTI := 4
const NOMI_VITTORIE := {"atlante": "Il crollo di Atlante", "signore": "Signore della Guerra di Hellas", "prediletto": "Prediletto degli Dei",
	"ammazzamostri": "Ammazzamostri", "re": "Re dei Re", "gloria": "Cercatore di Gloria"}

var rng := RandomNumberGenerator.new()
var G: Array = []
var R := {}               # regione -> {ctrl, op: {g: n}, fort: {g: n}, tempio: bool}
var MON := {}             # monumento -> {liv, sac: [g...]}
var MO := {}              # mostro -> {reg, ferite: [[arma, premio, chi]], evol: [], ucciso}
var slot_imprese: Array = []     # id delle imprese sul tabellone (max 3)
var mazzo_c: Array = []
var scarti_c: Array = []
var mazzo_a: Array = []
var scarti_a: Array = []
var mazzo_e: Array = []
var scarti_e: Array = []
var mazzo_art: Array = []        # artefatti neutrali
var mazzo_ben: Array = []
var glorie := {}                 # terra -> giocatore (-1 libero)
var carta_tempio := {}
var templi_fatti := 0            # templi normali costruiti (l'Oracolo non conta)
var max_templi := 8
var attivazione := {}            # {mon, chi, gettoni}
var turno_di := 0
var giro := 1
var fine := false
var vincitore := -1
var vittoria := ""
var finti := false
var copia := false               # partita di prova dell'IA: niente pause, niente ricarica dei dati
var lento := 1.0
var storia: Array = []           # per il replay: mosse e battaglie

# regole opzionali della partita (vedi rw() e le funzioni «_rw» in fondo): {reworked, ...}
var regole := {}
# solo con le regole Reworked
var mazzo_ev: Array = []         # mazzo degli eventi Reworked (id evento o evoluzione)
var ev_scoperti: Array = []      # 2 eventi scoperti
var mazzo_q: Array = []          # imprese della partita (segrete)
var pile_mostri := {}            # livello -> [mostri ancora da piazzare, il primo è in cima]
var scop_c: Array = []           # 2 carte combattimento scoperte
var scop_art: Array = []         # 2 artefatti neutrali scoperti
var mazzi_ben := {}              # dio -> mazzo di benedizioni
var scop_ben := {}               # dio -> benedizioni scoperte [{id, cubo}]
var scelte_ben := 0              # Scelte di Benedizioni fatte (massimo 3)
var premio_oracolo := {}
var X := {}                     # stato dei moduli opzionali del Reworked (oricalco, calamità, opportunità, Sparta...)

# stato del turno in corso
var T := {}

var _n := 0
var aperte := {}
var risposte := {}

# ------------------------------------------------------------------ domande
func chiedi(g: int, d: Dictionary) -> Variant:
	_n += 1
	var id := _n
	d["id"] = id
	d["g"] = g
	aperte[id] = d
	domanda.emit(g, d)
	while not risposte.has(id):
		await risposta_arrivata
	var v = risposte[id]
	risposte.erase(id)
	aperte.erase(id)
	return v

func rispondi(id: int, v: Variant) -> void:
	if not aperte.has(id) or risposte.has(id):
		return
	risposte[id] = v
	risposta_arrivata.emit()

func domande_di(g: int) -> Array:
	var l := []
	for id in aperte:
		if int(aperte[id]["g"]) == g:
			l.append(aperte[id])
	return l

func pausa(s: float) -> void:
	if finti or s <= 0.0:
		return
	await get_tree().create_timer(s * lento).timeout

func nota(t: String, tipo := "") -> void:
	registro.emit(t, tipo)

# ------------------------------------------------------------------ giocatori
func nuovo_giocatore(nome: String, tipo: String) -> Dictionary:
	return {"nome": nome, "tipo": tipo, "eroe": "", "colore": "", "attr": {"comando": 1, "forza": 1, "velocita": 1},
		"inf": {"comando": false, "forza": false, "velocita": false}, "mano": [], "sac": 0, "art": [], "ben": [],
		"glorie": [], "trofei": [], "usate": {}, "pos": "", "impresa": {}, "tenute": [], "lotta": false, "ia": {}}

func n() -> int:
	return G.size()

func nome(g: int) -> String:
	return G[g]["nome"] if g >= 0 and g < G.size() else "nessuno"

func eroe_nome(g: int) -> String:
	return Dati.EROI[G[g]["eroe"]]["n"] if g >= 0 and G[g]["eroe"] != "" else nome(g)

func chi(g: int) -> String:
	## «Elena (Marco)»
	if g < 0:
		return "nessuno"
	return eroe_nome(g) if G[g]["eroe"] != "" else nome(g)

func attr(g: int, a: String) -> int:
	var v := 1 if G[g]["inf"][a] else int(G[g]["attr"][a])
	if T.get("g", -1) == g and T.get("calice", "") == a:
		v = mini(5, v + 1)
	for m in MON:
		if Dati.MONUMENTI[m].get("attivo", false) and Dati.MONUMENTI[m]["attr"] == a:
			v = mini(5, v + MON[m]["sac"].count(g))
	if X.get("atlante_bonus", -1) == g and X.get("atlante_attr", "") == a:
		v = mini(5, v + 1)
	return v

func base(g: int, a: String) -> int:
	return int(G[g]["attr"][a])

func alza(g: int, a: String, k := 1) -> void:
	G[g]["attr"][a] = clampi(int(G[g]["attr"][a]) + k, 1, 5)

func infortuni(g: int) -> int:
	var k := 0
	for a in Dati.ATTR:
		if G[g]["inf"][a]:
			k += 1
	return k

func ha_ben(g: int, b: String) -> bool:
	if X.get("cal", "") == "ca_ira" and not G[g].get("immune", false):
		return false
	return G[g]["ben"].has(b)

func limite_mano(g: int) -> int:
	if rw():
		# Reworked: il limite è il Comando (al massimo 5); chi controlla Troia tiene 1 carta in più
		var k := mini(attr(g, "comando"), 5)
		if R.has("troia") and ctrl("troia") == g:
			k += 1
		return maxi(k, 1)
	return 6 if ha_ben(g, "armeria") else 4

func sacerdoti_tot(g: int) -> int:
	var k := int(G[g]["sac"])
	for m in MON:
		for x in MON[m]["sac"]:
			if int(x) == g:
				k += 1
	return k

func dai_sacerdote(g: int, k := 1) -> int:
	var dati := 0
	for i in k:
		if sacerdoti_tot(g) < max_sacerdoti():
			G[g]["sac"] += 1
			dati += 1
	return dati

func artefatto(g: int, id: String) -> Dictionary:
	for a in G[g]["art"]:
		if a["id"] == id:
			return a
	return {}

func ha_art_carico(g: int, id: String) -> bool:
	var a := artefatto(g, id)
	return not a.is_empty() and a["carico"]

func usa_art(g: int, id: String) -> void:
	var a := artefatto(g, id)
	if not a.is_empty():
		a["carico"] = false
		nota("%s usa l'artefatto «%s»." % [chi(g), Dati.ARTEFATTI[id]["n"]], "art")
		scena.emit("carta", {"img": id, "g": g, "t": Dati.ARTEFATTI[id]["n"]})

func prendi_art(g: int, id: String, carico := true) -> void:
	if artefatto(g, id).is_empty():
		G[g]["art"].append({"id": id, "carico": carico})
		nota("%s ottiene l'artefatto «%s»." % [chi(g), Dati.ARTEFATTI[id]["n"]], "art")

# ------------------------------------------------------------------ regioni e opliti
func op(r: String, g: int) -> int:
	return int(R[r]["op"].get(g, 0))

func fort(r: String, g: int) -> int:
	return int(R[r]["fort"].get(g, 0))

func sul_tabellone(g: int) -> int:
	var k := 0
	for r in R:
		k += op(r, g)
	return k

func riserva(g: int) -> int:
	return max_opliti() - sul_tabellone(g) - int(X.get("inferi", {}).get(g, 0)) - opliti_porte(g) - int(X.get("atlante_op", {}).get(g, 0))

func opliti_porte(g: int) -> int:
	var k := 0
	for p in X.get("porte", []):
		k += int(p["op"].get(g, 0))
	return k

func altri_in(r: String, g: int) -> Array:
	var l := []
	for x in R[r]["op"]:
		if int(x) != g and int(R[r]["op"][x]) > 0:
			l.append(int(x))
	return l

func ctrl(r: String) -> int:
	return int(R[r]["ctrl"])

func regioni_di(g: int) -> Array:
	var l := []
	for r in R:
		if ctrl(r) == g:
			l.append(r)
	return l

func popolazione(r: String, g: int) -> int:
	var p := int(Dati.REGIONI[r]["p"])
	if X.get("cal", "") == "ca_rivolta" and not (g >= 0 and G[g].get("immune", false)):
		p += 2
	if REGIONI_MUSE_ATTIVE():
		var eu := musa_in("euterpe", r)
		if eu >= 0:
			p = maxi(1, p - 1) if eu == g else p + 1
	if g >= 0 and pot_col(g, "giallo", 0):
		p = maxi(1, p - 1)
	if g >= 0 and G[g]["eroe"] == "odisseo" and G[g]["pos"] == r and (citta(r) > 0 or r == "laconia"):
		p = maxi(1, p - 1)
	if g >= 0 and ha_ben(g, "sostegno_b"):
		p = maxi(1, p - 1)
	return p

func mostri_in(r: String) -> Array:
	var l := []
	if r == "":
		return l
	for m in MO:
		if MO[m]["reg"] == r and MO[m].get("rotta", []).is_empty():
			l.append(m)
	return l

## i mostri che un eroe in r può raggiungere per la caccia: quelli lì, più Ceto se la sua rotta tocca r
func mostri_a_tiro(r: String) -> Array:
	var l := mostri_in(r)
	if r != "" and MO.has("ceto") and MO["ceto"].get("rotta", []).has(r):
		l.append("ceto")
	return l

func _metti_ceto(rotta: Array) -> void:
	MO["ceto"]["rotta"] = rotta
	MO["ceto"]["reg"] = rotta[0]
	Dati.ROTTA = rotta

func _togli_ceto() -> void:
	if MO.has("ceto") and not MO["ceto"].get("rotta", []).is_empty():
		MO["ceto"]["rotta"] = []
		Dati.ROTTA = []

func nome_rotta(ro: Array) -> String:
	return "%s - %s" % [Dati.nome(ro[0]), Dati.nome(ro[1])]

## Ceto passa su un'altra rotta marittima
func muovi_ceto(g: int) -> void:
	var ora: Array = MO["ceto"].get("rotta", [])
	var ro := Dati.rotte().filter(func(x): return x != ora)
	if ro.is_empty():
		return
	var opz := []
	for i in ro.size():
		opz.append({"k": str(i), "n": nome_rotta(ro[i])})
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "rotta_ceto", "rotte": ro, "t": "Ceto si sposta: quale rotta marittima blocca?", "opz": opz})
	var i := int(v) if str(v).is_valid_int() and int(v) >= 0 and int(v) < ro.size() else 0
	var da: String = MO["ceto"]["reg"]
	_metti_ceto(ro[i])
	mostro_mosso.emit("ceto", da, ro[i][0])
	storia.append({"t": "mo", "m": "ceto", "da": da, "a": ro[i][0]})
	nota("Ceto nuota sulla rotta %s: nessuno può usarla." % nome_rotta(ro[i]), "mostro")
	cambiato.emit()

func mostri_in_gioco() -> Array:
	var l := []
	for m in MO:
		if MO[m]["reg"] != "":
			l.append(m)
	return l

func sfinge_in(r: String) -> bool:
	return mostri_in(r).has("sfinge")

func eroi_in(r: String) -> Array:
	var l := []
	for g in n():
		if G[g]["pos"] == r:
			l.append(g)
	return l

func eroe_in(r: String, g: int) -> bool:
	return G[g]["pos"] == r

## Elena: gli opliti nemici non entrano dove c'è lei, se non c'è anche il loro eroe
func puo_entrare(g: int, r: String) -> bool:
	if X.get("cal", "") == "ca_paura" and not mostri_in(r).is_empty() and not G[g].get("immune", false):
		return false
	for h in n():
		if h != g and G[h]["eroe"] == "elena" and G[h]["pos"] == r and G[g]["pos"] != r:
			return false
	return true

func citta(r: String) -> int:
	return int(Dati.REGIONI[r]["citta"])

func santuario(r: String) -> Variant:
	return Dati.REGIONI[r]["santuario"]

func templi_di(g: int) -> int:
	var k := 0
	for r in R:
		if ctrl(r) == g and R[r]["tempio"]:
			k += 1
	return k

func citta_di(g: int) -> int:
	var k := 0
	for r in R:
		if ctrl(r) == g and citta(r) > 0:
			k += 1
	return k

func terre_di(g: int) -> Array:
	var l := []
	for t in Dati.ORDINE_TERRE:
		var tutte := true
		for r in Dati.TERRE[t]["r"]:
			if ctrl(r) != g:
				tutte = false
		if tutte:
			l.append(t)
	return l

func metti_opliti(r: String, g: int, k: int) -> void:
	R[r]["op"][g] = op(r, g) + k
	if R[r]["op"][g] <= 0:
		R[r]["op"].erase(g)
		R[r]["fort"].erase(g)
	elif fort(r, g) > op(r, g):
		R[r]["fort"][g] = op(r, g)

## dopo che degli opliti di g sono arrivati in r (senza nemici): controllo
func aggiorna_controllo(r: String, g: int) -> void:
	if op(r, g) <= 0 or not altri_in(r, g).is_empty() or ctrl(r) == g:
		return
	if ctrl(r) >= 0 or op(r, g) >= popolazione(r, g):
		prendi_controllo(r, g)

func prendi_controllo(r: String, g: int) -> void:
	var prima := ctrl(r)
	if prima == g:
		return
	if prima >= 0 and pot_col(prima, "giallo", 1) and op(r, prima) == 0 and op(r, g) > 0:
		R[r]["ctrl"] = -1
		R[r]["fort"].erase(prima)
		nota("%s perde %s, che torna neutrale." % [chi(prima), Dati.nome(r)], "ctrl")
		return
	if rw() and mostri_in(r).has("satiro") and not ha_ben(g, "invisibilita"):
		nota("Il Satiro impedisce di prendere il controllo di %s." % Dati.nome(r), "mostro")
		return
	R[r]["ctrl"] = g
	storia.append({"t": "ctrl", "r": r, "g": g})
	if prima >= 0:
		R[r]["fort"].erase(prima)
		nota("%s strappa %s a %s." % [chi(g), Dati.nome(r), chi(prima)], "ctrl")
	else:
		nota("%s prende il controllo di %s." % [chi(g), Dati.nome(r)], "ctrl")
	colpo.emit(r, "controllo")
	if pot_col(g, "viola", 0) and R[r]["tempio"] and riserva(g) > 0:
		metti_opliti(r, g, 1)
		nota("Potenziamento: %s recluta 1 oplita in %s." % [chi(g), Dati.nome(r)], "recluta")
	if ha_ben(g, "leva_obbligatoria") and popolazione(r, -1) > 3:
		_rimescola(mazzo_c, scarti_c)
		if not mazzo_c.is_empty():
			G[g]["mano"].append(mazzo_c.pop_back())
			nota("Leva obbligatoria: %s pesca 1 carta." % chi(g), "ben")
	# l'artefatto del dio passa a chi controlla la regione del monumento
	for m in Dati.MONUMENTI:
		if Dati.MONUMENTI[m]["regione"] == r:
			var art: String = Dati.MONUMENTI[m]["artefatto"]
			if art == "" or not Dati.ARTEFATTI.has(art):
				continue
			for h in n():
				if h != g:
					G[h]["art"] = G[h]["art"].filter(func(a): return a["id"] != art)
			if artefatto(g, art).is_empty():
				prendi_art(g, art, true)

## recluta k opliti di g in r (rispetta riserva e Sfinge); se puo_fort chiede se fortificarne uno
func recluta(g: int, r: String, k: int, puo_fort := true) -> int:
	if sfinge_in(r):
		nota("La Sfinge impedisce di reclutare in %s." % Dati.nome(r))
		return 0
	k = mini(k, riserva(g))
	if k <= 0:
		return 0
	metti_opliti(r, g, k)
	storia.append({"t": "rec", "r": r, "g": g, "n": k})
	nota("%s recluta %d oplit%s in %s." % [chi(g), k, "a" if k == 1 else "i", Dati.nome(r)], "recluta")
	colpo.emit(r, "recluta")
	if altri_in(r, g).is_empty():
		aggiorna_controllo(r, g)
	if puo_fort and ctrl(r) == g and citta(r) > 0 and fort(r, g) == 0:
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "fortifica", "r": r,
			"t": "Fortifichi uno degli opliti in %s? Dentro la città vale +%d in difesa e muore per ultimo, ma non può marciare." % [Dati.nome(r), citta(r)],
			"opz": [{"k": "si", "n": "Fortifica"}, {"k": "no", "n": "No"}]})
		if v == "si":
			R[r]["fort"][g] = 1
	cambiato.emit()
	return k

## uccide k opliti di g in r (i fortificati per ultimi); l'Egida può salvarne 1 o 2
const MORTI_NON_IN_BATTAGLIA := ["Tempeste", "Terremoto", "Peste", "Crono", "Aitne", "Tridente di Poseidone", "Tempio della morte",
	"Specchio di Archimede", "Scosse sotterranee", "Diluvio", "Falce", "Apollo", "Ecatombe"]

func uccidi(r: String, g: int, k: int, perche := "") -> int:
	if REGIONI_MUSE_ATTIVE() and musa_in("urania", r) >= 0:
		var da_mostro := MORTI_NON_IN_BATTAGLIA.has(perche)
		for mm in Dati.MOSTRI:
			if Dati.MOSTRI[mm]["n"] == perche:
				da_mostro = true
		if da_mostro:
			nota("Urania protegge gli opliti in %s." % Dati.nome(r), "mostro")
			return 0
	k = mini(k, op(r, g))
	if k <= 0:
		return 0
	if ha_art_carico(g, "egida"):
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "egida", "r": r,
			"t": "Stanno per morire %d tuoi opliti in %s%s. Usi l'Egida per salvarne fino a 2?" % [k, Dati.nome(r), (" (" + perche + ")") if perche != "" else ""],
			"opz": [{"k": "si", "n": "Usa l'Egida"}, {"k": "no", "n": "No"}]})
		if v == "si":
			usa_art(g, "egida")
			k = maxi(0, k - 2)
	if int(G[g].get("mele", 0)) > 0 and k > 0:
		if await _sino(g, "mela_opliti", "Usi una mela d'oro per salvare fino a 2 dei %d opliti che stanno per morire in %s?" % [k, Dati.nome(r)]):
			G[g]["mele"] -= 1
			k = maxi(0, k - 2)
			nota("%s usa una mela d'oro." % chi(g), "art")
	if k <= 0:
		return 0
	var liberi := op(r, g) - fort(r, g)
	storia.append({"t": "morte", "r": r, "g": g, "n": k})
	metti_opliti(r, g, -k)
	if k > liberi:
		R[r]["fort"][g] = maxi(0, fort(r, g) - (k - liberi))
	nota("Muoiono %d oplit%s di %s in %s%s." % [k, "a" if k == 1 else "i", chi(g), Dati.nome(r), (" (" + perche + ")") if perche != "" else ""], "morte")
	if X.has("inferi"):
		X["inferi"][g] = int(X["inferi"].get(g, 0)) + k
	colpo.emit(r, "morte")
	cambiato.emit()
	return k

## uccide k opliti in r scelti da «sceglie» fra quelli presenti (attacchi dei mostri, artefatti)
func uccidi_in(r: String, k: int, sceglie: int, perche: String) -> void:
	for i in k:
		var vittime := []
		var da_mostro := false
		for mm in Dati.MOSTRI:
			if Dati.MOSTRI[mm]["n"] == perche:
				da_mostro = true
		for x in R[r]["op"]:
			if int(R[r]["op"][x]) > 0 and not (da_mostro and pot_col(int(x), "giallo", 2)):
				vittime.append(int(x))
		if vittime.is_empty():
			return
		var v: int = vittime[0]
		if vittime.size() > 1:
			var opz := []
			for x in vittime:
				opz.append({"k": str(x), "n": "%s (%d)" % [chi(x), op(r, x)]})
			v = int(await chiedi(sceglie, {"tipo": "scelta", "cosa": "vittima", "r": r, "vittime": vittime,
				"t": "%s: di chi muore un oplita in %s?" % [perche, Dati.nome(r)], "opz": opz}))
		await uccidi(r, v, 1, perche)

# ------------------------------------------------------------------ carte
func _rimescola(mazzo: Array, scarti: Array) -> void:
	if mazzo.is_empty() and not scarti.is_empty():
		mazzo.append_array(scarti)
		scarti.clear()
		_mescola(mazzo)

func _mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

func pesca_c(g: int, k := 1, rispetta_limite := true) -> int:
	var presi := 0
	if rw():
		presi = await _pesca_c_rw(g, k)
		k = 0
	for i in k:
		_rimescola(mazzo_c, scarti_c)
		if mazzo_c.is_empty():
			break
		G[g]["mano"].append(mazzo_c.pop_back())
		presi += 1
	if presi > 0:
		nota("%s pesca %d cart%s combattimento." % [chi(g), presi, "a" if presi == 1 else "e"], "carta")
	cambiato.emit()
	if rispetta_limite:
		await controlla_limite(g)
	return presi

func scarta_c(g: int, id: String) -> void:
	G[g]["mano"].erase(id)
	scarto(id)

## una carta combattimento va negli scarti; le carte di addestramento di Chirone tornano al padrone al prossimo monumento
func scarto(id: String) -> void:
	if id.begins_with("re_fulmine"):
		for h in n():
			G[h].get("addestr", []).erase(id)
		X["fulmini"].append(id)
		return
	if Dati.COMBATTIMENTO.has(id) and Dati.COMBATTIMENTO[id].get("addestramento", false):
		for h in n():
			if G[h].get("addestr", []).has(id):
				if not G[h].has("addestr_usate"):
					G[h]["addestr_usate"] = []
				G[h]["addestr_usate"].append(id)
				return
	scarti_c.append(id)

func carte_contate(g: int) -> int:
	return G[g]["mano"].filter(func(c): return not G[g].get("addestr", []).has(c)).size()

func controlla_limite(g: int) -> void:
	while carte_contate(g) > limite_mano(g):
		var troppe: int = carte_contate(g) - limite_mano(g)
		var scartabili: Array = G[g]["mano"].filter(func(c): return not G[g].get("addestr", []).has(c))
		var v = await chiedi(g, {"tipo": "carte", "cosa": "limite", "carte": scartabili, "min": troppe, "max": troppe,
			"t": "Puoi tenere al massimo %d carte combattimento: scegline %d da scartare." % [limite_mano(g), troppe]})
		if v is Array and v.size() == troppe:
			for c in v:
				scarta_c(g, str(c))
		else:
			for i in troppe:
				scarta_c(g, scartabili[i])
	cambiato.emit()

func pesca_artefatto() -> String:
	if mazzo_art.is_empty():
		return ""
	return mazzo_art.pop_back()

## pesca k artefatti neutrali, ne tiene uno, rimescola gli altri
func scegli_artefatto(g: int, k: int) -> void:
	var l := []
	for i in k:
		var a := pesca_artefatto()
		if a != "":
			l.append(a)
	if l.is_empty():
		nota("Non ci sono più artefatti neutrali.")
		return
	var v: String = l[0]
	if l.size() > 1:
		var opz := []
		for a in l:
			opz.append({"k": a, "n": Dati.ARTEFATTI[a]["n"], "img": a, "d": Dati.pulito(Dati.ARTEFATTI[a]["testo"])})
		v = str(await chiedi(g, {"tipo": "scelta", "cosa": "artefatto", "carte": true, "t": "Scegli l'artefatto da tenere.", "opz": opz}))
		if not l.has(v):
			v = l[0]
	prendi_art(g, v)
	for a in l:
		if a != v:
			mazzo_art.insert(rng.randi_range(0, mazzo_art.size()), a)

# ------------------------------------------------------------------ preparazione della partita
## giocatori: [{nome, tipo}], opz: {seme}
func prepara(giocatori: Array, opz := {}) -> void:
	regole = opz.get("regole", {}).duplicate(true)
	Dati.imposta(regole, giocatori.size())
	if opz.has("seme"):
		rng.seed = int(opz["seme"])
	else:
		rng.randomize()
	G = []
	for x in giocatori:
		G.append(nuovo_giocatore(x["nome"], x["tipo"]))
	R = {}
	for r in Dati.REGIONI:
		R[r] = {"ctrl": -1, "op": {}, "fort": {}, "tempio": false}
	MON = {}
	for m in Dati.MONUMENTI:
		MON[m] = {"liv": 5 if Dati.MONUMENTI[m].get("attivo", false) else 1, "sac": []}
	MO = {}
	for m in Dati.MOSTRI:
		var fer := []
		for f in Dati.MOSTRI[m]["ferite"]:
			fer.append([f[0], f[1], -1])
		MO[m] = {"reg": "", "ferite": fer, "evol": [], "ucciso": false}
	mazzo_c = Dati.COMBATTIMENTO.keys()
	_mescola(mazzo_c)
	scarti_c = []
	mazzo_a = Dati.ATTACCHI.keys()
	_mescola(mazzo_a)
	scarti_a = []
	mazzo_e = Dati.IMPRESE.keys() + Dati.EVENTI_MOSTRO.keys()
	_mescola(mazzo_e)
	scarti_e = []
	mazzo_art = []
	for a in Dati.ARTEFATTI:
		if Dati.ARTEFATTI[a]["tipo"] == "neutrale":
			mazzo_art.append(a)
	_mescola(mazzo_art)
	mazzo_ben = Dati.BENEDIZIONI.keys()
	_mescola(mazzo_ben)
	glorie = {}
	for t in Dati.ORDINE_TERRE:
		glorie[t] = -1
	carta_tempio = Dati.TEMPLI[rng.randi_range(0, Dati.TEMPLI.size() - 1)]
	templi_fatti = 0
	max_templi = 6 if n() <= 3 else 8
	attivazione = {}
	slot_imprese = []
	giro = 1
	fine = false
	vincitore = -1
	storia = []
	# 7 eventi iniziali
	var pescati := 0
	var usati := []
	while pescati < 7 and not mazzo_e.is_empty():
		var e: String = mazzo_e.pop_back()
		usati.append(e)
		if Dati.IMPRESE.has(e):
			pescati += 1
			if slot_imprese.size() < 3:
				slot_imprese.append(e)
				usati.erase(e)
		else:
			var m: String = Dati.EVENTI_MOSTRO[e]["mostro"]
			if MO[m]["reg"] != "":
				continue
			pescati += 1
			MO[m]["reg"] = Dati.EVENTI_MOSTRO[e]["regione"]
	mazzo_e.append_array(usati)
	_mescola(mazzo_e)
	if rw():
		_prepara_rw()
		_prepara_moduli()

func partita(giocatori: Array, opz := {}) -> void:
	prepara(giocatori, opz)
	cambiato.emit()
	annuncio.emit("Lords of Hellas", "La carta Tempio e i primi mostri sono sul tabellone")
	nota("Comincia la partita. Le imprese sul tabellone: %s." % ", ".join(slot_imprese.map(func(q): return Dati.IMPRESE[q]["n"])), "titolo")
	await pausa(1.5)
	if rw():
		await _piazza_mostri_iniziali_rw()
	for g in n():
		await pesca_c(g, 1)
	if rw():
		await _scelta_eroi_rw()
		if attivo("ade"):
			_prepara_ade()
	else:
		await scelta_eroi()
	pronta.emit()
	await gioca()

## ripresa da un salvataggio (fatto all'inizio di un turno)
func riprendi(st: Dictionary) -> void:
	Dati.carica()
	applica_foto(st)
	cambiato.emit()
	await gioca()

func gioca() -> void:
	while not fine:
		await turno(turno_di)
		if fine:
			break
		turno_di = (turno_di + 1) % n()
	cambiato.emit()

func scelta_eroi() -> void:
	# chi sceglie per primo è il primo giocatore, poi in senso antiorario; l'ultimo a scegliere comincia
	var ordine := [0]
	for i in range(n() - 1, 0, -1):
		ordine.append(i)
	var liberi := ["elena", "achille", "perseo", "eracle"]
	var colori := Dati.ESERCITI.duplicate()
	for g in ordine:
		var opz := []
		for e in liberi:
			opz.append({"k": e, "n": Dati.EROI[e]["n"], "img": "eroe_" + e, "d": Dati.pulito(Dati.EROI[e]["abilita"]),
				"bonus": Dati.pulito(Dati.EROI[e]["bonus"]), "consiglio": Dati.EROI[e]["consiglio"]})
		var e = await chiedi(g, {"tipo": "scelta", "cosa": "eroe", "t": "%s, scegli il tuo eroe." % nome(g), "opz": opz})
		if not liberi.has(e):
			e = liberi[0]
		liberi.erase(e)
		G[g]["eroe"] = e
		var opc := []
		for c in colori:
			opc.append({"k": c, "n": "Esercito " + Dati.NOMI_COLORI[c]})
		var c = await chiedi(g, {"tipo": "scelta", "cosa": "colore", "t": "Scegli il colore del tuo esercito.", "opz": opc})
		if not colori.has(c):
			c = colori[0]
		colori.erase(c)
		G[g]["colore"] = c
		# dove mettere l'eroe e 2 opliti
		var dove := []
		for r in Dati.REGIONI:
			if eroi_in(r).is_empty() and mostri_in(r).is_empty():
				dove.append(r)
		var r = await chiedi(g, {"tipo": "regione", "cosa": "partenza", "regioni": dove,
			"t": "%s: scegli la regione di partenza. Ci vanno l'eroe e 2 opliti; se la popolazione è 2 o meno, la controlli subito." % Dati.EROI[e]["n"]})
		if not dove.has(r):
			r = dove[0]
		G[g]["pos"] = r
		metti_opliti(r, g, 2)
		if popolazione(r, g) <= 2:
			R[r]["ctrl"] = g
		nota("%s (%s) parte da %s." % [Dati.EROI[e]["n"], nome(g), Dati.nome(r)], "titolo")
		colpo.emit(r, "controllo")
		cambiato.emit()
		await bonus_iniziale(g)
		await pausa(0.6)
	turno_di = ordine[-1]

func bonus_iniziale(g: int) -> void:
	match G[g]["eroe"]:
		"elena":
			await scegli_artefatto(g, 3)
		"achille":
			G[g]["attr"]["velocita"] = 2
		"perseo":
			var t := Dati.terra(G[g]["pos"])
			await prendi_gloria(g, t)
		"eracle":
			G[g]["attr"]["forza"] = 2
		"cassandra":
			metti_opliti(G[g]["pos"], g, -1)
			R[G[g]["pos"]]["ctrl"] = g
		"odisseo":
			var regs: Array = Dati.REGIONI.keys().filter(func(r): return r != "troia")
			var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Odisseo: in quale regione parte il tuo eroe?"})
			if regs.has(v):
				G[g]["pos"] = v
		"cleito":
			dai_sacerdote(g)
		"ettore":
			G[g]["attr"]["comando"] = 2
	cambiato.emit()

func prendi_gloria(g: int, t: String) -> void:
	var prima: int = glorie[t]
	if prima == g:
		return
	if prima >= 0:
		G[prima]["glorie"].erase(t)
		nota("%s strappa il Segnalino Gloria della %s a %s." % [chi(g), Dati.TERRE[t]["n"], chi(prima)], "gloria")
	else:
		nota("%s prende il Segnalino Gloria della %s." % [chi(g), Dati.TERRE[t]["n"]], "gloria")
	glorie[t] = g
	G[g]["glorie"].append(t)
	scena.emit("gloria", {"g": g, "terra": t})
	cambiato.emit()

# ------------------------------------------------------------------ vittoria
func controlla_vittoria(fine_turno := false) -> bool:
	if fine:
		return true
	# Reworked: si vince solo alla fine del proprio turno
	if rw() and not fine_turno:
		return false
	for g in n():
		var c := condizione(g)
		if c != "":
			vinci(g, c)
			return true
	return false

func condizione(g: int) -> String:
	if rw():
		return _condizione_rw(g)
	var terre := terre_di(g)
	if n() == 3:
		terre.erase("blu")
	if terre.size() >= (3 if n() == 2 else 2):
		return "signore"
	if templi_di(g) >= 5:
		return "prediletto"
	if G[g]["trofei"].size() >= 3:
		return "ammazzamostri"
	return ""

func vinci(g: int, c: String) -> void:
	fine = true
	vincitore = g
	vittoria = c
	nota("%s vince: %s!" % [chi(g), NOMI_VITTORIE[c]], "titolo")
	annuncio.emit("%s vince!" % chi(g), NOMI_VITTORIE[c])
	finita.emit(g, c)
	cambiato.emit()

## quanto manca a ogni condizione (per IA e pannelli): 0 = vinta
func distanze(g: int) -> Dictionary:
	var meno_terra := 99
	var lt := Dati.ORDINE_TERRE.duplicate()
	if n() == 3 and not rw():
		lt.erase("blu")
	var mancanti := []
	for t in lt:
		var k := 0
		for r in Dati.TERRE[t]["r"]:
			if ctrl(r) != g:
				k += 1
		mancanti.append(k)
	mancanti.sort()
	var serve := soglia_terre()
	meno_terra = 0
	for i in serve:
		meno_terra += mancanti[i]
	return {"signore": meno_terra, "prediletto": maxi(0, soglia_templi() - templi_di(g)), "ammazzamostri": 3 - G[g]["trofei"].size()}

# ------------------------------------------------------------------ il turno
func turno(g: int) -> void:
	T = {"g": g, "opliti": false, "eroe": false, "preghiera": false, "art": "", "speciali": 1, "fatte": 0, "ben_usate": {}, "lim": 0, "sfida": false}
	inizio_turno.emit(g)
	cambiato.emit()
	annuncio.emit("Turno di %s" % chi(g), "Giro %d" % giro)
	nota("— Turno di %s (%s) —" % [chi(g), nome(g)], "turno")
	await pausa(0.8)
	if rw():
		await _peste(g)
		await _oricalco_inizio(g)
	if ha_ben(g, "egemonia") and not terre_di(g).is_empty():
		nota("Egemonia: %s pesca 1 carta." % chi(g), "ben")
		await pesca_c(g, 1)
	# Eracle: all'inizio del turno può scartare una Gloria per 2 artefatti
	if G[g]["eroe"] == "eracle" and not G[g]["glorie"].is_empty() and not mazzo_art.is_empty():
		var opz := [{"k": "no", "n": "No"}]
		for t in G[g]["glorie"]:
			opz.append({"k": t, "n": "Scarta la Gloria " + Dati.TERRE[t]["n"]})
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "eracle", "t": "Eracle: scarti un Segnalino Gloria per pescare 2 artefatti neutrali e tenerne uno?", "opz": opz})
		if v != "no" and G[g]["glorie"].has(v):
			G[g]["glorie"].erase(v)
			glorie[v] = -1
			nota("Eracle rinuncia alla Gloria della %s." % Dati.TERRE[v]["n"], "gloria")
			await scegli_artefatto(g, 2)
	await corpo_turno(g)

## le decisioni del turno, fino all'Azione Speciale e alla fine (separato perché l'IA lo prova sulle copie della partita)
func corpo_turno(g: int) -> void:
	while not fine:
		var opz := azioni_possibili(g)
		var v = await chiedi(g, {"tipo": "turno", "t": "Il tuo turno: fai le azioni normali che vuoi, poi un'Azione Speciale.", "opz": opz})
		if not (v is Dictionary):
			v = {"a": "speciale", "k": "monumento"}
		var ok := false
		for o in opz:
			if o["k"] == v.get("a", "") + ":" + str(v.get("k", "")):
				ok = true
		if not ok:
			continue
		await esegui(g, v)
		if controlla_vittoria():
			return
		if T["fatte"] >= T["speciali"]:
			break
	if rw():
		await _fine_turno_rw(g)
		return
	await controlla_limite(g)

## le azioni che g può fare adesso: k = "tipo:chiave"
func azioni_possibili(g: int) -> Array:
	var l := []
	var su_impresa: bool = not G[g]["impresa"].is_empty()
	# azioni normali
	var lim: int = T.get("lim", 0)
	if not T["opliti"] and (not rw() or lim < 4):
		if _opliti_mobili(g) > 0:
			l.append({"k": "normale:opliti", "n": "Muovi opliti", "d": "Fino a %d opliti (il tuo Comando) di una regione verso regioni confinanti." % attr(g, "comando"), "gruppo": "normale"})
		if ha_ben(g, "volontari") and not regioni_di(g).is_empty() and riserva(g) > 0:
			l.append({"k": "ben:volontari", "n": "Volontari locali", "d": "Al posto del movimento degli opliti: recluti 2 opliti in una tua regione.", "gruppo": "ben"})
		if ha_ben(g, "stivali_alati") and sul_tabellone(g) > 0:
			l.append({"k": "ben:stivali_alati", "n": "Stivali alati", "d": "Al posto del movimento degli opliti: 1 oplita in qualsiasi regione.", "gruppo": "ben"})
	if not T["eroe"] and (not rw() or lim < 2):
		if su_impresa:
			l.append({"k": "normale:impresa", "n": "Avanza nell'impresa", "d": "Al posto del movimento dell'eroe sali di un gradino dell'impresa.", "gruppo": "normale"})
		elif G[g]["pos"] != "":
			l.append({"k": "normale:eroe", "n": "Muovi l'eroe", "d": "Fino a %d regioni (la tua Velocità)." % attr(g, "velocita"), "gruppo": "normale"})
			if (G[g]["eroe"] == "cleito" or (ha_ben(g, "tempio_guarigione") and R[G[g]["pos"]]["tempio"])) and infortuni(g) > 0:
				l.append({"k": "normale:cura", "n": "Cleito si cura", "d": "Al posto del movimento dell'eroe guarisci 1 infortunio.", "gruppo": "normale"})
			if ha_ben(g, "flessioni"):
				l.append({"k": "ben:flessioni", "n": "Flessioni", "d": "Al posto del movimento dell'eroe peschi 1 carta combattimento.", "gruppo": "ben"})
			if ha_ben(g, "apprendista") and sul_tabellone(g) > 0:
				l.append({"k": "ben:apprendista", "n": "Apprendista dell'eroe", "d": "Al posto del movimento dell'eroe sposti 1 oplita di %d regioni." % attr(g, "velocita"), "gruppo": "ben"})
			if ha_ben(g, "caccia_selvaggia") and base(g, "forza") > 1 and not _mostri_cacciabili(g).is_empty():
				l.append({"k": "ben:caccia_selvaggia", "n": "Caccia selvaggia", "d": "Al posto del movimento dell'eroe: -1 Forza per sempre e cacci subito.", "gruppo": "ben"})
	if not T["preghiera"] and (not rw() or lim < 1) and int(G[g]["sac"]) > 0 and not _monumenti_preghiera(g).is_empty():
		l.append({"k": "normale:preghiera", "n": "Preghiera", "d": "Manda un sacerdote a un monumento: +1 all'attributo del dio e il potere del livello.", "gruppo": "normale"})
	if T["art"] != "chiuso":
		for a in G[g]["art"]:
			if a["carico"] and _art_usabile_ora(g, a["id"]):
				l.append({"k": "art:" + a["id"], "n": Dati.ARTEFATTI[a["id"]]["n"], "d": Dati.pulito(Dati.ARTEFATTI[a["id"]]["testo"]), "gruppo": "art", "img": a["id"]})
	if rw() and MO.has("talos") and MO["talos"]["reg"] != "" and padrone_talos() == g and not T.get("talos", false):
		l.append({"k": "normale:talos", "n": "Comanda Talos", "d": "Controlli la Fabbrica: Talos fa l'attacco alla regione o si muove di una regione.", "gruppo": "normale"})
	if rw() and not T.get("sfida", false) and lim < 5 and not _sfidabili(g).is_empty():
		l.append({"k": "normale:sfida", "n": "Sfida un eroe", "d": "Sfidi un eroe nella tua regione che ha almeno un Segnalino Gloria: se rifiuta ti cede una Gloria, se accetta combattete.", "gruppo": "normale"})
	l.append_array(opportunita_possibili(g))
	if X.has("inferi"):
		if not T.get("risorti", false) and int(X["inferi"].get(g, 0)) > 0 and risurrezione_valore(g) > 0 and (not rw() or lim < 3):
			l.append({"k": "normale:risurrezione", "n": "Risurrezione (%d)" % mini(risurrezione_valore(g), int(X["inferi"].get(g, 0))), "d": "Richiami opliti dagli Inferi sulle Porte aperte (al massimo 4 per Porta); se il tuo eroe è su una Porta, i tuoi si risvegliano lì.", "gruppo": "normale"})
		if not T["eroe"] and (not rw() or lim < 2) and G[g]["pos"] != "":
			for p in porte_in(G[g]["pos"]):
				if not p["sigillo"] and int(G[g]["sac"]) > 0:
					l.append({"k": "normale:sigilla", "n": "Sigilla la Porta", "d": "Al posto del movimento dell'eroe sacrifichi 1 sacerdote e sigilli la Porta degli Inferi qui.", "gruppo": "normale"})
				elif p["sigillo"]:
					l.append({"k": "normale:apri_porta", "n": "Apri la Porta", "d": "Al posto del movimento dell'eroe respingi o sconfiggi il Guerriero di Ade.", "gruppo": "normale"})
				break
	if X.has("atlante_op") and not T.get("atlante", false) and not T["opliti"] and int(X.get("sovraccarico", -1)) < 0:
		l.append({"k": "normale:atlante", "n": "Opliti ad Atlante", "d": "Manda 1 oplita da ogni tuo porto e dalla Messenia al monumento di Atlante: una mela d'oro per ognuno.", "gruppo": "normale"})
	if not T["eroe"] and (not rw() or lim < 2) and not T.get("stanco", false) and not aiuti_atlante(g).is_empty():
		l.append({"k": "normale:aiuto_atlante", "n": "Aiuta Atlante", "d": "L'eroe passa per la Messenia e copre una carta accanto ad Atlante (Forza pari o superiore al suo valore): il cielo pesa di meno e la carta sarà tua al prossimo Costruisci Monumento.", "gruppo": "normale"})
	if int(G[g].get("mele", 0)) > 0 and infortuni(g) > 0:
		l.append({"k": "normale:mela", "n": "Mela d'oro (%d)" % int(G[g]["mele"]), "d": "Guarisci 1 infortunio del tuo eroe.", "gruppo": "normale"})
	l.append_array(catene_possibili(g))
	if pot_col(g, "rosso", 2) and not T.get("rosso2", false):
		for r in R:
			if op(r, g) >= 2 and not mostri_in(r).is_empty():
				l.append({"k": "normale:rosso2", "n": "Sacrifica 2 opliti a %s" % Dati.nome(r), "d": "Potenziamento: uccidi 2 tuoi opliti per infliggere 1 ferita a un mostro nella stessa regione.", "gruppo": "normale"})
				break
	# benedizioni «in qualsiasi momento»
	if ha_ben(g, "preghiera_battaglia") and int(G[g]["sac"]) > 0:
		l.append({"k": "ben:preghiera_battaglia", "n": "Preghiera di battaglia", "d": "Sacrifichi 1 sacerdote e peschi 1 carta combattimento.", "gruppo": "ben"})
	if ha_ben(g, "tiro_mortale") and not T["ben_usate"].has("tiro_mortale") and _carte_arma(g, "arco").size() > 0 and G[g]["pos"] != "":
		l.append({"k": "ben:tiro_mortale", "n": "Tiro mortale", "d": "Scarti una carta con l'arco: 1 ferita a un mostro o 2 opliti uccisi nella regione del tuo eroe.", "gruppo": "ben"})
	if ha_ben(g, "esilio") and not T["ben_usate"].has("esilio") and G[g]["pos"] != "" and not mostri_in(G[g]["pos"]).is_empty() and infortuni(g) < 3:
		l.append({"k": "ben:esilio", "n": "Esilio", "d": "Ti infliggi 1 infortunio e sposti un mostro dalla tua regione in qualsiasi regione.", "gruppo": "ben"})
	for q in G[g]["tenute"]:
		if q == "atlante":
			l.append({"k": "carta:atlante", "n": "Aiuto ad Atlante", "d": "Scarti la carta: togli tutti i tuoi Segnalini Azione Usata e peschi 2 carte.", "gruppo": "carta", "img": "atlante"})
		elif q == "stalle" and T["speciali"] == 1:
			l.append({"k": "carta:stalle", "n": "Stalle di Augia", "d": "Scarti la carta: in questo turno fai 2 Azioni Speciali.", "gruppo": "carta", "img": "stalle"})
	# azioni speciali
	for a in Dati.ORDINE_AZIONI:
		var perche := perche_no(g, a)
		var e := {"k": "speciale:" + a, "n": Dati.AZIONI[a]["n"], "d": Dati.AZIONI[a]["d"], "gruppo": "speciale", "no": perche}
		if perche != "" and a == "caccia" and ha_ben(g, "lotta_estenuante") and not G[g]["lotta"] and G[g]["usate"].has("caccia") \
				and perche_no(g, a, true) == "" and infortuni(g) < 3:
			e["no"] = ""
			e["d"] = "Lotta estenuante: cacci lo stesso subendo 1 infortunio."
			e["k"] = "speciale:caccia_lotta"
		l.append(e)
	return l

func _opliti_mobili(g: int) -> int:
	var k := 0
	for r in R:
		if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
			k += op(r, g) - fort(r, g)
		if fort(r, g) > 0:
			k += 1
		if ctrl(r) == g and citta(r) > 0 and fort(r, g) == 0 and op(r, g) > 0:
			k += 1
	return k

func perche_no(g: int, a: String, ignora_usata := false) -> String:
	if not ignora_usata and G[g]["usate"].has(a) and a != "monumento":
		return "già usata in questo giro"
	var pos: String = G[g]["pos"]
	match a:
		"preparazione":
			return ""
		"caccia":
			if rw() and not mostri_in_gioco().is_empty() and (pos == "" or T.get("stanco", false) or _mostri_cacciabili(g).is_empty()):
				return ""
			if T.get("stanco", false):
				return "il tuo eroe è stanco dopo l'impresa"
			if pos == "":
				return "il tuo eroe è fuori gioco" if str(G[g].get("fuori", "")) != "" else "il tuo eroe è in un'impresa"
			if _mostri_cacciabili(g).is_empty():
				return "nessun mostro cacciabile nella regione del tuo eroe"
		"usurpazione":
			if calamita("ca_rivolta") and not G[g].get("immune", false):
				return "Rivolta popolare: nessuno può usurpare"
			if not _musa_usurpa(g).is_empty():
				return ""
			if pos != "":
				var ca := musa_in("calliope", pos)
				if ca >= 0 and ca != g and ctrl(pos) == ca:
					return "Calliope protegge %s" % Dati.nome(pos)
			if pos == "":
				return "il tuo eroe è in un'impresa"
			if rw() and (_usurpa_forza(g) or _conquista_spada(g) != ""):
				return ""
			if not G[g]["glorie"].has(Dati.terra(pos)):
				return "ti serve la Gloria della %s" % Dati.TERRE[Dati.terra(pos)]["n"]
			if ctrl(pos) == g and altri_in(pos, g).is_empty() and (riserva(g) == 0 or sfinge_in(pos)):
				return "controlli già %s" % Dati.nome(pos)
		"tempio":
			if _santuari_liberi(g).is_empty():
				return "nessun santuario libero nelle tue regioni"
		"reclutamento":
			if riserva(g) == 0:
				return "non hai opliti nella riserva"
			var c := false
			for r in regioni_di(g):
				if citta(r) > 0 and not sfinge_in(r):
					c = true
			if not c:
				return "non controlli città"
		"marcia":
			if T.get("stanco", false):
				return "il tuo eroe è stanco dopo l'impresa"
			var c := false
			for r in R:
				if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
					c = true
			if not c:
				return "nessun esercito può marciare"
		"monumento":
			if rw() and G[g]["usate"].has("monumento"):
				return "hai il segnalino su Costruisci Monumento: prima fai un'altra azione speciale"
			return ""
	return ""

func _mostri_cacciabili(g: int) -> Array:
	var pos: String = G[g]["pos"]
	if pos == "":
		return []
	var l := []
	for m in mostri_a_tiro(pos):
		if m == "talos" and padrone_talos() == g:
			continue
		if m == "kronos" and G[g]["trofei"].size() < 2:
			continue
		if MO[m]["evol"].has("sacerdote_caccia") and int(G[g]["sac"]) < 1:
			continue
		if MO[m]["evol"].has("comando3") and attr(g, "comando") < 3:
			continue
		l.append(m)
	return l

func _santuari_liberi(g: int) -> Array:
	var l := []
	for r in regioni_di(g):
		var s = santuario(r)
		if s is bool and not s:
			continue
		if R[r]["tempio"]:
			continue
		if rw() and mostri_in(r).has("pitone") and not ha_ben(g, "invisibilita"):
			continue
		if not (str(s) in ["delfi", "fabbrica"]) and templi_fatti >= max_templi:
			continue
		l.append(r)
	return l

func _monumenti_preghiera(g: int) -> Array:
	if T.get("ara", false):
		return MON.keys()
	var l := []
	for m in MON:
		if m == "atlante" and not opzione("all_in"):
			continue
		if m == "apollo" and Dati.MONUMENTI[m].get("attivo", false) and G[g]["pos"] == "" and G[g].get("musa", {}).is_empty():
			continue
		if MON[m]["sac"].size() >= int(MON[m]["liv"]):
			continue
		if mostri_in(Dati.MONUMENTI[m]["regione"]).has("chimera"):
			continue
		l.append(m)
	return l

func _carte_arma(g: int, arma: String) -> Array:
	return G[g]["mano"].filter(func(c): return Dati.COMBATTIMENTO[c]["arma"] == arma)

func _art_usabile_ora(g: int, a: String) -> bool:
	var pos: String = G[g]["pos"]
	match a:
		"tuono":
			return not mostri_in_gioco().is_empty() or n() > 1
		"civetta":
			return true
		"calzari":
			return pos != ""
		"testa_sfinge":
			return pos != "" and ctrl(pos) == -1 and altri_in(pos, g).is_empty() and riserva(g) > 0 and not sfinge_in(pos)
		"catene", "fuoco_chimera":
			return pos != "" and not altri_in(pos, -99).is_empty()
		"occhio_ciclope":
			return pos != "" and R[pos]["tempio"] and sacerdoti_tot(g) < max_sacerdoti()
		"vaso_pandora":
			return not mostri_in_gioco().is_empty()
		"cornucopia":
			for r in regioni_di(g):
				if citta(r) > 0 and not sfinge_in(r):
					return riserva(g) > 0
			return false
		"ambrosia":
			return infortuni(g) > 0
		"tromba_fama":
			return not G[g]["usate"].is_empty()
		"filo_arianna":
			return not mostri_in_gioco().is_empty()
		"aitne":
			return pos != ""
		"omphalos":
			return R.has("focide") and altri_in("focide", g).is_empty() and riserva(g) > 0
		"flauto_pan":
			return true
		"corona_sirena":
			for r in regioni_di(g):
				if citta(r) > 0:
					return riserva(g) > 0
			return false
		"tentacolo":
			return pos != "" and Dati.PORTI.has(pos)
		"calice_elio":
			return T.get("calice", "") == ""
		"tridente":
			for r in Dati.PORTI:
				if R.has(r) and not altri_in(r, g).is_empty():
					return true
			return false
	return false

func esegui(g: int, v: Dictionary) -> void:
	var a: String = v.get("a", "")
	var k: String = str(v.get("k", ""))
	# gli artefatti si usano tutti insieme: dopo un'altra azione non si possono più usare (fuori da battaglie e cacce)
	if a == "art":
		T["art"] = "aperto"
	elif T["art"] == "aperto":
		T["art"] = "chiuso"
	match a:
		"normale":
			match k:
				"opliti":
					T["opliti"] = true
					T["lim"] = 4
					await movimento_opliti(g)
				"eroe":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					await movimento_eroe(g)
					await _muovi_musa(g)
				"impresa":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					await avanza_impresa(g)
					await _muovi_musa(g)
				"preghiera":
					T["preghiera"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 1)
					await preghiera(g)
				"risurrezione":
					T["risorti"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 3)
					await risurrezione(g)
				"sigilla":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					await sigilla_porta(g)
				"apri_porta":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					await apri_porta(g)
				"aiuto_atlante":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					await aiuta_atlante(g)
				"atlante":
					await manda_ad_atlante(g)
				"mela":
					G[g]["mele"] -= 1
					await cura(g)
				"rosso2":
					T["rosso2"] = true
					for r in R:
						if op(r, g) >= 2 and not mostri_in(r).is_empty():
							var m: String = mostri_in(r)[0]
							var sc := ferite_scoperte(m)
							await uccidi(r, g, 2, "sacrificio")
							if sc.size() > 1:
								MO[m]["ferite"][sc[0]][2] = g
								nota("%s ferisce %s con il sacrificio dei suoi opliti." % [chi(g), Dati.MOSTRI[m]["n"]], "mostro")
							break
				"talos":
					T["talos"] = true
					await comanda_talos(g)
				"cura":
					T["eroe"] = true
					T["lim"] = maxi(int(T.get("lim", 0)), 2)
					var inf := Dati.ATTR.filter(func(a): return G[g]["inf"][a])
					if not inf.is_empty():
						G[g]["inf"][inf[0]] = false
						nota("Cleito guarisce l'infortunio a %s." % Dati.NOMI_ATTR[inf[0]], "eroe")
				"sfida":
					T["sfida"] = true
					T["lim"] = 5
					await sfida_eroe(g)
		"art":
			await usa_artefatto(g, k)
		"opp":
			await usa_opportunita(g, k)
		"ben":
			await usa_benedizione(g, k)
		"carta":
			if k.begins_with("kr_"):
				await usa_catena(g, k)
				return
			G[g]["tenute"].erase(k)
			if k == "atlante":
				G[g]["usate"] = {}
				nota("%s scarta «Aiuto ad Atlante»: riprende tutte le azioni speciali." % chi(g), "carta")
				var pese := 2
				while pese > 0:
					# si possono prendere anche le carte scoperte accanto ad Atlante non coperte da un eroe
					var lib: Array = X.get("atl_carte", []).filter(func(x): return int(x["g"]) < 0)
					if lib.is_empty():
						break
					var opz := [{"k": "no", "n": "Pesca normalmente", "img": "dorso_combattimento"}]
					for x in lib:
						opz.append({"k": x["c"], "n": Dati.COMBATTIMENTO[x["c"]]["nome"], "img": x["c"]})
					var sc = await chiedi(g, {"tipo": "scelta", "cosa": "carta_atlante", "carte": true, "t": "Prendi una carta accanto ad Atlante o peschi?", "opz": opz})
					var presa := false
					for x in lib:
						if x["c"] == sc:
							X["atl_carte"].erase(x)
							G[g]["mano"].append(sc)
							presa = true
							break
					if not presa:
						break
					pese -= 1
				if pese > 0:
					await pesca_c(g, pese)
			elif k == "stalle":
				T["speciali"] += 1
				nota("%s scarta «Le stalle di Augia»: in questo turno farà 2 azioni speciali." % chi(g), "carta")
		"speciale":
			await azione_speciale(g, k)
	cambiato.emit()

# ------------------------------------------------------------------ movimento degli opliti
func movimento_opliti(g: int) -> void:
	var budget := attr(g, "comando")
	if G[g]["tenute"].has("piritoo") and sul_tabellone(g) > budget:
		if await _sino(g, "piritoo", "Scarti «Le nozze di Piritoo» per muovere tutti i tuoi opliti (e non solo %d)?" % budget):
			G[g]["tenute"].erase("piritoo")
			budget = sul_tabellone(g)
			nota("%s scarta «Le nozze di Piritoo»: può muovere tutti i suoi opliti." % chi(g), "carta")
	var arrivati := {}            # regione -> opliti arrivati in questa azione (non possono muovere ancora)
	var bersagli := []            # regioni dove ci sarà battaglia: [regione, origine]
	var solo_mare := false
	while budget > 0 or (ha_ben(g, "predoni_mare") and not solo_mare):
		if budget <= 0:
			solo_mare = true
			budget = 1
		var mosse := _mosse_opliti(g, arrivati)
		if solo_mare:
			mosse = mosse.filter(func(x): return Dati.REGIONI[x["da"]].get("mare", []).has(x["a"]) or (Dati.PORTI.has(x["da"]) and Dati.PORTI.has(x["a"])))
		if mosse.is_empty():
			break
		var v = await chiedi(g, {"tipo": "mossa_opliti", "t": "Movimento degli opliti: puoi ancora muoverne %d. Scegli da dove e dove." % budget,
			"mosse": mosse, "budget": budget, "fine": true})
		if not (v is Dictionary) or v.get("fine", false):
			break
		var da: String = str(v.get("da", ""))
		var a: String = str(v.get("a", ""))
		var q: int = int(v.get("n", 1))
		var m := {}
		for x in mosse:
			if x["da"] == da and x["a"] == a:
				m = x
		if m.is_empty():
			continue
		q = clampi(q, 1, mini(budget, int(m["max"])))
		budget -= q
		if a == "fortezza":
			R[da]["fort"][g] = fort(da, g) + 1
			nota("%s fortifica un oplita in %s." % [chi(g), Dati.nome(da)], "muovi")
		elif a == "fuori":
			R[da]["fort"][g] = fort(da, g) - 1
			arrivati[da] = arrivati.get(da, 0) + 1
			nota("%s fa uscire un oplita dalla città di %s." % [chi(g), Dati.nome(da)], "muovi")
		else:
			metti_opliti(da, g, -q)
			metti_opliti(a, g, q)
			arrivati[a] = arrivati.get(a, 0) + q
			opliti_mossi.emit(g, da, a, q)
			storia.append({"t": "op", "g": g, "da": da, "a": a, "n": q})
			nota("%s muove %d oplit%s da %s a %s." % [chi(g), q, "a" if q == 1 else "i", Dati.nome(da), Dati.nome(a)], "muovi")
			await _chimera_entra(a, g)
			if not altri_in(a, g).is_empty():
				if not bersagli.any(func(b): return b[0] == a):
					bersagli.append([a, da])
			else:
				aggiorna_controllo(a, g)
		cambiato.emit()
		await pausa(0.35)
	await battaglie(g, bersagli)

## le mosse possibili per un oplita: [{da, a, max}] ; a = "fortezza"/"fuori" per entrare/uscire dalla città
func _mosse_opliti(g: int, arrivati: Dictionary) -> Array:
	var l := []
	for r in R:
		var liberi := op(r, g) - fort(r, g) - int(arrivati.get(r, 0))
		if liberi > 0 and not mostri_in(r).has("medusa"):
			var dest: Array = _destinazioni_rw(g, r) if rw() else Dati.vicini(r)
			if calamita("ca_tempeste"):
				var mare: Array = Dati.REGIONI[r].get("mare", [])
				dest = dest.filter(func(v): return not mare.has(v))
			for v in dest:
				if puo_entrare(g, v):
					l.append({"da": r, "a": v, "max": liberi})
		if ctrl(r) == g and citta(r) > 0 and fort(r, g) == 0 and liberi > 0:
			l.append({"da": r, "a": "fortezza", "max": 1})
		if fort(r, g) > 0:
			l.append({"da": r, "a": "fuori", "max": 1})
	return l

## Reworked: ogni oplita si muove fino alla Velocità dell'eroe, senza attraversare regioni nemiche
## o neutrali con opliti nemici (ci si può però fermare)
func _destinazioni_rw(g: int, da: String) -> Array:
	var passi := attr(g, "velocita")
	var visti := {da: 0}
	var coda := [da]
	var fuori := []
	while not coda.is_empty():
		var r: String = coda.pop_front()
		var d: int = visti[r]
		if d >= passi:
			continue
		if r != da and not _attraversabile(g, r):
			continue
		for v in Dati.vicini(r):
			if not visti.has(v):
				visti[v] = d + 1
				coda.append(v)
				fuori.append(v)
	return fuori

func _attraversabile(g: int, r: String) -> bool:
	var c := ctrl(r)
	if c >= 0 and c != g:
		return false
	if c == -1 and not altri_in(r, g).is_empty():
		return false
	return true

func _chimera_entra(r: String, g: int) -> void:
	if mostri_in(r).has("chimera") and MO["chimera"]["evol"].has("entra_uccide") and op(r, g) > 0:
		await uccidi(r, g, 1, "la Chimera")

# ------------------------------------------------------------------ battaglie
func battaglie(g: int, bersagli: Array) -> void:
	while not bersagli.is_empty() and not fine:
		var i := 0
		if bersagli.size() > 1:
			var opz := []
			for b in bersagli:
				opz.append({"k": b[0], "n": Dati.nome(b[0])})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "ordine_battaglie", "t": "Più battaglie: scegli dove combattere per prima.", "opz": opz})
			for j in bersagli.size():
				if bersagli[j][0] == v:
					i = j
		var b: Array = bersagli.pop_at(i)
		var r: String = b[0]
		if op(r, g) <= 0:
			continue
		var dif := altri_in(r, g)
		if dif.is_empty():
			aggiorna_controllo(r, g)
			continue
		await battaglia(g, dif[0], r, b[1])
		if controlla_vittoria():
			return

func forza_esercito(g: int, nemico: int, r: String, att: bool, giocate: Array, extra := 0) -> Dictionary:
	var dett := []
	var f := op(r, g)
	dett.append("%d opliti" % op(r, g))
	if fort(r, g) > 0:
		f += citta(r)
		dett.append("città +%d" % citta(r))
		if G[g]["eroe"] == "ettore":
			f += fort(r, g)
			dett.append("Ettore +%d" % fort(r, g))
	var carte_val := 0
	for c in giocate:
		var x: Dictionary = Dati.COMBATTIMENTO[c]
		var v: int = x["forza"]
		match x["eff"]:
			"fortificazione":
				if not att and citta(r) > 0:
					v += 2
			"gloria":
				if G[g]["glorie"].has(Dati.terra(r)):
					v += 3
			"fianco":
				if op(r, g) > op(r, nemico):
					v += 2
			"falange":
				v += op(r, g) / 2
			"trappola":
				v += attr(g, "comando")
			"manovra":
				if attr(g, "comando") > attr(nemico, "comando"):
					v += 2
			"assalto":
				if att:
					v += 2
			"re_eurito":
				if G[g]["pos"] == r:
					v += attr(g, "forza")
			"re_falce":
				if G[g]["pos"] == r:
					v += 2
			"re_fulmine0", "re_fulmine1", "re_fulmine2", "re_fulmine3", "re_fulmine4", "re_fulmine5":
				v += 1
			"ch_calderone":
				for xv in Dati.vicini(r):
					if ctrl(xv) == g and not Dati.REGIONI[r].get("mare", []).has(xv):
						v += 1
		carte_val += v
	if not giocate.is_empty():
		f += carte_val
		dett.append("carte +%d" % carte_val)
	if G[g]["eroe"] == "achille" and G[g]["pos"] == r:
		var b := mini(attr(g, "velocita"), attr(g, "forza"))
		f += b
		dett.append("Achille +%d" % b)
	if ha_ben(g, "difesa_salda") and not att:
		f += 1
		dett.append("Difesa salda +1")
	if ha_ben(g, "presenza_eroica") and G[g]["pos"] == r:
		f += 2
		dett.append("Presenza eroica +2")
	if pot_col(g, "blu", 0) and op(r, g) < op(r, nemico):
		f += 1
		dett.append("potenziamento +1")
	if (pot_col(g, "verde", 1) and att) or (pot_col(g, "verde", 2) and not att):
		var k := 0
		for v in Dati.vicini(r):
			if op(v, g) > 0:
				k += 1
		if k > 0:
			f += k
			dett.append("potenziamento +%d" % k)
	if pot_col(g, "viola", 1) and att and (R[r]["tempio"] or (santuario(r) != null and str(santuario(r)) != "" and str(santuario(r)) != "false")):
		f += 1
		dett.append("potenziamento +1")
	if attivo("poseidone") and Dati.PORTI.has(r) and flotta(g) > 0:
		var fl := mini(flotta(g), op(r, g))
		f += fl
		dett.append("flotta +%d" % fl)
	if r == "troia" and not att and op(r, g) > 0:
		f += 2
		dett.append("mura di Troia +2")
	if ha_ben(g, "ispirazione_divina"):
		var k := 0
		for mm in MON:
			k += MON[mm]["sac"].count(g)
		if k > 0:
			f += 2 * k
			dett.append("Ispirazione divina +%d" % (2 * k))
	if ha_ben(g, "templi_gloriosi") and templi_di(g) > templi_di(nemico):
		f += 1
		dett.append("Templi gloriosi +1")
	if ha_ben(g, "tiranno") and regioni_di(g).size() > regioni_di(nemico).size():
		f += 2
		dett.append("Tiranno +2")
	if ha_ben(g, "tattico") and not giocate.is_empty():
		f += giocate.size()
		dett.append("Tattico astuto +%d" % giocate.size())
	if extra != 0:
		f += extra
		dett.append("altri bonus +%d" % extra)
	return {"f": f, "d": dett}

func battaglia(att: int, dif: int, r: String, origine: String) -> void:
	nota("Battaglia in %s: %s attacca %s." % [Dati.nome(r), chi(att), chi(dif)], "battaglia")
	colpo.emit(r, "battaglia")
	var B := {"origine": origine, "r": r, "att": att, "dif": dif, "giocate": {att: [], dif: []}, "extra": {att: 0, dif: 0}, "passato": {att: false, dif: false},
		"bluff": {att: false, dif: false}, "perdite_meno": {att: 0, dif: 0}, "perdite_piu": {att: 0, dif: 0}, "primo_ignorato": {att: false, dif: false}}
	scena.emit("battaglia", {"r": r, "att": att, "dif": dif})
	await pausa(0.8)
	# prima della battaglia
	if ha_ben(dif, "imboscata") and fort(r, dif) > 0:
		nota("Imboscata! %s uccide un oplita dell'attaccante." % chi(dif), "ben")
		await uccidi(r, att, 1, "Imboscata")
	for x in [[att, dif], [dif, att]]:
		if ha_ben(x[0], "morale") and op(r, x[1]) > op(r, x[0]):
			nota("Morale incrollabile di %s." % chi(x[0]), "ben")
			await uccidi(r, x[1], 1, "Morale incrollabile")
	if ha_art_carico(dif, "corno_minotauro"):
		await _rinforzi(dif, r, 99, "corno_minotauro")
	if ha_ben(dif, "forza_risposta"):
		await _rinforzi(dif, r, attr(dif, "velocita"), "forza_risposta")
	for g in [dif, att]:
		var nem := att if g == dif else dif
		if ha_ben(g, "sempre_pronti") and G[g]["mano"].is_empty():
			await pesca_c(g, 1, false)
		if ha_art_carico(g, "harpe"):
			if await _sino(g, "harpe", "Usi l'Harpe per pescare 1 carta combattimento prima della battaglia?"):
				usa_art(g, "harpe")
				await pesca_c(g, 1, false)
		if ha_art_carico(g, "caduceo") and not G[nem]["mano"].is_empty():
			if await _sino(g, "caduceo", "Usi il Caduceo? %s dovrà scartare 1 carta combattimento." % chi(nem)):
				usa_art(g, "caduceo")
				var v = await chiedi(nem, {"tipo": "carte", "cosa": "caduceo", "carte": G[nem]["mano"].duplicate(), "min": 1, "max": 1, "t": "Caduceo: scarta 1 carta combattimento."})
				var c: String = str(v[0]) if v is Array and not v.is_empty() else G[nem]["mano"][0]
				scarta_c(nem, c)
		if ha_art_carico(g, "freccia_apollo") and G[g]["pos"] != "" and Dati.confinano(G[g]["pos"], r):
			if await _sino(g, "freccia_apollo", "Usi la Freccia di Apollo (+2 in questa battaglia)?"):
				usa_art(g, "freccia_apollo")
				B["extra"][g] += 2
		if ha_art_carico(g, "lancia_cenere") and await _sino(g, "lancia_cenere", "Usi la Lancia di cenere (+2 in questa battaglia)?"):
			usa_art(g, "lancia_cenere")
			B["extra"][g] += 2
		if T.get("cavallo", false) and g == att:
			B["extra"][g] += 2
			nota("Cavallo di Troia: +2.", "carta")
		if pot_col(g, "viola", 2) and (Dati.PORTI.has(r) or not Dati.REGIONI[r].get("mare", []).is_empty()) and G[g]["mano"].size() < limite_mano(g):
			await pesca_c(g, 1, false)
		if g == dif and musa_in("polimnia", r) == g and riserva(g) > 0:
			await recluta(g, r, 1, false)
		if g == dif and pot_col(g, "marrone", 0) and citta(r) > 0 and fort(r, g) == 0 and op(r, g) > 0:
			R[r]["fort"][g] = 1
			nota("%s fortifica un oplita in difesa." % chi(g), "battaglia")
		if g == dif and pot_col(g, "marrone", 2):
			for x in R:
				if x != r and fort(x, g) > 0 and citta(x) > 0:
					if await _sino(g, "marrone2", "Porti i fortificati di %s nella battaglia?" % Dati.nome(x)):
						var k := fort(x, g)
						R[x]["fort"].erase(g)
						metti_opliti(x, g, -k)
						metti_opliti(r, g, k)
		if g == dif and pot_col(g, "marrone", 1) and fort(r, g) > 0:
			await pesca_c(g, 1, false)
		if G[g]["tenute"].has("briseide") and G[g]["pos"] == r:
			if await _sino(g, "briseide", "Scarti «Il rapimento di Briseide» per +3 in questa battaglia?"):
				G[g]["tenute"].erase("briseide")
				B["extra"][g] += 3
				nota("%s scarta «Il rapimento di Briseide»: +3." % chi(g), "carta")
		if ha_art_carico(g, "occhio_graie") and not G[g]["mano"].is_empty():
			if await _sino(g, "occhio_graie", "Usi l'Occhio delle Graie per cambiare carte combattimento?"):
				usa_art(g, "occhio_graie")
				await _cambia_carte(g)
	if op(r, att) <= 0 or op(r, dif) <= 0:
		await _esito_battaglia(B, op(r, att) > 0)
		return
	# carte: prima il difensore, poi l'attaccante, finché passano entrambi
	var tocca := dif
	for h in [att, dif]:
		if pot_col(h, "verde", 0):
			var v = await chiedi(h, {"tipo": "scelta", "cosa": "chi_primo", "t": "Potenziamento: chi gioca per primo le carte?",
				"opz": [{"k": "io", "n": "Gioco io per primo"}, {"k": "lui", "n": "Gioca prima l'avversario"}]})
			var nem := dif if h == att else att
			tocca = h if v == "io" else nem
	var limite_att := 1 if ha_ben(dif, "manovra_restrittiva") else 999
	while not (B["passato"][att] and B["passato"][dif]):
		var g := tocca
		tocca = att if g == dif else dif
		if B["passato"][g]:
			continue
		var max_carte := limite_att if g == att else 999
		if B["giocate"][g].size() >= max_carte or G[g]["mano"].is_empty():
			B["passato"][g] = true
			continue
		await _gioca_carta_battaglia(B, g)
		cambiato.emit()
		# Bluff: dopo che entrambi hanno passato, una carta in più
		if B["passato"][att] and B["passato"][dif]:
			for h in [dif, att]:
				if ha_ben(h, "bluff") and not B["bluff"][h] and not G[h]["mano"].is_empty() and B["giocate"][h].size() < (limite_att if h == att else 999):
					B["bluff"][h] = true
					B["passato"][h] = false
					nota("%s usa il Bluff: può giocare un'altra carta." % chi(h), "ben")
					await _gioca_carta_battaglia(B, h)
					B["passato"][h] = true
	var fa := forza_esercito(att, dif, r, true, B["giocate"][att], B["extra"][att])
	var fd := forza_esercito(dif, att, r, false, B["giocate"][dif], B["extra"][dif])
	var vince_att: bool = fa["f"] > fd["f"]
	if B.has("ritirato"):
		vince_att = int(B["ritirato"]) == dif
	nota("Forza: %s %d (%s) contro %s %d (%s)." % [chi(att), fa["f"], ", ".join(fa["d"]), chi(dif), fd["f"], ", ".join(fd["d"])], "battaglia")
	scena.emit("forze", {"r": r, "att": att, "dif": dif, "fa": fa, "fd": fd, "ga": B["giocate"][att], "gd": B["giocate"][dif]})
	await pausa(1.4)
	await _esito_battaglia(B, vince_att)

func _sino(g: int, cosa: String, t: String) -> bool:
	var v = await chiedi(g, {"tipo": "scelta", "cosa": cosa, "t": t, "opz": [{"k": "si", "n": "Sì"}, {"k": "no", "n": "No"}]})
	return v == "si"

func _cambia_carte(g: int) -> void:
	var v = await chiedi(g, {"tipo": "carte", "cosa": "graie", "carte": G[g]["mano"].duplicate(), "min": 0, "max": G[g]["mano"].size(),
		"t": "Occhio delle Graie: scegli le carte da scartare (ne peschi altrettante)."})
	if v is Array and not v.is_empty():
		for c in v:
			scarta_c(g, str(c))
		await pesca_c(g, v.size(), false)

func _rinforzi(g: int, r: String, max_n: int, da_cosa: String) -> void:
	var fonti := []
	for v in Dati.vicini(r):
		var liberi := op(v, g) - fort(v, g)
		if liberi > 0 and not mostri_in(v).has("medusa"):
			fonti.append(v)
	if fonti.is_empty():
		return
	var nomi := {"corno_minotauro": "Corno del Minotauro", "forza_risposta": "Forza di risposta", "rinforzi": "Rinforzi"}
	var tit: String = nomi.get(da_cosa, da_cosa)
	if da_cosa == "corno_minotauro":
		if not await _sino(g, da_cosa, "Usi il Corno del Minotauro per portare opliti in %s dalle regioni confinanti?" % Dati.nome(r)):
			return
		usa_art(g, "corno_minotauro")
	var rimasti := max_n
	var una_sola := da_cosa != "corno_minotauro"
	while rimasti > 0 and not fonti.is_empty():
		fonti = fonti.filter(func(v): return op(v, g) - fort(v, g) > 0)
		if fonti.is_empty():
			break
		var regs := fonti.duplicate()
		var v = await chiedi(g, {"tipo": "regione", "cosa": "rinforzi", "regioni": regs, "annulla": true,
			"t": "%s: da quale regione confinante porti opliti in %s?" % [tit, Dati.nome(r)]})
		if not fonti.has(v):
			break
		var mx := mini(rimasti, op(v, g) - fort(v, g))
		var q = await chiedi(g, {"tipo": "numero", "cosa": "rinforzi", "min": 1, "max": mx, "t": "Quanti opliti porti da %s?" % Dati.nome(v)})
		q = clampi(int(q), 1, mx)
		metti_opliti(v, g, -q)
		metti_opliti(r, g, q)
		rimasti -= q
		opliti_mossi.emit(g, v, r, q)
		nota("%s: %d oplit%s da %s a %s." % [tit, q, "a" if q == 1 else "i", Dati.nome(v), Dati.nome(r)], "muovi")
		cambiato.emit()
		if una_sola:
			break

func _gioca_carta_battaglia(B: Dictionary, g: int) -> void:
	var r: String = B["r"]
	var nem: int = B["dif"] if g == B["att"] else B["att"]
	var perdite_usate := 0
	for c in B["giocate"][g]:
		perdite_usate += int(Dati.COMBATTIMENTO[c]["perdite"])
	var giocabili := []
	var senza_limite = (pot_col(g, "blu", 1) and g == B["dif"]) or (pot_col(g, "blu", 2) and g == B["att"])
	for c in G[g]["mano"]:
		if senza_limite or perdite_usate + int(Dati.COMBATTIMENTO[c]["perdite"]) <= op(r, g):
			giocabili.append(c)
	if giocabili.is_empty():
		B["passato"][g] = true
		return
	var fa := forza_esercito(B["att"], B["dif"], r, true, B["giocate"][B["att"]], B["extra"][B["att"]])
	var fd := forza_esercito(B["dif"], B["att"], r, false, B["giocate"][B["dif"]], B["extra"][B["dif"]])
	var v = await chiedi(g, {"tipo": "battaglia", "r": r, "att": B["att"], "dif": B["dif"], "carte": giocabili,
		"mie": B["giocate"][g], "sue": B["giocate"][nem], "fa": fa["f"], "fd": fd["f"], "passato_nemico": B["passato"][nem],
		"t": "Battaglia in %s: giochi una carta combattimento o passi? (Forza: tu %d, %s %d)" % [Dati.nome(r),
			fa["f"] if g == B["att"] else fd["f"], chi(nem), fd["f"] if g == B["att"] else fa["f"]]})
	if not giocabili.has(v):
		B["passato"][g] = true
		nota("%s passa." % chi(g), "battaglia")
		return
	var c: String = str(v)
	G[g]["mano"].erase(c)
	B["giocate"][g].append(c)
	var x: Dictionary = Dati.COMBATTIMENTO[c]
	nota("%s gioca «%s» (%d)." % [chi(g), x["nome"], x["forza"]], "battaglia")
	scena.emit("carta", {"img": c, "g": g, "t": x["nome"]})
	await pausa(0.6)
	match x["eff"]:
		"sostegno":
			if g == B["dif"] and citta(r) > 0:
				await recluta(g, r, 2, false)
		"giavellotti":
			if op(r, g) > op(r, nem):
				await uccidi(r, nem, 1, "Raffica di giavellotti")
		"rinforzi":
			await _rinforzi(g, r, 99, "rinforzi")
		"re_giustizia":
			B["ultima_per"] = nem
		"re_specchio":
			if not B["giocate"][nem].is_empty():
				var ul: String = B["giocate"][nem][-1]
				B["extra"][g] += int(Dati.COMBATTIMENTO[ul]["forza"])
				nota("Scudo a specchio: copia «%s»." % Dati.COMBATTIMENTO[ul]["nome"], "battaglia")
		"improvviso":
			if B["giocate"][nem].is_empty() and B["giocate"][g].size() == 1:
				B["extra"][g] += 4
				nota("Attacco improvviso: è la prima carta della battaglia e vale 7.", "battaglia")
		"carica_finale":
			if g == B["att"]:
				B["passato"][B["att"]] = true
				B["passato"][B["dif"]] = true
				nota("Carica finale: la battaglia finisce subito.", "battaglia")
		"ritirata":
			if await _sino(g, "ritirata_tattica", "Ritirata tattica: ti ritiri subito dalla battaglia senza perdite?"):
				B["ritirato"] = g
				B["passato"][B["att"]] = true
				B["passato"][B["dif"]] = true
				nota("%s si ritira con una ritirata tattica." % chi(g), "battaglia")
				return
	if B.get("ultima_per", -1) == g and x["eff"] != "re_giustizia":
		B["passato"][B["att"]] = true
		B["passato"][B["dif"]] = true
	if ha_ben(g, "piano") and int(G[g]["sac"]) > 0:
		if await _sino(g, "piano", "Piano perfetto: sacrifichi 1 sacerdote per +3 alla carta appena giocata?"):
			G[g]["sac"] -= 1
			B["extra"][g] += 3

func _esito_battaglia(B: Dictionary, vince_att: bool) -> void:
	var r: String = B["r"]
	var att: int = B["att"]
	var dif: int = B["dif"]
	var vin := att if vince_att else dif
	var per := dif if vince_att else att
	nota("%s vince la battaglia in %s." % [chi(vin), Dati.nome(r)], "battaglia")
	# perdite dalle carte giocate
	var morti := {}
	for g in [att, dif]:
		var k := 0
		var primo := true
		for c in B["giocate"][g]:
			var p := int(Dati.COMBATTIMENTO[c]["perdite"])
			if primo and ha_ben(g, "niente_logoramento"):
				p = 0
			primo = false
			k += p
		morti[g] = k
	for g in [att, dif]:
		var nem := dif if g == att else att
		if ha_art_carico(g, "sangue_medusa") and (morti[g] > 0 or op(r, nem) > 0):
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "sangue_medusa", "t": "Sangue di Medusa: ignori 1 tua perdita o ne aggiungi 1 al nemico?",
				"opz": [{"k": "meno", "n": "Ignoro 1 perdita"}, {"k": "piu", "n": "+1 perdita al nemico"}, {"k": "no", "n": "Non lo uso"}]})
			if v == "meno":
				usa_art(g, "sangue_medusa")
				morti[g] = maxi(0, morti[g] - 1)
			elif v == "piu":
				usa_art(g, "sangue_medusa")
				morti[nem] += 1
	var accerchia := false
	for c in B["giocate"][vin]:
		if Dati.COMBATTIMENTO[c]["eff"] == "accerchiamento":
			accerchia = true
	if B.has("ritirato"):
		morti[per] = 0
	else:
		morti[per] += 3 if accerchia else 1
	if ha_ben(vin, "manto_ade"):
		morti[vin] = maxi(0, morti[vin] - 1)
	var mel := musa_in("melpomene", r)
	for h in [att, dif]:
		if mel >= 0 and h != mel:
			morti[h] += 1
		var nem5 := dif if h == att else att
		for c in B["giocate"][h]:
			if str(c).begins_with("re_fulmine"):
				morti[nem5] += 1
	for h in [att, dif]:
		var nem2 := dif if h == att else att
		if pot_col(h, "rosso", 0):
			morti[nem2] += 1
	if pot_col(vin, "rosso", 1):
		morti[per] = op(r, per)
	for g in [att, dif]:
		var nem := dif if g == att else att
		if ha_ben(nem, "logoramento") and not B.has("ritirato"):
			morti[g] += 1
	for h in [att, dif]:
		var nem3 := dif if h == att else att
		if B["giocate"][h].has("ch_imperdonabile"):
			morti[nem3] += 2
		if B["giocate"][h].has("ch_estenuante"):
			G[nem3]["usate"]["marcia"] = true
	var morti_tot: int = morti[att] + morti[dif]
	for g in [att, dif]:
		if morti[g] > 0 and op(r, g) > 0:
			await uccidi(r, g, morti[g], "perdite in battaglia")
	for g in [att, dif]:
		for c in B["giocate"][g]:
			scarto(c)
	# ritirata di chi perde
	if op(r, per) > 0:
		if per == att:
			await ritirata(att, r, [B["origine"]])
		else:
			await ritirata(dif, r, [])
	# controllo
	if vin == att:
		if op(r, att) > 0:
			prendi_controllo(r, att)
		else:
			nota("Vittoria di Pirro: %s non ha più opliti in %s e non ne prende il controllo." % [chi(att), Dati.nome(r)], "battaglia")
	for c in B["giocate"][vin]:
		if Dati.COMBATTIMENTO[c]["eff"] == "offerte" and (R[r]["tempio"] or (santuario(r) != null and str(santuario(r)) != "")):
			if dai_sacerdote(vin) > 0:
				nota("Offerte agli dei: %s prende 1 sacerdote." % chi(vin), "ben")
			break
	if B["giocate"][vin].has("ch_impeto"):
		await pesca_c(vin, 1)
	if B["giocate"][vin].has("re_bidente") and op(r, vin) > 0:
		var k := 0
		for h in [att, dif]:
			for c in B["giocate"][h]:
				k += int(Dati.COMBATTIMENTO[c]["perdite"])
		if k > 0:
			await recluta(vin, r, k, false)
	if musa_in("clio", r) == vin and Dati.REGIONI[r].has("terra"):
		await prendi_gloria(vin, Dati.terra(r))
	for h in [att, dif]:
		var nem4 := dif if h == att else att
		if B["giocate"][h].has("ch_fallimento") and G[nem4]["mano"].size() > 1:
			await _riduci_mano(nem4, 1)
	for h in [att, dif]:
		if ha_ben(h, "prezzo_vittoria") and morti_tot >= 2:
			await pesca_c(h, 1)
	if ha_ben(vin, "esperienza"):
		if await _sino(vin, "esperienza", "Imparare dall'esperienza: peschi 1 carta combattimento?"):
			await pesca_c(vin, 1)
	if ha_ben(vin, "dono_atena"):
		if dai_sacerdote(vin) > 0:
			nota("Dono di Atena: %s prende 1 sacerdote." % chi(vin), "ben")
	storia.append({"t": "bat", "r": r, "att": att, "dif": dif, "vin": vin})
	scena.emit("fine_battaglia", {"r": r, "vin": vin, "per": per})
	cambiato.emit()
	await pausa(0.8)

## g si ritira da r: in una regione confinante non controllata da altri e senza opliti altrui (o dove indicato)
func ritirata(g: int, r: String, preferite: Array) -> void:
	var possibili := []
	for v in Dati.vicini(r):
		if (ctrl(v) == -1 or ctrl(v) == g) and altri_in(v, g).is_empty() and puo_entrare(g, v):
			possibili.append(v)
	if not preferite.is_empty():
		var p2 := preferite.filter(func(v): return possibili.has(v))
		if not p2.is_empty():
			possibili = p2
	var k := op(r, g)
	if possibili.is_empty():
		nota("%s non ha dove ritirarsi: i suoi %d opliti in %s muoiono." % [chi(g), k, Dati.nome(r)], "morte")
		storia.append({"t": "morte", "r": r, "g": g, "n": k})
		R[r]["op"].erase(g)
		R[r]["fort"].erase(g)
		colpo.emit(r, "morte")
		return
	var v = possibili[0]
	if possibili.size() > 1:
		v = await chiedi(g, {"tipo": "regione", "cosa": "ritirata", "regioni": possibili, "t": "Ritirata: dove portano i tuoi %d opliti da %s?" % [k, Dati.nome(r)]})
		if not possibili.has(v):
			v = possibili[0]
	R[r]["op"].erase(g)
	R[r]["fort"].erase(g)
	metti_opliti(v, g, k)
	opliti_mossi.emit(g, r, v, k)
	storia.append({"t": "op", "g": g, "da": r, "a": v, "n": k})
	nota("%s si ritira in %s con %d oplit%s." % [chi(g), Dati.nome(v), k, "a" if k == 1 else "i"], "muovi")
	aggiorna_controllo(v, g)

# ------------------------------------------------------------------ eroe
## dove può andare l'eroe di g: confini, rotte, porti e (con un sacerdote su Ermes attivo) le Porte degli Inferi
func mete_eroe(g: int) -> Array:
	var da: String = G[g]["pos"]
	var passi := attr(g, "velocita")
	var l := Dati.entro(da, passi, not Dati.PORTI.is_empty())
	if attivo("ermes") and X.has("porte") and MON["ermes"]["sac"].has(g):
		var ap := porte_aperte()
		for p in ap:
			var dist := 0 if p == da else Dati.distanza(da, p)
			if dist >= passi:
				continue
			for q in ap:
				for r in Dati.entro(q, passi - dist - 1, not Dati.PORTI.is_empty()):
					if not l.has(r):
						l.append(r)
	return l

func movimento_eroe(g: int) -> void:
	var da: String = G[g]["pos"]
	var possibili := mete_eroe(g)
	var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": possibili, "da": da, "annulla": true,
		"t": "Dove va %s? (fino a %d regioni)" % [eroe_nome(g), attr(g, "velocita")]})
	if not possibili.has(v) or v == da:
		await _dopo_movimento_eroe(g)
		return
	G[g]["pos"] = v
	eroe_mosso.emit(g, da, v)
	storia.append({"t": "eroe", "g": g, "da": da, "a": v})
	nota("%s va da %s a %s." % [eroe_nome(g), Dati.nome(da), Dati.nome(v)], "eroe")
	cambiato.emit()
	await pausa(0.5)
	await _dopo_movimento_eroe(g)
	await forse_inizia_impresa(g)
	if G[g]["impresa"].is_empty() and G[g]["pos"] == v:
		_raccogli_oricalco(g)

func _dopo_movimento_eroe(g: int) -> void:
	var pos: String = G[g]["pos"]
	if ha_ben(g, "ira_eroe") and pos != "" and not G[g]["mano"].is_empty() and not altri_in(pos, g).is_empty():
		if await _sino(g, "ira_eroe", "Ira dell'eroe: scarti 1 carta combattimento per uccidere 2 opliti nemici in %s?" % Dati.nome(pos)):
			var v = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": 1, "max": 1, "t": "Quale carta scarti?"})
			var c: String = str(v[0]) if v is Array and not v.is_empty() else G[g]["mano"][0]
			scarta_c(g, c)
			await uccidi_in(pos, 2, g, "Ira dell'eroe")

# ------------------------------------------------------------------ imprese
func requisiti_ok(g: int, gr: Dictionary) -> bool:
	for k in gr:
		if k == "armi":
			continue
		var v := int(gr[k])
		match k:
			"L":
				if attr(g, "comando") < v: return false
			"F":
				if attr(g, "forza") < v: return false
			"V":
				if attr(g, "velocita") < v: return false
			"VF":
				if attr(g, "velocita") < v and attr(g, "forza") < v: return false
			"P", "sacrifica":
				if int(G[g]["sac"]) < v: return false
			"C":
				if citta_di(g) < v: return false
			"T":
				if templi_di(g) < v: return false
			"A":
				if G[g]["art"].size() < v: return false
			"scarta":
				if G[g]["mano"].size() < v: return false
			"infortuni":
				if 3 - infortuni(g) < v: return false
			"B":
				if G[g]["ben"].size() < v: return false
			"S":
				if attr(g, "comando") + attr(g, "forza") + attr(g, "velocita") < v: return false
			"G":
				if G[g]["glorie"].size() < v: return false
			"M":
				if G[g]["trofei"].size() < v: return false
	if gr.has("armi"):
		var mano: Array = G[g]["mano"].map(func(c): return Dati.COMBATTIMENTO[c]["arma"])
		for a in gr["armi"]:
			if not mano.has(a):
				return false
			mano.erase(a)
	return true

func testo_gradino(gr: Dictionary) -> String:
	var l := []
	if gr.has("armi"):
		l.append("mostra carte: " + ", ".join(gr["armi"].map(func(a): return Dati.NOMI_ARMI.get(a, a))))
	for k in gr:
		if k == "armi":
			continue
		var v := int(gr[k])
		match k:
			"L": l.append("Comando %d" % v)
			"F": l.append("Forza %d" % v)
			"V": l.append("Velocità %d" % v)
			"VF": l.append("Velocità o Forza %d" % v)
			"P": l.append("%d sacerdot%s" % [v, "e" if v == 1 else "i"])
			"C": l.append("%d città" % v)
			"T": l.append("%d templi" % v)
			"A": l.append("%d artefatt%s" % [v, "o" if v == 1 else "i"])
			"scarta": l.append("scarta %d cart%s" % [v, "a" if v == 1 else "e"])
			"sacrifica": l.append("sacrifica %d sacerdot%s" % [v, "e" if v == 1 else "i"])
			"infortuni": l.append("subisci %d infortun%s" % [v, "io" if v == 1 else "i"])
			"B": l.append("%d benedizion%s" % [v, "e" if v == 1 else "i"])
			"S": l.append("somma degli attributi %d" % v)
			"M": l.append("%d mostr%s ucciso" % [v, "o"] if v == 1 else "%d mostri uccisi" % v)
			"G": l.append("%d Segnal%s Gloria" % [v, "ino" if v == 1 else "ini"])
	return ", ".join(l)

## la regione di un'impresa (le carte di addestramento seguono Chirone)
func regione_impresa(q: String) -> String:
	if Dati.IMPRESE[q].get("addestramento", false) and MO.has("chirone"):
		Dati.IMPRESE[q]["regione"] = MO["chirone"]["reg"] if MO["chirone"]["reg"] != "" else Dati.IMPRESE[q]["regione"]
	return Dati.IMPRESE[q]["regione"]

func impresa_in(r: String) -> String:
	for q in slot_imprese:
		regione_impresa(q)
	for q in slot_imprese:
		if Dati.IMPRESE[q]["regione"] == r:
			return q
	return ""

func forse_inizia_impresa(g: int) -> void:
	var pos: String = G[g]["pos"]
	var q := impresa_in(pos)
	if q == "":
		return
	var gr: Array = Dati.IMPRESE[q]["gradini"]
	var opz := []
	for i in range(gr.size() - 1, -1, -1):
		if requisiti_ok(g, gr[i]):
			opz.append({"k": str(i), "n": "Gradino %d (%s)" % [i + 1, testo_gradino(gr[i])]})
	if opz.is_empty():
		nota("%s non ha i requisiti per l'impresa «%s»." % [eroe_nome(g), Dati.IMPRESE[q]["n"]])
		return
	opz.append({"k": "no", "n": "Non ora"})
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "impresa", "impresa": q, "img": q,
		"t": "%s è in %s: inizi l'impresa «%s»? Una volta iniziata non puoi abbandonarla." % [eroe_nome(g), Dati.nome(pos), Dati.IMPRESE[q]["n"]], "opz": opz})
	if v == "no" or not (str(v).is_valid_int()):
		return
	var i := int(v)
	await _paga_gradino(g, gr[i])
	G[g]["impresa"] = {"id": q, "gr": i}
	G[g]["pos"] = ""
	eroe_mosso.emit(g, pos, "")
	storia.append({"t": "eroe", "g": g, "da": pos, "a": ""})
	nota("%s inizia l'impresa «%s» dal gradino %d." % [eroe_nome(g), Dati.IMPRESE[q]["n"], i + 1], "impresa")
	cambiato.emit()
	if i >= 2:
		await completa_impresa(g)

func _paga_gradino(g: int, gr: Dictionary) -> void:
	if gr.has("sacrifica"):
		G[g]["sac"] -= int(gr["sacrifica"])
	if gr.has("scarta"):
		var k := int(gr["scarta"])
		var v = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": k, "max": k, "t": "Scegli %d carte da scartare per l'impresa." % k})
		var l: Array = v if v is Array and v.size() == k else G[g]["mano"].slice(0, k)
		for c in l:
			scarta_c(g, str(c))
	if gr.has("infortuni"):
		for i in int(gr["infortuni"]):
			await infortunio(g, "impresa")

func avanza_impresa(g: int) -> void:
	var im: Dictionary = G[g]["impresa"]
	if im.is_empty():
		return
	if not slot_imprese.has(im["id"]):
		# qualcun altro l'ha completata
		G[g]["impresa"] = {}
		G[g]["pos"] = Dati.IMPRESE[im["id"]]["regione"]
		return
	im["gr"] = int(im["gr"]) + 1
	nota("%s sale al gradino %d dell'impresa «%s»." % [eroe_nome(g), im["gr"] + 1, Dati.IMPRESE[im["id"]]["n"]], "impresa")
	cambiato.emit()
	if im["gr"] >= 2:
		await completa_impresa(g)

func completa_impresa(g: int) -> void:
	var q: String = G[g]["impresa"]["id"]
	regione_impresa(q)
	var reg: String = Dati.IMPRESE[q]["regione"]
	G[g]["impresa"] = {}
	G[g]["pos"] = reg
	T["eroe"] = true
	eroe_mosso.emit(g, "", reg)
	storia.append({"t": "eroe", "g": g, "da": "", "a": reg})
	slot_imprese.erase(q)
	annuncio.emit("Impresa compiuta!", "%s: %s" % [eroe_nome(g), Dati.IMPRESE[q]["n"]])
	nota("%s compie l'impresa «%s»!" % [eroe_nome(g), Dati.IMPRESE[q]["n"]], "impresa")
	if rw() and turno_di == g:
		T["stanco"] = true
	scena.emit("carta", {"img": q, "g": g, "t": Dati.IMPRESE[q]["n"]})
	colpo.emit(reg, "gloria")
	# chi era sulla stessa impresa torna sul tabellone
	for h in n():
		if h != g and G[h]["impresa"].get("id", "") == q:
			G[h]["impresa"] = {}
			G[h]["pos"] = reg
			nota("%s torna in %s: l'impresa è stata compiuta da altri." % [eroe_nome(h), Dati.nome(reg)])
	if Dati.IMPRESE[q].get("addestramento", false):
		# addestramento di Chirone: la carta diventa una carta combattimento in più; arriva il prossimo addestramento
		if not G[g].has("addestr"):
			G[g]["addestr"] = []
		G[g]["addestr"].append(q)
		G[g]["mano"].append(q)
		nota("%s completa l'addestramento e tiene la carta «%s»." % [eroe_nome(g), Dati.COMBATTIMENTO[q]["nome"]], "impresa")
		if not X.get("ch_mazzo", []).is_empty() and MO.has("chirone") and not MO["chirone"]["ucciso"]:
			slot_imprese.append(X["ch_mazzo"].pop_back())
		cambiato.emit()
		return
	await prendi_gloria(g, Dati.terra(reg))
	if Dati.IMPRESE[q].get("tieni", false):
		G[g]["tenute"].append(q)
	else:
		scarti_e.append(q)
	await premio_impresa(g, q)
	cambiato.emit()

func premio_impresa(g: int, q: String) -> void:
	if rw() and Dati.IMPRESE[q].get("tieni", false) and not ["atlante", "stalle"].has(q):
		nota("%s tiene la carta «%s»." % [chi(g), Dati.IMPRESE[q]["n"]], "carta")
		return
	match q:
		"persefone":
			var opz := []
			for m in MON:
				for liv in range(2, 6):
					opz.append({"k": "%s:%d" % [m, liv], "n": "%s, livello %d: %s" % [Dati.MONUMENTI[m]["n"], liv, Dati.pulito(Dati.MONUMENTI[m]["poteri"][liv - 1])]})
			var v = str(await chiedi(g, {"tipo": "scelta", "cosa": "persefone", "t": "Salvare Persefone: quale livello di monumento usi?", "opz": opz}))
			var p := v.split(":")
			if p.size() == 2 and MON.has(p[0]):
				await potere_monumento(g, p[0], int(p[1]))
		"andromeda":
			var regs := []
			for r in R:
				if ctrl(r) == -1 and popolazione(r, g) <= 3 and r != "troia":
					regs.append(r)
			if not regs.is_empty():
				var v = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "Andromeda: quale regione neutrale prendi (e ci recluti 2 opliti)?"})
				if not regs.has(v):
					v = regs[0]
				R[v]["ctrl"] = g
				colpo.emit(v, "controllo")
				nota("%s prende il controllo di %s." % [chi(g), Dati.nome(v)], "controllo")
				await recluta(g, v, 2, false)
		"tindaro":
			for h in n():
				if h != g and op("laconia", h) > 0:
					await ritirata(h, "laconia", [])
			R["laconia"]["ctrl"] = g
			colpo.emit("laconia", "controllo")
			nota("%s prende il controllo della Laconia." % chi(g), "controllo")
		"amazzoni":
			alza(g, "forza")
			await pesca_c(g, 2)
		"vello":
			await _recluta_in_una(g, 3, "Spedizione per il Vello d'Oro")
		"calidonia":
			for r in regioni_di(g):
				if citta(r) > 0:
					await recluta(g, r, 2, false)
		"gerione":
			var opz := []
			for a in Dati.ATTR:
				if base(g, a) < 3:
					opz.append({"k": a, "n": "%s a 3 (ora %d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			if not opz.is_empty():
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "attributo", "t": "Quale attributo porti a 3?", "opz": opz})
				if Dati.ATTR.has(v):
					G[g]["attr"][v] = maxi(3, base(g, v))
		"toro":
			var opz := []
			for t in Dati.ORDINE_TERRE:
				if glorie[t] == -1:
					opz.append({"k": t, "n": "Gloria " + Dati.TERRE[t]["n"]})
			if not opz.is_empty():
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "gloria", "t": "Quale Segnalino Gloria prendi?", "opz": opz})
				if glorie.has(v) and glorie[v] == -1:
					await prendi_gloria(g, v)
		"prometeo":
			dai_sacerdote(g)
			await _recluta_in_una(g, 2, "Liberare Prometeo")
		"stinfalo":
			await scegli_artefatto(g, 3)

func _recluta_in_una(g: int, k: int, perche: String) -> void:
	var regs := regioni_di(g).filter(func(r): return not sfinge_in(r))
	if regs.is_empty() or riserva(g) <= 0:
		return
	var v = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "%s: in quale tua regione recluti %d opliti?" % [perche, k]})
	if not regs.has(v):
		v = regs[0]
	await recluta(g, v, k)

# ------------------------------------------------------------------ preghiera e monumenti
func preghiera(g: int) -> void:
	var mons := _monumenti_preghiera(g)
	if mons.is_empty() or int(G[g]["sac"]) <= 0:
		return
	var opz := []
	for m in mons:
		var liv := int(MON[m]["liv"])
		var a: String = Dati.MONUMENTI[m]["attr"]
		if Dati.MONUMENTI[m].get("attivo", false):
			opz.append({"k": m, "n": "%s (attivo, in Messenia)" % Dati.MONUMENTI[m]["n"], "d": Dati.MONUMENTI[m]["poteri"][4]})
			continue
		opz.append({"k": m, "n": "%s (livello %d)" % [Dati.MONUMENTI[m]["n"], liv],
			"d": "+1 %s%s" % [Dati.NOMI_ATTR[a], (". " + Dati.MONUMENTI[m]["poteri"][liv - 1]) if liv > 1 else ""]})
	opz.append({"k": "no", "n": "Annulla"})
	var m = await chiedi(g, {"tipo": "scelta", "cosa": "preghiera", "t": "A quale monumento mandi il sacerdote?", "opz": opz})
	if not mons.has(m):
		T["preghiera"] = false
		return
	G[g]["sac"] -= 1
	MON[m]["sac"].append(g)
	if Dati.MONUMENTI[m].get("attivo", false):
		nota("%s manda un sacerdote al monumento di %s (modalità attiva)." % [chi(g), Dati.MONUMENTI[m]["n"]], "preghiera")
		colpo.emit(Dati.MONUMENTI[m]["regione"], "tempio")
		cambiato.emit()
		await potere_attivo(g, m)
		return
	var a: String = Dati.MONUMENTI[m]["attr"]
	alza(g, a)
	nota("%s manda un sacerdote al monumento di %s: %s sale a %d." % [chi(g), Dati.MONUMENTI[m]["n"], Dati.NOMI_ATTR[a], base(g, a)], "preghiera")
	colpo.emit(Dati.MONUMENTI[m]["regione"], "tempio")
	cambiato.emit()
	await potere_monumento(g, m, int(MON[m]["liv"]))

func potere_monumento(g: int, m: String, liv: int) -> void:
	if liv < 2:
		return
	var val := int(Dati.MONUMENTI[m]["valori"][liv - 1])
	match m:
		"zeus":
			await pesca_c(g, val)
		"atena":
			var resto := val
			while resto > 0 and riserva(g) > 0:
				var regs := regioni_di(g).filter(func(r): return not sfinge_in(r))
				if regs.is_empty():
					break
				var v = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "Potere di Atena: dove recluti (ne restano %d)?" % resto})
				if not regs.has(v):
					v = regs[0]
				var q := 1
				if resto > 1:
					q = clampi(int(await chiedi(g, {"tipo": "numero", "cosa": "recluta", "min": 1, "max": resto, "t": "Quanti opliti in %s?" % Dati.nome(v)})), 1, resto)
				await recluta(g, v, q)
				resto -= q
		"ermes":
			await muovi_esercito(g, val, "Potere di Ermes")
		"poseidone":
			var regs := regioni_di(g).filter(func(r): return Dati.PORTI.has(r) and not sfinge_in(r))
			if Dati.PORTI.is_empty():
				regs = regioni_di(g).filter(func(r): return not sfinge_in(r))
			if not regs.is_empty() and riserva(g) > 0:
				var v = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "Potere di Poseidone: in quale tua regione con un porto recluti %d opliti?" % val})
				if not regs.has(v):
					v = regs[0]
				await recluta(g, v, val)
		"apollo":
			for i in val:
				var opz := []
				if infortuni(g) > 0:
					opz.append({"k": "cura", "n": "Guarisci 1 infortunio"})
				var bers := []
				for r in R:
					for h in altri_in(r, g):
						if not bers.has(r):
							bers.append(r)
				if not bers.is_empty():
					opz.append({"k": "uccidi", "n": "Uccidi 1 oplita nemico"})
				if opz.is_empty():
					break
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "apollo", "t": "Potere di Apollo (%d di %d): guarisci o uccidi?" % [i + 1, val], "opz": opz})
				if v == "cura" and infortuni(g) > 0:
					await cura(g)
				elif not bers.is_empty():
					var r = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": bers, "t": "Apollo: in quale regione uccidi 1 oplita nemico?"})
					if not bers.has(r):
						r = bers[0]
					await uccidi(r, altri_in(r, g)[0], 1, "Apollo")
		"ade":
			var mm := mostri_in_gioco()
			if mm.is_empty():
				return
			var opz := []
			for x in mm:
				opz.append({"k": x, "n": "%s (in %s)" % [Dati.MOSTRI[x]["n"], Dati.nome(MO[x]["reg"])]})
			var mo = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Potere di Ade: quale mostro comandi?", "opz": opz})
			if not mm.has(mo):
				mo = mm[0]
			var muove := true
			var attacca := liv >= 4
			if liv == 3:
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_azione", "t": "Ade: %s si muove o attacca la regione?" % Dati.MOSTRI[mo]["n"],
					"opz": [{"k": "muovi", "n": "Si muove"}, {"k": "attacco", "n": "Attacco alla regione"}]})
				muove = v != "attacco"
				attacca = v == "attacco"
			if muove:
				await muovi_mostro(g, mo, 1)
			if attacca and MO[mo]["reg"] != "" and MO[mo]["reg"] != "troia":
				await attacco_regione(g, mo)

## sposta tutti (o parte) gli opliti di una regione fino a «passi» regioni, passando solo da regioni neutrali o proprie
func muovi_esercito(g: int, passi: int, perche: String, ovunque := false) -> void:
	var fonti := []
	for r in R:
		if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
			fonti.append(r)
	if fonti.is_empty():
		return
	var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "annulla": true, "t": "%s: quale esercito muovi?" % perche})
	if not fonti.has(da):
		return
	var dest := []
	if ovunque:
		dest = Dati.REGIONI.keys().filter(func(r): return r != da and puo_entrare(g, r))
	else:
		dest = _raggiungibili(g, da, passi)
	if dest.is_empty():
		return
	var a = await chiedi(g, {"tipo": "regione", "cosa": "esercito_a", "regioni": dest, "da": da, "t": "%s: dove va l'esercito da %s?" % [perche, Dati.nome(da)]})
	if not dest.has(a):
		return
	var mx := op(da, g) - fort(da, g)
	var q := mx
	if mx > 1:
		q = clampi(int(await chiedi(g, {"tipo": "numero", "cosa": "esercito_n", "min": 1, "max": mx, "t": "Quanti opliti muovi da %s?" % Dati.nome(da)})), 1, mx)
	metti_opliti(da, g, -q)
	metti_opliti(a, g, q)
	opliti_mossi.emit(g, da, a, q)
	storia.append({"t": "op", "g": g, "da": da, "a": a, "n": q})
	nota("%s: %d oplit%s da %s a %s." % [perche, q, "a" if q == 1 else "i", Dati.nome(da), Dati.nome(a)], "muovi")
	await _chimera_entra(a, g)
	cambiato.emit()
	await pausa(0.4)
	if altri_in(a, g).is_empty():
		aggiorna_controllo(a, g)
	else:
		await battaglie(g, [[a, da]])

## regioni raggiungibili muovendosi di più regioni: si attraversano solo regioni neutrali o proprie, senza opliti nemici
func _raggiungibili(g: int, da: String, passi: int) -> Array:
	var vis := {da: 0}
	var coda := [da]
	var fine_ok := []
	while not coda.is_empty():
		var x: String = coda.pop_front()
		if vis[x] >= passi:
			continue
		for v in Dati.vicini(x):
			if vis.has(v) or not puo_entrare(g, v):
				continue
			vis[v] = vis[x] + 1
			fine_ok.append(v)
			if (ctrl(v) == -1 or ctrl(v) == g) and altri_in(v, g).is_empty():
				coda.append(v)
	return fine_ok

# ------------------------------------------------------------------ azioni speciali
func azione_speciale(g: int, a: String) -> void:
	var lotta := false
	if a == "caccia_lotta":
		a = "caccia"
		lotta = true
	if perche_no(g, a, lotta) != "":
		return
	# Re dei Re: chi ha attivato il monumento consuma un gettone a ogni azione speciale
	var conta_attivazione: bool = not attivazione.is_empty() and int(attivazione["chi"]) == g and a != "monumento"
	if lotta:
		G[g]["lotta"] = true
		await infortunio(g, "Lotta estenuante")
	elif a != "monumento":
		if rw():
			G[g]["usate"].erase("monumento")
		G[g]["usate"][a] = true
	T["fatte"] += 1
	nota("%s sceglie l'azione speciale «%s»." % [chi(g), Dati.AZIONI[a]["n"]], "speciale")
	annuncio.emit(Dati.AZIONI[a]["n"], chi(g))
	cambiato.emit()
	await pausa(0.6)
	match a:
		"preparazione":
			await preparazione(g)
		"caccia":
			if rw():
				await _caccia_o_attiva(g)
			else:
				await caccia(g)
		"usurpazione":
			await usurpazione(g)
		"tempio":
			await costruisci_tempio(g)
		"reclutamento":
			await reclutamento(g)
		"marcia":
			await marcia(g)
		"monumento":
			await costruisci_monumento(g)
	if conta_attivazione and not fine and not attivazione.is_empty():
		attivazione["gettoni"] = int(attivazione["gettoni"]) - 1
		nota("Attivazione del monumento: restano %d gettoni." % attivazione["gettoni"], "titolo")
		if int(attivazione["gettoni"]) <= 0:
			var r: String = Dati.MONUMENTI[attivazione["mon"]]["regione"]
			var w := ctrl(r)
			if w < 0:
				w = int(attivazione["chi"])
			vinci(w, "re")
	cambiato.emit()

func preparazione(g: int) -> void:
	var scelte := 2
	while scelte > 0:
		var opz := []
		if infortuni(g) > 0:
			opz.append({"k": "cura", "n": "Guarisci 1 infortunio"})
		opz.append({"k": "carta", "n": "Pesca 1 carta combattimento"})
		var pos: String = G[g]["pos"]
		if pos != "" and altri_in(pos, g).is_empty() and riserva(g) > 0 and not sfinge_in(pos):
			opz.append({"k": "oplita", "n": "Recluta 1 oplita in %s" % Dati.nome(pos)})
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "preparazione", "t": "Preparazione: scelta %d di 2." % (3 - scelte), "opz": opz})
		match v:
			"cura":
				await cura(g)
			"oplita":
				await recluta(g, pos, 1)
			_:
				await pesca_c(g, 1, false)
		scelte -= 1
	if ha_ben(g, "addestramento"):
		await pesca_c(g, 1, false)
	if ha_ben(g, "vigore") and infortuni(g) > 0:
		await cura(g)
	if ha_ben(g, "controllo_mostri") and not mostri_in_gioco().is_empty():
		var mm := mostri_in_gioco()
		var opz := [{"k": "no", "n": "Nessuno"}]
		for x in mm:
			opz.append({"k": x, "n": Dati.MOSTRI[x]["n"]})
		var mo = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Controllo dei mostri: quale mostro muovi e/o fai attaccare?", "opz": opz})
		if mm.has(mo):
			await muovi_mostro(g, mo, 1)
			if MO[mo]["reg"] != "troia" and await _sino(g, "attacco_mostro_si", "%s fa anche l'attacco alla regione?" % Dati.MOSTRI[mo]["n"]):
				await attacco_regione(g, mo)
	await controlla_limite(g)
	if G[g]["eroe"] == "perseo" and G[g]["pos"] != "":
		var da: String = G[g]["pos"]
		var v = await chiedi(g, {"tipo": "regione", "cosa": "perseo", "regioni": Dati.REGIONI.keys(), "annulla": true,
			"t": "Perseo: dove vola? (in qualsiasi regione; non può iniziare un'impresa così)"})
		if Dati.REGIONI.has(v) and v != da:
			G[g]["pos"] = v
			eroe_mosso.emit(g, da, v)
			storia.append({"t": "eroe", "g": g, "da": da, "a": v})
			nota("Perseo vola da %s a %s." % [Dati.nome(da), Dati.nome(v)], "eroe")

func cura(g: int) -> void:
	var feriti := Dati.ATTR.filter(func(a): return G[g]["inf"][a])
	if feriti.is_empty():
		return
	var a: String = feriti[0]
	if feriti.size() > 1:
		var opz := []
		for x in feriti:
			opz.append({"k": x, "n": "Guarisci %s (torna a %d)" % [Dati.NOMI_ATTR[x], base(g, x)]})
		a = str(await chiedi(g, {"tipo": "scelta", "cosa": "cura", "t": "Quale infortunio guarisci?", "opz": opz}))
		if not feriti.has(a):
			a = feriti[0]
	G[g]["inf"][a] = false
	nota("%s guarisce: %s torna a %d." % [eroe_nome(g), Dati.NOMI_ATTR[a], base(g, a)], "eroe")
	cambiato.emit()

## infligge un infortunio all'eroe (sceglie lui l'attributo); false se ne aveva già 3
func infortunio(g: int, perche := "") -> bool:
	var sani := Dati.ATTR.filter(func(a): return not G[g]["inf"][a])
	if sani.is_empty():
		return false
	if int(G[g].get("mele", 0)) > 0 and await _sino(g, "mela_infortunio", "Usi una mela d'oro per evitare l'infortunio%s?" % ((" (" + perche + ")") if perche != "" else "")):
		G[g]["mele"] -= 1
		nota("%s usa una mela d'oro ed evita l'infortunio." % chi(g), "art")
		return true
	if ha_art_carico(g, "elmo_ade") and await _sino(g, "elmo_ade", "Usi l'Elmo di Ade per evitare l'infortunio%s?" % ((" (" + perche + ")") if perche != "" else "")):
		usa_art(g, "elmo_ade")
		nota("L'Elmo di Ade protegge %s dall'infortunio." % eroe_nome(g), "art")
		return true
	var a: String = sani[0]
	if sani.size() > 1:
		var opz := []
		for x in sani:
			opz.append({"k": x, "n": "%s (da %d a 1)" % [Dati.NOMI_ATTR[x], base(g, x)]})
		a = str(await chiedi(g, {"tipo": "scelta", "cosa": "infortunio", "t": "%s subisce un infortunio%s: quale attributo scende a 1 finché non guarisce?" % [eroe_nome(g), (" (" + perche + ")") if perche != "" else ""], "opz": opz}))
		if not sani.has(a):
			a = sani[0]
	G[g]["inf"][a] = true
	nota("%s subisce un infortunio a %s%s." % [eroe_nome(g), Dati.NOMI_ATTR[a], (" (" + perche + ")") if perche != "" else ""], "ferita")
	cambiato.emit()
	return true

## Reworked: con Forza maggiore della Popolazione si prende una regione neutrale senza altri eroi
func _conquista_spada(g: int) -> String:
	var r: String = G[g]["pos"]
	if not ha_ben(g, "conquista_spada") or r == "" or ctrl(r) != -1:
		return ""
	for c in G[g]["mano"]:
		if int(Dati.COMBATTIMENTO[c]["forza"]) >= popolazione(r, g):
			return c
	return ""

func _usurpa_forza(g: int) -> bool:
	var r: String = G[g]["pos"]
	if r == "" or ctrl(r) != -1 or r == "troia":
		return false
	if eroi_in(r).size() > 1:
		return false
	return attr(g, "forza") > popolazione(r, g)

func _caccia_o_attiva(g: int) -> void:
	var puo_cacciare: bool = G[g]["pos"] != "" and not T.get("stanco", false) and not _mostri_cacciabili(g).is_empty()
	var mm := mostri_in_gioco()
	var v := "caccia"
	if not mm.is_empty():
		var opz := []
		if puo_cacciare:
			opz.append({"k": "caccia", "n": "Caccia un mostro nella tua regione"})
		for m in mm:
			opz.append({"k": m, "n": "Attiva %s (in %s)" % [Dati.MOSTRI[m]["n"], Dati.nome(MO[m]["reg"])]})
		v = str(await chiedi(g, {"tipo": "scelta", "cosa": "caccia_attiva", "t": "Caccia: cacci un mostro oppure ne attivi uno sulla mappa?", "opz": opz}))
	if v == "caccia" and puo_cacciare:
		await caccia(g)
	elif mm.has(v):
		nota("%s attiva %s." % [chi(g), Dati.MOSTRI[v]["n"]], "mostro")
		await attiva_mostro(g, v)
	elif puo_cacciare:
		await caccia(g)

func _musa_usurpa(g: int) -> Array:
	if G[g].get("musa", {}).is_empty():
		return []
	var l := []
	for r in R:
		if Dati.REGIONI[r].has("terra") and glorie.get(Dati.terra(r), -1) == -1 and ctrl(r) != g:
			l.append(r)
	return l

func usurpazione(g: int) -> void:
	var mus := _musa_usurpa(g)
	if not mus.is_empty():
		var normale: bool = G[g]["pos"] != "" and (G[g]["glorie"].has(Dati.terra(G[g]["pos"])) or (rw() and _usurpa_forza(g)))
		var v := "musa"
		if normale:
			v = str(await chiedi(g, {"tipo": "scelta", "cosa": "usurpa_musa", "t": "Usurpazione: con l'eroe o con la Musa?",
				"opz": [{"k": "eroe", "n": "Con l'eroe, dove si trova"}, {"k": "musa", "n": "Con la Musa (poi la Musa lascia il gioco)"}]}))
		if v == "musa":
			var r = await chiedi(g, {"tipo": "regione", "cosa": "usurpa", "regioni": mus, "t": "La Musa usurpa una regione di una Terra senza Gloria assegnata: quale?"})
			if not mus.has(r):
				r = mus[0]
			for h in altri_in(r, g):
				await ritirata(h, r, [])
			prendi_controllo(r, g)
			X["muse_mazzo"].append(G[g]["musa"]["id"])
			G[g]["musa"] = {}
			nota("La Musa di %s usurpa %s e lascia il gioco." % [chi(g), Dati.nome(r)], "ctrl")
			return
	var r: String = G[g]["pos"]
	if rw() and not G[g]["glorie"].has(Dati.terra(r)) and _usurpa_forza(g):
		prendi_controllo(r, g)
		nota("%s prende %s con la sua Forza (%d contro popolazione %d)." % [eroe_nome(g), Dati.nome(r), attr(g, "forza"), popolazione(r, g)], "ctrl")
		colpo.emit(r, "controllo")
		await _dopo_usurpazione(g, r)
		return
	if rw() and not G[g]["glorie"].has(Dati.terra(r)) and _conquista_spada(g) != "":
		var c := _conquista_spada(g)
		scarta_c(g, c)
		prendi_controllo(r, g)
		nota("Conquista con la spada: %s scarta «%s» e prende %s." % [chi(g), Dati.COMBATTIMENTO[c]["nome"], Dati.nome(r)], "ben")
		await _dopo_usurpazione(g, r)
		return
	var nemici := altri_in(r, g)
	for h in nemici:
		nota("%s deve ritirarsi da %s senza perdite." % [chi(h), Dati.nome(r)], "muovi")
		await ritirata(h, r, [])
	if ctrl(r) != g:
		prendi_controllo(r, g)
	var k := 3 if ha_ben(g, "gloria_zeus") else 1
	if k > 1:
		k = clampi(int(await chiedi(g, {"tipo": "numero", "cosa": "recluta", "min": 0, "max": mini(3, riserva(g)), "t": "Gloria di Zeus: quanti opliti recluti in %s (fino a 3)?" % Dati.nome(r)})), 0, 3)
	if k > 0:
		await recluta(g, r, k)
	colpo.emit(r, "gloria")
	await _dopo_usurpazione(g, r)

func _dopo_usurpazione(g: int, r: String) -> void:
	if ha_ben(g, "convertiti") and R[r]["tempio"] and dai_sacerdote(g) > 0:
		nota("Convertiti: %s prende 1 sacerdote." % chi(g), "ben")
	if ha_ben(g, "ecatombe"):
		for h in altri_in(r, g):
			await uccidi(r, h, op(r, h), "Ecatombe")

func costruisci_tempio(g: int) -> void:
	var regs := _santuari_liberi(g)
	if regs.is_empty():
		return
	var r = regs[0]
	if regs.size() > 1:
		r = await chiedi(g, {"tipo": "regione", "cosa": "tempio", "regioni": regs, "t": "In quale regione costruisci il tempio?"})
		if not regs.has(r):
			r = regs[0]
	R[r]["tempio"] = true
	storia.append({"t": "tempio", "r": r})
	var delfi: bool = str(santuario(r)) == "delfi"
	var fabbrica: bool = str(santuario(r)) == "fabbrica"
	if not delfi and not fabbrica:
		templi_fatti += 1
	G[g]["templi_fatti"] = int(G[g].get("templi_fatti", 0)) + 1
	nota("%s costruisce %s in %s." % [chi(g), "l'Oracolo di Delfi" if delfi else ("la Fabbrica" if fabbrica else "il tempio n. %d" % templi_fatti), Dati.nome(r)], "tempio")
	if fabbrica and MO.has("talos") and MO["talos"]["reg"] == "" and not MO["talos"]["ucciso"]:
		MO["talos"]["reg"] = r
		mostro_mosso.emit("talos", "", r)
		annuncio.emit("Talos si risveglia!", "Lo comanda chi controlla il Cerchio Interno")
		nota("Talos si risveglia nella Fabbrica: lo comanda chi controlla il Cerchio Interno.", "mostro")
	colpo.emit(r, "tempio")
	scena.emit("tempio", {"r": r, "g": g})
	dai_sacerdote(g)
	cambiato.emit()
	await pausa(0.6)
	if delfi:
		await oracolo(g)
	elif fabbrica:
		pass
	elif carta_tempio["scelte"].has(float(templi_fatti)) or carta_tempio["scelte"].has(templi_fatti):
		if not rw() or scelte_ben < int(Dati.E["MAX_SCELTE_BENEDIZIONI"]):
			await scelta_benedizioni(g)
	if ha_ben(g, "pergamene_spade"):
		await pesca_c(g, 1)
	if ha_ben(g, "tempio_morte"):
		var bers := []
		for x in R:
			if not altri_in(x, g).is_empty():
				bers.append(x)
		if not bers.is_empty():
			var v = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": bers, "t": "Tempio della morte: in quale regione uccidi 1 oplita di un altro giocatore?"})
			if not bers.has(v):
				v = bers[0]
			await uccidi(v, altri_in(v, g)[0], 1, "Tempio della morte")
	if ha_ben(g, "tempio_ermes"):
		T["speciali"] += 1
		nota("Tempio di Ermes: %s fa subito un'altra azione speciale." % chi(g), "ben")

func oracolo(g: int) -> void:
	if rw():
		await _oracolo_rw(g)
		return
	nota("Oracolo di Delfi: %s" % Dati.pulito(carta_tempio["testo"]), "tempio")
	match carta_tempio["oracolo"]:
		"artefatti":
			await scegli_artefatto(g, 3)
		"azione":
			T["speciali"] += 1
		"sacerdote":
			dai_sacerdote(g)
			await scelta_benedizioni(g)
		"attributi":
			var opz := []
			for a in Dati.ATTR:
				opz.append({"k": a, "n": "%s (%d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "attributo_no", "t": "Oracolo: quale attributo NON aumenti? (gli altri due salgono di 1)", "opz": opz})
			for a in Dati.ATTR:
				if a != v:
					alza(g, a)
		"carte":
			await pesca_c(g, maxi(0, limite_mano(g) - G[g]["mano"].size()), false)

func scelta_benedizioni(g: int) -> void:
	if rw():
		await _scelta_benedizioni_rw(g)
		return
	var carte := []
	for i in n() + 1:
		if mazzo_ben.is_empty():
			break
		carte.append(mazzo_ben.pop_back())
	if carte.is_empty():
		return
	annuncio.emit("Scelta di Benedizioni", "Inizia %s" % chi(g))
	nota("Scelta di Benedizioni: %s pesca %d carte." % [chi(g), carte.size()], "ben")
	var h := g
	for i in n():
		if carte.size() <= 1 and i > 0:
			pass
		if carte.is_empty():
			break
		var opz := []
		for b in carte:
			opz.append({"k": b, "n": Dati.BENEDIZIONI[b]["n"], "img": b, "d": Dati.pulito(Dati.BENEDIZIONI[b]["testo"]), "dio": Dati.BENEDIZIONI[b]["dio"]})
		var v = await chiedi(h, {"tipo": "scelta", "cosa": "benedizione", "carte": true, "t": "%s, scegli una benedizione (le altre passano a destra)." % nome(h), "opz": opz})
		if not carte.has(v):
			v = carte[0]
		carte.erase(v)
		await prendi_benedizione(h, v)
		h = (h - 1 + n()) % n()
	nota("La benedizione rimasta viene scartata.")

func prendi_benedizione(g: int, b: String) -> void:
	G[g]["ben"].append(b)
	nota("%s riceve la benedizione «%s»." % [chi(g), Dati.BENEDIZIONI[b]["n"]], "ben")
	scena.emit("carta", {"img": b, "g": g, "t": Dati.BENEDIZIONI[b]["n"]})
	match b:
		"forza_divina":
			alza(g, "forza")
		"armeria":
			await pesca_c(g, 2)
		"tempio_ermes":
			dai_sacerdote(g)
		"schivata":
			alza(g, "velocita")
		"vigore":
			if not G[g]["usate"].is_empty():
				var opz := []
				for a in G[g]["usate"]:
					opz.append({"k": a, "n": Dati.AZIONI[a]["n"] if Dati.AZIONI.has(a) else a})
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "vigore", "t": "Vigore: quale segnalino azione usata togli?", "opz": opz})
				G[g]["usate"].erase(v)
		"logoramento":
			await pesca_c(g, 1)
		"invisibilita":
			dai_sacerdote(g)
		"sostegno_b":
			for r in R:
				if ctrl(r) == -1 and op(r, g) > 0:
					aggiorna_controllo(r, g)
	cambiato.emit()

func reclutamento(g: int) -> void:
	if ha_ben(g, "veterani"):
		await pesca_c(g, 1)
	await _reclutamento_base(g)
	if sparta("sp_addestramento") and spartano(g) and op("laconia", g) > 0:
		if await _sino(g, "sp_addestramento", "Addestramento duro: uccidi 1 tuo oplita in Laconia per pescare 2 carte combattimento?"):
			await uccidi("laconia", g, 1, "Addestramento duro")
			await pesca_c(g, 2)

func _reclutamento_base(g: int) -> void:
	var regs := []
	for r in regioni_di(g):
		if citta(r) > 0 and not sfinge_in(r):
			regs.append(r)
	# se la riserva non basta, si sceglie l'ordine
	while not regs.is_empty() and riserva(g) > 0:
		var r = regs[0]
		var serve := 0
		for x in regs:
			serve += 2 * citta(x)
		if serve > riserva(g) and regs.size() > 1:
			r = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs.duplicate(), "t": "Hai solo %d opliti nella riserva: dove recluti prima?" % riserva(g)})
			if not regs.has(r):
				r = regs[0]
		regs.erase(r)
		await recluta(g, r, 2 * citta(r))
		await pausa(0.25)
	if ha_ben(g, "mobilitazione") and riserva(g) > 0:
		await _recluta_in_una(g, 2, "Mobilitazione")

func marcia(g: int) -> void:
	if ha_ben(g, "marcia_assassina"):
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "marcia_assassina", "t": "Marcia assassina: uccidi 2 opliti dell'esercito e lo porti in qualsiasi regione?",
			"opz": [{"k": "si", "n": "Sì, ovunque"}, {"k": "no", "n": "Marcia normale"}]})
		if v == "si":
			var fonti := []
			for r in R:
				if op(r, g) - fort(r, g) > 2 and not mostri_in(r).has("medusa"):
					fonti.append(r)
			if not fonti.is_empty():
				var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "t": "Quale esercito (almeno 3 opliti)?"})
				if fonti.has(da):
					await uccidi(da, g, 2, "Marcia assassina")
					await _marcia_da(g, da, Dati.REGIONI.keys().filter(func(r): return r != da and puo_entrare(g, r)))
					return
	if sparta("sp_marcia") and spartano(g):
		if await _sino(g, "sp_marcia", "Marcia sfiancante: fai prima un Movimento degli Opliti in più?"):
			await movimento_opliti(g)
	var passi := 2 if ha_ben(g, "marcia_forzata") else 1
	var fonti := []
	for r in R:
		if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
			fonti.append(r)
	if fonti.is_empty():
		return
	var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "t": "Marcia: quale esercito muovi?"})
	if not fonti.has(da):
		da = fonti[0]
	var dest := []
	if passi == 1:
		dest = Dati.vicini(da).filter(func(v): return puo_entrare(g, v))
	else:
		dest = _raggiungibili(g, da, passi)
	# porti: dalla regione con un porto si può marciare verso qualsiasi altro porto
	if Dati.PORTI.has(da):
		for p in Dati.PORTI:
			if p != da and not dest.has(p) and puo_entrare(g, p):
				dest.append(p)
	await _marcia_da(g, da, dest)

func _marcia_da(g: int, da: String, dest: Array) -> void:
	if dest.is_empty():
		return
	var a = await chiedi(g, {"tipo": "regione", "cosa": "esercito_a", "regioni": dest, "da": da, "t": "Marcia: dove va l'esercito da %s?" % Dati.nome(da)})
	if not dest.has(a):
		a = dest[0]
	var mx := op(da, g) - fort(da, g)
	var q := mx
	if mx > 1:
		q = clampi(int(await chiedi(g, {"tipo": "numero", "cosa": "esercito_n", "min": 1, "max": mx, "t": "Quanti opliti marciano da %s a %s?" % [Dati.nome(da), Dati.nome(a)]})), 1, mx)
	metti_opliti(da, g, -q)
	metti_opliti(a, g, q)
	opliti_mossi.emit(g, da, a, q)
	storia.append({"t": "op", "g": g, "da": da, "a": a, "n": q})
	nota("Marcia: %d oplit%s di %s da %s a %s." % [q, "a" if q == 1 else "i", chi(g), Dati.nome(da), Dati.nome(a)], "muovi")
	await _chimera_entra(a, g)
	cambiato.emit()
	await pausa(0.5)
	if altri_in(a, g).is_empty():
		aggiorna_controllo(a, g)
	else:
		await battaglie(g, [[a, da]])
	if ha_ben(g, "retroguardia") and riserva(g) > 0 and not fine:
		await recluta(g, da, 2)

func costruisci_monumento(g: int) -> void:
	if rw():
		await _costruisci_monumento_rw(g)
		return
	# due giocatori: prima si può rifare un'azione speciale già usata
	if n() == 2 and not G[g]["usate"].is_empty():
		var opz := [{"k": "no", "n": "No, costruisco e basta"}]
		for a in G[g]["usate"]:
			if perche_no(g, a, true) == "":
				opz.append({"k": a, "n": Dati.AZIONI[a]["n"]})
		if opz.size() > 1:
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "due_giocatori", "t": "Regola a due giocatori: prima di costruire puoi rifare un'azione speciale già usata.", "opz": opz})
			if v != "no" and G[g]["usate"].has(v):
				nota("%s rifà «%s» prima di costruire il monumento." % [chi(g), Dati.AZIONI[v]["n"]], "speciale")
				match v:
					"preparazione": await preparazione(g)
					"caccia": await caccia(g)
					"usurpazione": await usurpazione(g)
					"tempio": await costruisci_tempio(g)
					"reclutamento": await reclutamento(g)
					"marcia": await marcia(g)
				if controlla_vittoria():
					return
	var mons := []
	for m in MON:
		if int(MON[m]["liv"]) < 5:
			mons.append(m)
	if not mons.is_empty():
		var opz := []
		for m in mons:
			var liv := int(MON[m]["liv"])
			opz.append({"k": m, "n": "%s: dal livello %d al %d" % [Dati.MONUMENTI[m]["n"], liv, liv + 1], "d": Dati.MONUMENTI[m]["poteri"][liv]})
		var m = await chiedi(g, {"tipo": "scelta", "cosa": "monumento", "t": "Quale monumento costruisci?", "opz": opz})
		if not mons.has(m):
			m = mons[0]
		MON[m]["liv"] = int(MON[m]["liv"]) + 1
		storia.append({"t": "mon", "m": m})
		nota("%s alza il monumento di %s al livello %d." % [chi(g), Dati.MONUMENTI[m]["n"], MON[m]["liv"]], "titolo")
		colpo.emit(Dati.MONUMENTI[m]["regione"], "tempio")
		scena.emit("monumento", {"m": m, "liv": MON[m]["liv"]})
		if int(MON[m]["liv"]) == 5 and attivazione.is_empty() and n() > 2:
			attivazione = {"mon": m, "chi": g, "gettoni": 3}
			annuncio.emit("Re dei Re!", "Il monumento di %s è completo" % Dati.MONUMENTI[m]["n"])
			nota("Il monumento di %s è completo! Dopo altre 3 azioni speciali di %s, chi controlla %s vince (Re dei Re)." % [Dati.MONUMENTI[m]["n"], chi(g), Dati.nome(Dati.MONUMENTI[m]["regione"])], "titolo")
	# tutti i sacerdoti tornano nella scorta, si riprendono le azioni, gli artefatti si ricaricano
	for mm in MON:
		MON[mm]["sac"] = []
	var t := templi_di(g)
	var presi := dai_sacerdote(g, t)
	if presi > 0:
		nota("%s prende %d sacerdot%s dai suoi templi." % [chi(g), presi, "e" if presi == 1 else "i"], "preghiera")
	for h in n():
		G[h]["usate"] = {}
		G[h]["lotta"] = false
		for a in G[h]["art"]:
			a["carico"] = true
	cambiato.emit()
	for h in n():
		if ha_ben(h, "forza_divina") and infortuni(h) > 0:
			if await _sino(h, "forza_divina", "Forza divina: guarisci 1 infortunio del tuo eroe?"):
				await cura(h)
	giro += 1
	await pausa(0.8)
	await fase_mostri(g)
	if controlla_vittoria():
		return
	await fase_eventi(g)

# ------------------------------------------------------------------ mostri
const FACCE := ["muovi", "muovi", "azione", "niente", "azione", "scelta"]

func fase_mostri(g: int) -> void:
	var lista := mostri_in_gioco()
	if lista.is_empty():
		return
	annuncio.emit("Fase dei Mostri", "Tira %s" % chi(g))
	nota("Fase dei Mostri.", "titolo")
	await pausa(0.6)
	for m in lista:
		if fine or MO[m]["reg"] == "":
			continue
		var f: String = FACCE[rng.randi_range(0, 5)]
		dado_mostro.emit(m, f)
		await pausa(1.0)
		if f == "scelta":
			f = str(await chiedi(g, {"tipo": "scelta", "cosa": "dado", "m": m, "t": "Dado dei Mostri per %s: muovere o attaccare?" % Dati.MOSTRI[m]["n"],
				"opz": [{"k": "muovi", "n": "Muove"}, {"k": "azione", "n": "Attacca la regione"}]}))
		match f:
			"niente":
				nota("%s: niente." % Dati.MOSTRI[m]["n"], "mostro")
			"muovi":
				await muovi_mostro(g, m, 1)
			_:
				await attacco_regione(g, m)
		cambiato.emit()

func muovi_mostro(g: int, m: String, passi: int, ovunque := false) -> void:
	if m == "ceto" and not MO[m].get("rotta", []).is_empty():
		await muovi_ceto(g)
		return
	var da: String = MO[m]["reg"]
	var dest: Array = Dati.REGIONI.keys() if ovunque else Dati.entro(da, passi)
	dest = dest.filter(func(r): return r != da)
	var v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": dest, "da": da, "t": "Dove si muove %s?" % Dati.MOSTRI[m]["n"]})
	if not dest.has(v):
		v = dest[0]
	MO[m]["reg"] = v
	mostro_mosso.emit(m, da, v)
	storia.append({"t": "mo", "m": m, "da": da, "a": v})
	nota("%s si sposta da %s a %s." % [Dati.MOSTRI[m]["n"], Dati.nome(da), Dati.nome(v)], "mostro")
	cambiato.emit()
	await pausa(0.5)

func attacco_regione(g: int, m: String) -> void:
	var r: String = MO[m]["reg"]
	nota("%s attacca %s!" % [Dati.MOSTRI[m]["n"], Dati.nome(r)], "mostro")
	colpo.emit(r, "mostro")
	scena.emit("attacco_regione", {"m": m, "r": r})
	await pausa(0.6)
	match m:
		"ciclope":
			for x in [r] + Dati.vicini(r):
				for h in eroi_in(x):
					await infortunio(h, "Ciclope")
		"idra":
			for x in [r] + Dati.vicini(r):
				await uccidi_in(x, 1, g, "Idra")
		"medusa", "sfinge":
			await uccidi_in(r, 1, g, Dati.MOSTRI[m]["n"])
		"cerbero":
			await uccidi_in(r, 3, g, "Cerbero")
		"chimera":
			await uccidi_in(r, 1, g, "Chimera")
			var alto := -1
			var dove := []
			for mm in MON:
				var l := int(MON[mm]["liv"])
				if Dati.MONUMENTI[mm]["regione"] == "":
					continue
				if l > alto:
					alto = l
					dove = [Dati.MONUMENTI[mm]["regione"]]
				elif l == alto:
					dove.append(Dati.MONUMENTI[mm]["regione"])
			var v = dove[0]
			if dove.size() > 1:
				v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": dove, "da": r, "t": "La Chimera vola verso il monumento più alto: quale?"})
				if not dove.has(v):
					v = dove[0]
			if v != r:
				MO[m]["reg"] = v
				mostro_mosso.emit(m, r, v)
				nota("La Chimera vola in %s." % Dati.nome(v), "mostro")
		"minotauro":
			await uccidi_in(r, 1, g, "Minotauro")
			var c := ctrl(r)
			if c >= 0 and int(G[c]["sac"]) > 0:
				G[c]["sac"] -= 1
				nota("%s sacrifica un sacerdote al Minotauro." % chi(c), "mostro")
		_:
			await _attacco_regione_nuovi(g, m, r)
	cambiato.emit()

func _uccide(m: String) -> int:
	return 2 if MO[m]["evol"].has("uccide_due") else 1

func _attacco_regione_nuovi(g: int, m: String, r: String) -> void:
	var terra: Array = []
	if Dati.REGIONI[r].has("terra"):
		terra = Dati.TERRE[Dati.terra(r)]["r"].filter(func(x): return Dati.REGIONI.has(x))
	else:
		terra = [r]
	match m:
		"ceto":
			var porti := []
			for x in Dati.PORTI:
				var pr: String = x if x is String else str(x.get("r", ""))
				if R.has(pr) and not R[pr]["op"].is_empty():
					porti.append(pr)
			for i in 3:
				if porti.is_empty():
					break
				var v: String = porti[0]
				if porti.size() > 3 - i:
					var x = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": porti, "t": "Ceto attacca i porti: quale (%d di 3)?" % (i + 1)})
					if porti.has(x):
						v = x
				porti.erase(v)
				await uccidi_in(v, _uccide(m), g, "Ceto")
		"chirone":
			if ferite_coperte(m) > 0:
				for x in terra:
					await uccidi_in(x, _uccide(m), g, "Chirone")
			else:
				for x in terra:
					for h in eroi_in(x):
						var inf := Dati.ATTR.filter(func(a): return G[h]["inf"][a])
						if not inf.is_empty():
							G[h]["inf"][inf[0]] = false
							nota("Chirone guarisce un infortunio di %s." % eroe_nome(h), "mostro")
		"sirena":
			await uccidi_in(r, 2, g, "Sirena")
		"talos":
			var con := terra.filter(func(x): return not R[x]["op"].is_empty())
			if not con.is_empty():
				var v = con[0]
				if con.size() > 1:
					v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": con, "t": "Talos: in quale regione della Terra uccide 1 oplita?"})
					if not con.has(v):
						v = con[0]
				await uccidi_in(v, 1, g, "Talos")
		"satiro":
			await uccidi_in(r, 1, g, "Satiro")
			if R[r]["ctrl"] >= 0:
				nota("Il Satiro toglie il controllo di %s." % Dati.nome(r), "mostro")
				R[r]["ctrl"] = -1
		"aracne":
			for x in terra:
				await uccidi_in(x, 1, g, "Aracne")
		"tifone":
			var tot := 0
			for h in R[r]["op"]:
				tot += int(R[r]["op"][h])
			await uccidi_in(r, int(ceil(tot / 2.0)), g, "Tifone")
		"kronos":
			for h in eroi_in(r):
				if not await infortunio(h, "Crono"):
					if not G[h]["glorie"].is_empty():
						var t: String = G[h]["glorie"].pop_back()
						glorie[t] = -1
						X["kr_glorie"].append(t)
						nota("Crono strappa a %s la Gloria della %s." % [eroe_nome(h), Dati.TERRE[t]["n"]], "mostro")
			var vit := altri_in(r, -99)
			if not vit.is_empty():
				var h: int = vit[0]
				if fort(r, h) > 0:
					R[r]["fort"][h] = fort(r, h) - 1
				await uccidi(r, h, 1, "Crono")
			if altri_in(r, -99).is_empty() and ctrl(r) >= 0:
				R[r]["ctrl"] = -1
		"pitone":
			await uccidi_in(r, 1, g, "Pitone")
			var sant := []
			for x in R:
				if santuario(x) != null and str(santuario(x)) != "" and not R[x]["tempio"] and x != r:
					sant.append(x)
			if not sant.is_empty():
				var v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": sant, "da": r, "t": "Dove si sposta Pitone (regione con santuario senza tempio)?"})
				if not sant.has(v):
					v = sant[0]
				_sposta_mostro(m, v)
		_:
			await uccidi_in(r, _uccide(m), g, Dati.MOSTRI[m]["n"])

func fase_eventi(g: int) -> void:
	annuncio.emit("Fase degli Eventi", "")
	await pausa(0.4)
	for tentativi in 40:
		_rimescola(mazzo_e, scarti_e)
		if mazzo_e.is_empty():
			return
		var e: String = mazzo_e.pop_back()
		scena.emit("carta", {"img": e, "g": -1, "t": "Evento"})
		await pausa(0.9)
		if Dati.IMPRESE.has(e):
			if slot_imprese.size() < 3 and not _impresa_in_corso(e):
				slot_imprese.append(e)
				nota("Nuova impresa: «%s» in %s." % [Dati.IMPRESE[e]["n"], Dati.nome(Dati.IMPRESE[e]["regione"])], "impresa")
				colpo.emit(Dati.IMPRESE[e]["regione"], "gloria")
			else:
				scarti_e.append(e)
				nota("Evento: impresa «%s», ma non c'è posto: scartata." % Dati.IMPRESE[e]["n"])
			cambiato.emit()
			return
		var x: Dictionary = Dati.EVENTI_MOSTRO[e]
		var m: String = x["mostro"]
		scarti_e.append(e)
		if MO[m]["ucciso"]:
			nota("Evento: %s è già stato ucciso. Si pesca un'altra carta." % Dati.MOSTRI[m]["n"])
			continue
		if MO[m]["reg"] != "":
			# evoluzione
			var ev: Dictionary = x["evolve"]
			if ev.has("ferite"):
				for f in ev["ferite"]:
					MO[m]["ferite"].append([f, "", -1])
				nota("%s si evolve: %d ferite in più da infliggere." % [Dati.MOSTRI[m]["n"], ev["ferite"].size()], "mostro")
			elif not MO[m]["evol"].has(ev["regola"]):
				MO[m]["evol"].append(ev["regola"])
				nota("%s si evolve: %s" % [Dati.MOSTRI[m]["n"], Dati.pulito(x["testo"])], "mostro")
			annuncio.emit("%s si evolve!" % Dati.MOSTRI[m]["n"], "")
			colpo.emit(MO[m]["reg"], "mostro")
		else:
			MO[m]["reg"] = x["regione"]
			storia.append({"t": "mo", "m": m, "da": "", "a": x["regione"]})
			annuncio.emit("Appare %s!" % Dati.MOSTRI[m]["n"], Dati.nome(x["regione"]))
			nota("Appare %s in %s!" % [Dati.MOSTRI[m]["n"], Dati.nome(x["regione"])], "mostro")
			mostro_mosso.emit(m, "", x["regione"])
			colpo.emit(x["regione"], "mostro")
		cambiato.emit()
		return

func _impresa_in_corso(q: String) -> bool:
	for h in n():
		if G[h]["impresa"].get("id", "") == q:
			return true
	return false

func ferite_scoperte(m: String) -> Array:
	var l := []
	for i in MO[m]["ferite"].size():
		if int(MO[m]["ferite"][i][2]) < 0:
			l.append(i)
	return l

## le ferite che si possono infliggere adesso (alcune evoluzioni ne lasciano una per ultima)
func ferite_colpibili(m: String) -> Array:
	var l := ferite_scoperte(m)
	if l.size() > 1 and MO[m].has("ultima"):
		l.erase(int(MO[m]["ultima"]))
	return l

func ferite_coperte(m: String) -> int:
	return MO[m]["ferite"].size() - ferite_scoperte(m).size()

## ferita inflitta fuori dalla caccia (Tuono di Zeus, Tiro mortale...): niente premi, ma chi uccide ha Gloria e trofeo
func ferisci_fuori(g: int, m: String) -> void:
	var sc := ferite_colpibili(m)
	if sc.is_empty():
		return
	MO[m]["ferite"][sc[0]][2] = g
	nota("%s infligge una ferita a %s." % [chi(g), Dati.MOSTRI[m]["n"]], "mostro")
	colpo.emit(MO[m]["reg"], "mostro")
	if ferite_scoperte(m).is_empty():
		await uccidi_mostro(g, m)
	cambiato.emit()

func uccidi_mostro(g: int, m: String) -> void:
	var r: String = MO[m]["reg"]
	if m == "ceto":
		_togli_ceto()
	MO[m]["reg"] = ""
	MO[m]["ucciso"] = true
	storia.append({"t": "mo", "m": m, "da": r, "a": ""})
	G[g]["trofei"].append(m)
	annuncio.emit("%s è stato ucciso!" % Dati.MOSTRI[m]["n"], chi(g))
	nota("%s uccide %s! (%d mostri uccisi)" % [chi(g), Dati.MOSTRI[m]["n"], G[g]["trofei"].size()], "titolo")
	mostro_mosso.emit(m, r, "")
	await prendi_gloria(g, Dati.terra(r))
	cambiato.emit()

# ------------------------------------------------------------------ caccia
func caccia(g: int, scelto := "") -> void:
	var mostri := _mostri_cacciabili(g)
	if mostri.is_empty():
		return
	var m: String = mostri[0] if scelto == "" else scelto
	if mostri.size() > 1 and scelto == "":
		var opz := []
		for x in mostri:
			opz.append({"k": x, "n": Dati.MOSTRI[x]["n"]})
		m = str(await chiedi(g, {"tipo": "scelta", "cosa": "mostro", "t": "Quale mostro cacci?", "opz": opz}))
		if not mostri.has(m):
			m = mostri[0]
	if not MO[m].get("rotta", []).is_empty():
		MO[m]["reg"] = G[g]["pos"]       # la caccia a Ceto si fa dalla costa: conta la Terra del cacciatore
	var r: String = MO[m]["reg"]
	annuncio.emit("Caccia!", "%s contro %s" % [eroe_nome(g), Dati.MOSTRI[m]["n"]])
	nota("%s caccia %s in %s." % [eroe_nome(g), Dati.MOSTRI[m]["n"], Dati.nome(r)], "caccia")
	var C := {"g": g, "m": m, "inflitte": [], "primo": true, "schivata": false, "esito": ""}
	scena.emit("caccia", {"g": g, "m": m})
	if ha_ben(g, "caccia_ispirata"):
		dai_sacerdote(g)
	var k := attr(g, "velocita") if MO[m]["evol"].has("pesca_velocita") else attr(g, "forza")
	if ha_ben(g, "caccia_rituale") and R[r]["tempio"]:
		k += 2
	await pesca_c(g, k, false)
	# inizio caccia: Frecce avvelenate, Punto debole, Harpe
	if ha_art_carico(g, "harpe") and await _sino(g, "harpe", "Usi l'Harpe per pescare 1 carta combattimento?"):
		usa_art(g, "harpe")
		await pesca_c(g, 1, false)
	if ha_art_carico(g, "frecce") and await _sino(g, "frecce", "Usi le Frecce avvelenate (1 ferita qualsiasi e 1 carta)?"):
		usa_art(g, "frecce")
		await _ferita_libera(C)
		await pesca_c(g, 1, false)
	if ha_ben(g, "punto_debole") and not G[g]["mano"].is_empty() and not ferite_scoperte(m).is_empty():
		if await _sino(g, "punto_debole", "Punto debole: scarti 1 carta per infliggere 1 ferita qualsiasi?"):
			var v = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": 1, "max": 1, "t": "Quale carta scarti?"})
			var c: String = str(v[0]) if v is Array and not v.is_empty() else G[g]["mano"][0]
			scarta_c(g, c)
			await _ferita_libera(C)
	cambiato.emit()
	if rw():
		C["rw"] = true
		await _caccia_rw(C)
		return
	while C["esito"] == "":
		if ferite_scoperte(m).is_empty():
			C["esito"] = "successo"
			break
		# 1. l'eroe attacca
		var fatte := await _attacco_eroe(C)
		if C["esito"] != "":
			break
		if ferite_scoperte(m).is_empty():
			C["esito"] = "successo"
			break
		if fatte == 0:
			nota("%s non riesce a ferire %s: la caccia finisce." % [eroe_nome(g), Dati.MOSTRI[m]["n"]], "caccia")
			C["esito"] = "fallita"
			break
		# 2. il mostro attacca
		await _attacco_mostro(C)
	if C["esito"] == "successo":
		await _premi_caccia(C, true)
	else:
		if infortuni(g) < 3:
			await infortunio(g, "caccia fallita")
		await _premi_caccia(C, false)
	scena.emit("fine_caccia", {"g": g, "m": m, "esito": C["esito"]})
	await controlla_limite(g)

## 1 ferita di qualsiasi tipo (si sceglie quale casella coprire)
func _ferita_libera(C: Dictionary) -> void:
	var m: String = C["m"]
	var sc := ferite_colpibili(m)
	if sc.is_empty():
		return
	var i: int = sc[0]
	if sc.size() > 1:
		var opz := []
		for j in sc:
			var f: Array = MO[m]["ferite"][j]
			opz.append({"k": str(j), "n": "%s%s" % [Dati.NOMI_ARMI[f[0]], {"": "", "P": " (premio: sacerdote)", "A": " (premio: artefatto)"}[f[1]]]})
		var v = await chiedi(C["g"], {"tipo": "scelta", "cosa": "casella", "m": m, "t": "Quale ferita infliggi a %s?" % Dati.MOSTRI[m]["n"], "opz": opz})
		if str(v).is_valid_int() and sc.has(int(v)):
			i = int(v)
	MO[m]["ferite"][i][2] = C["g"]
	C["inflitte"].append(i)
	colpo.emit(MO[m]["reg"], "mostro")
	cambiato.emit()

## i colpi possibili con le carte in mano: [{i (casella), carte: [...], n}]
func colpi_possibili(g: int, m: String) -> Array:
	var l := []
	var mano: Array = G[g]["mano"]
	var per_arma := {}
	for c in mano:
		var a: String = Dati.COMBATTIMENTO[c]["arma"]
		if not per_arma.has(a):
			per_arma[a] = []
		per_arma[a].append(c)
	var combo := []       # gruppi di carte che valgono «qualsiasi ferita»
	for a in {"arco": 3, "torcia": 3, "mazza": 2, "spada": 2}:
		var q: int = {"arco": 3, "torcia": 3, "mazza": 2, "spada": 2}[a]
		if per_arma.get(a, []).size() >= q:
			combo.append(per_arma[a].slice(0, q))
	for c in per_arma.get("jolly", []):
		combo.append([c])
	for i in ferite_colpibili(m):
		var arma: String = MO[m]["ferite"][i][0]
		for c in per_arma.get(arma, []):
			l.append({"i": i, "carte": [c], "n": "%s con 1 carta" % Dati.NOMI_ARMI[arma]})
			break
		for cb in combo:
			l.append({"i": i, "carte": cb, "n": "%s con %d carte (%s)" % [Dati.NOMI_ARMI[arma], cb.size(), Dati.NOMI_ARMI[Dati.COMBATTIMENTO[cb[0]]["arma"]]]})
	return l

func _attacco_eroe(C: Dictionary) -> int:
	var g: int = C["g"]
	var m: String = C["m"]
	var fatte := 0
	while not ferite_scoperte(m).is_empty():
		var colpi := colpi_possibili(g, m)
		if colpi.is_empty():
			break
		var v = await chiedi(g, {"tipo": "caccia", "m": m, "colpi": colpi, "fatte": fatte,
			"t": "Caccia a %s: infliggi ferite giocando le carte (almeno una, o la caccia finisce)." % Dati.MOSTRI[m]["n"] if fatte == 0 else "Caccia a %s: infliggi altre ferite o passa all'attacco del mostro." % Dati.MOSTRI[m]["n"]})
		if not (v is Dictionary) or v.get("basta", false):
			break
		var scelto := {}
		for x in colpi:
			if int(x["i"]) == int(v.get("i", -1)) and x["carte"] == v.get("carte", []):
				scelto = x
		if scelto.is_empty():
			break
		for c in scelto["carte"]:
			scarta_c(g, c)
		MO[m]["ferite"][scelto["i"]][2] = g
		C["inflitte"].append(int(scelto["i"]))
		fatte += 1
		nota("%s infligge una ferita (%s) a %s." % [eroe_nome(g), Dati.NOMI_ARMI[MO[m]["ferite"][scelto["i"]][0]], Dati.MOSTRI[m]["n"]], "caccia")
		colpo.emit(MO[m]["reg"], "mostro")
		scena.emit("ferita", {"m": m, "i": scelto["i"]})
		cambiato.emit()
		await pausa(0.4)
		if G[g]["tenute"].has("graie"):
			var lib := []
			for i in MO[m]["ferite"].size():
				if int(MO[m]["ferite"][i][2]) == -1:
					lib.append(i)
			if not lib.is_empty() and await _sino(g, "graie", "Scarti «Le Graie» per infliggere subito un'altra ferita di qualsiasi tipo?"):
				G[g]["tenute"].erase("graie")
				MO[m]["ferite"][lib[0]][2] = g
				C["inflitte"].append(int(lib[0]))
				fatte += 1
				nota("%s scarta «Le Graie»: un'altra ferita a %s." % [eroe_nome(g), Dati.MOSTRI[m]["n"]], "caccia")
				scena.emit("ferita", {"m": m, "i": lib[0]})
	return fatte

func forza_attacco(C: Dictionary, a: String) -> int:
	var x: Dictionary = Dati.ATTACCHI[a]
	var m: String = C["m"]
	var f := 0
	if x["forza"] != null:
		f = int(x["forza"])
	else:
		match x["tipo"]:
			"furia":
				f = MO[m]["ferite"].size()
			"carica":
				f = 1 + ferite_scoperte(m).size()
			"scatenato":
				f = 1 + 2 * ferite_coperte(m)
			"sorpresa":
				f = 1 + G[C["g"]]["mano"].size()
	if MO[m]["evol"].has("attacchi_piu1"):
		f += 1
	if MO[m]["evol"].has("tre_ferite") and ferite_coperte(m) >= 3:
		f += 2
	if MO[m]["evol"].has("primo_attacco") and C["primo"]:
		f += 3
	if MO.has("tifone") and MO["tifone"]["reg"] != "" and MO["tifone"]["evol"].has("attacchi_tutti_piu1"):
		f += 1
	return f

func _attacco_mostro(C: Dictionary) -> void:
	var g: int = C["g"]
	var m: String = C["m"]
	var sx := (g + 1) % n()
	var due := []
	for i in (3 if MO[m]["evol"].has("tre_attacchi") else 2):
		_rimescola(mazzo_a, scarti_a)
		if not mazzo_a.is_empty():
			due.append(mazzo_a.pop_back())
	if due.is_empty():
		return
	var a: String = due[0]
	if due.size() > 1:
		var opz := []
		for x in due:
			opz.append({"k": x, "n": "%s (%d)" % [Dati.ATTACCHI[x]["nome"], forza_attacco(C, x)], "img": x, "d": Dati.pulito(Dati.ATTACCHI[x]["testo"])})
		var chi_sceglie := sx if sx != g else g
		if ha_art_carico(g, "bastone_tiresia") and await _sino(g, "bastone_tiresia", "Usi il Bastone di Tiresia per scegliere tu la carta attacco del mostro?"):
			usa_art(g, "bastone_tiresia")
			chi_sceglie = g
		var scelto = await chiedi(chi_sceglie, {"tipo": "scelta", "cosa": "attacco_mostro", "carte": true, "m": m, "contro": g,
			"t": "Sei il giocatore a sinistra: scegli l'attacco di %s contro %s." % [Dati.MOSTRI[m]["n"], eroe_nome(g)], "opz": opz})
		if due.has(scelto):
			a = scelto
	for x in due:
		scarti_a.append(x)
	var f := forza_attacco(C, a)
	var primo: bool = C["primo"]
	C["primo"] = false
	nota("%s attacca: «%s» (forza %d)." % [Dati.MOSTRI[m]["n"], Dati.ATTACCHI[a]["nome"], f], "caccia")
	scena.emit("attacco", {"img": a, "m": m, "f": f, "g": g})
	await pausa(1.0)
	# difesa
	var scudi := _carte_arma(g, "scudo")
	var v = await chiedi(g, {"tipo": "difesa", "m": m, "attacco": a, "forza": f, "carte": G[g]["mano"].duplicate(),
		"schivata": ha_ben(g, "schivata") and not C["schivata"], "vel": attr(g, "velocita"),
		"t": "%s ti attacca con forza %d: ti difendi con carte di valore totale %d o più (oppure con uno scudo)?" % [Dati.MOSTRI[m]["n"], f, f]})
	var difeso := false
	if v is Dictionary and v.has("carte"):
		var carte: Array = v["carte"]
		var ok := true
		var tot := 0
		for c in carte:
			if not G[g]["mano"].has(c):
				ok = false
			else:
				tot += int(Dati.COMBATTIMENTO[c]["forza"])
		var con_scudo = carte.size() == 1 and ok and Dati.COMBATTIMENTO[carte[0]]["arma"] == "scudo"
		if v.get("schivata", false) and not C["schivata"] and ha_ben(g, "schivata"):
			tot += attr(g, "velocita")
			C["schivata"] = true
		if ok and not carte.is_empty() and (tot >= f or con_scudo):
			for c in carte:
				scarta_c(g, c)
			difeso = true
			if con_scudo and tot < f:
				nota("%s para con lo scudo, ma subisce un infortunio." % eroe_nome(g), "caccia")
				if not await infortunio(g, "scudo"):
					C["esito"] = "fallita"
				await pesca_c(g, 1, false)
			else:
				nota("%s si difende (%d contro %d)." % [eroe_nome(g), tot, f], "caccia")
				C["difeso"] = true
				if not C.get("rw", false):
					await pesca_c(g, 2, false)
	if not difeso:
		nota("%s non si difende." % eroe_nome(g), "caccia")
		await _effetto_attacco(C, a)
		if C["esito"] == "" and MO[m]["evol"].has("primo_attacco") and primo:
			nota("Cerbero: l'attacco non parato chiude la caccia.", "caccia")
			C["esito"] = "fallita"
		if C["esito"] == "" and not C.get("rw", false):
			await pesca_c(g, 1, false)
	cambiato.emit()

## infortunio durante la caccia: il quarto chiude la caccia
func _inf_caccia(C: Dictionary, k := 1) -> void:
	for i in k:
		if not await infortunio(C["g"], Dati.MOSTRI[C["m"]]["n"]):
			if C["m"] == "kronos" and not G[C["g"]]["glorie"].is_empty():
				var t: String = G[C["g"]]["glorie"].pop_back()
				glorie[t] = -1
				X["kr_glorie"].append(t)
				nota("Crono strappa a %s la Gloria della %s." % [eroe_nome(C["g"]), Dati.TERRE[t]["n"]], "mostro")
			nota("%s subisce il quarto infortunio: la caccia finisce." % eroe_nome(C["g"]), "caccia")
			C["esito"] = "fallita"
			return

func _effetto_attacco(C: Dictionary, a: String) -> void:
	var g: int = C["g"]
	var t: String = Dati.ATTACCHI[a]["tipo"]
	match t:
		"furia":
			var gia := infortuni(g) > 0
			await _inf_caccia(C)
			if gia and C["esito"] == "":
				C["esito"] = "fallita"
				nota("Furia: l'eroe era già ferito, la caccia finisce.", "caccia")
		"attacco":
			await _inf_caccia(C)
		"brutta":
			await _inf_caccia(C)
			var alto := "comando"
			for x in Dati.ATTR:
				if base(g, x) > base(g, alto):
					alto = x
			alza(g, alto, -1)
			nota("%s perde per sempre 1 punto di %s." % [eroe_nome(g), Dati.NOMI_ATTR[alto]], "ferita")
		"richiamo":
			C["esito"] = "fallita"
			nota("Richiamo: la caccia finisce.", "caccia")
		"selvaggio":
			await _inf_caccia(C)
			if not G[g]["mano"].is_empty():
				scarta_c(g, G[g]["mano"][rng.randi_range(0, G[g]["mano"].size() - 1)])
		"possente", "carica":
			await _inf_caccia(C, 2)
		"rapido":
			await _inf_caccia(C)
			var tieni := attr(g, "velocita")
			await _riduci_mano(g, tieni)
		"sorpresa":
			await _inf_caccia(C)
			await _riduci_mano(g, G[g]["mano"].size() / 2)
		"speciale", "scatenato":
			await _attacco_speciale(C)

func _riduci_mano(g: int, tieni: int) -> void:
	var troppe: int = G[g]["mano"].size() - tieni
	if troppe <= 0:
		return
	var v = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": troppe, "max": troppe, "t": "Devi scartare %d carte." % troppe})
	var l: Array = v if v is Array and v.size() == troppe else G[g]["mano"].slice(0, troppe)
	for c in l:
		scarta_c(g, str(c))

func _attacco_speciale(C: Dictionary) -> void:
	var g: int = C["g"]
	var m: String = C["m"]
	nota("Attacco speciale di %s!" % Dati.MOSTRI[m]["n"], "caccia")
	match m:
		"ciclope":
			await _inf_caccia(C)
			var opz := []
			for a in Dati.ATTR:
				if base(g, a) > 1:
					opz.append({"k": a, "n": "%s (%d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			if not opz.is_empty():
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "perdi_attr", "t": "Ciclope: quale attributo perdi per sempre?", "opz": opz})
				if Dati.ATTR.has(v):
					alza(g, v, -1)
		"idra":
			for f in MO[m]["ferite"]:
				f[2] = -1
			C["inflitte"] = []
			nota("L'Idra guarisce tutte le ferite!", "caccia")
		"medusa":
			await _inf_caccia(C)
			if attr(g, "velocita") < 3:
				C["esito"] = "fallita"
		"sfinge":
			await _inf_caccia(C)
			if attr(g, "comando") < 3:
				C["esito"] = "fallita"
		"cerbero":
			await _inf_caccia(C, 3)
		"chimera":
			await _inf_caccia(C)
			await _riduci_mano(g, 1)
		"minotauro":
			await _inf_caccia(C, 2)
			await _riduci_mano(g, G[g]["mano"].size() / 2)
		"ceto":
			await _inf_caccia(C, 2)
			await _riduci_mano(g, G[g]["mano"].size() / 2)
		"chirone":
			await _inf_caccia(C)
			if not G[g]["art"].is_empty():
				var opz := []
				for a in G[g]["art"]:
					opz.append({"k": a["id"], "n": Dati.ARTEFATTI[a["id"]]["n"], "img": a["id"]})
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "scarta_art", "t": "Chirone: quale artefatto scarti?", "opz": opz})
				for a in G[g]["art"]:
					if a["id"] == v:
						G[g]["art"].erase(a)
						nota("%s scarta l'artefatto «%s»." % [chi(g), Dati.ARTEFATTI[v]["n"]], "caccia")
						break
		"sirena", "aracne":
			C["esito"] = "fallita"
			var torna := "eubea" if m == "sirena" else str(MO[m]["reg"])
			G[g]["fuori"] = torna
			var da: String = G[g]["pos"]
			G[g]["pos"] = ""
			eroe_mosso.emit(g, da, "")
			nota("%s finisce sulla plancia di %s: è fuori gioco fino al prossimo Costruisci Monumento." % [eroe_nome(g), Dati.MOSTRI[m]["n"]], "caccia")
		"talos":
			C["esito"] = "fallita"
			var mc := (g + 1) % n()
			var sani := Dati.ATTR.filter(func(a): return not G[g]["inf"][a])
			if not sani.is_empty():
				var opz := []
				for a in sani:
					opz.append({"k": a, "n": Dati.NOMI_ATTR[a]})
				var v = await chiedi(mc, {"tipo": "scelta", "cosa": "talos_inf", "t": "Talos: quale attributo di %s viene infortunato?" % eroe_nome(g), "opz": opz})
				if not sani.has(v):
					v = sani[0]
				G[g]["inf"][v] = true
				nota("%s subisce un infortunio a %s (Talos)." % [eroe_nome(g), Dati.NOMI_ATTR[v]], "ferita")
			for i in range(C["inflitte"].size() - 1, -1, -1):
				var fi: int = C["inflitte"][i]
				if MO[m]["ferite"][fi][0] != "mazza":
					MO[m]["ferite"][fi][2] = -1
					C["inflitte"].remove_at(i)
					nota("Talos guarisce una ferita.", "caccia")
					break
		"satiro":
			C["esito"] = "fallita"
			var mc := (g + 1) % n()
			var regs: Array = Dati.REGIONI.keys()
			var v = await chiedi(mc, {"tipo": "regione", "cosa": "satiro", "regioni": regs, "t": "Satiro: in quale regione metti %s?" % eroe_nome(g)})
			if regs.has(v):
				var da: String = G[g]["pos"]
				G[g]["pos"] = v
				eroe_mosso.emit(g, da, v)
				nota("Il Satiro porta %s in %s." % [eroe_nome(g), Dati.nome(v)], "caccia")
		"tifone":
			if not G[g]["ben"].is_empty():
				var opz := []
				for b in G[g]["ben"]:
					opz.append({"k": b, "n": Dati.BENEDIZIONI[b]["n"], "img": b})
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "scarta_ben", "t": "Tifone: quale benedizione scarti?", "opz": opz})
				if not G[g]["ben"].has(v):
					v = G[g]["ben"][0]
				G[g]["ben"].erase(v)
				nota("%s perde la benedizione «%s»." % [chi(g), Dati.BENEDIZIONI[v]["n"]], "caccia")
			var opz2 := []
			for a in Dati.ATTR:
				if base(g, a) > 1:
					opz2.append({"k": a, "n": "%s (%d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			if not opz2.is_empty():
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "perdi_attr", "t": "Tifone: quale attributo perdi?", "opz": opz2})
				if Dati.ATTR.has(v):
					alza(g, v, -1)
		"pitone":
			await _inf_caccia(C)
			if attr(g, "forza") < 4:
				C["esito"] = "fallita"
		"kronos":
			await _inf_caccia(C)
			C["esito"] = "fallita_senza"
			var sx := (g + 1) % n()
			var regs: Array = Dati.REGIONI.keys()
			var v = await chiedi(sx, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Crono scaglia via %s: in quale regione lo metti?" % eroe_nome(g)})
			if regs.has(v) and G[g]["pos"] != "":
				var da: String = G[g]["pos"]
				G[g]["pos"] = v
				eroe_mosso.emit(g, da, v)
	cambiato.emit()

func _premi_caccia(C: Dictionary, successo: bool) -> void:
	var g: int = C["g"]
	var m: String = C["m"]
	var opz := []
	var p_sac := false
	var p_art := false
	for i in C["inflitte"]:
		if i < MO[m]["ferite"].size():
			var pr: String = MO[m]["ferite"][i][1]
			if pr == "P":
				p_sac = true
			if pr == "A":
				p_art = true
	if successo:
		var r: String = MO[m]["reg"]
		await uccidi_mostro(g, m)
		var art: String = str(Dati.MOSTRI[m].get("premio", ""))
		if Dati.ARTEFATTI.has(art):
			opz.append({"k": "mostro", "n": "Artefatto del mostro: %s" % Dati.ARTEFATTI[art]["n"], "img": art})
	if p_sac and sacerdoti_tot(g) < max_sacerdoti():
		opz.append({"k": "sac", "n": "1 sacerdote"})
	if p_art and not mazzo_art.is_empty():
		opz.append({"k": "art", "n": "1 artefatto neutrale"})
	if opz.is_empty():
		return
	var v = opz[0]["k"]
	if opz.size() > 1:
		v = await chiedi(g, {"tipo": "scelta", "cosa": "premio_caccia", "t": "Premio della caccia: scegline uno.", "opz": opz})
	match v:
		"mostro":
			prendi_art(g, Dati.MOSTRI[m]["premio"])
		"sac":
			dai_sacerdote(g)
			nota("%s prende un sacerdote come premio." % chi(g), "preghiera")
		"art":
			var a := pesca_artefatto()
			if a != "":
				prendi_art(g, a)
	cambiato.emit()

# ------------------------------------------------------------------ artefatti e benedizioni nel turno
func usa_artefatto(g: int, a: String) -> void:
	if not ha_art_carico(g, a) or not _art_usabile_ora(g, a):
		return
	var pos: String = G[g]["pos"]
	match a:
		"aitne":
			usa_art(g, a)
			for r in Dati.TERRE[Dati.terra(pos)]["r"]:
				if R.has(r):
					for h in n():
						if h != g and op(r, h) > 0:
							await uccidi(r, h, 1, "Aitne")
			return
		"omphalos":
			usa_art(g, a)
			await recluta(g, "focide", 2)
			return
		"flauto_pan":
			var opz := []
			for h in n():
				if G[h]["pos"] != "":
					opz.append({"k": str(h), "n": eroe_nome(h)})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "flauto", "t": "Flauto di Pan: quale eroe muovi di una regione?", "opz": opz})
			var h := int(v) if str(v).is_valid_int() else g
			var regs := Dati.vicini(G[h]["pos"])
			var r = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Dove va %s?" % eroe_nome(h)})
			if regs.has(r):
				usa_art(g, a)
				var da: String = G[h]["pos"]
				G[h]["pos"] = r
				eroe_mosso.emit(h, da, r)
				nota("Flauto di Pan: %s va in %s." % [eroe_nome(h), Dati.nome(r)], "eroe")
			return
		"corona_sirena":
			usa_art(g, a)
			for r in regioni_di(g):
				if citta(r) > 0:
					await recluta(g, r, 1)
			return
		"tentacolo":
			usa_art(g, a)
			for h in altri_in(pos, g):
				await ritirata(h, pos, [])
			R[pos]["ctrl"] = g
			colpo.emit(pos, "controllo")
			await recluta(g, pos, 1)
			return
		"tridente":
			var regs := Dati.PORTI.filter(func(r): return R.has(r) and not altri_in(r, g).is_empty())
			var v = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": regs, "annulla": true, "t": "Tridente di Poseidone: in quale regione con un porto uccidi 1 oplita?"})
			if regs.has(v):
				usa_art(g, a)
				await uccidi(v, altri_in(v, g)[0], 1, "Tridente di Poseidone")
			return
		"calice_elio":
			var opz := []
			for x in Dati.ATTR:
				opz.append({"k": x, "n": "%s (%d)" % [Dati.NOMI_ATTR[x], attr(g, x)]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "calice", "t": "Calice d'oro di Elio: quale attributo aumenta di 1 per questo turno?", "opz": opz})
			if Dati.ATTR.has(v):
				usa_art(g, a)
				T["calice"] = v
				nota("Calice d'oro di Elio: %s +1 per questo turno." % Dati.NOMI_ATTR[v], "art")
			return
		"tuono":
			var opz := []
			for m in mostri_in_gioco():
				opz.append({"k": "m:" + m, "n": "1 ferita a %s (%s)" % [Dati.MOSTRI[m]["n"], Dati.nome(MO[m]["reg"])]})
			for h in n():
				if h != g and infortuni(h) < 3 and G[h]["eroe"] != "":
					opz.append({"k": "h:%d" % h, "n": "1 infortunio a %s" % eroe_nome(h)})
			opz.append({"k": "no", "n": "Annulla"})
			var v = str(await chiedi(g, {"tipo": "scelta", "cosa": "tuono", "t": "Tuono di Zeus: chi colpisci?", "opz": opz}))
			if v == "no" or v == "":
				return
			usa_art(g, a)
			if v.begins_with("m:"):
				await ferisci_fuori(g, v.substr(2))
			else:
				await infortunio(int(v.substr(2)), "Tuono di Zeus")
		"civetta":
			usa_art(g, a)
			var due := []
			for i in 2:
				_rimescola(mazzo_c, scarti_c)
				if not mazzo_c.is_empty():
					due.append(mazzo_c.pop_back())
			if due.is_empty():
				return
			var opz := []
			for c in due:
				opz.append({"k": c, "n": "%s %d" % [Dati.COMBATTIMENTO[c]["nome"], Dati.COMBATTIMENTO[c]["forza"]], "img": c})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "civetta", "carte": true, "t": "Civetta di Atena: quale carta tieni?", "opz": opz})
			if not due.has(v):
				v = due[0]
			G[g]["mano"].append(v)
			for c in due:
				if c != v:
					scarto(c)
			await controlla_limite(g)
		"calzari":
			var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": Dati.REGIONI.keys(), "da": pos, "annulla": true, "t": "Calzari di Ermes: in quale regione metti il tuo eroe?"})
			if not Dati.REGIONI.has(v):
				return
			usa_art(g, a)
			G[g]["pos"] = v
			eroe_mosso.emit(g, pos, v)
			storia.append({"t": "eroe", "g": g, "da": pos, "a": v})
			nota("%s vola in %s con i Calzari di Ermes." % [eroe_nome(g), Dati.nome(v)], "eroe")
		"testa_sfinge":
			usa_art(g, a)
			R[pos]["ctrl"] = g
			nota("%s prende il controllo di %s." % [chi(g), Dati.nome(pos)], "ctrl")
			await recluta(g, pos, 1)
		"catene", "fuoco_chimera":
			usa_art(g, a)
			await uccidi_in(pos, 3 if a == "catene" else 1, g, Dati.ARTEFATTI[a]["n"])
		"occhio_ciclope":
			usa_art(g, a)
			dai_sacerdote(g)
		"vaso_pandora":
			usa_art(g, a)
			if rw():
				for m in mostri_in_gioco():
					await attiva_mostro(g, m)
			else:
				await fase_mostri(g)
		"cornucopia":
			var regs := regioni_di(g).filter(func(r): return citta(r) > 0 and not sfinge_in(r))
			var v = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "annulla": true, "t": "Cornucopia: in quale tua città recluti 2 opliti?"})
			if not regs.has(v):
				return
			usa_art(g, a)
			await recluta(g, v, 2)
		"ambrosia":
			usa_art(g, a)
			for x in Dati.ATTR:
				G[g]["inf"][x] = false
			nota("%s guarisce tutti gli infortuni." % eroe_nome(g), "eroe")
		"tromba_fama":
			var opz := []
			for x in G[g]["usate"]:
				opz.append({"k": x, "n": Dati.AZIONI[x]["n"]})
			opz.append({"k": "no", "n": "Annulla"})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "tromba", "t": "Tromba della Fama: quale azione speciale liberi?", "opz": opz})
			if not G[g]["usate"].has(v):
				return
			usa_art(g, a)
			G[g]["usate"].erase(v)
		"filo_arianna":
			var opz := []
			for m in mostri_in_gioco():
				opz.append({"k": m, "n": "%s (%s)" % [Dati.MOSTRI[m]["n"], Dati.nome(MO[m]["reg"])]})
			opz.append({"k": "no", "n": "Annulla"})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "filo", "t": "Filo di Arianna: quale mostro sposti (di 1 o 2 regioni)?", "opz": opz})
			if not MO.has(v) or MO[v]["reg"] == "":
				return
			usa_art(g, a)
			await muovi_mostro(g, v, 2)
	cambiato.emit()

func usa_benedizione(g: int, b: String) -> void:
	var pos: String = G[g]["pos"]
	match b:
		"volontari":
			T["opliti"] = true
			await _recluta_in_una(g, 2, "Volontari locali")
		"stivali_alati":
			var fonti := []
			for r in R:
				if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
					fonti.append(r)
			var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "annulla": true, "t": "Stivali alati: da dove parte l'oplita?"})
			if not fonti.has(da):
				return
			var dest := Dati.REGIONI.keys().filter(func(r): return r != da and puo_entrare(g, r))
			var a = await chiedi(g, {"tipo": "regione", "cosa": "esercito_a", "regioni": dest, "da": da, "t": "Stivali alati: dove vola l'oplita?"})
			if not dest.has(a):
				return
			T["opliti"] = true
			metti_opliti(da, g, -1)
			metti_opliti(a, g, 1)
			opliti_mossi.emit(g, da, a, 1)
			nota("Stivali alati: un oplita di %s vola da %s a %s." % [chi(g), Dati.nome(da), Dati.nome(a)], "muovi")
			await _chimera_entra(a, g)
			if altri_in(a, g).is_empty():
				aggiorna_controllo(a, g)
			else:
				await battaglie(g, [[a, da]])
		"flessioni":
			T["eroe"] = true
			await pesca_c(g, 1)
		"apprendista":
			var fonti := []
			for r in R:
				if op(r, g) - fort(r, g) > 0 and not mostri_in(r).has("medusa"):
					fonti.append(r)
			var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "annulla": true, "t": "Apprendista dell'eroe: quale oplita muovi?"})
			if not fonti.has(da):
				return
			var dest := _raggiungibili(g, da, attr(g, "velocita"))
			var a = await chiedi(g, {"tipo": "regione", "cosa": "esercito_a", "regioni": dest, "da": da, "t": "Dove va l'oplita?"})
			if not dest.has(a):
				return
			T["eroe"] = true
			metti_opliti(da, g, -1)
			metti_opliti(a, g, 1)
			opliti_mossi.emit(g, da, a, 1)
			await _chimera_entra(a, g)
			if altri_in(a, g).is_empty():
				aggiorna_controllo(a, g)
			else:
				await battaglie(g, [[a, da]])
		"caccia_selvaggia":
			T["eroe"] = true
			alza(g, "forza", -1)
			nota("Caccia selvaggia: %s perde 1 Forza per cacciare subito." % eroe_nome(g), "ben")
			await caccia(g)
		"preghiera_battaglia":
			G[g]["sac"] -= 1
			await pesca_c(g, 1)
		"tiro_mortale":
			var opz := []
			for m in mostri_in(pos):
				opz.append({"k": "m:" + m, "n": "1 ferita a %s" % Dati.MOSTRI[m]["n"]})
			if not altri_in(pos, g).is_empty():
				opz.append({"k": "op", "n": "Uccidi 2 opliti in %s" % Dati.nome(pos)})
			if opz.is_empty():
				return
			opz.append({"k": "no", "n": "Annulla"})
			var v = str(await chiedi(g, {"tipo": "scelta", "cosa": "tiro", "t": "Tiro mortale: cosa colpisci?", "opz": opz}))
			if v == "no":
				return
			T["ben_usate"]["tiro_mortale"] = true
			scarta_c(g, _carte_arma(g, "arco")[0])
			if v.begins_with("m:"):
				await ferisci_fuori(g, v.substr(2))
			else:
				await uccidi_in(pos, 2, g, "Tiro mortale")
		"esilio":
			var ms := mostri_in(pos)
			var m: String = ms[0]
			T["ben_usate"]["esilio"] = true
			await infortunio(g, "Esilio")
			await muovi_mostro(g, m, 99, true)
	cambiato.emit()

# ------------------------------------------------------------------ fotografia dello stato (salvataggi e online)
# ================================================================== regole «Reworked» (opzionali)
func rw() -> bool:
	return bool(regole.get("reworked", false))

func opzione(k: String) -> bool:
	return bool(regole.get(k, false))

func livello_mostro(m: String) -> int:
	for l in [1, 2, 3]:
		if Dati.E["LIVELLI_MOSTRI"][str(l)].has(m):
			return l
	return 1

## preparazione con le regole Reworked: imprese segrete, mostri a livelli, carte scoperte, nuove carte Tempio
func _prepara_rw() -> void:
	# niente mostri dalla preparazione base
	for m in MO:
		MO[m]["reg"] = ""
	mazzo_e = []
	scarti_e = []
	# imprese: giocatori + 1, 3 sul tabellone, le altre restano segrete
	var qs: Array = Dati.IMPRESE.keys().filter(func(q): return not Dati.IMPRESE[q].get("addestramento", false) and not (q == "atlante" and MON.has("atlante")))
	_mescola(qs)
	mazzo_q = qs.slice(0, n() + 1)
	slot_imprese = []
	while slot_imprese.size() < 3 and not mazzo_q.is_empty():
		slot_imprese.append(mazzo_q.pop_back())
	# mostri: 2 per livello (3 con 5-6 giocatori)
	pile_mostri = {}
	var scelti := []
	for l in [1, 2, 3]:
		var cand: Array = Dati.E["LIVELLI_MOSTRI"][str(l)].duplicate()
		cand = cand.filter(func(m): return Dati.MOSTRI.has(m))
		if Dati.PORTI.is_empty():
			cand.erase("sirena")
			cand.erase("ceto")
		if not opzione("chirone"):
			cand.erase("chirone")
		if al_tavolo() >= 5:
			cand.erase("talos")
		_mescola(cand)
		var k := 3 if al_tavolo() >= 5 else 2
		pile_mostri[str(l)] = cand.slice(0, k)
		scelti.append_array(pile_mostri[str(l)])
	if al_tavolo() >= 5 and Dati.MOSTRI.has("talos"):
		scelti.append("talos")
	for m in MO.keys():
		if not scelti.has(m):
			MO.erase(m)
	# mazzo degli eventi: solo le regioni in gioco; le evoluzioni entrano dopo i primi piazzamenti
	mazzo_ev = []
	for e in Dati.E["EVENTI_REWORKED"]:
		if Dati.REGIONI.has(e["regione"]):
			mazzo_ev.append(e["id"])
	_mescola(mazzo_ev)
	ev_scoperti = []
	# carte scoperte: 2 combattimento, 2 artefatti neutrali
	scop_c = []
	scop_art = []
	_riempi_scoperte()
	# benedizioni: un mazzo per dio, 2 scoperte con 4+ giocatori (1 con meno)
	mazzi_ben = {}
	scop_ben = {}
	for b in Dati.BENEDIZIONI:
		var d: String = Dati.BENEDIZIONI[b]["dio"]
		if not dei_in_gioco().has(d):
			continue
		if not mazzi_ben.has(d):
			mazzi_ben[d] = []
		mazzi_ben[d].append(b)
	for d in mazzi_ben:
		_mescola(mazzi_ben[d])
		scop_ben[d] = []
	_riempi_benedizioni()
	mazzo_ben = []
	scelte_ben = 0
	var tr: Array = Dati.E["TEMPLI_REWORKED"]
	carta_tempio = tr[rng.randi_range(0, tr.size() - 1)].duplicate(true)
	carta_tempio["reworked"] = true
	var po: Array = Dati.E["PREMI_ORACOLO"]
	premio_oracolo = po[rng.randi_range(0, po.size() - 1)]
	max_templi = 8

func dei_in_gioco() -> Array:
	return MON.keys()

func _riempi_scoperte() -> void:
	while scop_c.size() < 2:
		_rimescola(mazzo_c, scarti_c)
		if mazzo_c.is_empty():
			break
		scop_c.append(mazzo_c.pop_back())
	while scop_art.size() < 2 and not mazzo_art.is_empty():
		scop_art.append(mazzo_art.pop_back())

func _riempi_benedizioni() -> void:
	var k := 2 if n() >= 4 else 1
	for d in scop_ben:
		while scop_ben[d].size() < k and not mazzi_ben[d].is_empty():
			scop_ben[d].append({"id": mazzi_ben[d].pop_back(), "cubo": false})

## i primi mostri: si pescano tanti eventi quanti i giocatori, poi le evoluzioni entrano nel mazzo
func _piazza_mostri_iniziali_rw() -> void:
	var usati := []
	for i in n():
		if mazzo_ev.is_empty():
			break
		var e: String = mazzo_ev.pop_back()
		usati.append(e)
		_piazza_da_evento(e)
		cambiato.emit()
		await pausa(0.5)
	mazzo_ev.append_array(usati)
	for e in Dati.EVENTI_MOSTRO:
		if MO.has(Dati.EVENTI_MOSTRO[e]["mostro"]):
			mazzo_ev.append(e)
	_mescola(mazzo_ev)
	_scopri_eventi()

func _evento_rw(id: String) -> Dictionary:
	for e in Dati.E["EVENTI_REWORKED"]:
		if e["id"] == id:
			return e
	return {}

## mette sul tabellone il primo mostro disponibile del livello indicato dall'evento
func _piazza_da_evento(id: String) -> String:
	var e := _evento_rw(id)
	if e.is_empty():
		return ""
	var l := str(int(e["piazza"]))
	var pila: Array = pile_mostri.get(l, [])
	for m in pila:
		if MO.has(m) and MO[m]["reg"] == "" and not MO[m]["ucciso"]:
			var r: String = e["regione"]
			if m == "ceto":
				# Ceto sta su una rotta marittima: una che tocca la regione, o la sua Terra, altrimenti Calcidica-Eubea
				var tutte := Dati.rotte()
				var ro := tutte.filter(func(x): return x.has(r))
				if ro.is_empty():
					ro = tutte.filter(func(x): return Dati.REGIONI[x[0]].get("terra", "") == Dati.REGIONI[r].get("terra", "?") or Dati.REGIONI[x[1]].get("terra", "") == Dati.REGIONI[r].get("terra", "?"))
				_metti_ceto(ro[0] if not ro.is_empty() else ["calcidica", "eubea"])
				annuncio.emit("Appare Ceto!", nome_rotta(MO[m]["rotta"]))
				nota("Appare Ceto sulla rotta marittima %s: nessuno può usarla." % nome_rotta(MO[m]["rotta"]), "mostro")
				storia.append({"t": "mo", "m": m, "da": "", "a": MO[m]["reg"]})
				mostro_mosso.emit(m, "", MO[m]["reg"])
				colpo.emit(MO[m]["reg"], "mostro")
				return m
			if m == "sirena" and not Dati.PORTI.is_empty() and not Dati.PORTI.has(r):
				# la Sirena sta in una regione con un porto: quella della stessa Terra, o la più vicina
				var meglio: String = Dati.PORTI[0]
				var dm := 99
				for p in Dati.PORTI:
					if not R.has(p):
						continue
					var dd := Dati.distanza(r, p) - (10 if Dati.REGIONI[p].get("terra", "") == Dati.REGIONI[r].get("terra", "?") else 0)
					if dd < dm:
						dm = dd
						meglio = p
				r = meglio
			MO[m]["reg"] = r
			storia.append({"t": "mo", "m": m, "da": "", "a": r})
			annuncio.emit("Appare %s!" % Dati.MOSTRI[m]["n"], Dati.nome(r))
			if m == "chirone" and not X.get("ch_mazzo", []).is_empty():
				if slot_imprese.size() < 3:
					slot_imprese.append(X["ch_mazzo"].pop_back())
				else:
					X["ch_attesa"] = X["ch_mazzo"].pop_back()
			nota("Appare %s in %s!" % [Dati.MOSTRI[m]["n"], Dati.nome(r)], "mostro")
			mostro_mosso.emit(m, "", r)
			colpo.emit(r, "mostro")
			return m
	nota("Evento in %s: nessun mostro di livello %s disponibile." % [Dati.nome(e["regione"]), l])
	return ""

func _evolvi(e: String) -> void:
	var x: Dictionary = Dati.EVENTI_MOSTRO[e]
	var m: String = x["mostro"]
	if not MO.has(m) or MO[m]["ucciso"]:
		return
	var ev: Dictionary = x["evolve"]
	if ev.has("ferite"):
		for f in ev["ferite"]:
			MO[m]["ferite"].append([f, "", -1])
		if ev.get("ultima", false):
			MO[m]["ultima"] = MO[m]["ferite"].size() - 1
		nota("%s si evolve: %d ferit%s in più da infliggere." % [Dati.MOSTRI[m]["n"], ev["ferite"].size(), "a" if ev["ferite"].size() == 1 else "e"], "mostro")
	elif not MO[m]["evol"].has(ev["regola"]):
		MO[m]["evol"].append(ev["regola"])
		nota("%s si evolve: %s" % [Dati.MOSTRI[m]["n"], Dati.pulito(x["testo"])], "mostro")
	annuncio.emit("%s si evolve!" % Dati.MOSTRI[m]["n"], "")
	if MO[m]["reg"] != "":
		colpo.emit(MO[m]["reg"], "mostro")

## 2 eventi scoperti accanto al mazzo (le evoluzioni pescate si applicano subito)
func _scopri_eventi() -> void:
	var giri := 0
	while ev_scoperti.size() < 2 and giri < 60:
		giri += 1
		if mazzo_ev.is_empty():
			break
		var e: String = mazzo_ev.pop_back()
		if Dati.EVENTI_MOSTRO.has(e):
			_evolvi(e)
		else:
			ev_scoperti.append(e)

## fase degli eventi Reworked (dentro Costruisci Monumento): un evento scoperto o dal mazzo, piazza e attiva i mostri
func _fase_eventi_rw(g: int) -> void:
	annuncio.emit("Evento", chi(g))
	await pausa(0.4)
	var e := ""
	var opz := []
	for x in ev_scoperti:
		var ev := _evento_rw(x)
		opz.append({"k": x, "n": "%s: mostro di livello %s, attiva %s e %s" % [Dati.nome(ev["regione"]), _rom(int(ev["piazza"])), _rom(int(ev["attiva"][0])), _rom(int(ev["attiva"][1]))]})
	if not mazzo_ev.is_empty():
		opz.append({"k": "mazzo", "n": "Pesca dal mazzo degli eventi"})
	if opz.is_empty():
		return
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "evento", "t": "Costruisci Monumento: quale evento giochi?", "opz": opz})
	if ev_scoperti.has(v):
		e = v
		ev_scoperti.erase(v)
	else:
		for i in 60:
			if mazzo_ev.is_empty():
				break
			var x: String = mazzo_ev.pop_back()
			if Dati.EVENTI_MOSTRO.has(x):
				scena.emit("carta", {"img": x, "g": -1, "t": "Evoluzione"})
				_evolvi(x)
				await pausa(0.8)
				continue
			e = x
			break
	if e == "":
		return
	var ev := _evento_rw(e)
	scena.emit("carta", {"img": e, "g": -1, "t": "Evento"})
	nota("Evento: %s (piazza livello %s, attiva %s e poi %s)." % [Dati.nome(ev["regione"]), _rom(int(ev["piazza"])), _rom(int(ev["attiva"][0])), _rom(int(ev["attiva"][1]))], "mostro")
	await pausa(0.8)
	_piazza_da_evento(e)
	cambiato.emit()
	await pausa(0.5)
	mazzo_ev.insert(0, e)
	if regole.get("salta_attivazione", false):
		regole.erase("salta_attivazione")
		return
	if calamita("ca_speranza"):
		nota("Speranza: niente attivazione dei mostri, si fa una Scelta di Benedizioni.", "ben")
		await _scelta_benedizioni_rw(g)
		return
	if X.get("furia", false):
		X.erase("furia")
		for m in mostri_in_gioco():
			if MO[m]["reg"] != "troia" and not fine:
				await attacco_regione(g, m)
		return
	var salta := []
	if ha_art_carico(g, "liuto_apollo") and await _sino(g, "liuto_apollo", "Usi il Liuto di Apollo per scegliere quali mostri non si attivano?"):
		usa_art(g, "liuto_apollo")
		for m in mostri_in_gioco():
			if ev["attiva"].has(float(livello_mostro(m))) or ev["attiva"].has(livello_mostro(m)):
				if await _sino(g, "liuto_mostro", "Liuto di Apollo: fermi %s?" % Dati.MOSTRI[m]["n"]):
					salta.append(m)
	for l in ev["attiva"]:
		for m in mostri_in_gioco():
			if fine:
				return
			if m != "kronos" and livello_mostro(m) == int(l) and MO[m]["reg"] != "" and not salta.has(m):
				await attiva_mostro(g, m)
	if MO.has("kronos") and MO["kronos"]["reg"] != "" and not fine:
		await attiva_mostro(g, "kronos")

func _rom(l: int) -> String:
	return ["", "I", "II", "III"][clampi(l, 0, 3)]

## attivazione di un mostro (al posto del dado): attacco alla regione se può farlo, se no calpesta, se no si muove
func REGIONI_MUSE_ATTIVE() -> bool:
	return X.has("muse_mazzo")

func padrone_talos() -> int:
	if not R.has("cerchio_interno") or not R["cerchio_interno"]["tempio"]:
		return -1
	return ctrl("cerchio_interno")

func attiva_mostro(g: int, m: String) -> void:
	if MO[m]["reg"] == "":
		return
	var te := musa_in("tersicore", MO[m]["reg"])
	if te >= 0 and await _sino(te, "tersicore", "Tersicore: impedisci l'attivazione di %s?" % Dati.MOSTRI[m]["n"]):
		nota("Tersicore ferma %s." % Dati.MOSTRI[m]["n"], "mostro")
		return
	if m == "kronos":
		var vic := _vicini_mostro(m)
		if not vic.is_empty():
			var v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": vic, "da": MO[m]["reg"], "t": "Crono calpesta: in quale regione confinante va?"})
			if not vic.has(v):
				v = vic[0]
			_sposta_mostro(m, v)
		await _attacco_regione_nuovi(g, m, MO[m]["reg"])
		return
	if X.get("catene", "") == m:
		X.erase("catene")
		nota("%s è incatenato: questa volta non si attiva." % Dati.MOSTRI[m]["n"], "mostro")
		return
	if m == "talos" and padrone_talos() >= 0:
		await comanda_talos(padrone_talos())
		return
	scena.emit("dado", {"m": m, "f": "azione"})
	await pausa(0.6)
	if m == "ceto" and not MO[m].get("rotta", []).is_empty():
		# Ceto non calpesta: attacca i porti (se può) e poi cambia rotta
		if _opliti_in(Dati.PORTI):
			await attacco_regione(g, m)
		await muovi_ceto(g)
		return
	if m == "satiro" and MO[m]["evol"].has("satiro_eroe"):
		var opz := [{"k": "satiro", "n": "Il Satiro agisce normalmente"}]
		for h in n():
			if G[h]["pos"] != "":
				opz.append({"k": str(h), "n": "Muovi %s di una regione" % eroe_nome(h)})
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "satiro_eroe", "t": "Il Satiro si attiva: agisce lui o muovi un eroe?", "opz": opz})
		if str(v).is_valid_int() and int(v) >= 0 and int(v) < n() and G[int(v)]["pos"] != "":
			var h := int(v)
			var dah: String = G[h]["pos"]
			var regs := Dati.vicini(dah)
			var r = await chiedi(g, {"tipo": "regione", "cosa": "satiro", "regioni": regs, "bersaglio": h, "t": "Dove va %s?" % eroe_nome(h)})
			if not regs.has(r):
				r = regs[0]
			G[h]["pos"] = r
			eroe_mosso.emit(h, dah, r)
			storia.append({"t": "eroe", "g": h, "da": dah, "a": r})
			nota("Il Satiro inganna %s, che va in %s." % [eroe_nome(h), Dati.nome(r)], "mostro")
			cambiato.emit()
			return
	if _puo_attaccare(m):
		await attacco_regione(g, m)
		return
	var da: String = MO[m]["reg"]
	var vicini := _vicini_mostro(m)
	var con_opliti := vicini.filter(func(r): return not R[r]["op"].is_empty())
	if not con_opliti.is_empty() and m != "ceto":
		var v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": con_opliti, "da": da, "t": "%s non può attaccare: dove calpesta (uccide 1 oplita)?" % Dati.MOSTRI[m]["n"]})
		if not con_opliti.has(v):
			v = con_opliti[0]
		_sposta_mostro(m, v)
		await pausa(0.4)
		await uccidi_in(v, 1, g, Dati.MOSTRI[m]["n"])
		return
	if not vicini.is_empty():
		var v = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "m": m, "regioni": vicini, "da": da, "t": "Dove si muove %s?" % Dati.MOSTRI[m]["n"]})
		if not vicini.has(v):
			v = vicini[0]
		_sposta_mostro(m, v)

## chi controlla la Fabbrica comanda Talos: attacco alla regione oppure un passo
func comanda_talos(c: int) -> void:
	var opz := [{"k": "muovi", "n": "Talos si muove di una regione"}, {"k": "fermo", "n": "Talos resta fermo"}]
	if MO["talos"]["reg"] != "troia" and _puo_attaccare("talos"):
		opz.push_front({"k": "attacco", "n": "Attacco alla regione di Talos"})
	var v = await chiedi(c, {"tipo": "scelta", "cosa": "talos", "t": "Comandi Talos: cosa fa?", "opz": opz})
	if v == "attacco":
		await attacco_regione(c, "talos")
	elif v == "muovi":
		var vic := _vicini_mostro("talos")
		var r = await chiedi(c, {"tipo": "regione", "cosa": "mostro", "m": "talos", "regioni": vic, "da": MO["talos"]["reg"], "t": "Dove va Talos?"})
		if vic.has(r):
			_sposta_mostro("talos", r)

func _vicini_mostro(m: String) -> Array:
	var da: String = MO[m]["reg"]
	if m == "sirena" and not Dati.PORTI.is_empty():
		return Dati.PORTI.filter(func(p): return p != da and R.has(p) and p != "troia")
	if X.has("porte"):
		var ap := porte_aperte()
		if ap.has(da) or Dati.vicini_tutti(da).any(func(x): return ap.has(x)):
			var l: Array = Dati.vicini_tutti(da).filter(func(r): return r != "troia")
			for p in ap:
				if p != da and not l.has(p) and mostri_in(p).is_empty() and p != "troia":
					l.append(p)
			return l
	var l: Array = Dati.vicini_tutti(da).filter(func(r): return r != "troia")
	return l

func _sposta_mostro(m: String, a: String) -> void:
	var da: String = MO[m]["reg"]
	MO[m]["reg"] = a
	mostro_mosso.emit(m, da, a)
	storia.append({"t": "mo", "m": m, "da": da, "a": a})
	nota("%s si sposta da %s a %s." % [Dati.MOSTRI[m]["n"], Dati.nome(da), Dati.nome(a)], "mostro")
	cambiato.emit()

func _opliti_in(regs: Array) -> bool:
	for r in regs:
		if r != "troia" and R.has(r) and not R[r]["op"].is_empty():
			return true
	return false

func _puo_attaccare(m: String) -> bool:
	var r: String = MO[m]["reg"]
	if r == "troia":
		return false
	var terra: Array = Dati.TERRE[Dati.terra(r)]["r"] if Dati.REGIONI[r].has("terra") else [r]
	match m:
		"ciclope":
			for x in [r] + Dati.vicini(r):
				if not eroi_in(x).is_empty():
					return true
			return false
		"idra":
			return _opliti_in([r] + Dati.vicini(r))
		"aracne", "talos":
			return _opliti_in(terra)
		"chirone":
			if ferite_coperte(m) > 0:
				return _opliti_in(terra)
			for x in terra:
				for h in eroi_in(x):
					if infortuni(h) > 0:
						return true
			return false
	return _opliti_in([r])

## variante All-in in 2-3 giocatori: ognuno ha il doppio di opliti e sacerdoti e le soglie di vittoria sono più alte
func doppio() -> bool:
	return opzione("all_in") and n() <= 3

func max_opliti() -> int:
	return MAX_OPLITI * (2 if doppio() else 1)

func max_sacerdoti() -> int:
	return MAX_SACERDOTI * (2 if doppio() else 1)

## quanti giocatori conta la preparazione (All-in: come in 6)
func al_tavolo() -> int:
	return 6 if opzione("all_in") else n()

func soglia_terre() -> int:
	return 4 if doppio() else (3 if n() == 2 else 2)

func soglia_templi() -> int:
	return (7 if doppio() else (4 if n() == 2 else 5)) if rw() else 5

func _condizione_rw(g: int) -> String:
	var terre := terre_di(g)
	if terre.size() >= soglia_terre():
		return "signore"
	if templi_di(g) >= soglia_templi():
		return "prediletto"
	if G[g]["trofei"].size() >= 3 and not opzione("kronos"):
		return "ammazzamostri"
	if G[g]["glorie"].size() >= 4:
		return "gloria"
	return ""

## scelta di colori, eroi e terre di partenza (Reworked): colori nell'ordine, eroi al contrario, terre al contrario
func _scelta_eroi_rw() -> void:
	var colori := Dati.ESERCITI.duplicate()
	for g in n():
		var opc := []
		for c in colori:
			opc.append({"k": c, "n": "Esercito " + Dati.NOMI_COLORI[c]})
		var c = await chiedi(g, {"tipo": "scelta", "cosa": "colore", "t": "%s, scegli il colore del tuo esercito." % nome(g), "opz": opc})
		if not colori.has(c):
			c = colori[0]
		colori.erase(c)
		G[g]["colore"] = c
		cambiato.emit()
	var liberi: Array = Dati.EROI.keys()
	for g in range(n() - 1, -1, -1):
		var opz := []
		for e in liberi:
			opz.append({"k": e, "n": Dati.EROI[e]["n"], "img": "eroe_" + e, "d": Dati.pulito(Dati.EROI[e]["abilita"]),
				"bonus": Dati.pulito(Dati.EROI[e]["bonus"]) if opzione("bonus_eroi") else "Con le regole Reworked non c'è bonus iniziale.",
				"consiglio": Dati.EROI[e]["consiglio"]})
		var e = await chiedi(g, {"tipo": "scelta", "cosa": "eroe", "t": "%s, scegli il tuo eroe." % nome(g), "opz": opz})
		if not liberi.has(e):
			e = liberi[0]
		liberi.erase(e)
		G[g]["eroe"] = e
		cambiato.emit()
	var terre: Array = Dati.ORDINE_TERRE.duplicate()
	var di := {}
	for g in range(n() - 1, -1, -1):
		var opz := []
		for t in terre:
			opz.append({"k": t, "n": Dati.TERRE[t]["n"]})
		var t = await chiedi(g, {"tipo": "scelta", "cosa": "terra", "t": "%s: in quale Terra parti?" % chi(g), "opz": opz})
		if not terre.has(t):
			t = terre[0]
		terre.erase(t)
		di[g] = t
	for g in n():
		var dove: Array = Dati.TERRE[di[g]]["r"].filter(func(r): return Dati.REGIONI.has(r) and eroi_in(r).is_empty())
		if dove.is_empty():
			dove = Dati.TERRE[di[g]]["r"].filter(func(r): return Dati.REGIONI.has(r))
		var r = await chiedi(g, {"tipo": "regione", "cosa": "partenza", "regioni": dove,
			"t": "%s: in quale regione della %s metti l'eroe e 2 opliti? Se la popolazione è 2 o meno, la controlli subito." % [chi(g), Dati.TERRE[di[g]]["n"]]})
		if not dove.has(r):
			r = dove[0]
		G[g]["pos"] = r
		metti_opliti(r, g, 2)
		if popolazione(r, g) <= 2:
			R[r]["ctrl"] = g
		G[g]["usate"]["monumento"] = true
		nota("%s (%s) parte da %s." % [chi(g), nome(g), Dati.nome(r)], "titolo")
		colpo.emit(r, "controllo")
		cambiato.emit()
		if opzione("bonus_eroi"):
			await bonus_iniziale(g)
		await pausa(0.5)
	turno_di = 0

## Costruisci Monumento con le regole Reworked
func _costruisci_monumento_rw(g: int) -> void:
	if ha_ben(g, "pergamene_spade"):
		await pesca_c(g, 1)
	var mons := []
	for m in MON:
		if int(MON[m]["liv"]) < 5:
			mons.append(m)
	if not mons.is_empty():
		var opz := []
		for m in mons:
			var liv := int(MON[m]["liv"])
			opz.append({"k": m, "n": "%s: dal livello %d al %d" % [Dati.MONUMENTI[m]["n"], liv, liv + 1],
				"d": "+1 %s. %s" % [Dati.NOMI_ATTR[Dati.MONUMENTI[m]["attr"]], Dati.pulito(Dati.MONUMENTI[m]["poteri"][liv])]})
		var m = await chiedi(g, {"tipo": "scelta", "cosa": "monumento", "t": "Quale monumento costruisci? Ottieni subito i suoi effetti come se avessi pregato.", "opz": opz})
		if not mons.has(m):
			m = mons[0]
		MON[m]["liv"] = int(MON[m]["liv"]) + 1
		storia.append({"t": "mon", "m": m})
		nota("%s alza il monumento di %s al livello %d." % [chi(g), Dati.MONUMENTI[m]["n"], MON[m]["liv"]], "titolo")
		colpo.emit(Dati.MONUMENTI[m]["regione"], "tempio")
		scena.emit("monumento", {"m": m, "liv": MON[m]["liv"]})
		var a: String = Dati.MONUMENTI[m]["attr"]
		alza(g, a)
		await potere_monumento(g, m, int(MON[m]["liv"]))
		if int(MON[m]["liv"]) == 5 and attivazione.is_empty():
			attivazione = {"mon": m, "chi": g, "gettoni": 3}
			annuncio.emit("Re dei Re!", "Il monumento di %s è completo" % Dati.MONUMENTI[m]["n"])
			nota("Il monumento di %s è completo! Dopo altre 3 azioni speciali di %s, chi controlla %s vince (Re dei Re)." % [Dati.MONUMENTI[m]["n"], chi(g), Dati.nome(Dati.MONUMENTI[m]["regione"])], "titolo")
	await _atlante_monumento(g)
	if fine:
		return
	for mm in MON:
		MON[mm]["sac"] = []
	for h in n():
		G[h].erase("immune")
	var presi := dai_sacerdote(g, templi_di(g))
	if presi > 0:
		nota("%s prende %d sacerdot%s dai suoi templi." % [chi(g), presi, "e" if presi == 1 else "i"], "preghiera")
	cambiato.emit()
	giro += 1
	await pausa(0.6)
	await _fase_eventi_rw(g)
	if fine:
		return
	# imprese: si riempiono gli spazi vuoti (prima l'addestramento di Chirone in attesa)
	if X.get("ch_attesa", "") != "" and slot_imprese.size() < 3:
		slot_imprese.append(X["ch_attesa"])
		X.erase("ch_attesa")
	for h in n():
		for c in G[h].get("addestr_usate", []):
			G[h]["mano"].append(c)
		G[h]["addestr_usate"] = []
	while slot_imprese.size() < 3 and not mazzo_q.is_empty():
		var q: String = mazzo_q.pop_back()
		slot_imprese.append(q)
		nota("Nuova impresa: «%s» in %s." % [Dati.IMPRESE[q]["n"], Dati.nome(Dati.IMPRESE[q]["regione"])], "impresa")
		colpo.emit(Dati.IMPRESE[q]["regione"], "gloria")
	for h in n():
		if str(G[h].get("fuori", "")) != "":
			G[h]["pos"] = G[h]["fuori"]
			G[h]["fuori"] = ""
			eroe_mosso.emit(h, "", G[h]["pos"])
			nota("%s torna in gioco in %s." % [eroe_nome(h), Dati.nome(G[h]["pos"])], "eroe")
	for h in n():
		G[h]["usate"] = {"monumento": true}
		G[h]["lotta"] = false
		for x in G[h]["art"]:
			x["carico"] = true
	# le carte scoperte rimaste vanno in fondo ai mazzi e se ne scoprono di nuove
	for c in scop_c:
		mazzo_c.insert(0, c)
	scop_c = []
	for x in scop_art:
		mazzo_art.insert(0, x)
	scop_art = []
	for x in ev_scoperti:
		mazzo_ev.insert(0, x)
	ev_scoperti = []
	_riempi_scoperte()
	_scopri_eventi()
	await _fine_monumento_moduli(g)
	cambiato.emit()

## fine del turno Reworked: scarto fino al Comando, carte scoperte, vittoria
func _fine_turno_rw(g: int) -> void:
	await controlla_limite(g)
	_riempi_scoperte()
	cambiato.emit()
	controlla_vittoria(true)

## pesca dalle carte combattimento scoperte o dal mazzo (Reworked)
func _pesca_c_rw(g: int, k: int) -> int:
	var presi := 0
	var dal_mazzo := false
	for i in k:
		var da := "mazzo"
		if not dal_mazzo and not scop_c.is_empty():
			var opz := []
			for c in scop_c:
				opz.append({"k": c, "n": Dati.COMBATTIMENTO[c]["nome"], "img": c, "d": Dati.pulito(Dati.COMBATTIMENTO[c]["testo"])})
			opz.append({"k": "mazzo", "n": "Pesca dal mazzo", "img": "dorso_combattimento"})
			da = str(await chiedi(g, {"tipo": "scelta", "cosa": "pesca_c", "carte": true,
				"t": "Pesca una carta combattimento (%d di %d): una scoperta o dal mazzo? Se peschi dal mazzo non puoi più prendere le scoperte in questa azione." % [i + 1, k], "opz": opz}))
		if scop_c.has(da):
			scop_c.erase(da)
			G[g]["mano"].append(da)
			presi += 1
			continue
		dal_mazzo = true
		_rimescola(mazzo_c, scarti_c)
		if mazzo_c.is_empty():
			break
		G[g]["mano"].append(mazzo_c.pop_back())
		presi += 1
	return presi

## eroi che g può sfidare: nella sua regione, con almeno una Gloria; g deve avere meno di 3 infortuni
func _sfidabili(g: int) -> Array:
	var pos: String = G[g]["pos"]
	if pos == "" or infortuni(g) >= 3 or T.get("stanco", false):
		return []
	return eroi_in(pos).filter(func(h): return h != g and not G[h]["glorie"].is_empty())

## Sfida fra eroi (Reworked): chi rifiuta cede una Gloria, chi accetta combatte con Forza e carte
func sfida_eroe(g: int) -> void:
	var avv := _sfidabili(g)
	if avv.is_empty():
		return
	var h: int = avv[0]
	if avv.size() > 1:
		var opz := []
		for x in avv:
			opz.append({"k": str(x), "n": "%s (%d Glorie)" % [chi(x), G[x]["glorie"].size()]})
		h = int(await chiedi(g, {"tipo": "scelta", "cosa": "sfida_chi", "t": "Quale eroe sfidi?", "opz": opz}))
		if not avv.has(h):
			h = avv[0]
	var r: String = G[g]["pos"]
	nota("%s sfida %s in %s!" % [chi(g), chi(h), Dati.nome(r)], "battaglia")
	annuncio.emit("Sfida!", "%s contro %s" % [chi(g), chi(h)])
	var v = await chiedi(h, {"tipo": "scelta", "cosa": "sfida_accetta", "sfidante": g,
		"t": "%s ti sfida. Accetti il combattimento o cedi una Gloria?" % chi(g),
		"opz": [{"k": "si", "n": "Accetto la sfida"}, {"k": "no", "n": "Rifiuto e cedo una Gloria"}]})
	if v != "si":
		var t := await _scegli_gloria(g, h, true)
		nota("%s rifiuta la sfida e cede la Gloria della %s." % [chi(h), Dati.TERRE[t]["n"]], "gloria")
		await _passa_gloria(h, g, t)
		return
	# il difensore pesca 1 carta + 1 per ogni suo oplita nella regione
	await pesca_c(h, 1 + op(r, h), false)
	var forza := {g: attr(g, "forza") + (1 if ctrl(r) == g else 0), h: attr(h, "forza") + (1 if ctrl(r) == h else 0)}
	var giocate := {g: [], h: []}
	var passato := {g: false, h: false}
	scena.emit("battaglia", {"r": r, "att": g, "dif": h, "sfida": true})
	for x in [g, h]:
		if G[x]["tenute"].has("toro"):
			if await _sino(x, "toro", "Usi la carta «Cattura del Toro di Creta» per aggiungere 3 alla tua Forza?"):
				G[x]["tenute"].erase("toro")
				forza[x] += 3
				nota("%s scarta il Toro di Creta: +3." % chi(x), "carta")
		if ha_ben(x, "potenza_fuoco"):
			for a in G[x]["art"]:
				if a["carico"]:
					if await _sino(x, "potenza_fuoco", "Potenza di fuoco: usi l'artefatto «%s» per +2?" % Dati.ARTEFATTI[a["id"]]["n"]):
						a["carico"] = false
						forza[x] += 2
					break
	var turno_di_sfida := g
	for giri in 40:
		var x := turno_di_sfida
		var y := h if x == g else g
		if passato[g] and passato[h]:
			break
		if not passato[x]:
			var max_carte := attr(x, "velocita")
			var gioc: Array = G[x]["mano"].duplicate() if giocate[x].size() < max_carte else []
			var obbligo: bool = giocate[x].is_empty() and not gioc.is_empty()
			if gioc.is_empty():
				passato[x] = true
			else:
				var c = await chiedi(x, {"tipo": "sfida_gioca", "r": r, "att": g, "dif": h, "carte": gioc, "mie": giocate[x], "sue": giocate[y],
					"fa": _forza_sfida(forza[g], giocate[g]), "fd": _forza_sfida(forza[h], giocate[h]), "obbligo": obbligo, "passato_nemico": passato[y],
					"t": "Sfida: giochi una carta (conta solo il valore)%s? Forza: tu %d, %s %d." % [" (devi giocarne almeno una)" if obbligo else " o passi",
						_forza_sfida(forza[x], giocate[x]), chi(y), _forza_sfida(forza[y], giocate[y])]})
				if G[x]["mano"].has(c):
					G[x]["mano"].erase(c)
					scarto(c)
					giocate[x].append(c)
					scena.emit("carta", {"img": c, "g": x, "t": Dati.COMBATTIMENTO[c]["nome"]})
					nota("%s gioca %s (+%d)." % [chi(x), Dati.COMBATTIMENTO[c]["nome"], int(Dati.COMBATTIMENTO[c]["forza"])], "battaglia")
					cambiato.emit()
					await pausa(0.4)
				elif not obbligo:
					passato[x] = true
				else:
					var pr: String = G[x]["mano"][0]
					G[x]["mano"].erase(pr)
					scarto(pr)
					giocate[x].append(pr)
		turno_di_sfida = y
	var fg := _forza_sfida(forza[g], giocate[g])
	var fh := _forza_sfida(forza[h], giocate[h])
	nota("Sfida: %s %d, %s %d." % [chi(g), fg, chi(h), fh], "battaglia")
	if fg > fh:
		annuncio.emit("%s vince la sfida" % chi(g), "")
		var t := await _scegli_gloria(h, h, false, Dati.terra(r))
		await _passa_gloria(h, g, t)
		await _vinto_combattimento(g)
	elif fh > fg:
		annuncio.emit("%s vince la sfida" % chi(h), "")
		if G[g]["glorie"].is_empty():
			await infortunio(g, "sfida persa")
		else:
			var t := await _scegli_gloria(g, g, false, Dati.terra(r))
			await _passa_gloria(g, h, t)
		await _vinto_combattimento(h)
	else:
		nota("La sfida finisce in parità.", "battaglia")
	scena.emit("fine_battaglia", {"vin": g if fg > fh else h, "sfida": true})
	cambiato.emit()

func _forza_sfida(base_f: int, carte: Array) -> int:
	var k := base_f
	for c in carte:
		k += int(Dati.COMBATTIMENTO[c]["forza"])
	return k

func _vinto_combattimento(g: int) -> void:
	if ha_ben(g, "esperienza"):
		if await _sino(g, "esperienza", "Imparare dall'esperienza: peschi 1 carta combattimento?"):
			await pesca_c(g, 1)

## quale Gloria cede «da»: quella della Terra della sfida se ce l'ha, altrimenti sceglie «sceglie»
func _scegli_gloria(sceglie: int, da: int, sceglie_chi_vince: bool, terra := "") -> String:
	var gl: Array = G[da]["glorie"]
	if terra != "" and gl.has(terra):
		return terra
	if gl.size() == 1:
		return gl[0]
	var opz := []
	for t in gl:
		opz.append({"k": t, "n": "Gloria della " + Dati.TERRE[t]["n"]})
	var v = await chiedi(sceglie, {"tipo": "scelta", "cosa": "gloria_ceduta", "t": "Quale Segnalino Gloria %s?" % ("prendi" if sceglie_chi_vince else "cedi"), "opz": opz})
	return v if gl.has(v) else gl[0]

func _passa_gloria(da: int, a: int, t: String) -> void:
	if not G[da]["glorie"].has(t):
		return
	G[da]["glorie"].erase(t)
	glorie[t] = -1
	await prendi_gloria(a, t)

## premio dell'Oracolo di Delfi (Reworked): uno dei 7 premi, scelto a caso a inizio partita
func _oracolo_rw(g: int) -> void:
	nota("Oracolo di Delfi: %s" % Dati.pulito(premio_oracolo["testo"]), "tempio")
	match premio_oracolo["k"]:
		"monumento":
			var mons := []
			for m in MON:
				if int(MON[m]["liv"]) < 5:
					mons.append(m)
			if not mons.is_empty():
				var opz := []
				for m in mons:
					opz.append({"k": m, "n": "%s: al livello %d" % [Dati.MONUMENTI[m]["n"], int(MON[m]["liv"]) + 1]})
				var m = await chiedi(g, {"tipo": "scelta", "cosa": "monumento", "t": "Oracolo: quale monumento costruisci?", "opz": opz})
				if not mons.has(m):
					m = mons[0]
				MON[m]["liv"] = int(MON[m]["liv"]) + 1
				alza(g, Dati.MONUMENTI[m]["attr"])
				nota("%s alza il monumento di %s al livello %d." % [chi(g), Dati.MONUMENTI[m]["n"], MON[m]["liv"]], "titolo")
				await potere_monumento(g, m, int(MON[m]["liv"]))
				if int(MON[m]["liv"]) == 5 and attivazione.is_empty():
					attivazione = {"mon": m, "chi": g, "gettoni": 3}
		"attributi":
			var opz := []
			for a in Dati.ATTR:
				opz.append({"k": a, "n": "%s (%d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "attributo_no", "t": "Oracolo: quale attributo NON aumenti? (gli altri due salgono di 1)", "opz": opz})
			for a in Dati.ATTR:
				if a != v:
					alza(g, a)
		"azione":
			T["speciali"] += 1
		"carte":
			await pesca_c(g, maxi(0, limite_mano(g) - G[g]["mano"].size()), false)
		"artefatto":
			await scegli_artefatto(g, 1)
		"mostro":
			var mm := mostri_in_gioco()
			if not mm.is_empty():
				var opz := []
				for m in mm:
					opz.append({"k": m, "n": Dati.MOSTRI[m]["n"]})
				var m = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Oracolo: quale mostro fai agire?", "opz": opz})
				if not mm.has(m):
					m = mm[0]
				var vv = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_azione", "t": "Cosa fa %s?" % Dati.MOSTRI[m]["n"],
					"opz": [{"k": "muovi", "n": "Si muove"}, {"k": "calpesta", "n": "Calpesta (si muove e uccide 1 oplita)"}, {"k": "attacco", "n": "Attacco alla regione"}]})
				match vv:
					"attacco":
						await attacco_regione(g, m)
					"calpesta":
						await attiva_mostro(g, m)
					_:
						await muovi_mostro(g, m, 1)

## Scelta di Benedizioni (Reworked): ognuno, a partire da chi ha costruito, prende una delle benedizioni scoperte
## oppure un sacerdote; quelle rimaste prendono un cubetto rosso (chi le prende dopo pesca anche una carta combattimento)
func _scelta_benedizioni_rw(g: int) -> void:
	if X.has("ben_unico"):
		scelte_ben += 1
		annuncio.emit("Scelta di Benedizioni", "Inizia %s" % chi(g))
		await _scelta_variante(g)
		return
	scelte_ben += 1
	annuncio.emit("Scelta di Benedizioni", "Inizia %s (%d di %d)" % [chi(g), scelte_ben, int(Dati.E["MAX_SCELTE_BENEDIZIONI"])])
	nota("Scelta di Benedizioni (%d di %d)." % [scelte_ben, int(Dati.E["MAX_SCELTE_BENEDIZIONI"])], "ben")
	for i in n():
		var h := (g + i) % n()
		var opz := []
		for d in scop_ben:
			for x in scop_ben[d]:
				var b: String = x["id"]
				opz.append({"k": b, "n": Dati.BENEDIZIONI[b]["n"] + (" (+1 carta)" if x["cubo"] else ""), "img": b,
					"d": Dati.pulito(Dati.BENEDIZIONI[b]["testo"]), "dio": d})
		opz.append({"k": "sacerdote", "n": "Niente benedizione: prendo un sacerdote", "img": "sacerdote"})
		if opzione("potenziamenti") and G[h]["pot"].size() < 2:
			opz.append({"k": "potenzia", "n": "Niente benedizione: potenzio l'esercito"})
		var v = await chiedi(h, {"tipo": "scelta", "cosa": "benedizione", "carte": true, "t": "%s, scegli una benedizione scoperta (o un sacerdote)." % nome(h), "opz": opz})
		if v == "potenzia":
			await potenzia(h)
			continue
		var presa := {}
		for d in scop_ben:
			for x in scop_ben[d]:
				if x["id"] == v:
					presa = x
					scop_ben[d].erase(x)
					break
			if not presa.is_empty():
				break
		if presa.is_empty():
			dai_sacerdote(h)
			nota("%s rinuncia alla benedizione e prende un sacerdote." % chi(h), "ben")
			continue
		await prendi_benedizione(h, presa["id"])
		if presa["cubo"]:
			await pesca_c(h, 1)
		if G[h]["eroe"] == "cassandra":
			await _cassandra(h, presa)
	for d in scop_ben:
		for x in scop_ben[d]:
			x["cubo"] = true
	_riempi_benedizioni()
	cambiato.emit()

## Cassandra: dopo la Scelta può scambiare la sua benedizione con una scoperta dello stesso dio
func _cassandra(h: int, presa: Dictionary) -> void:
	# regolamento Reworked: dopo i rimpiazzi può scambiare la sua carta con una scoperta dello stesso mazzo
	var b: String = presa["id"]
	var d: String = Dati.BENEDIZIONI[b]["dio"]
	_riempi_benedizioni()
	var opz := [{"k": "no", "n": "Tengo «%s»" % Dati.BENEDIZIONI[b]["n"], "img": b}]
	for x in scop_ben.get(d, []):
		opz.append({"k": x["id"], "n": "Scambia con «%s»" % Dati.BENEDIZIONI[x["id"]]["n"], "img": x["id"], "d": Dati.pulito(Dati.BENEDIZIONI[x["id"]]["testo"])})
	if opz.size() == 1:
		return
	var v = await chiedi(h, {"tipo": "scelta", "cosa": "cassandra", "carte": true, "t": "Cassandra: scambi la tua benedizione con una scoperta dello stesso dio?", "opz": opz})
	for x in scop_ben[d]:
		if x["id"] == v:
			scop_ben[d].erase(x)
			scop_ben[d].append({"id": b, "cubo": false})
			G[h]["ben"].erase(b)
			await prendi_benedizione(h, v)
			nota("Cassandra scambia «%s» con «%s»." % [Dati.BENEDIZIONI[b]["n"], Dati.BENEDIZIONI[v]["n"]], "ben")
			return

func _caccia_rw(C: Dictionary) -> void:
	var g: int = C["g"]
	var m: String = C["m"]
	while C["esito"] == "":
		if ferite_scoperte(m).is_empty():
			if m == "kronos":
				await _crono_catena(C)
				if C["esito"] != "":
					break
				continue
			C["esito"] = "successo"
			break
		C["difeso"] = false
		await _attacco_mostro(C)
		if C["esito"] != "":
			break
		var fatte := await _attacco_eroe(C)
		if C["esito"] != "":
			break
		if ferite_scoperte(m).is_empty():
			if m == "kronos":
				await _crono_catena(C)
				if C["esito"] != "":
					break
				await pesca_c(g, 2 if C["difeso"] else 1, false)
				continue
			C["esito"] = "successo"
			break
		if fatte == 0:
			nota("%s non riesce a ferire %s: la caccia finisce." % [eroe_nome(g), Dati.MOSTRI[m]["n"]], "caccia")
			C["esito"] = "fallita"
			if infortuni(g) < 3:
				await infortunio(g, "caccia fallita")
			break
		await pesca_c(g, 2 if C["difeso"] else 1, false)
	if C["esito"] == "crono":
		await _crono_ucciso(C)
	elif m == "kronos":
		for i in C["inflitte"]:
			if i < MO[m]["ferite"].size():
				var h := int(MO[m]["ferite"][i][2])
				pass
		if not C["inflitte"].is_empty() and not X["kr_glorie"].is_empty():
			await prendi_gloria(g, X["kr_glorie"].pop_back())
	elif C["esito"] == "successo":
		await _premi_caccia_rw(C, true)
	else:
		await _premi_caccia_rw(C, false)
	scena.emit("fine_caccia", {"g": g, "m": m, "esito": C["esito"]})
	mazzo_a.append_array(scarti_a)
	scarti_a = []
	_mescola(mazzo_a)
	await controlla_limite(g)

func _premi_caccia_rw(C: Dictionary, successo: bool) -> void:
	var g: int = C["g"]
	var m: String = C["m"]
	var premi := []
	for i in C["inflitte"]:
		if i < MO[m]["ferite"].size():
			var pr: String = MO[m]["ferite"][i][1]
			if pr != "":
				premi.append(pr)
	if successo:
		var r: String = MO[m]["reg"]
		# trofeo a chi ha inflitto più ferite (a parità decide chi caccia: tiene per sé se è fra i primi)
		var conta := {}
		for f in MO[m]["ferite"]:
			var h := int(f[2])
			if h >= 0:
				conta[h] = conta.get(h, 0) + 1
		var mx := 0
		for h in conta:
			mx = maxi(mx, conta[h])
		if m == "ceto":
			_togli_ceto()
		var primi := conta.keys().filter(func(h): return conta[h] == mx)
		var chi_trofeo: int = g if primi.has(g) or primi.is_empty() else primi[0]
		MO[m]["reg"] = ""
		MO[m]["ucciso"] = true
		storia.append({"t": "mo", "m": m, "da": r, "a": ""})
		G[chi_trofeo]["trofei"].append(m)
		annuncio.emit("%s è stato ucciso!" % Dati.MOSTRI[m]["n"], chi(g))
		if chi_trofeo == g:
			nota("%s uccide %s! (%d mostri uccisi)" % [chi(g), Dati.MOSTRI[m]["n"], G[g]["trofei"].size()], "titolo")
		else:
			nota("%s uccide %s, ma il trofeo va a %s che gli ha inflitto più ferite." % [chi(g), Dati.MOSTRI[m]["n"], chi(chi_trofeo)], "titolo")
		mostro_mosso.emit(m, r, "")
		if m == "chirone":
			X["ch_mazzo"] = []
			X.erase("ch_attesa")
			for q in slot_imprese.duplicate():
				if Dati.IMPRESE[q].get("addestramento", false):
					slot_imprese.erase(q)
					for h in n():
						if G[h]["impresa"].get("id", "") == q:
							G[h]["impresa"] = {}
							G[h]["pos"] = r
		await prendi_gloria(g, Dati.terra(r))
		await _crono_dopo_trofeo(chi_trofeo)
		var art: String = str(Dati.MOSTRI[m].get("premio", ""))
		if Dati.ARTEFATTI.has(art):
			prendi_art(g, art)
		for pr in premi:
			await _premio_ferita(g, pr)
	elif not premi.is_empty():
		var pr: String = premi[0]
		if premi.has("A") and premi.has("P"):
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "premio_caccia", "t": "Caccia fallita: scegli un solo premio delle ferite inflitte.",
				"opz": [{"k": "P", "n": "1 sacerdote"}, {"k": "A", "n": "1 artefatto neutrale"}]})
			if v == "A" or v == "P":
				pr = v
		await _premio_ferita(g, pr)
	cambiato.emit()

func _premio_ferita(g: int, pr: String) -> void:
	match pr:
		"P":
			if sacerdoti_tot(g) < max_sacerdoti():
				dai_sacerdote(g)
				nota("%s prende un sacerdote come premio." % chi(g), "preghiera")
		"A":
			var scarichi: Array = G[g]["art"].filter(func(a): return not a["carico"])
			if not scarichi.is_empty() and await _sino(g, "ricarica", "Premio: invece di un artefatto neutrale ricarichi «%s»?" % Dati.ARTEFATTI[scarichi[0]["id"]]["n"]):
				scarichi[0]["carico"] = true
				nota("%s ricarica «%s»." % [chi(g), Dati.ARTEFATTI[scarichi[0]["id"]]["n"]], "art")
			else:
				await scegli_artefatto(g, 1)

# ================================================================== moduli opzionali del Reworked
func _prepara_moduli() -> void:
	X = {}
	if opzione("opportunita"):
		X["opp"] = Dati.E["OPPORTUNITA"].map(func(o): return o["id"])
	if opzione("sparta"):
		var sp: Array = Dati.E["SPARTA"]
		X["sparta"] = sp[rng.randi_range(0, sp.size() - 1)]["id"]
	if opzione("oricalco"):
		X["ori"] = []
		for r in R:
			if citta(r) > 0 and r != "laconia" and r != "troia":
				X["ori"].append(r)
		var co: Array = Dati.E["COSTRUTTI"].map(func(c): return c["id"])
		_mescola(co)
		X["mazzo_co"] = co
		X["scop_co"] = []
		_riempi_costrutti()
	if opzione("pandora") and MON.has("zeus"):
		var ca: Array = Dati.E["CALAMITA"].map(func(c): return c["id"])
		_mescola(ca)
		X["mazzo_cal"] = ca
		X["cal"] = ""
		mazzo_art.erase("vaso_pandora")
		scop_art.erase("vaso_pandora")
		_riempi_scoperte()
	if opzione("variante_benedizioni"):
		var tutte := []
		for d in mazzi_ben:
			tutte.append_array(mazzi_ben[d])
			for x in scop_ben[d]:
				tutte.append(x["id"])
			mazzi_ben[d] = []
			scop_ben[d] = []
		_mescola(tutte)
		X["ben_unico"] = tutte
	for da in MON.keys().filter(func(x): return attivo(x)):
		match da:
			"apollo":
				var mz: Array = Dati.E["MUSE"].map(func(x): return x["id"])
				_mescola(mz)
				X["muse_mazzo"] = mz
				X["muse_scop"] = [mz.pop_back(), mz.pop_back()]
			"efesto":
				var rel: Array = Dati.E["RELIQUIE"].filter(func(x): return not x.get("fulmine", false)).map(func(x): return x["id"])
				_mescola(rel)
				X["rel_mazzo"] = rel
				X["rel_scop"] = [rel.pop_back(), rel.pop_back(), rel.pop_back()]
				X["fulmini"] = Dati.E["RELIQUIE"].filter(func(x): return x.get("fulmine", false)).map(func(x): return x["id"])
			"atlante":
				_prepara_atlante()
	if MO.has("chirone"):
		var ch: Array = Dati.E["ADDESTRAMENTO_CHIRONE"].map(func(c): return c["id"])
		_mescola(ch)
		X["ch_mazzo"] = ch
	for g in n():
		G[g]["ori"] = 0
		G[g]["pot"] = []
		G[g]["templi_fatti"] = 0

static func dati_di(lista: String, id: String) -> Dictionary:
	for x in Dati.E[lista]:
		if x["id"] == id:
			return x
	return {}

func calamita(id: String) -> bool:
	return X.get("cal", "") == id

func sparta(id: String) -> bool:
	return X.get("sparta", "") == id and R.has("laconia")

func spartano(g: int) -> bool:
	return fort("laconia", g) > 0

func pot(g: int, i: int) -> bool:
	return G[g].get("pot", []).has(i)

func pot_col(g: int, col: String, i: int) -> bool:
	return G[g]["colore"] == col and pot(g, i)

# ------------------------------------------------------------------ opportunità
func opportunita_possibili(g: int) -> Array:
	var l := []
	if not X.has("opp") or attr(g, "velocita") < 2 or T.get("opp", false):
		return l
	for id in X["opp"]:
		var ok := false
		match id:
			"op_arruolamento":
				ok = not G[g]["mano"].is_empty() and not regioni_di(g).is_empty() and riserva(g) > 0
			"op_rinvigorimento":
				ok = int(G[g]["sac"]) > 0 and not G[g]["usate"].is_empty()
			"op_consiglio":
				ok = not G[g]["glorie"].is_empty()
			"op_sangue":
				ok = infortuni(g) <= 1 and G[g]["art"].any(func(a): return not a["carico"])
			"op_donazione":
				ok = not G[g]["art"].is_empty() and sacerdoti_tot(g) < max_sacerdoti()
		if ok:
			var o := dati_di("OPPORTUNITA", id)
			l.append({"k": "opp:" + id, "n": o["n"], "d": Dati.pulito(o["testo"]), "gruppo": "opp"})
	return l

func usa_opportunita(g: int, id: String) -> void:
	if not X.get("opp", []).has(id):
		return
	X["opp"].erase(id)
	T["opp"] = true
	nota("%s usa l'opportunità «%s»." % [chi(g), dati_di("OPPORTUNITA", id)["n"]], "carta")
	match id:
		"op_arruolamento":
			var v = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": 1, "max": 1, "t": "Quale carta scarti?"})
			var c: String = str(v[0]) if v is Array and not v.is_empty() else G[g]["mano"][0]
			scarta_c(g, c)
			await _recluta_in_una(g, 2, "Arruolamento d'emergenza")
		"op_rinvigorimento":
			G[g]["sac"] -= 1
			for i in 2:
				if G[g]["usate"].is_empty():
					break
				var opz := []
				for a in G[g]["usate"]:
					opz.append({"k": a, "n": Dati.AZIONI[a]["n"] if Dati.AZIONI.has(a) else a})
				var v = await chiedi(g, {"tipo": "scelta", "cosa": "vigore", "t": "Rinvigorimento: quale segnalino togli?", "opz": opz})
				G[g]["usate"].erase(v if G[g]["usate"].has(v) else G[g]["usate"].keys()[0])
		"op_consiglio":
			var t := await _scegli_gloria(g, g, false)
			G[g]["glorie"].erase(t)
			glorie[t] = -1
			await pesca_c(g, 2)
		"op_sangue":
			await infortunio(g, "Potere dal sangue")
			await infortunio(g, "Potere dal sangue")
			for a in G[g]["art"]:
				if not a["carico"]:
					a["carico"] = true
					nota("%s ricarica «%s»." % [chi(g), Dati.ARTEFATTI[a["id"]]["n"]], "art")
					break
		"op_donazione":
			var opz := []
			for a in G[g]["art"]:
				opz.append({"k": a["id"], "n": Dati.ARTEFATTI[a["id"]]["n"], "img": a["id"]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "scarta_art", "t": "Donazione al tempio: quale artefatto scarti?", "opz": opz})
			for a in G[g]["art"]:
				if a["id"] == v:
					G[g]["art"].erase(a)
					break
			dai_sacerdote(g)
	cambiato.emit()

# ------------------------------------------------------------------ oricalco e costrutti
func _riempi_costrutti() -> void:
	while X["scop_co"].size() < 3 and not X["mazzo_co"].is_empty():
		X["scop_co"].append(X["mazzo_co"].pop_back())

func _oricalco_inizio(g: int) -> void:
	if not X.has("ori"):
		return
	while int(G[g]["ori"]) > 0 and not fine:
		var opz := [{"k": "no", "n": "Basta così"}]
		for a in G[g]["art"]:
			if not a["carico"]:
				opz.append({"k": "ric:" + a["id"], "n": "Ricarica «%s» (1 oricalco)" % Dati.ARTEFATTI[a["id"]]["n"]})
		for c in X["scop_co"]:
			var co := dati_di("COSTRUTTI", c)
			if int(co["costo"]) <= int(G[g]["ori"]):
				opz.append({"k": "co:" + c, "n": "%s (%d oricalco)" % [co["n"], int(co["costo"])], "d": Dati.pulito(co["testo"])})
		if opz.size() == 1:
			return
		var v = str(await chiedi(g, {"tipo": "scelta", "cosa": "oricalco", "t": "Hai %d oricalco: ricarichi un artefatto o attivi un costrutto?" % int(G[g]["ori"]), "opz": opz}))
		if v.begins_with("ric:"):
			for a in G[g]["art"]:
				if a["id"] == v.substr(4) and not a["carico"]:
					a["carico"] = true
					G[g]["ori"] -= 1
					nota("%s spende 1 oricalco e ricarica «%s»." % [chi(g), Dati.ARTEFATTI[a["id"]]["n"]], "art")
					break
		elif v.begins_with("co:"):
			var c := v.substr(3)
			G[g]["ori"] -= int(dati_di("COSTRUTTI", c)["costo"])
			X["scop_co"].erase(c)
			await usa_costrutto(g, c)
		else:
			return
		cambiato.emit()

func usa_costrutto(g: int, c: String) -> void:
	nota("%s attiva il costrutto «%s»." % [chi(g), dati_di("COSTRUTTI", c)["n"]], "carta")
	scena.emit("carta", {"img": c, "g": g, "t": dati_di("COSTRUTTI", c)["n"]})
	var pos: String = G[g]["pos"]
	match c:
		"co_cavallo":
			var fonti := []
			for r in R:
				if op(r, g) - fort(r, g) > 0:
					for v in Dati.vicini(r):
						if citta(v) > 0 and not fonti.has(r):
							fonti.append(r)
			if fonti.is_empty():
				return
			var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "t": "Cavallo di Troia: quale esercito marcia?"})
			if not fonti.has(da):
				da = fonti[0]
			T["cavallo"] = true
			await _marcia_da(g, da, Dati.vicini(da).filter(func(v): return citta(v) > 0 and puo_entrare(g, v)))
			T["cavallo"] = false
		"co_catene":
			var mm := mostri_in_gioco()
			if mm.is_empty():
				return
			var opz := []
			for m in mm:
				opz.append({"k": m, "n": Dati.MOSTRI[m]["n"]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Catene di Prometeo: quale mostro incateni?", "opz": opz})
			X["catene"] = v if mm.has(v) else mm[0]
		"co_ali":
			var regs: Array = Dati.REGIONI.keys()
			var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Ali di Dedalo: dove metti il tuo eroe?"})
			if regs.has(v) and pos != "":
				G[g]["pos"] = v
				eroe_mosso.emit(g, pos, v)
		"co_ara":
			if int(G[g]["sac"]) <= 0:
				dai_sacerdote(g)
			T["ara"] = true
			await preghiera(g)
			T["ara"] = false
		"co_briglie":
			if pos == "" or mostri_in(pos).is_empty():
				return
			var m: String = mostri_in(pos)[0]
			var regs: Array = Dati.REGIONI.keys().filter(func(r): return r != "troia")
			var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Briglie di Atena: dove porti %s e il tuo eroe?" % Dati.MOSTRI[m]["n"]})
			if regs.has(v):
				G[g]["pos"] = v
				eroe_mosso.emit(g, pos, v)
				_sposta_mostro(m, v)
				await attacco_regione(g, m)
		"co_trono":
			if pos != "" and ctrl(pos) == -1:
				prendi_controllo(pos, g)
		"co_specchio":
			var bers := []
			for r in R:
				if fort(r, g) > 0:
					for v in Dati.vicini(r):
						if not altri_in(v, g).is_empty() and not bers.has(v):
							bers.append(v)
			if bers.is_empty():
				return
			var v = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": bers, "t": "Specchio di Archimede: dove uccidi fino a 2 opliti?"})
			if not bers.has(v):
				v = bers[0]
			await uccidi(v, altri_in(v, g)[0], 2, "Specchio di Archimede")
		"co_argo":
			var fonti := []
			for r in R:
				if op(r, g) - fort(r, g) > 0 and not Dati.REGIONI[r].get("mare", []).is_empty():
					fonti.append(r)
			if fonti.is_empty():
				return
			var da = await chiedi(g, {"tipo": "regione", "cosa": "esercito_da", "regioni": fonti, "t": "Argo: quale esercito salpa?"})
			if not fonti.has(da):
				da = fonti[0]
			await _marcia_da(g, da, Dati.REGIONI[da]["mare"].filter(func(v): return Dati.vicini(da).has(v) and puo_entrare(g, v)))
		"co_galatea":
			var opz := []
			for a in Dati.ORDINE_AZIONI:
				if a != "monumento" and not G[g]["usate"].has(a):
					opz.append({"k": a, "n": Dati.AZIONI[a]["n"]})
			if opz.is_empty():
				return
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "galatea", "t": "Galatea: quale azione speciale blocchi agli avversari?", "opz": opz})
			for h in n():
				if h != g:
					G[h]["usate"][v] = true
			nota("Galatea: gli avversari non possono fare «%s» fino al prossimo monumento." % Dati.AZIONI[v]["n"], "carta")
		"co_carro":
			if pos == "":
				return
			var regs: Array = Dati.vicini(pos)
			var v = await chiedi(g, {"tipo": "regione", "cosa": "eroe", "regioni": regs, "t": "Carro dei Cabiri: dove va il tuo eroe?"})
			if not regs.has(v):
				return
			G[g]["pos"] = v
			eroe_mosso.emit(g, pos, v)
			for m in mostri_in(v):
				var sc := ferite_scoperte(m)
				if sc.size() > 1:
					MO[m]["ferite"][sc[0]][2] = g
					nota("Il Carro dei Cabiri ferisce %s." % Dati.MOSTRI[m]["n"], "mostro")
				break
			var nem := altri_in(v, g)
			if not nem.is_empty():
				await uccidi(v, nem[0], 1, "Carro dei Cabiri")
	cambiato.emit()

func _raccogli_oricalco(g: int) -> void:
	var r: String = G[g]["pos"]
	if X.has("ori") and X["ori"].has(r):
		X["ori"].erase(r)
		G[g]["ori"] = int(G[g].get("ori", 0)) + 1
		nota("%s raccoglie l'oricalco in %s." % [chi(g), Dati.nome(r)], "art")

# ------------------------------------------------------------------ calamità (vaso di Pandora)
func _fine_monumento_moduli(g: int) -> void:
	if X.has("mazzo_cal"):
		await _scarta_calamita()
		# chi ha costruito prende il vaso di Pandora (anche da un altro giocatore)
		for h in n():
			if h != g:
				G[h]["art"] = G[h]["art"].filter(func(a): return a["id"] != "vaso_pandora")
		if artefatto(g, "vaso_pandora").is_empty() and Dati.ARTEFATTI.has("vaso_pandora"):
			prendi_art(g, "vaso_pandora", true)
		if not X["mazzo_cal"].is_empty():
			X["cal"] = X["mazzo_cal"].pop_back()
			var c := dati_di("CALAMITA", X["cal"])
			annuncio.emit("Calamità: %s" % c["n"], "")
			nota("Calamità: %s - %s" % [c["n"], Dati.pulito(c["testo"])], "mostro")
			scena.emit("carta", {"img": X["cal"], "g": -1, "t": c["n"]})
			await _rivela_calamita(g, X["cal"])
	if X.has("scop_co"):
		_riempi_costrutti()
	# potenziamento a chi controlla più città
	if opzione("potenziamenti"):
		var conta := {}
		var mx := 0
		for h in n():
			var k := 0
			for r in regioni_di(h):
				if citta(r) > 0:
					k += 2 if (r == "laconia" or r == "troia") else 1
			conta[h] = k
			mx = maxi(mx, k)
		if mx > 0:
			for h in n():
				if conta[h] == mx:
					await potenzia(h)
	# Sparta: «I più giovani alle armi»
	if sparta("sp_giovani"):
		for h in n():
			if spartano(h) and int(G[h]["sac"]) > 0 and riserva(h) > 0:
				if await _sino(h, "sp_giovani", "I più giovani alle armi: sacrifichi 1 sacerdote per reclutare 4 opliti in una tua regione?"):
					G[h]["sac"] -= 1
					await _recluta_in_una(h, 4, "I più giovani alle armi")

func _rivela_calamita(g: int, id: String) -> void:
	match id:
		"ca_mostri":
			for m in mostri_in_gioco():
				for f in MO[m]["ferite"]:
					f[2] = -1
			X["furia"] = true
		"ca_tempeste":
			for r in R:
				if not Dati.REGIONI[r].get("mare", []).is_empty():
					for h in altri_in(r, -99):
						await uccidi(r, h, 1, "Tempeste")
						break
		"ca_paura":
			for m in mostri_in_gioco():
				var r: String = MO[m]["reg"]
				for h in altri_in(r, -99):
					await ritirata(h, r, [])
		"ca_terremoto":
			for r in R:
				for h in R[r]["fort"].keys():
					var k := fort(r, int(h))
					if k > 0:
						R[r]["fort"].erase(h)
						await uccidi(r, int(h), k, "Terremoto")
			for h in n():
				G[h]["usate"]["reclutamento"] = true
	cambiato.emit()

func _scarta_calamita() -> void:
	var id: String = X.get("cal", "")
	X["cal"] = ""
	match id:
		"ca_ira":
			for h in n():
				if not G[h]["ben"].is_empty():
					var opz := []
					for b in G[h]["ben"]:
						opz.append({"k": b, "n": Dati.BENEDIZIONI[b]["n"]})
					var v = await chiedi(h, {"tipo": "scelta", "cosa": "scarta_ben", "t": "Ira degli dei: quale benedizione perdi?", "opz": opz})
					G[h]["ben"].erase(v if G[h]["ben"].has(v) else G[h]["ben"][0])
		"ca_rivolta":
			X["cal"] = "ca_rivolta"
			for r in R:
				var c := ctrl(r)
				if c >= 0 and popolazione(r, c) > op(r, c):
					R[r]["ctrl"] = -1
					nota("Rivolta popolare: %s torna neutrale." % Dati.nome(r), "ctrl")
			X["cal"] = ""
		"ca_energia":
			for h in n():
				for a in G[h]["art"]:
					a["carico"] = false
	cambiato.emit()

func _peste(g: int) -> void:
	if not calamita("ca_peste") or G[g].get("immune", false):
		return
	var opz := []
	if sul_tabellone(g) > 0:
		opz.append({"k": "oplita", "n": "Uccido 1 mio oplita"})
	if infortuni(g) < 3:
		opz.append({"k": "inf", "n": "Il mio eroe subisce 1 infortunio"})
	if opz.is_empty():
		return
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "peste", "t": "Peste: cosa sacrifichi?", "opz": opz})
	if v == "inf" or sul_tabellone(g) == 0:
		await infortunio(g, "Peste")
	else:
		var regs := regioni_con_opliti(g)
		var r = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": regs, "t": "Peste: dove muore il tuo oplita?"})
		if not regs.has(r):
			r = regs[0]
		await uccidi(r, g, 1, "Peste")

func regioni_con_opliti(g: int) -> Array:
	var l := []
	for r in R:
		if op(r, g) > 0:
			l.append(r)
	return l

# ------------------------------------------------------------------ potenziamenti dell'esercito
func potenzia(g: int) -> void:
	var p: Array = G[g]["pot"]
	if p.size() >= 2:
		return
	var testi: Array = Dati.E["POTENZIAMENTI"].get(G[g]["colore"], [])
	if testi.is_empty():
		return
	var i := 0
	if p.size() == 1:
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "potenziamento", "t": "Secondo potenziamento dell'esercito: quale scegli?",
			"opz": [{"k": "1", "n": Dati.pulito(testi[1])}, {"k": "2", "n": Dati.pulito(testi[2])}]})
		i = 2 if str(v) == "2" else 1
	p.append(i)
	nota("%s potenzia l'esercito: %s" % [chi(g), Dati.pulito(testi[i])], "titolo")
	cambiato.emit()

# ------------------------------------------------------------------ variante della Scelta di Benedizioni
func _scelta_variante(g: int) -> void:
	for i in n():
		var h := (g + i) % n()
		var k := 2 + int(G[h].get("templi_fatti", 0))
		var carte := []
		for j in k:
			if X["ben_unico"].is_empty():
				break
			carte.append(X["ben_unico"].pop_back())
		var opz := []
		for b in carte:
			opz.append({"k": b, "n": Dati.BENEDIZIONI[b]["n"], "img": b, "d": Dati.pulito(Dati.BENEDIZIONI[b]["testo"]), "dio": Dati.BENEDIZIONI[b]["dio"]})
		opz.append({"k": "sacerdote", "n": "Niente benedizione: prendo un sacerdote"})
		if opzione("potenziamenti") and G[h]["pot"].size() < 2:
			opz.append({"k": "potenzia", "n": "Niente benedizione: potenzio l'esercito"})
		var v = await chiedi(h, {"tipo": "scelta", "cosa": "benedizione", "carte": true, "t": "%s, scegli una delle %d benedizioni pescate." % [nome(h), carte.size()], "opz": opz})
		if carte.has(v):
			carte.erase(v)
			await prendi_benedizione(h, v)
		elif v == "potenzia":
			await potenzia(h)
		else:
			dai_sacerdote(h)
		for b in carte:
			X["ben_unico"].insert(0, b)

# ------------------------------------------------------------------ variante «caccia a Crono»
func _crono_dopo_trofeo(g: int) -> void:
	if not opzione("kronos") or X.has("kr_catene") or G[g]["trofei"].size() < 2:
		return
	var cat: Array = Dati.E["CATENE"].filter(func(c): return c["id"] != "kr_ira").map(func(c): return c["id"])
	_mescola(cat)
	cat = cat.slice(0, 4)
	if n() >= 4:
		cat.append("kr_ira")
	X["kr_catene"] = cat
	X["kr_ferite"] = {}
	X["kr_glorie"] = []
	var dove := []
	for e in ev_scoperti:
		dove.append(_evento_rw(e)["regione"])
	if dove.is_empty():
		dove = R.keys().filter(func(r): return r != "troia")
	var r = await chiedi(g, {"tipo": "regione", "cosa": "crono", "regioni": dove, "t": "Hai 2 trofei: dove si risveglia Crono? (una regione degli eventi scoperti)"})
	if not dove.has(r):
		r = dove[0]
	MO["kronos"] = {"reg": r, "ferite": [], "evol": [], "ucciso": false}
	_carica_catena()
	annuncio.emit("Crono si risveglia!", Dati.nome(r))
	nota("Crono si risveglia in %s: solo chi lo uccide vince come Ammazzamostri." % Dati.nome(r), "titolo")
	mostro_mosso.emit("kronos", "", r)
	cambiato.emit()

func _carica_catena() -> void:
	var c := Motore.dati_di("CATENE", X["kr_catene"][0])
	MO["kronos"]["ferite"] = c["ferite"].map(func(a): return [a, "", -1])
	nota("Catena di Crono: «%s» (ferite: %s)." % [c["n"], ", ".join(c["ferite"].map(func(a): return Dati.NOMI_ARMI.get(a, a)))], "mostro")

## una catena è stata spezzata durante la caccia: chi la completa la tiene, poi si rivela la prossima
func _crono_catena(C: Dictionary) -> void:
	var g: int = C["g"]
	for f in MO["kronos"]["ferite"]:
		var h := int(f[2])
		if h >= 0:
			X["kr_ferite"][h] = int(X["kr_ferite"].get(h, 0)) + 1
	var id: String = X["kr_catene"].pop_front()
	if not G[g].has("kr_carte"):
		G[g]["kr_carte"] = []
	G[g]["kr_carte"].append(id)
	nota("%s spezza la catena «%s» e la tiene." % [eroe_nome(g), Motore.dati_di("CATENE", id)["n"]], "caccia")
	if not X["kr_glorie"].is_empty():
		var t: String = X["kr_glorie"].pop_back()
		await prendi_gloria(g, t)
	if X["kr_catene"].is_empty():
		C["esito"] = "crono"
		return
	_carica_catena()
	C["inflitte"] = []
	var pas: String = Motore.dati_di("CATENE", X["kr_catene"][0])["passivo"]
	var sx := (g + 1) % n()
	if pas != "":
		nota("Effetto della nuova catena: %s" % Dati.E["PASSIVI_CRONO"][pas], "mostro")
	match pas:
		"movimento":
			await attiva_mostro(sx, "kronos")
			C["esito"] = "fallita_senza"
		"monumento":
			var mons := MON.keys().filter(func(m): return int(MON[m]["liv"]) >= 2 and int(MON[m]["liv"]) <= 4)
			if not mons.is_empty():
				var opz := []
				for m in mons:
					opz.append({"k": m, "n": "%s (livello %d)" % [Dati.MONUMENTI[m]["n"], int(MON[m]["liv"])]})
				var v = await chiedi(sx, {"tipo": "scelta", "cosa": "monumento", "t": "Crono: quale monumento perde un livello?", "opz": opz})
				if not mons.has(v):
					v = mons[0]
				MON[v]["liv"] = int(MON[v]["liv"]) - 1
		"terrore":
			var opz := []
			for a in Dati.ATTR:
				if base(g, a) > 1:
					opz.append({"k": a, "n": "%s (%d)" % [Dati.NOMI_ATTR[a], base(g, a)]})
			if not opz.is_empty():
				var v = await chiedi(sx, {"tipo": "scelta", "cosa": "perdi_attr", "t": "Terrore di Crono: quale attributo di %s scende?" % eroe_nome(g), "opz": opz})
				if Dati.ATTR.has(v):
					alza(g, v, -1)
	cambiato.emit()

func _crono_ucciso(C: Dictionary) -> void:
	var g: int = C["g"]
	var r: String = MO["kronos"]["reg"]
	MO["kronos"]["reg"] = ""
	MO["kronos"]["ucciso"] = true
	mostro_mosso.emit("kronos", r, "")
	var mx := -1
	var vin := g
	for h in X["kr_ferite"]:
		var k := int(X["kr_ferite"][h])
		if k > mx or (k == mx and G[int(h)]["trofei"].size() > G[vin]["trofei"].size()):
			mx = k
			vin = int(h)
	annuncio.emit("Crono è caduto!", chi(vin))
	nota("Crono è ucciso: vince %s, che gli ha inflitto più ferite (%d)." % [chi(vin), mx], "titolo")
	vinci(vin, "ammazzamostri")

## potere attivo delle catene prese
func catene_possibili(g: int) -> Array:
	var l := []
	for id in G[g].get("kr_carte", []):
		var c := Motore.dati_di("CATENE", id)
		l.append({"k": "carta:" + id, "n": c["n"], "d": Dati.pulito(c["attivo"]), "gruppo": "carta"})
	return l

func usa_catena(g: int, id: String) -> void:
	G[g]["kr_carte"].erase(id)
	nota("%s usa la catena «%s»." % [chi(g), Motore.dati_di("CATENE", id)["n"]], "carta")
	match id:
		"kr_scosse":
			var opz := []
			for t in Dati.ORDINE_TERRE:
				opz.append({"k": t, "n": Dati.TERRE[t]["n"]})
			var t = await chiedi(g, {"tipo": "scelta", "cosa": "terra_crono", "t": "Scosse sotterranee: quale Terra colpisci?", "opz": opz})
			if Dati.TERRE.has(t):
				for r in Dati.TERRE[t]["r"]:
					if R.has(r):
						await uccidi_in(r, 1, g, "Scosse sotterranee")
		"kr_gaia":
			var mm := mostri_in_gioco()
			if not mm.is_empty():
				var opz := []
				for m in mm:
					opz.append({"k": m, "n": Dati.MOSTRI[m]["n"]})
				var m = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Il dono di Gaia: a chi guarisci 2 ferite?", "opz": opz})
				if mm.has(m):
					var k := 0
					for f in MO[m]["ferite"]:
						if int(f[2]) >= 0 and k < 2:
							f[2] = -1
							k += 1
		"kr_diluvio":
			var k := 2
			for r in ["calcidica", "creta", "eubea"]:
				if k > 0 and R.has(r) and not altri_in(r, g).is_empty():
					await uccidi(r, altri_in(r, g)[0], 1, "Diluvio")
					k -= 1
		"kr_falce":
			if MO.has("kronos") and MO["kronos"]["reg"] != "":
				var regs := Dati.vicini(MO["kronos"]["reg"]).filter(func(r): return r != "troia")
				var r = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": regs, "t": "Falce: quale regione confinante con Crono colpisci?"})
				if regs.has(r):
					for h in altri_in(r, -99):
						await uccidi(r, h, op(r, h), "Falce")
					R[r]["tempio"] = false
		"kr_popolo":
			var regs := R.keys().filter(func(r): return ctrl(r) >= 0 and altri_in(r, -99).is_empty())
			if not regs.is_empty():
				var r = await chiedi(g, {"tipo": "regione", "cosa": "uccidi", "regioni": regs, "t": "Il popolo insorge: quale regione torna neutrale?"})
				if regs.has(r):
					R[r]["ctrl"] = -1
		"kr_richiamo":
			var liberi := MO.keys().filter(func(m): return m != "kronos" and MO[m]["reg"] == "" and not MO[m]["ucciso"])
			if not liberi.is_empty() and MO.has("kronos") and MO["kronos"]["reg"] != "":
				var opz := []
				for m in liberi:
					opz.append({"k": m, "n": Dati.MOSTRI[m]["n"]})
				var m = await chiedi(g, {"tipo": "scelta", "cosa": "mostro_scegli", "t": "Richiamo: quale mostro arriva?", "opz": opz})
				var regs := Dati.vicini(MO["kronos"]["reg"]).filter(func(r): return r != "troia")
				var r = await chiedi(g, {"tipo": "regione", "cosa": "mostro", "regioni": regs, "t": "Dove lo metti?"})
				if liberi.has(m) and regs.has(r):
					MO[m]["reg"] = r
					mostro_mosso.emit(m, "", r)
		"kr_ira":
			T["speciali"] += 1
	cambiato.emit()

# ================================================================== dei in modalità attiva
func attivo(d: String) -> bool:
	return Dati.MONUMENTI.has(d) and Dati.MONUMENTI[d].get("attivo", false)

func dio_attivo() -> String:
	for m in MON:
		if Dati.MONUMENTI[m].get("attivo", false):
			return m
	return ""

func flotta(g: int) -> int:
	var k := 0
	for r in Dati.PORTI:
		if R.has(r) and ctrl(r) == g:
			k += 1
	return mini(5, k)

func potere_attivo(g: int, m: String) -> void:
	match m:
		"zeus":
			var opz := [{"k": "carte", "n": "Pesca fino a 3 carte combattimento"}]
			if X.get("cal", "") != "":
				opz.append({"k": "immune", "n": "Ignora la calamità finché il sacerdote resta su Zeus"})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "zeus_attivo", "t": "Zeus attivo: cosa scegli?", "opz": opz})
			if v == "immune":
				G[g]["immune"] = true
				nota("%s ignora la calamità in corso." % chi(g), "preghiera")
			else:
				await pesca_c(g, maxi(0, mini(3, limite_mano(g) - G[g]["mano"].size() + 3)), false)
		"atena":
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "atena_attiva", "t": "Atena attiva: cosa scegli?",
				"opz": [{"k": "recluta", "n": "Recluta fino a 3 opliti in una tua regione"}, {"k": "potenzia", "n": "Potenzia l'esercito"}]})
			if v == "potenzia" and G[g].get("pot", []).size() < 2:
				if not G[g].has("pot"):
					G[g]["pot"] = []
				await potenzia(g)
			else:
				await _recluta_in_una(g, 3, "Atena")
		"ermes":
			var opz := [{"k": "esercito", "n": "Muovi un esercito fino a 3 regioni"}]
			for d in ["zeus", "atena", "poseidone", "ade", "efesto", "atlante"]:
				if not MON.has(d):
					opz.append({"k": d, "n": "Chiedi il favore di %s" % Dati.E["DEI"][d]["n"],
						"d": {"zeus": "Prendi il Fulmine di Zeus (carico).", "atena": "Potenzia l'esercito (una volta sola).",
							"poseidone": "Costruisci un porto (2 la prima volta).", "ade": "Apri una Porta degli Inferi (2 la prima volta) in una Terra che non ne ha, poi agiscono i mostri.", "efesto": "Prendi 2 oricalco.", "atlante": "Prendi 2 mele d'oro."}[d]})
			var v = await chiedi(g, {"tipo": "scelta", "cosa": "ermes_attivo", "t": "Ermes attivo: cosa scegli?", "opz": opz})
			match v:
				"zeus":
					for h in n():
						G[h]["art"] = G[h]["art"].filter(func(a): return a["id"] != "tuono")
					prendi_art(g, "tuono", true)
				"atena":
					if not G[g].has("pot"):
						G[g]["pot"] = []
					if G[g]["pot"].is_empty():
						await potenzia(g)
				"poseidone":
					var k := 2 if not X.get("porti_costruiti", false) else 1
					X["porti_costruiti"] = true
					for i in k:
						var regs := R.keys().filter(func(r): return not Dati.PORTI.has(r) and not Dati.REGIONI[r].get("mare", []).is_empty() \
							and not Dati.vicini(r).any(func(x): return Dati.PORTI.has(x)))
						if regs.is_empty():
							break
						var r = await chiedi(g, {"tipo": "regione", "cosa": "porto", "regioni": regs, "t": "Favore di Poseidone: dove costruisci un porto?"})
						if not regs.has(r):
							r = regs[0]
						Dati.PORTI.append(r)
						if not X.has("porti_nuovi"):
							X["porti_nuovi"] = []
						X["porti_nuovi"].append(r)
						nota("Nasce un porto in %s." % Dati.nome(r), "preghiera")
				"ade":
					if not X.has("porte"):
						X["porte"] = []
					var k := 2 if X["porte"].is_empty() else 1
					for i in k:
						var con = X["porte"].map(func(p): return Dati.REGIONI[p["r"]].get("terra", ""))
						var regs := R.keys().filter(func(r): return Dati.REGIONI[r].has("terra") and not con.has(Dati.terra(r)))
						if regs.is_empty():
							break
						var r = await chiedi(g, {"tipo": "regione", "cosa": "apri_inferi", "regioni": regs, "t": "Favore di Ade: dove apri una Porta degli Inferi?"})
						if not regs.has(r):
							r = regs[0]
						X["porte"].append({"r": r, "sigillo": false, "op": {}})
						nota("Si apre una Porta degli Inferi in %s." % Dati.nome(r), "preghiera")
						cambiato.emit()
					await _fase_eventi_rw(g)
				"efesto":
					G[g]["ori"] = int(G[g].get("ori", 0)) + 2
					nota("%s prende 2 oricalco." % chi(g), "preghiera")
				"atlante":
					G[g]["mele"] = int(G[g].get("mele", 0)) + 2
					nota("%s prende 2 mele d'oro." % chi(g), "preghiera")
				_:
					await muovi_esercito(g, 3, "Ermes")
		"poseidone":
			var k := flotta(g)
			var regs := regioni_di(g).filter(func(r): return Dati.PORTI.has(r))
			if k > 0 and not regs.is_empty():
				var r = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "Poseidone: in quale tuo porto recluti %d opliti (la tua flotta)?" % k})
				if not regs.has(r):
					r = regs[0]
				await recluta(g, r, k)
			else:
				nota("%s non controlla porti: Poseidone non recluta nulla." % chi(g), "preghiera")
		"apollo":
			await _prendi_musa(g)
		"efesto":
			await _riforgia(g)
		"ade":
			nota("Il sacerdote su Ade aumenta di 1 la tua Risurrezione.", "preghiera")
		"atlante":
			nota("Chi ha più sacerdoti da Atlante al Costruisci Monumento prende una mela d'oro.", "preghiera")
	cambiato.emit()

# ------------------------------------------------------------------ Apollo: le Muse
func _prendi_musa(g: int) -> void:
	if not X.has("muse_mazzo"):
		var mz: Array = Dati.E["MUSE"].map(func(x): return x["id"])
		_mescola(mz)
		X["muse_mazzo"] = mz
		X["muse_scop"] = []
	while X["muse_scop"].size() < 2 and not X["muse_mazzo"].is_empty():
		X["muse_scop"].append(X["muse_mazzo"].pop_back())
	if X["muse_scop"].is_empty():
		return
	var opz := []
	for id in X["muse_scop"]:
		var mu := Motore.dati_di("MUSE", id)
		opz.append({"k": id, "n": mu["n"], "d": Dati.pulito(mu["testo"]), "img": id})
	var tiene: bool = not G[g].get("musa", {}).is_empty()
	if tiene:
		opz.append({"k": "no", "n": "Tengo la mia Musa"})
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "musa", "carte": true, "t": "Apollo: quale Musa prendi?", "opz": opz})
	if not X["muse_scop"].has(v):
		return
	var r: String = G[g]["pos"]
	if tiene:
		X["muse_mazzo"].append(G[g]["musa"]["id"])
		r = G[g]["musa"]["reg"]
	X["muse_scop"].erase(v)
	X["muse_mazzo"].append_array(X["muse_scop"])
	X["muse_scop"] = []
	_mescola(X["muse_mazzo"])
	G[g]["musa"] = {"id": v, "reg": r}
	nota("%s prende la Musa %s, in %s." % [chi(g), Motore.dati_di("MUSE", v)["n"], Dati.nome(r)], "preghiera")

## la Musa attiva nella Terra della regione r ("" se nessuna o annullata da Talia)
func musa_in(id: String, r: String) -> int:
	if not Dati.REGIONI.has(r) or not Dati.REGIONI[r].has("terra"):
		return -1
	var t := Dati.terra(r)
	var talia := -1
	for h in n():
		var mu: Dictionary = G[h].get("musa", {})
		if not mu.is_empty() and mu["id"] == "talia" and Dati.REGIONI.has(mu["reg"]) and Dati.terra(mu["reg"]) == t:
			talia = h
	for h in n():
		var mu: Dictionary = G[h].get("musa", {})
		if not mu.is_empty() and mu["id"] == id and Dati.REGIONI.has(mu["reg"]) and Dati.terra(mu["reg"]) == t:
			if talia >= 0 and talia != h:
				return -1
			return h
	return -1

func _muovi_musa(g: int) -> void:
	var mu: Dictionary = G[g].get("musa", {})
	if mu.is_empty():
		return
	var opz := [{"k": "no", "n": "La Musa resta in %s" % Dati.nome(mu["reg"])}, {"k": "muovi", "n": "Muovi la Musa"}]
	if mu["id"] == "erato" and musa_in("erato", mu["reg"]) == g and riserva(g) > 0:
		opz.append({"k": "erato", "n": "Erato: recluta 1 oplita in una tua regione di questa Terra"})
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "musa_muovi", "t": "La tua Musa (%s):" % Motore.dati_di("MUSE", mu["id"])["n"], "opz": opz})
	if v == "muovi":
		var regs := Dati.entro(mu["reg"], attr(g, "velocita"), not Dati.PORTI.is_empty())
		var r = await chiedi(g, {"tipo": "regione", "cosa": "musa", "regioni": regs, "t": "Dove va la tua Musa?"})
		if regs.has(r):
			mu["reg"] = r
			nota("La Musa di %s va in %s." % [chi(g), Dati.nome(r)], "eroe")
	elif v == "erato":
		var t := Dati.terra(mu["reg"])
		var regs := regioni_di(g).filter(func(r): return Dati.REGIONI[r].get("terra", "") == t)
		if not regs.is_empty():
			var r = await chiedi(g, {"tipo": "regione", "cosa": "recluta", "regioni": regs, "t": "Erato: dove recluti 1 oplita?"})
			if regs.has(r):
				await recluta(g, r, 1)

# ------------------------------------------------------------------ Efesto: riforgiare le carte in Reliquie
func _riforgia(g: int) -> void:
	if not X.has("rel_mazzo"):
		var rel: Array = Dati.E["RELIQUIE"].filter(func(x): return not x.get("fulmine", false)).map(func(x): return x["id"])
		_mescola(rel)
		X["rel_mazzo"] = rel
		X["rel_scop"] = []
		X["fulmini"] = Dati.E["RELIQUIE"].filter(func(x): return x.get("fulmine", false)).map(func(x): return x["id"])
	while X["rel_scop"].size() < 3 and not X["rel_mazzo"].is_empty():
		X["rel_scop"].append(X["rel_mazzo"].pop_back())
	var opz := []
	for id in X["rel_scop"]:
		var re := Motore.dati_di("RELIQUIE", id)
		var serve: String = re["arma"]
		for k in Dati.E["RIFORGIA"]:
			if Dati.E["RIFORGIA"][k] == id:
				serve = k
		var c = G[g]["mano"].filter(func(x): return not G[g].get("addestr", []).has(x) and Dati.COMBATTIMENTO[x]["arma"] == serve)
		if not c.is_empty():
			opz.append({"k": id + "|" + c[0], "n": "%s (scarti %s)" % [re["n"], Dati.COMBATTIMENTO[c[0]]["nome"]], "d": Dati.pulito(re["testo"]), "img": id})
	var ha_fulmine = G[g].get("addestr", []).any(func(x): return str(x).begins_with("re_fulmine"))
	if not ha_fulmine and not X["fulmini"].is_empty():
		opz.append({"k": X["fulmini"][0] + "|", "n": "Un Fulmine (senza scartare carte)", "img": X["fulmini"][0]})
	if opz.is_empty():
		nota("%s non ha carte da riforgiare." % chi(g), "preghiera")
		return
	opz.append({"k": "no", "n": "Non riforgio"})
	var v = str(await chiedi(g, {"tipo": "scelta", "cosa": "riforgia", "carte": true, "t": "Efesto: riforgi una carta combattimento in una Reliquia?", "opz": opz}))
	if v == "no" or not v.contains("|"):
		return
	var id := v.get_slice("|", 0)
	var c := v.get_slice("|", 1)
	if c != "":
		scarta_c(g, c)
	X["rel_scop"].erase(id)
	X["fulmini"].erase(id)
	if not G[g].has("addestr"):
		G[g]["addestr"] = []
	G[g]["addestr"].append(id)
	G[g]["mano"].append(id)
	nota("%s forgia «%s»." % [chi(g), Motore.dati_di("RELIQUIE", id)["n"]], "preghiera")
	while X["rel_scop"].size() < 3 and not X["rel_mazzo"].is_empty():
		X["rel_scop"].append(X["rel_mazzo"].pop_back())

# ------------------------------------------------------------------ Ade attivo: gli Inferi e le Porte
func _prepara_ade() -> void:
	X["inferi"] = {}
	X["porte"] = []
	for g in n():
		X["inferi"][g] = 5
		if G[g]["pos"] != "":
			var r: String = G[g]["pos"]
			if al_tavolo() >= 6 and r == "troia":
				r = "messenia"
			X["porte"].append({"r": r, "sigillo": false, "op": {}})
	X["porte"].append({"r": "epiro" if al_tavolo() == 2 else "messenia", "sigillo": false, "op": {}})
	nota("Ade è attivo: ogni giocatore ha 5 opliti negli Inferi e le Porte sono aperte.", "titolo")

func risurrezione_valore(g: int) -> int:
	var k := 0
	for p in X.get("porte", []):
		if not p["sigillo"] and ctrl(p["r"]) == g:
			k += 1
	if MON.has("ade"):
		k += MON["ade"]["sac"].count(g)
	return k

func porte_in(r: String) -> Array:
	return X.get("porte", []).filter(func(p): return p["r"] == r)

func risurrezione(g: int) -> void:
	var k := mini(risurrezione_valore(g), int(X["inferi"].get(g, 0)))
	while k > 0:
		var libere := []
		for i in X["porte"].size():
			var p: Dictionary = X["porte"][i]
			var tot := 0
			for h in p["op"]:
				tot += int(p["op"][h])
			if tot < 4 and (not p["sigillo"] or ctrl(p["r"]) == g) and not libere.has(p["r"]):
				libere.append(p["r"])
		if libere.is_empty():
			break
		var r = await chiedi(g, {"tipo": "regione", "cosa": "porta", "regioni": libere, "annulla": true, "t": "Risurrezione: su quale Porta degli Inferi metti un oplita (ne restano %d)?" % k})
		if not libere.has(r):
			break
		for p in X["porte"]:
			if p["r"] == r:
				p["op"][g] = int(p["op"].get(g, 0)) + 1
				break
		X["inferi"][g] -= 1
		k -= 1
		nota("%s richiama un oplita dagli Inferi sulla Porta di %s." % [chi(g), Dati.nome(r)], "recluta")
		cambiato.emit()
	# l'eroe sulla Porta: libera i nemici, risveglia i suoi
	var pos: String = G[g]["pos"]
	for p in porte_in(pos):
		for h in p["op"].keys():
			var q := int(p["op"][h])
			if q <= 0:
				continue
			p["op"].erase(h)
			if int(h) == g:
				metti_opliti(pos, g, q)
				nota("%d oplit%s di %s si risvegliano in %s." % [q, "a" if q == 1 else "i", chi(g), Dati.nome(pos)], "recluta")
				if not altri_in(pos, g).is_empty():
					await battaglie(g, [[pos, pos]])
				else:
					aggiorna_controllo(pos, g)
			else:
				nota("%s libera dalla Porta %d oplit%s di %s." % [eroe_nome(g), q, "a" if q == 1 else "i", chi(int(h))], "muovi")
	cambiato.emit()

func sigilla_porta(g: int) -> void:
	for p in porte_in(G[g]["pos"]):
		if not p["sigillo"]:
			G[g]["sac"] -= 1
			p["sigillo"] = true
			p["op"] = {}
			nota("%s sacrifica un sacerdote e sigilla la Porta di %s con un Guerriero di Ade." % [chi(g), Dati.nome(p["r"])], "preghiera")
			break
	cambiato.emit()

func apri_porta(g: int) -> void:
	var arte: Array = G[g]["art"].filter(func(a): return a["carico"] and Dati.ARTEFATTI[a["id"]].get("tipo", "") == "mostro" or (a["carico"] and Dati.MOSTRI.values().any(func(mo): return mo.get("premio", "") == a["id"])))
	var opz := []
	if not arte.is_empty():
		opz.append({"k": "art", "n": "Respingi il Guerriero con «%s»" % Dati.ARTEFATTI[arte[0]["id"]]["n"]})
	if G[g]["mano"].size() >= 2 and infortuni(g) < 3:
		opz.append({"k": "lotta", "n": "Sconfiggi il Guerriero: scarti 2 carte e subisci 1 infortunio"})
	if opz.is_empty():
		return
	var v = await chiedi(g, {"tipo": "scelta", "cosa": "apri_porta", "t": "Come apri la Porta sigillata?", "opz": opz})
	if v == "art":
		arte[0]["carico"] = false
	else:
		var c = await chiedi(g, {"tipo": "carte", "cosa": "scarta", "carte": G[g]["mano"].duplicate(), "min": 2, "max": 2, "t": "Scarta 2 carte."})
		var l: Array = c if c is Array and c.size() == 2 else G[g]["mano"].slice(0, 2)
		for x in l:
			scarta_c(g, str(x))
		await infortunio(g, "Guerriero di Ade")
	for p in porte_in(G[g]["pos"]):
		if p["sigillo"]:
			p["sigillo"] = false
			nota("%s riapre la Porta di %s." % [eroe_nome(g), Dati.nome(p["r"])], "eroe")
			break
	cambiato.emit()
	await _riposiziona_porte(g)

func _tot_porta(p: Dictionary) -> int:
	var t := 0
	for h in p["op"]:
		t += int(p["op"][h])
	return t

## dopo aver riaperto una Porta si possono spostare i propri opliti da una Porta all'altra
func _riposiziona_porte(g: int) -> void:
	for giri in 20:
		var opz := []
		var P: Array = X["porte"]
		for i in P.size():
			if int(P[i]["op"].get(g, 0)) <= 0:
				continue
			for j in P.size():
				if i != j and not P[j]["sigillo"] and _tot_porta(P[j]) < 4:
					opz.append({"k": "%d>%d" % [i, j], "n": "1 oplita da %s a %s" % [Dati.nome(P[i]["r"]), Dati.nome(P[j]["r"])]})
		if opz.is_empty():
			return
		opz.push_front({"k": "no", "n": "Va bene così"})
		var v := str(await chiedi(g, {"tipo": "scelta", "cosa": "riposiziona", "t": "Porta riaperta: sposti i tuoi opliti da una Porta all'altra?", "opz": opz}))
		if v == "no" or not v.contains(">"):
			return
		var a := int(v.get_slice(">", 0))
		var b := int(v.get_slice(">", 1))
		if a < 0 or b < 0 or a >= P.size() or b >= P.size() or int(P[a]["op"].get(g, 0)) <= 0 or P[b]["sigillo"] or _tot_porta(P[b]) >= 4:
			return
		P[a]["op"][g] = int(P[a]["op"][g]) - 1
		P[b]["op"][g] = int(P[b]["op"].get(g, 0)) + 1
		cambiato.emit()

func porte_aperte() -> Array:
	var l := []
	for p in X.get("porte", []):
		if not p["sigillo"] and not l.has(p["r"]):
			l.append(p["r"])
	return l

# ------------------------------------------------------------------ Atlante: mele d'oro e sovraccarico
func _prepara_atlante() -> void:
	X["mele"] = 3 + 2 * n()
	X["atlante_op"] = {}
	X["atlante_bonus"] = -1
	X["sovraccarico"] = -1

## Atlante cede: si scoprono 2 carte combattimento (3 con 5 o più giocatori) che gli eroi possono coprire
func _scopri_atlante() -> void:
	X["atl_carte"] = []
	for i in (3 if al_tavolo() >= 5 else 2):
		_rimescola(mazzo_c, scarti_c)
		if not mazzo_c.is_empty():
			X["atl_carte"].append({"c": mazzo_c.pop_back(), "g": -1})

func _comincia_crollo() -> void:
	X["sovraccarico"] = 15
	annuncio.emit("Il giardino delle Esperidi è vuoto", "Atlante comincia a cedere")
	nota("Le mele d'oro sono finite: Atlante cede sotto il peso del cielo (sovraccarico 15).", "titolo")
	_scopri_atlante()
	if Dati.IMPRESE.has("atlante") and not slot_imprese.has("atlante"):
		slot_imprese.append("atlante")
		nota("Nuova impresa: «Aiuto ad Atlante» in Messenia. Compierla dà ad Atlante gli ultimi 3 spazi di sovraccarico.", "impresa")

## le carte accanto ad Atlante che l'eroe di g può andare a coprire adesso
func aiuti_atlante(g: int) -> Array:
	var l := []
	var pos: String = G[g]["pos"]
	if pos == "" or not X.has("atl_carte") or Dati.distanza(pos, "messenia") + 1 > attr(g, "velocita"):
		return l
	for i in X["atl_carte"].size():
		var x: Dictionary = X["atl_carte"][i]
		if int(x["g"]) < 0 and attr(g, "forza") >= int(Dati.COMBATTIMENTO[x["c"]]["forza"]):
			l.append(i)
	return l

func aiuta_atlante(g: int) -> void:
	var l := aiuti_atlante(g)
	if l.is_empty():
		return
	var i: int = l[0]
	if l.size() > 1:
		var opz := []
		for j in l:
			var c: String = X["atl_carte"][j]["c"]
			opz.append({"k": str(j), "n": Dati.COMBATTIMENTO[c]["nome"], "img": c, "d": "Valore %d" % int(Dati.COMBATTIMENTO[c]["forza"])})
		var v = await chiedi(g, {"tipo": "scelta", "cosa": "aiuto_atlante", "carte": true, "t": "Aiuto ad Atlante: quale peso sostiene il tuo eroe? Al prossimo Costruisci Monumento la carta sarà tua.", "opz": opz})
		if str(v).is_valid_int() and l.has(int(v)):
			i = int(v)
	X["atl_carte"][i]["g"] = g
	var da: String = G[g]["pos"]
	G[g]["fuori"] = "messenia"
	G[g]["pos"] = ""
	eroe_mosso.emit(g, da, "")
	nota("%s sostiene Atlante (%s): torna in Messenia al prossimo Costruisci Monumento." % [eroe_nome(g), Dati.COMBATTIMENTO[X["atl_carte"][i]["c"]]["nome"]], "eroe")
	cambiato.emit()

func atlante_posti() -> int:
	var k := 0
	for h in X.get("atlante_op", {}):
		k += int(X["atlante_op"][h])
	return 6 - k

func manda_ad_atlante(g: int) -> void:
	var fonti := []
	for r in Dati.PORTI + ["messenia"]:
		if R.has(r) and (ctrl(r) == g or r == "messenia") and op(r, g) - fort(r, g) > 0 and not fonti.has(r):
			fonti.append(r)
	for r in fonti:
		if atlante_posti() <= 0:
			break
		if await _sino(g, "atlante_manda", "Mandi 1 oplita da %s al monumento di Atlante%s?" % [Dati.nome(r), " (prendi una mela d'oro)" if int(X["mele"]) > 0 else ""]):
			metti_opliti(r, g, -1)
			X["atlante_op"][g] = int(X["atlante_op"].get(g, 0)) + 1
			if int(X["mele"]) > 0:
				X["mele"] -= 1
				G[g]["mele"] = int(G[g].get("mele", 0)) + 1
				nota("%s manda un oplita ad Atlante e prende una mela d'oro (ne restano %d)." % [chi(g), X["mele"]], "art")
				if int(X["mele"]) == 0:
					if opzione("all_in"):
						_togli_atlante()
						break
					_comincia_crollo()
			else:
				nota("%s manda un oplita ad Atlante." % chi(g), "muovi")
			cambiato.emit()
	T["atlante"] = true

## All-in: finite le mele, Atlante lascia il gioco
func _togli_atlante() -> void:
	nota("Le mele d'oro sono finite: Atlante lascia il gioco.", "titolo")
	X.erase("atlante_op")
	MON.erase("atlante")

func _atlante_monumento(g: int) -> void:
	if not X.has("atlante_op"):
		return
	if opzione("all_in"):
		# Atlante dà solo mele: una in più a chi ha più sacerdoti da lui
		var conta := {}
		for h in MON["atlante"]["sac"]:
			conta[int(h)] = int(conta.get(int(h), 0)) + 1
		var mxs := 0
		for h in conta:
			mxs = maxi(mxs, conta[h])
		var chi_mx := conta.keys().filter(func(h): return conta[h] == mxs)
		X["atlante_op"] = {}
		if chi_mx.size() == 1 and int(X["mele"]) > 0:
			X["mele"] -= 1
			G[chi_mx[0]]["mele"] = int(G[chi_mx[0]].get("mele", 0)) + 1
			nota("%s ha più sacerdoti da Atlante: prende una mela d'oro." % chi(chi_mx[0]), "art")
			if int(X["mele"]) == 0:
				_togli_atlante()
		return
	if int(X.get("sovraccarico", -1)) > 0:
		# ogni porto, in ordine, può mandare un oplita
		for r in Dati.PORTI:
			var c := ctrl(r) if R.has(r) else -1
			if c >= 0 and atlante_posti() > 0 and op(r, c) - fort(r, c) > 0:
				if await _sino(c, "atlante_manda", "Atlante cede: mandi 1 oplita da %s per sostenerlo?" % Dati.nome(r)):
					metti_opliti(r, c, -1)
					X["atlante_op"][c] = int(X["atlante_op"].get(c, 0)) + 1
		var peso := 0
		for x in X.get("atl_carte", []):
			var h := int(x["g"])
			if h >= 0:
				# la carta coperta va al giocatore dell'eroe, che torna in Messenia
				G[h]["mano"].append(x["c"])
				nota("%s prende «%s» per aver sostenuto Atlante." % [chi(h), Dati.COMBATTIMENTO[x["c"]]["nome"]], "carta")
			else:
				peso += int(Dati.COMBATTIMENTO[x["c"]]["forza"])
				scarti_c.append(x["c"])
		var cala := 3 + 2 * atlante_posti() + peso
		var prima := int(X["sovraccarico"])
		X["sovraccarico"] = prima - cala
		# finché l'impresa «Aiuto ad Atlante» non è compiuta, gli ultimi 3 spazi si saltano
		if slot_imprese.has("atlante") and int(X["sovraccarico"]) <= 3:
			X["sovraccarico"] = 0
		nota("Atlante cede di %d (3, più %d per i posti vuoti, più %d per le carte non coperte): sovraccarico %d." % [cala, 2 * atlante_posti(), peso, maxi(0, X["sovraccarico"])], "titolo")
		_scopri_atlante()
	# il bonus di Atlante a chi ha più opliti sul monumento (a parità lo tiene chi lo aveva)
	var mx := 0
	var primi := []
	for h in X["atlante_op"]:
		var k := int(X["atlante_op"][h])
		if k > mx:
			mx = k
			primi = [int(h)]
		elif k == mx and k > 0:
			primi.append(int(h))
	if primi.size() == 1 and primi[0] != X["atlante_bonus"]:
		X["atlante_bonus"] = primi[0]
		var opz := []
		for a in Dati.ATTR:
			opz.append({"k": a, "n": Dati.NOMI_ATTR[a]})
		var v = await chiedi(primi[0], {"tipo": "scelta", "cosa": "atlante_bonus", "t": "Bonus di Atlante: quale attributo aumenta di 1 finché lo tieni?", "opz": opz})
		X["atlante_attr"] = v if Dati.ATTR.has(v) else "forza"
		nota("%s prende il bonus di Atlante." % chi(primi[0]), "titolo")
	elif primi.size() > 1 and not primi.has(X["atlante_bonus"]):
		X["atlante_bonus"] = -1
	X["atlante_op"] = {}
	if int(X.get("sovraccarico", -1)) == 0 or (int(X.get("sovraccarico", -1)) < 0 and X["mele"] == 0):
		pass
	if X.has("sovraccarico") and int(X["sovraccarico"]) <= 0 and X["mele"] == 0 and not fine:
		if X["atlante_bonus"] >= 0:
			nota("Atlante crolla: vince chi tiene il bonus di Atlante.", "titolo")
			vinci(X["atlante_bonus"], "atlante")
		else:
			fine = true
			vincitore = -1
			vittoria = "atlante"
			nota("Atlante crolla e nessuno ha il suo bonus: perdono tutti!", "titolo")
			annuncio.emit("Il cielo crolla!", "Perdono tutti")
			finita.emit(-1, "atlante")
			cambiato.emit()

func foto() -> Dictionary:
	return {"G": G, "R": R, "MON": MON, "MO": MO, "slot": slot_imprese, "mc": mazzo_c, "sc": scarti_c, "ma": mazzo_a, "sa": scarti_a,
		"me": mazzo_e, "se": scarti_e, "mart": mazzo_art, "mben": mazzo_ben, "glorie": glorie, "ct": carta_tempio, "tf": templi_fatti,
		"mt": max_templi, "att": attivazione, "turno": turno_di, "giro": giro, "fine": fine, "vin": vincitore, "vit": vittoria,
		"regole": regole, "mev": mazzo_ev, "evs": ev_scoperti, "mq": mazzo_q, "pile": pile_mostri, "scc": scop_c, "sca": scop_art,
		"mbd": mazzi_ben, "sbd": scop_ben, "sb": scelte_ben, "po": premio_oracolo, "X": X}

## la stessa foto senza i segreti degli altri (mani, mazzi)
func foto_pubblica() -> Dictionary:
	var f := foto().duplicate(true)
	for g in f["G"]:
		g["nmano"] = g["mano"].size()
		g["mano"] = []
	for k in ["mc", "ma", "me", "mart", "mben", "mev", "mq"]:
		f[k] = []
	f["mbd"] = {}
	return f

func applica_foto(f: Dictionary) -> void:
	G = _int_chiavi(f["G"])
	R = {}
	for r in f["R"]:
		var x: Dictionary = f["R"][r]
		var opl := {}
		for k in x["op"]:
			opl[int(k)] = int(x["op"][k])
		var fo := {}
		for k in x["fort"]:
			fo[int(k)] = int(x["fort"][k])
		R[r] = {"ctrl": int(x["ctrl"]), "op": opl, "fort": fo, "tempio": bool(x["tempio"])}
	MON = {}
	for m in f["MON"]:
		MON[m] = {"liv": int(f["MON"][m]["liv"]), "sac": f["MON"][m]["sac"].map(func(x): return int(x))}
	MO = {}
	for m in f["MO"]:
		var x: Dictionary = f["MO"][m]
		MO[m] = {"reg": str(x["reg"]), "ferite": x["ferite"].map(func(fe): return [str(fe[0]), str(fe[1]), int(fe[2])]), "evol": x["evol"], "ucciso": bool(x["ucciso"])}
		if x.has("ultima"):
			MO[m]["ultima"] = int(x["ultima"])
		if x.has("rotta"):
			MO[m]["rotta"] = x["rotta"]
	slot_imprese = f["slot"]
	mazzo_c = f["mc"]; scarti_c = f["sc"]; mazzo_a = f["ma"]; scarti_a = f["sa"]; mazzo_e = f["me"]; scarti_e = f["se"]
	mazzo_art = f["mart"]; mazzo_ben = f["mben"]
	glorie = {}
	for t in f["glorie"]:
		glorie[t] = int(f["glorie"][t])
	carta_tempio = f["ct"]
	templi_fatti = int(f["tf"])
	max_templi = int(f["mt"])
	attivazione = f["att"]
	if not attivazione.is_empty():
		attivazione["chi"] = int(attivazione["chi"])
		attivazione["gettoni"] = int(attivazione["gettoni"])
	turno_di = int(f["turno"])
	giro = int(f["giro"])
	fine = bool(f["fine"])
	vincitore = int(f["vin"])
	vittoria = str(f["vit"])
	regole = f.get("regole", {})
	mazzo_ev = f.get("mev", []); ev_scoperti = f.get("evs", []); mazzo_q = f.get("mq", []); pile_mostri = f.get("pile", {})
	scop_c = f.get("scc", []); scop_art = f.get("sca", []); mazzi_ben = f.get("mbd", {}); scop_ben = f.get("sbd", {})
	scelte_ben = int(f.get("sb", 0)); premio_oracolo = f.get("po", {}); X = f.get("X", {})
	# le chiavi dei giocatori tornano numeri (il JSON le trasforma in testo)
	for k in ["inferi", "atlante_op", "kr_ferite"]:
		if X.has(k):
			X[k] = _chiavi_num(X[k])
	for p in X.get("porte", []):
		p["op"] = _chiavi_num(p["op"])
	if not copia:
		Dati.imposta(regole, G.size())
	Dati.ROTTA = MO["ceto"].get("rotta", []) if MO.has("ceto") else []
	for r in X.get("porti_nuovi", []):
		if not Dati.PORTI.has(r):
			Dati.PORTI.append(r)

func _chiavi_num(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		o[int(k)] = int(d[k])
	return o

func _int_chiavi(l: Array) -> Array:
	var out := []
	for g in l:
		var x: Dictionary = g.duplicate(true)
		for a in Dati.ATTR:
			x["attr"][a] = int(x["attr"][a])
		x["sac"] = int(x["sac"])
		x["art"] = x["art"].map(func(a): return {"id": str(a["id"]), "carico": bool(a["carico"])})
		if not x["impresa"].is_empty():
			x["impresa"]["gr"] = int(x["impresa"]["gr"])
		out.append(x)
	return out
