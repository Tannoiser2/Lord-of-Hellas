class_name Guida
extends RefCounted
## Il Consigliere: spiega ogni decisione (la regola che c'entra) e dice cosa farebbe un buon giocatore.

static func spiega(m: Motore, d: Dictionary) -> String:
	var g := int(d.get("g", 0))
	match d.get("tipo", ""):
		"turno":
			var s := "Nel tuo turno fai prima le [b]azioni normali[/b] che vuoi (muovere gli opliti fino al tuo Comando, muovere l'eroe fino alla tua Velocità, mandare 1 sacerdote a pregare, usare gli artefatti carichi), poi [b]una sola Azione Speciale[/b], che chiude il turno."
			if m.rw():
				s = "Reworked: le [b]azioni normali[/b] vanno fatte in quest'ordine, saltando quelle che non ti servono: preghiera, movimento dell'eroe, movimento degli opliti (fino al Comando, ognuno fino alla tua Velocità), Sfida fra eroi; gli artefatti quando vuoi. Poi [b]una sola Azione Speciale[/b]. La vittoria si controlla a fine turno."
			s += " Ogni azione speciale si può usare una volta per giro: le riprendi solo quando qualcuno costruisce un monumento."
			var d2 := m.distanze(g)
			s += "\nAi tuoi obiettivi mancano: [b]%d[/b] regioni per 2 Terre, [b]%d[/b] templi, [b]%d[/b] mostri." % [d2["signore"], d2["prediletto"], d2["ammazzamostri"]]
			return s
		"regione":
			match d.get("cosa", ""):
				"partenza":
					return "La regione di partenza è importante: con popolazione 2 o meno la controlli subito. Cerca una regione con una [b]città[/b] (ti dà opliti con Reclutamento) o un [b]santuario[/b] (ci costruirai un tempio), lontana dagli altri eroi."
				"eroe":
					return "L'eroe passa sopra a tutto (opliti, mostri, altri eroi). Fermati dove c'è un mostro da cacciare, un'impresa da iniziare o una regione da usurpare con il tuo Segnalino Gloria."
				"ritirata":
					return "Chi perde si ritira in una regione confinante non controllata da altri e senza opliti nemici. Se non ce ne sono, gli opliti muoiono."
				"recluta":
					return "Recluta dove servono: nelle regioni minacciate dai nemici o dove ti mancano opliti per conquistare."
				"tempio":
					return "Il tempio ti dà subito 1 sacerdote e, a ogni monumento costruito da te, un sacerdote in più. 5 regioni con un tempio = vittoria (Prediletto degli Dei)."
				"esercito_da", "esercito_a":
					return "La Marcia sposta un intero esercito (o parte) di una regione in una confinante; gli opliti fortificati restano in città. Se entri dove ci sono nemici si combatte."
				"mostro":
					return "Sei tu a decidere dove va il mostro: mandalo dai nemici, lontano dalle tue regioni."
			return "Scegli una regione evidenziata sulla mappa."
		"mossa_opliti":
			return "Movimento degli opliti: puoi muoverne fino al tuo [b]Comando[/b] (%d), ognuno di una sola regione. Una regione neutrale diventa tua quando i tuoi opliti arrivano alla sua [b]popolazione[/b]; una regione nemica vuota diventa tua con 1 oplita; dove ci sono opliti nemici si combatte, dopo tutti i movimenti. In una tua città puoi [b]fortificare[/b] un oplita (+1 in difesa, +2 a Sparta, muore per ultimo)." % m.attr(g, "comando")
		"battaglia":
			return "In battaglia il difensore gioca (o passa) per primo, poi l'attaccante, a turno; chi passa non gioca più. Ogni oplita vale 1, si aggiungono le carte e i bonus. [b]In parità vince il difensore.[/b] Attenzione ai teschi: sono opliti tuoi che muoiono dopo la battaglia. Chi perde perde 1 oplita in più e si ritira."
		"caccia":
			return "Caccia: per ogni ferita devi giocare una carta con la stessa arma (oppure 3 archi, 3 torce, 2 mazze, 2 spade o la carta energetica per una ferita qualsiasi). Devi infliggere almeno una ferita a ogni round, o la caccia finisce. Le ferite con il bordo blu danno un sacerdote, quelle gialle un artefatto, anche se la caccia fallisce."
		"difesa":
			return "Il mostro ti attacca: per difenderti gioca carte con valore totale almeno uguale alla forza dell'attacco, poi ne peschi 2. Lo scudo para tutto ma ti costa 1 infortunio e ne peschi solo 1. Se non ti difendi subisci l'effetto e peschi 1 carta. Al quarto infortunio la caccia finisce."
		"carte":
			match d.get("cosa", ""):
				"limite":
					return "Puoi tenere al massimo 4 carte combattimento (6 con Armeria). Scarta le più deboli, tieni gli scudi e le armi energetiche."
			return "Scegli le carte toccandole nella mano in basso, poi conferma."
		"numero":
			return "Scegli quanti."
		"scelta":
			match d.get("cosa", ""):
				"eroe":
					return "Gli eroi sono diversi: Achille vince le battaglie dove si trova, Eracle caccia i mostri, Elena blocca gli eserciti nemici, Perseo vola per la mappa. Sceglie prima il primo giocatore; l'ultimo a scegliere inizia la partita."
				"colore":
					return "Il colore serve solo a riconoscere i tuoi pezzi: gli eserciti sono tutti uguali."
				"preghiera":
					return "Pregare costa un sacerdote: l'attributo del dio sale di 1 per sempre e, dal livello 2 del monumento, ottieni anche il suo potere (Zeus: carte, Atena: opliti, Ermes: muovere un esercito di più regioni). Il sacerdote resta sul monumento fino al prossimo monumento costruito."
				"monumento":
					return "Costruire un monumento chiude il giro per tutti: le azioni speciali tornano disponibili, gli artefatti si ricaricano, prendi un sacerdote per ogni tuo tempio, poi i mostri si muovono e arriva un evento. Conviene quando hai usato le tue azioni e gli altri no. Un monumento al livello 5 attiva il Re dei Re."
				"preparazione":
					return "Preparazione: due scelte tra guarire un infortunio, pescare una carta e reclutare un oplita nella regione dell'eroe (anche la stessa due volte)."
				"impresa":
					return "Le imprese danno un Segnalino Gloria e un premio. Puoi iniziare dal gradino più alto di cui hai i requisiti; poi ogni turno, al posto del movimento dell'eroe, sali di un gradino. Al terzo l'impresa è compiuta."
				"benedizione":
					return "Le benedizioni sono poteri permanenti. Chi ha costruito il tempio sceglie per primo, poi le carte passano a destra."
				"attacco_mostro":
					return "Sei il giocatore a sinistra del cacciatore: scegli quale dei due attacchi del mostro subirà. Scegli il più pericoloso per lui."
				"dado":
					return "Il dado ha detto «muove o attacca»: decidi tu. Gli attacchi del mostro colpiscono chi è nella sua regione."
				"fortifica":
					return "Un oplita fortificato vale +1 (+2 a Sparta) in difesa e muore per ultimo, ma non può partire con la Marcia."
				"infortunio":
					return "Un infortunio porta l'attributo scelto a 1 finché non guarisci (con Preparazione o Ambrosia). Scegli quello che ti serve meno adesso."
			return ""
	return ""

## il consiglio dell'IA a parole
static func descrivi(m: Motore, d: Dictionary, v: Variant) -> String:
	if v == null:
		return ""
	match d.get("tipo", ""):
		"turno":
			if v is Dictionary:
				var k := "%s:%s" % [v.get("a", ""), v.get("k", "")]
				for o in d["opz"]:
					if o["k"] == k:
						return "«%s»." % o["n"]
		"regione":
			if Dati.REGIONI.has(str(v)):
				return Dati.nome(str(v)) + "."
			return "resta dove sei."
		"scelta":
			for o in d["opz"]:
				if str(o["k"]) == str(v):
					return "«%s»." % o["n"]
		"numero":
			return str(v) + "."
		"mossa_opliti":
			if v is Dictionary:
				if v.get("fine", false):
					return "basta movimenti."
				var a: String = v["a"]
				if a == "fortezza":
					return "fortifica un oplita in %s." % Dati.nome(v["da"])
				if a == "fuori":
					return "fai uscire l'oplita dalla città di %s." % Dati.nome(v["da"])
				return "%d oplit%s da %s a %s." % [int(v["n"]), "a" if int(v["n"]) == 1 else "i", Dati.nome(v["da"]), Dati.nome(a)]
		"battaglia":
			if str(v) == "passo":
				return "passa."
			if Dati.COMBATTIMENTO.has(str(v)):
				return "gioca «%s»." % Dati.COMBATTIMENTO[str(v)]["nome"]
		"caccia":
			if v is Dictionary:
				if v.get("basta", false):
					return "fermati e tieni le carte per difenderti."
				return "colpisci con %s." % " + ".join(v["carte"].map(func(c): return Dati.COMBATTIMENTO[c]["nome"]))
		"difesa":
			if v is Dictionary and v.has("carte") and not v["carte"].is_empty():
				return "difenditi con %s." % " + ".join(v["carte"].map(func(c): return Dati.COMBATTIMENTO[c]["nome"]))
			return "non difenderti."
		"carte":
			if v is Array:
				if v.is_empty():
					return "nessuna."
				return "scegli %s." % ", ".join(v.map(func(c): return Dati.COMBATTIMENTO[c]["nome"]))
	return ""
