class_name IA
extends RefCounted
## I giocatori artificiali. Seguono le priorità dell'Automa di @STEELHE4RT (Comando = conquista delle Terre,
## Forza = caccia ai mostri, Velocità = templi) e i consigli dei giocatori esperti trovati in rete:
## non disperdere gli opliti, usare la Gloria per usurpare, rubare l'ultima ferita ai mostri,
## costruire il monumento quando le proprie azioni sono finite e quelle degli avversari no,
## togliere agli altri la regione che darebbe loro la vittoria.

var motore: Motore
var piano := {}          # g -> obiettivo del turno {eroe: regione, speciale: azione}
var _coda: Array = []
var simulazioni := 0        # quante partite di prova per turno (0 = solo regole a priorità)
var tempo_ms := 0           # oppure quanto pensare al massimo (0 = nessun limite)
var livelli := {}           # g -> simulazioni, se diverso per giocatore (prove)
var _occupata := false
var caso := {}              # prove: scelte di questo tipo fatte a caso, per misurarne il valore
static var valori_carte := {}    # quanto valgono benedizioni, artefatti, Muse (misurato da tests/dati_carte.gd)

func rispondi_dopo(g: int, d: Dictionary) -> void:
	_coda.append([g, d])
	_svuota.call_deferred()

## il consiglio per una persona: cerca il piano migliore per questo turno (una volta sola), poi avvisa
var _pensa := {}
func pensa_consiglio(g: int, id, fatto: Callable) -> void:
	if is_same(_pensa.get("t", null), motore.T) or is_same(piano.get(g, {}).get("t", null), motore.T):
		return
	var t0: Dictionary = motore.T
	_pensa = {"t": t0}
	var p: Dictionary = await IAProva.cerca(motore, g, simulazioni, tempo_ms, func(): return motore.aperte.has(id))
	if is_instance_valid(motore) and is_same(motore.T, t0):
		if p.is_empty():
			p = {}
		p["t"] = t0
		p["fatte"] = {}
		if not p.has("speciale"):
			p["speciale"] = scegli_speciale(g)
		piano[g] = p
		fatto.call()

func pensa(g: int) -> bool:
	return is_same(_pensa.get("t", null), motore.T) and not is_same(piano.get(g, {}).get("t", null), motore.T)

func _svuota() -> void:
	if _occupata:
		return
	_occupata = true
	while not _coda.is_empty():
		var x: Array = _coda.pop_front()
		if not is_instance_valid(motore) or not motore.aperte.has(x[1]["id"]):
			continue
		var g: int = x[0]
		if x[1].get("tipo", "") == "turno" and int(livelli.get(g, simulazioni)) > 0 and not is_same(piano.get(g, {}).get("t", null), motore.T):
			var t0: Dictionary = motore.T
			var p: Dictionary = await IAProva.cerca(motore, g, int(livelli.get(g, simulazioni)), tempo_ms)
			if not is_instance_valid(motore) or not motore.aperte.has(x[1]["id"]):
				continue
			p["t"] = t0
			p["fatte"] = {}
			if not p.has("speciale"):
				p["speciale"] = scegli_speciale(g)
			piano[g] = p
		motore.rispondi(x[1]["id"], decidi(g, x[1]))
	_occupata = false

# ------------------------------------------------------------------ utilità
func _m() -> Motore:
	return motore

func priorita(g: int) -> Array:
	## attributi in ordine di importanza per questo eroe in questo momento
	var m := _m()
	var d := m.distanze(g)
	var p := {"comando": 3.0 - d["signore"] * 0.35, "forza": 3.0 - d["ammazzamostri"] * 0.8, "velocita": 3.0 - d["prediletto"] * 0.5}
	match m.G[g]["eroe"]:
		"achille": p["comando"] += 0.8
		"eracle": p["forza"] += 1.0
		"perseo": p["forza"] += 0.5; p["velocita"] += 0.3
		"elena": p["velocita"] += 0.6; p["comando"] += 0.4
	var l := Dati.ATTR.duplicate()
	l.sort_custom(func(a, b): return p[a] > p[b])
	return l

func valore_regione(g: int, r: String) -> float:
	var m := _m()
	var v := 2.0
	v += 2.0 * m.citta(r)
	if m.R[r]["tempio"]:
		v += 3.5
	elif not (m.santuario(r) is bool):
		v += 1.5
	if Dati.REGIONI[r].has("monumento"):
		v += 1.5
	var t := Dati.terra(r)
	var mie := 0
	var tot: int = Dati.TERRE[t]["r"].size()
	for x in Dati.TERRE[t]["r"]:
		if m.ctrl(x) == g:
			mie += 1
	v += 4.0 * float(mie) / tot
	if mie == tot - 1 and m.ctrl(r) != g:
		v += 4.0
	# togliere una regione a chi sta per vincere
	var c := m.ctrl(r)
	if c >= 0 and c != g:
		var d := m.distanze(c)
		if d["signore"] <= 1:
			v += 6.0
		if m.R[r]["tempio"]:
			# i templi di chi punta al Prediletto degli Dei vanno tolti presto (in due si vince quasi sempre così)
			v += {1: 9.0, 2: 6.0, 3: 3.0}.get(int(d["prediletto"]), 0.0) * (1.4 if m.n() == 2 else 1.0)
	return v

func minaccia(g: int, r: String) -> int:
	var m := _m()
	var k := 0
	for v in Dati.vicini(r):
		for h in m.altri_in(v, g):
			k += m.op(v, h)
	return k

func carte_valore(g: int) -> int:
	var t := 0
	for c in _m().G[g]["mano"]:
		t += int(Dati.COMBATTIMENTO[c]["forza"])
	return t

## quanto conta uccidere proprio questo mostro, oltre alla probabilità di riuscirci:
## - se un avversario ha già 2 mostri, ogni mostro ucciso da altri gli toglie una possibilità (la vittoria
##   più facile e più difficile da fermare, secondo recensioni e giocatori)
## - le ferite lasciate dagli altri sono lavoro già fatto: «rubare l'ultima ferita» (kill steal)
func bonus_mostro(g: int, mo: String) -> float:
	var m := _m()
	var b := 0.0
	for h in m.n():
		if h != g and m.G[h]["trofei"].size() >= 2:
			b += 2.5
	var altrui := 0
	for f in m.MO[mo]["ferite"]:
		if int(f[2]) >= 0 and int(f[2]) != g:
			altrui += 1
	b += 1.5 * float(altrui) / maxf(1.0, m.MO[mo]["ferite"].size())
	if m.G[g]["trofei"].size() == 2:
		b += 3.0
	return b

func stima_caccia(g: int, mo: String) -> float:
	## probabilità grossolana di uccidere il mostro in questa caccia
	var m := _m()
	var sc := m.ferite_scoperte(mo).size()
	if sc == 0:
		return 1.0
	var carte: int = m.attr(g, "velocita") if m.MO[mo]["evol"].has("pesca_velocita") else m.attr(g, "forza")
	carte += m.G[g]["mano"].size()
	var colpi := carte * 0.62 + (1.0 if m.ha_art_carico(g, "frecce") else 0.0)
	var p := clampf((colpi - sc + 1.5) / 3.5, 0.05, 0.95)
	if m.infortuni(g) >= 2:
		p *= 0.5
	return p

# ------------------------------------------------------------------ decisione
func decidi(g: int, d: Dictionary) -> Variant:
	match d.get("tipo", ""):
		"turno":
			return turno(g, d)
		"scelta":
			return scelta(g, d)
		"regione":
			return regione(g, d)
		"numero":
			return int(d.get("max", 1)) if d.get("cosa", "") != "recluta" or true else int(d["min"])
		"carte":
			return carte(g, d)
		"mossa_opliti":
			return mossa_opliti(g, d)
		"battaglia":
			return battaglia(g, d)
		"sfida_gioca":
			var carte: Array = d["carte"]
			var att := int(d["att"]) == g
			var mia: int = d["fa"] if att else d["fd"]
			var sua: int = d["fd"] if att else d["fa"]
			if not d.get("obbligo", false) and (mia > sua or carte.is_empty()):
				return "passo"
			var best = carte[0] if not carte.is_empty() else "passo"
			for c in carte:
				if int(Dati.COMBATTIMENTO[c]["forza"]) > int(Dati.COMBATTIMENTO[best]["forza"]):
					best = c
			return best
		"caccia":
			return caccia(g, d)
		"difesa":
			return difesa(g, d)
	return null

# ------------------------------------------------------------------ il turno
func turno(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var opz: Array = d["opz"]
	var ks := {}
	for o in opz:
		if o.get("no", "") == "":
			ks[o["k"]] = o
	var P: Dictionary = piano.get(g, {})
	if not is_same(P.get("t", null), m.T):
		P = {"t": m.T, "speciale": scegli_speciale(g), "fatte": {}}
		piano[g] = P
	# 1. preghiera
	if ks.has("normale:preghiera"):
		return {"a": "normale", "k": "preghiera"}
	# 2. carte tenute
	if ks.has("carta:atlante") and m.G[g]["usate"].size() >= 4:
		return {"a": "carta", "k": "atlante"}
	if ks.has("carta:stalle") and m.G[g]["usate"].size() <= 2 and m.T["fatte"] == 0:
		var buone := 0
		for o in opz:
			if o["gruppo"] == "speciale" and o.get("no", "") == "" and o["k"] != "speciale:monumento":
				buone += 1
		if buone >= 3:
			return {"a": "carta", "k": "stalle"}
	# 3. artefatti utili subito
	for o in opz:
		if o["gruppo"] == "art" and _usa_artefatto(g, o["k"].substr(4)):
			if not P["fatte"].has(o["k"]):
				P["fatte"][o["k"]] = true
				return {"a": "art", "k": o["k"].substr(4)}
	# dei attivi: Risurrezione, Atlante, mele d'oro
	if ks.has("normale:mela") and m.infortuni(g) >= 2:
		return {"a": "normale", "k": "mela"}
	if ks.has("normale:atlante") and not P["fatte"].has("atlante"):
		P["fatte"]["atlante"] = true
		return {"a": "normale", "k": "atlante"}
	# 4. eroe
	if ks.has("normale:cura") and m.infortuni(g) >= 2:
		return {"a": "normale", "k": "cura"}
	if ks.has("normale:impresa"):
		return {"a": "normale", "k": "impresa"}
	var extra: String = P.get("f_extra", "")
	if extra == "" and not P.has("f_sp") and ks.has("normale:aiuto_atlante") and int(m.X.get("atlante_bonus", -1)) != g and meta_eroe(g, P["speciale"]) == m.G[g]["pos"]:
		extra = "aiuto_atlante"
	if extra != "" and ks.has("normale:" + extra) and not P["fatte"].has("eroe"):
		P["fatte"]["eroe"] = true
		return {"a": "normale", "k": extra}
	if ks.has("normale:eroe") and not P["fatte"].has("eroe"):
		P["fatte"]["eroe"] = true
		var dest: String = P["f_eroe"] if P.has("f_eroe") else meta_eroe(g, P["speciale"])
		if dest != m.G[g]["pos"]:
			P["eroe"] = dest
			return {"a": "normale", "k": "eroe"}
		if ks.has("ben:flessioni"):
			return {"a": "ben", "k": "flessioni"}
	if ks.has("normale:risurrezione"):
		return {"a": "normale", "k": "risurrezione"}
	# 5. opliti
	if ks.has("normale:opliti") and not P["fatte"].has("opliti"):
		P["fatte"]["opliti"] = true
		if not _mosse_buone(g).is_empty() and P.get("f_opliti", "") != "fermi":
			return {"a": "normale", "k": "opliti"}
		if ks.has("ben:volontari"):
			return {"a": "ben", "k": "volontari"}
	if ks.has("normale:sfida") and not P["fatte"].has("sfida"):
		P["fatte"]["sfida"] = true
		var mio := m.attr(g, "forza") + _somma_migliori(g, m.attr(g, "velocita"))
		for h in m._sfidabili(g):
			var suo := m.attr(h, "forza") + 2 + m.op(m.G[g]["pos"], h)
			if mio > suo or m.G[h]["glorie"].size() >= 3:
				return {"a": "normale", "k": "sfida"}
	if ks.has("ben:preghiera_battaglia") and m.G[g]["mano"].size() < 2 and int(m.G[g]["sac"]) > 1:
		return {"a": "ben", "k": "preghiera_battaglia"}
	# opportunità semplici
	if ks.has("opp:op_arruolamento") and m.G[g]["mano"].size() >= 3:
		return {"a": "opp", "k": "op_arruolamento"}
	if ks.has("opp:op_donazione") and m.G[g]["art"].any(func(a): return not a["carico"]):
		return {"a": "opp", "k": "op_donazione"}
	# 6. azione speciale (ricalcolata dopo i movimenti)
	var sp: String = P["f_sp"] if P.has("f_sp") and int(m.T["fatte"]) == 0 else scegli_speciale(g)
	if P.has("f_sp") and not ks.has("speciale:" + sp):
		sp = scegli_speciale(g)
	if ks.has("speciale:" + sp):
		return {"a": "speciale", "k": sp}
	if ks.has("speciale:caccia_lotta") and sp == "caccia":
		return {"a": "speciale", "k": "caccia_lotta"}
	for o in opz:
		if o["gruppo"] == "speciale" and o.get("no", "") == "":
			return {"a": "speciale", "k": o["k"].substr(9)}
	return {"a": "speciale", "k": "monumento"}

func _usa_artefatto(g: int, a: String) -> bool:
	var m := _m()
	var pos: String = m.G[g]["pos"]
	match a:
		"ambrosia":
			return m.infortuni(g) >= 2
		"cornucopia", "occhio_ciclope", "civetta":
			return true
		"tromba_fama":
			return m.G[g]["usate"].size() >= 2
		"testa_sfinge":
			return true
		"catene", "fuoco_chimera":
			for h in m.altri_in(pos, g):
				if h != g:
					return true
			return false
		"tuono":
			for mo in m.mostri_in_gioco():
				if m.ferite_scoperte(mo).size() == 1:
					return true
			return false
		"omphalos", "corona_sirena", "tentacolo":
			return true
		"aitne":
			for r in Dati.TERRE[Dati.terra(pos)]["r"]:
				if m.R.has(r) and not m.altri_in(r, g).is_empty():
					return true
			return false
		"vaso_pandora":
			for mo in m.mostri_in_gioco():
				var r: String = m.MO[mo]["reg"]
				if m.ctrl(r) >= 0 and m.ctrl(r) != g:
					return true
			return false
	return false

## l'azione speciale che conviene adesso: punteggio per ognuna
func scegli_speciale(g: int) -> String:
	var m := _m()
	var pr := priorita(g)
	var pesi := {}
	pesi[pr[0]] = 1.6
	pesi[pr[1]] = 0.8
	pesi[pr[2]] = 0.0
	var s := {}
	var pos: String = m.G[g]["pos"]
	if m.perche_no(g, "caccia") == "":
		var best := 0.0
		var extra := 0.0
		for mo in m._mostri_cacciabili(g):
			var p := stima_caccia(g, mo)
			if p > best:
				best = p
				extra = bonus_mostro(g, mo) * p
		s["caccia"] = 2.0 + best * 7.0 + extra + pesi["forza"] - m.infortuni(g) * 1.2
	if m.perche_no(g, "usurpazione") == "":
		var v := 0.0
		if pos != "" and (m.G[g]["glorie"].has(Dati.terra(pos)) or m.rw()):
			v = 1.0 if m.ctrl(pos) == g else valore_regione(g, pos)
			v = v * 0.8 + float(m.altri_in(pos, g).size()) * 1.5
		for r in m._musa_usurpa(g):
			# la Musa si perde: si usa solo per una regione che vale davvero
			v = maxf(v, valore_regione(g, r) * 0.8 - 5.0)
		s["usurpazione"] = 2.0 + v
	if m.perche_no(g, "tempio") == "":
		s["tempio"] = 6.5 + pesi["velocita"] + (2.0 if m.distanze(g)["prediletto"] <= 2 else 0.0)
	if m.perche_no(g, "reclutamento") == "":
		var k := 0
		for r in m.regioni_di(g):
			if m.citta(r) > 0 and not m.sfinge_in(r):
				k += 2 * m.citta(r)
		k = mini(k, m.riserva(g))
		s["reclutamento"] = 1.0 + k * 1.1 + pesi["comando"] - (2.0 if m.sul_tabellone(g) >= 12 else 0.0)
	if m.perche_no(g, "marcia") == "":
		var t := _miglior_marcia(g)
		if not t.is_empty():
			s["marcia"] = 2.0 + t["v"] + pesi["comando"]
	s["preparazione"] = 1.5 + m.infortuni(g) * 1.8 + (1.5 if m.G[g]["mano"].size() < 2 else 0.0)
	# monumento: quando le mie azioni sono finite e quelle degli altri no
	var mie = m.G[g]["usate"].size()
	var altri := 0.0
	for h in m.n():
		if h != g:
			altri += m.G[h]["usate"].size()
	altri /= maxf(1.0, m.n() - 1)
	s["monumento"] = 0.5 + mie * 1.3 - altri * 0.9
	if not m.attivazione.is_empty() and int(m.attivazione["chi"]) != g:
		# il Re dei Re di un altro: meglio non accelerare il suo conto alla rovescia, ma se controllo il monumento conviene tenerlo
		s["monumento"] -= 1.0
	var meglio := "monumento"
	var bv := -99.0
	for k in s:
		if m.perche_no(g, k) != "" and k != "monumento":
			continue
		if s[k] > bv:
			bv = s[k]
			meglio = k
	return meglio

func _miglior_marcia(g: int) -> Dictionary:
	var m := _m()
	var best := {}
	var bv := 2.5
	for r in m.R:
		var k := m.op(r, g) - m.fort(r, g)
		if k < 2 or m.mostri_in(r).has("medusa"):
			continue
		for v in Dati.vicini(r):
			if not m.puo_entrare(g, v) or m.ctrl(v) == g:
				continue
			var nem := 0
			for h in m.altri_in(v, g):
				nem += m.op(v, h) + (m.citta(v) if m.fort(v, h) > 0 else 0)
			var val := valore_regione(g, v)
			var lascia := k if m.op(r, g) - k <= 0 else 0
			if nem > 0:
				if k + mini(2, m.G[g]["mano"].size()) * 2 <= nem + 1:
					continue
				val += 1.0
			elif m.ctrl(v) == -1 and k < m.popolazione(v, g):
				continue
			val -= 0.5 * float(minaccia(g, r)) * (1.0 if lascia > 0 else 0.0)
			if piano.get(g, {}).get("f_marcia", "") == v:
				val += 8.0
			if val > bv:
				bv = val
				best = {"da": r, "a": v, "v": val}
	return best

func meta_eroe(g: int, speciale: String) -> String:
	var m := _m()
	var pos: String = m.G[g]["pos"]
	var raggio := m.mete_eroe(g) if pos != "" else Dati.REGIONI.keys()
	raggio = raggio.filter(func(x): return Dati.REGIONI.has(x))
	var best := pos
	var bv := 0.0
	for r in raggio:
		var v := 0.0
		# impresa
		var q := m.impresa_in(r)
		if q != "":
			var gr: Array = Dati.IMPRESE[q]["gradini"]
			for i in range(gr.size() - 1, -1, -1):
				if m.requisiti_ok(g, gr[i]):
					v = maxf(v, 4.0 + i * 1.5)
					break
		# caccia
		if m.perche_no(g, "caccia") != "già usata in questo giro":
			for mo in m.mostri_a_tiro(r):
				var gp := g
				var ok := true
				if m.MO[mo]["evol"].has("comando3") and m.attr(g, "comando") < 3:
					ok = false
				if m.MO[mo]["evol"].has("sacerdote_caccia") and int(m.G[g]["sac"]) < 1:
					ok = false
				if ok and not m.G[g]["usate"].has("caccia"):
					var p := stima_caccia(g, mo)
					v = maxf(v, 1.0 + p * (8.0 + bonus_mostro(g, mo)) - m.infortuni(g) * 1.5)
		# usurpazione
		if not m.G[g]["usate"].has("usurpazione") and m.G[g]["glorie"].has(Dati.terra(r)) and m.ctrl(r) != g:
			v = maxf(v, valore_regione(g, r) * 0.8)
		# Elena difende dove ci sono minacce
		if m.G[g]["eroe"] == "elena" and m.ctrl(r) == g:
			v = maxf(v, minaccia(g, r) * 0.5 + valore_regione(g, r) * 0.2)
		# Achille dove si combatte
		if m.G[g]["eroe"] == "achille" and m.op(r, g) > 0:
			v = maxf(v, 1.0 + minaccia(g, r) * 0.3)
		# pericolo: Ciclope vicino
		for mo in m.mostri_in_gioco():
			if mo == "ciclope" and Dati.distanza(m.MO[mo]["reg"], r) <= 1 and m.infortuni(g) >= 1:
				v -= 1.0
		v -= Dati.distanza(pos, r) * 0.05
		if v > bv:
			bv = v
			best = r
	if best == pos and bv <= 0.5:
		# avvicinati a qualcosa di utile oltre la portata
		var lont := pos
		var lv := 0.0
		for mo in m.mostri_in_gioco():
			var r: String = m.MO[mo]["reg"]
			var v := stima_caccia(g, mo) * (3.0 + bonus_mostro(g, mo) * 0.5) - Dati.distanza(pos, r) * 0.4
			if v > lv:
				lv = v
				lont = r
		for q in m.slot_imprese:
			var r: String = m.regione_impresa(q)
			if m.requisiti_ok(g, Dati.IMPRESE[q]["gradini"][0]):
				var v := 2.5 - Dati.distanza(pos, r) * 0.4
				if v > lv:
					lv = v
					lont = r
		if lont != pos:
			var dmin := 99
			for r in raggio:
				var dd := Dati.distanza(r, lont)
				if dd < dmin:
					dmin = dd
					best = r
	return best

# ------------------------------------------------------------------ opliti
func _mosse_buone(g: int) -> Array:
	var m := _m()
	var l := []
	for x in m._mosse_opliti(g, {}):
		var v := _valuta_mossa(g, x, m.attr(g, "comando"))
		if v > 0.5:
			l.append(x)
	return l

func _valuta_mossa(g: int, x: Dictionary, budget: int) -> float:
	var m := _m()
	var da: String = x["da"]
	var a: String = x["a"]
	if a == "fortezza":
		return 1.2 if minaccia(g, da) > 0 else 0.0
	if a == "fuori":
		return 0.0
	var q := mini(budget, int(x["max"]))
	var mira: float = 7.0 if piano.get(g, {}).get("f_opliti", "") == a else 0.0
	var nem := 0
	for h in m.altri_in(a, g):
		nem += m.op(a, h) + (m.citta(a) if m.fort(a, h) > 0 else 0)
	var v := valore_regione(g, a)
	var rimasti := m.op(da, g) - q
	var costo := 0.0
	if rimasti <= 0 and m.ctrl(da) == g and minaccia(g, da) > 0:
		costo += valore_regione(g, da) * 0.6
	if m.ctrl(a) == g:
		# rinforzo
		var mi := minaccia(g, a)
		if mi > m.op(a, g) and m.op(da, g) > 1:
			return 1.0 + mi * 0.2 - costo
		return 0.0
	if nem > 0:
		var mia := m.op(a, g) + q + mini(2, m.G[g]["mano"].size()) * 2
		if m.G[g]["eroe"] == "achille" and m.G[g]["pos"] == a:
			mia += mini(m.attr(g, "velocita"), m.attr(g, "forza"))
		if mia <= nem + (1 if mira == 0.0 else -1):
			return 0.0
		return v + 1.0 - costo + mira
	if m.ctrl(a) >= 0:
		return v + 2.0 - costo + mira
	var serve := m.popolazione(a, g) - m.op(a, g)
	if q >= serve:
		return v - costo - serve * 0.15 + mira
	return 0.4 - costo + mira

func mossa_opliti(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var budget := int(d["budget"])
	var best := {}
	var bv := 0.5
	for x in d["mosse"]:
		var v := _valuta_mossa(g, x, budget)
		if v > bv:
			bv = v
			best = x
	if best.is_empty():
		return {"fine": true}
	var a: String = best["a"]
	var q := 1
	if a != "fortezza" and a != "fuori":
		var mx := mini(budget, int(best["max"]))
		if m.ctrl(a) == -1 and m.altri_in(a, g).is_empty():
			q = clampi(m.popolazione(a, g) - m.op(a, g), 1, mx)
		elif not m.altri_in(a, g).is_empty():
			q = mx
		elif m.ctrl(a) >= 0 and m.ctrl(a) != g:
			q = mini(mx, 2)
		else:
			q = mini(mx, maxi(1, m.op(best["da"], g) / 2))
		# non svuotare una regione minacciata se non serve
		if m.op(best["da"], g) - q <= 0 and minaccia(g, best["da"]) > 0 and m.altri_in(a, g).is_empty() and m.ctrl(a) != -1:
			q = maxi(1, q - 1)
	return {"da": best["da"], "a": a, "n": q}

# ------------------------------------------------------------------ battaglia, caccia, difesa
func battaglia(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var att := int(d["att"]) == g
	var mia: int = d["fa"] if att else d["fd"]
	var sua: int = d["fd"] if att else d["fa"]
	var serve := (sua + 1) if att else sua
	var carte: Array = d["carte"]
	if carte.is_empty():
		return "passo"
	var r: String = d["r"]
	# già vinco e l'altro ha passato: passo
	if mia >= serve and (d.get("passato_nemico", false) or mia >= serve + 2):
		return "passo"
	# gioca la carta che rende di più contando le perdite
	var best := ""
	var bv := -99.0
	var nem := int(d["dif"]) if att else int(d["att"])
	for c in carte:
		var x: Dictionary = Dati.COMBATTIMENTO[c]
		var prima := m.forza_esercito(g, nem, r, att, d["mie"])
		var dopo := m.forza_esercito(g, nem, r, att, d["mie"] + [c])
		var guad: float = dopo["f"] - prima["f"]
		guad -= float(x["perdite"]) * (1.2 if m.op(r, g) <= 3 else 0.6)
		if x["arma"] == "jolly" or x["arma"] == "scudo":
			guad -= 0.8   # utili nella caccia
		if guad > bv:
			bv = guad
			best = c
	if bv <= 0.4:
		return "passo"
	# se la battaglia è persa comunque, non sprecare carte
	var potenziale := mia
	for c in carte:
		potenziale += int(Dati.COMBATTIMENTO[c]["forza"]) + 1
	if potenziale < serve - 1 and mia < serve:
		return "passo"
	return best

func caccia(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var colpi: Array = d["colpi"]
	var mo: String = d["m"]
	var singoli := colpi.filter(func(x): return x["carte"].size() == 1 and Dati.COMBATTIMENTO[x["carte"][0]]["arma"] != "jolly")
	var sc := m.ferite_scoperte(mo).size()
	var con_premio := func(x): return m.MO[mo]["ferite"][int(x["i"])][1] != ""
	if not singoli.is_empty():
		singoli.sort_custom(func(a, b): return (1 if con_premio.call(a) else 0) > (1 if con_premio.call(b) else 0))
		# tieni almeno qualche carta per difendersi, a meno che non si possa finire il mostro
		if int(d["fatte"]) == 0 or m.G[g]["mano"].size() > 2 or sc <= singoli.size():
			return singoli[0]
	if int(d["fatte"]) == 0 or sc <= 1:
		if not colpi.is_empty():
			colpi.sort_custom(func(a, b): return a["carte"].size() < b["carte"].size())
			return colpi[0]
	return {"basta": true}

func difesa(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var f := int(d["forza"])
	var carte: Array = d["carte"]
	var tipo: String = Dati.ATTACCHI[d["attacco"]]["tipo"]
	if tipo == "richiamo" and m.ferite_scoperte(d["m"]).size() > 2:
		return {}
	# il gruppo più piccolo di carte (meno forza sprecata) che arriva a f
	var ordinate := carte.duplicate()
	ordinate.sort_custom(func(a, b): return Dati.COMBATTIMENTO[a]["forza"] > Dati.COMBATTIMENTO[b]["forza"])
	var scelte := []
	var tot := 0
	var bonus := int(d["vel"]) if d.get("schivata", false) else 0
	for c in ordinate:
		if tot + bonus >= f:
			break
		if Dati.COMBATTIMENTO[c]["arma"] == "scudo":
			continue
		scelte.append(c)
		tot += int(Dati.COMBATTIMENTO[c]["forza"])
	var danno := 1
	if tipo in ["possente", "carica"]:
		danno = 2
	if tipo in ["speciale", "scatenato"]:
		danno = 2
	if tot + bonus >= f and scelte.size() <= 1 + danno:
		var r := {"carte": scelte}
		if bonus > 0:
			r["schivata"] = true
		return r
	for c in carte:
		if Dati.COMBATTIMENTO[c]["arma"] == "scudo" and (danno >= 2 or m.infortuni(g) >= 2):
			return {"carte": [c]}
	return {}

# ------------------------------------------------------------------ scelte varie
func scelta(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var opz: Array = d["opz"]
	var ks := opz.map(func(o): return str(o["k"]))
	var cosa: String = d.get("cosa", "")
	if caso.has(cosa):
		return ks[m.rng.randi_range(0, ks.size() - 1)]
	match cosa:
		"piritoo":
			var k := 0
			for x in _mosse_buone(g):
				k += int(x["max"])
			return "si" if k >= m.attr(g, "comando") + 2 else "no"
		"usurpa_musa":
			return "eroe"
		"satiro_eroe":
			# meglio togliere un cacciatore quasi vincente dal suo mostro
			if not m._puo_attaccare("satiro"):
				for h in m.n():
					if h != g and ks.has(str(h)) and (m.G[h]["trofei"].size() >= 2 or not m.mostri_a_tiro(m.G[h]["pos"]).is_empty()):
						return str(h)
			return "satiro"
		"rotta_ceto":
			var best = ks[0]
			var bv := -99.0
			for i in d["rotte"].size():
				var v := 0.0
				for r in d["rotte"][i]:
					var c := m.ctrl(r)
					v += -1.0 if c == g else (1.0 if c >= 0 else 0.0)
					if m.G[g]["pos"] != "" and Dati.distanza(r, m.G[g]["pos"]) <= m.attr(g, "velocita"):
						v += 2.0 * stima_caccia(g, "ceto")
				if v > bv:
					bv = v
					best = str(i)
			return best
		"riposiziona":
			for o in opz:
				if o["k"] != "no":
					var da: String = m.X["porte"][int(o["k"].get_slice(">", 0))]["r"]
					var a: String = m.X["porte"][int(o["k"].get_slice(">", 1))]["r"]
					if a == m.G[g]["pos"] and da != a:
						return o["k"]
			return "no"
		"aiuto_atlante", "carta_atlante":
			var best := "no" if ks.has("no") else str(ks[0])
			var bv := 2.2 if ks.has("no") else -99.0
			for o in opz:
				if o["k"] == "no":
					continue
				var c: String = m.X["atl_carte"][int(o["k"])]["c"] if cosa == "aiuto_atlante" else str(o["k"])
				if _pregio(c) > bv:
					bv = _pregio(c)
					best = o["k"]
			return best
		"zeus_attivo":
			return "immune" if ks.has("immune") and m.G[g]["mano"].size() >= m.limite_mano(g) else "carte"
		"atena_attiva":
			return "potenzia" if m.G[g].get("pot", []).size() < 2 or m.riserva(g) < 2 else "recluta"
		"ermes_attivo":
			if ks.has("atena") and m.G[g].get("pot", []).is_empty():
				return "atena"
			var t := _miglior_marcia(g)
			if not t.is_empty() and float(t["v"]) >= 5.0:
				return "esercito"
			if ks.has("atlante") and (m.infortuni(g) >= 1 or int(m.G[g].get("mele", 0)) == 0):
				return "atlante"
			if ks.has("ade") and not m.X.has("porte") and m.rng.randf() < 0.2:
				return "ade"
			return "zeus" if ks.has("zeus") else "esercito"
		"apri_porta":
			return "art" if ks.has("art") else ks[0]
		"musa":
			return _migliore(ks.filter(func(k): return k != "no"), "no" if ks.has("no") else "", str(m.G[g].get("musa", {}).get("id", "")))
		"eroe":
			var pref := ["achille", "eracle", "elena", "perseo"]
			if m.rw():
				pref = ["achille", "ettore", "eracle", "odisseo", "elena", "cleito", "perseo", "cassandra"]
			if m.rng.randf() < 0.5:
				pref.shuffle()
			for e in pref:
				if ks.has(e):
					return e
		"colore":
			var c: String = {"elena": "blu", "achille": "rosso", "perseo": "verde", "eracle": "giallo", "cassandra": "giallo", "odisseo": "blu", "cleito": "viola", "ettore": "rosso"}.get(m.G[g]["eroe"], "")
			if ks.has(c):
				return c
		"fortifica":
			return "si" if minaccia(g, d["r"]) > 0 else "no"
		"lancia_cenere", "bastone_tiresia", "egida", "harpe", "caduceo", "freccia_apollo", "ira_eroe", "frecce", "punto_debole", "forza_divina", "corno_minotauro":
			return "si"
		"occhio_graie":
			var deboli = m.G[g]["mano"].filter(func(c): return Dati.COMBATTIMENTO[c]["forza"] <= 1)
			return "si" if deboli.size() >= 2 else "no"
		"piano":
			return "si" if int(m.G[g]["sac"]) > 1 else "no"
		"sangue_medusa":
			return "meno"
		"vittima":
			var meglio := ""
			var mv := -1
			for x in d["vittime"]:
				if int(x) == g:
					continue
				var k := m.op(d["r"], int(x))
				if k > mv:
					mv = k
					meglio = str(x)
			return meglio if meglio != "" else str(d["vittime"][0])
		"impresa":
			return ks[0]
		"dado":
			var mo: String = d["m"]
			var r: String = m.MO[mo]["reg"]
			var danno_mio := m.op(r, g) + (2 if m.G[g]["pos"] == r else 0)
			var danno_altri := 0
			for h in m.altri_in(r, g):
				danno_altri += m.op(r, h)
			return "azione" if danno_altri > danno_mio else "muovi"
		"preparazione":
			if ks.has("cura") and m.infortuni(g) > 0:
				return "cura"
			if ks.has("oplita") and (m.sul_tabellone(g) < 5 or m.G[g]["eroe"] == "achille"):
				return "oplita"
			if m.G[g]["mano"].size() >= m.limite_mano(g) and ks.has("oplita"):
				return "oplita"
			return "carta"
		"infortunio":
			# si ferisce l'attributo che vale meno
			var best = ks[0]
			var bv := 99
			for k in ks:
				if m.base(g, k) < bv:
					bv = m.base(g, k)
					best = k
			return best
		"cura":
			var best = ks[0]
			var bv := -1
			var pr := priorita(g)
			for k in ks:
				var v := m.base(g, k) * 10 - pr.find(k)
				if v > bv:
					bv = v
					best = k
			return best
		"attributo":
			var pr := priorita(g)
			for a in pr:
				if ks.has(a):
					return a
		"attributo_no", "perdi_attr":
			var pr := priorita(g)
			for i in range(pr.size() - 1, -1, -1):
				if ks.has(pr[i]):
					return pr[i]
		"gloria":
			var best = ks[0]
			var bv := -1
			for t in ks:
				var k := 0
				for r in Dati.TERRE.get(t, {"r": []})["r"]:
					if m.ctrl(r) != g:
						k += 1
				if k > bv:
					bv = k
					best = t
			return best
		"artefatto":
			var pref := ["ambrosia", "cornucopia", "egida", "tromba_fama", "occhio_graie", "freccia_apollo", "harpe", "caduceo", "filo_arianna", "vaso_pandora"]
			carica_valori()
			if not valori_carte.is_empty():
				return _migliore(ks)
			for a in pref:
				if ks.has(a):
					return a
		"benedizione":
			return _scegli_benedizione(g, ks)
		"monumento":
			return _scegli_monumento(g, ks)
		"attacco_mostro":
			if int(d.get("contro", -1)) == g:
				# Bastone di Tiresia: scelgo io, quindi la più debole
				var deb = ks[0]
				var dv := 99
				for o in opz:
					var v := int(str(o["n"]).get_slice("(", 1).to_int())
					if v < dv:
						dv = v
						deb = o["k"]
				return deb
			var best = ks[0]
			var bv := -1
			for o in opz:
				var v := int(str(o["n"]).get_slice("(", 1).to_int())
				var t: String = Dati.ATTACCHI[o["k"]]["tipo"]
				if t in ["possente", "carica", "speciale", "scatenato"]:
					v += 2
				if t == "richiamo":
					v -= 1
				if v > bv:
					bv = v
					best = o["k"]
			return best
		"premio_caccia":
			for k in ["mostro", "art", "sac"]:
				if ks.has(k):
					return k
		"eracle":
			if m.G[g]["glorie"].size() >= 2:
				for k in ks:
					if k != "no" and k != m.G[g]["glorie"][0]:
						return k
			return "no"
		"tuono":
			for o in ks:
				if o.begins_with("m:") and m.ferite_scoperte(o.substr(2)).size() == 1:
					return o
			for o in ks:
				if o.begins_with("h:"):
					return o
			return ks[0]
		"filo":
			return ks[0]
		"tromba":
			return ks[0]
		"marcia_assassina":
			return "no"
		"due_giocatori":
			for k in ["reclutamento", "tempio", "caccia", "usurpazione", "marcia", "preparazione"]:
				if ks.has(k) and m.perche_no(g, k, true) == "":
					return k
			return "no"
		"ordine_battaglie", "mostro", "casella", "civetta":
			if cosa == "casella":
				for o in opz:
					if str(o["n"]).find("premio") >= 0:
						return o["k"]
			if cosa == "civetta":
				var best = ks[0]
				for k in ks:
					if Dati.COMBATTIMENTO[k]["forza"] > Dati.COMBATTIMENTO[best]["forza"]:
						best = k
				return best
			return ks[0]
		"terra":
			# preferisce la Terra del suo colore preferito se libera, altrimenti quella con meno eroi vicini
			var pref: String = Dati.EROI.get(m.G[g]["eroe"], {}).get("colore_preferito", "")
			if ks.has(pref):
				return pref
			return ks[m.rng.randi_range(0, ks.size() - 1)]
		"evento":
			# l'evento che fa più danni ai nemici e meno a sé
			var best = ks[0]
			var bv := -999.0
			for k in ks:
				var v := 0.0
				if k == "mazzo":
					v = 0.0
				else:
					var ev: Dictionary = m._evento_rw(k)
					var r: String = ev["regione"]
					for h in m.n():
						var w := float(m.op(r, h)) + (2.0 if m.ctrl(r) == h else 0.0)
						v += -w * 1.5 if h == g else w
				if v > bv:
					bv = v
					best = k
			return best
		"pesca_c":
			var best = "mazzo"
			var bv := 2.2
			for k in ks:
				if k != "mazzo" and Dati.COMBATTIMENTO.has(k):
					var v := _pregio(k)
					if v > bv:
						bv = v
						best = k
			return best
		"sfida_accetta":
			var sf: int = int(d.get("sfidante", -1))
			if sf >= 0 and m.attr(g, "forza") + m.G[g]["mano"].size() * 2 >= m.attr(sf, "forza") + m.G[sf]["mano"].size() * 2:
				return "si"
			return "no"
		"atlante_manda":
			return "si" if int(m.X.get("mele", 0)) > 0 or int(m.X.get("sovraccarico", -1)) > 0 else "no"
		"mela_opliti", "mela_infortunio":
			return "si"
		"musa_muovi":
			if ks.has("erato"):
				return "erato"
			# la Musa segue le regioni dove il suo potere serve: vicino al proprio eroe
			var mu: Dictionary = m.G[g]["musa"]
			var pe: String = m.G[g]["pos"]
			return "muovi" if pe != "" and Dati.terra(mu["reg"]) != Dati.terra(pe) else "no"
		"talos":
			var r: String = m.MO["talos"]["reg"]
			var nemici := false
			if r != "":
				for x in Dati.TERRE[Dati.terra(r)]["r"]:
					if m.R.has(x) and not m.altri_in(x, g).is_empty():
						nemici = true
			if nemici and ks.has("attacco"):
				return "attacco"
			return "fermo"
		"ritirata_tattica":
			return "no"
		"cassandra":
			return ks[ks.size() - 1] if m.rng.randf() < 0.5 else "no"
		"briseide", "graie", "toro":
			return "si"
	for k in ks:
		if k != "no":
			return k
	return ks[0]

static func carica_valori() -> void:
	if not valori_carte.is_empty():
		return
	var f := FileAccess.open("res://assets/dati/ia_carte.json", FileAccess.READ)
	if f:
		var x = JSON.parse_string(f.get_as_text())
		if x is Dictionary:
			valori_carte = x

## la carta che nelle partite di prova ha fatto vincere di più; «tieni» se quella che ho già vale altrettanto
func _migliore(ks: Array, tieni := "", ho := "") -> String:
	carica_valori()
	var best := tieni if tieni != "" else str(ks[0])
	var bv: float = float(valori_carte.get(ho, 0.0)) if tieni != "" else -99.0
	for k in ks:
		var v := float(valori_carte.get(k, 0.0))
		if v > bv:
			bv = v
			best = k
	return best

func _scegli_benedizione(g: int, ks: Array) -> String:
	carica_valori()
	if not valori_carte.is_empty():
		return _migliore(ks)
	var pref := ["armeria", "cunning", "tattico", "presenza_eroica", "difesa_salda", "forza_divina", "schivata", "sostegno_b", "mobilitazione",
		"punto_debole", "caccia_ispirata", "dono_atena", "tempio_ermes", "marcia_forzata", "morale", "manovra_restrittiva", "addestramento",
		"gloria_zeus", "volontari", "imboscata", "retroguardia", "forza_risposta", "bluff", "piano", "niente_logoramento", "sempre_pronti",
		"preghiera_battaglia", "sacrificio", "ira_eroe", "tiro_mortale", "flessioni", "apprendista", "stivali_alati", "esilio", "lotta_estenuante",
		"caccia_selvaggia", "marcia_assassina"]
	var m := _m()
	if priorita(g)[0] == "forza":
		pref = ["punto_debole", "forza_divina", "armeria", "caccia_ispirata", "schivata", "sacrificio"] + pref
	for b in pref:
		if ks.has(b):
			return b
	return ks[0]

func _scegli_monumento(g: int, ks: Array) -> String:
	var m := _m()
	var best = ks[0]
	var bv := -99.0
	var pr := priorita(g)
	for k in ks:
		var r: String = Dati.MONUMENTI[k]["regione"]
		var v := 2.0 - pr.find(Dati.MONUMENTI[k]["attr"])
		if m.ctrl(r) == g:
			v += 2.0
		var liv := int(m.MON[k]["liv"])
		if liv == 4:
			v += 3.0 if (m.ctrl(r) == g and m.n() > 2) else -4.0
		if v > bv:
			bv = v
			best = k
	return best

# ------------------------------------------------------------------ regioni
func regione(g: int, d: Dictionary) -> Variant:
	var m := _m()
	var regs: Array = d["regioni"]
	if regs.is_empty():
		return ""
	var cosa: String = d.get("cosa", "")
	var best: String = regs[0]
	var bv := -999.0
	var P: Dictionary = piano.get(g, {})
	for r in regs:
		var v := 0.0
		match cosa:
			"partenza":
				v = (3.0 if m.popolazione(r, g) <= 2 else -2.0) + m.citta(r) * 1.5 + (1.5 if not (m.santuario(r) is bool) else 0.0)
				for h in m.n():
					if m.G[h]["pos"] != "" and h != g:
						v -= 3.0 / maxf(1.0, Dati.distanza(m.G[h]["pos"], r))
				var t := Dati.terra(r)
				var pref: String = Dati.EROI[m.G[g]["eroe"]]["colore_preferito"]
				if t == pref:
					v += 1.0
				v += m.rng.randf() * 1.5
			"eroe":
				if P.has("eroe"):
					v = 10.0 if r == P["eroe"] else -Dati.distanza(r, P["eroe"])
				else:
					v = -Dati.distanza(r, meta_eroe(g, ""))
			"usurpa":
				v = valore_regione(g, r) + m.altri_in(r, g).size()
			"crono":
				var pe: String = m.G[g]["pos"]
				v = (-Dati.distanza(r, pe) if pe != "" else 0) - (3.0 if m.ctrl(r) == g else 0.0)
			"musa":
				var pe: String = m.G[g]["pos"]
				v = -Dati.distanza(r, pe) if pe != "" else 0.0
			"satiro":
				# il mio eroe verso i mostri, quelli degli altri lontano
				v = float(m.mostri_a_tiro(r).size()) * (1.0 if int(d.get("bersaglio", -1)) == g else -1.0) + m.rng.randf() * 0.1
			"uccidi":
				var mio := m.op(r, g)
				v = -3.0 * mio
				for h in m.altri_in(r, g):
					v += 1.0 + (2.0 if m.op(r, h) == 1 and m.ctrl(r) == h else 0.0)
			"porta":
				# dove il mio eroe può andare a risvegliarli, meglio se la regione è mia o vale
				var pe: String = m.G[g]["pos"]
				v = valore_regione(g, r) * 0.3 - (Dati.distanza(r, pe) if pe != "" else 2) * 1.0 + (1.5 if m.ctrl(r) == g else 0.0)
			"porto", "apri_inferi":
				v = 3.0 if m.ctrl(r) == g else (-1.0 if m.ctrl(r) >= 0 else 0.0)
			"ritirata":
				v = (2.0 if m.ctrl(r) == g else 0.0) - minaccia(g, r) * 0.5 + m.op(r, g)
			"recluta":
				v = minaccia(g, r) * 0.6 + valore_regione(g, r) * 0.2 - m.op(r, g) * 0.3
			"tempio":
				v = -minaccia(g, r) + m.op(r, g) + (3.0 if not (m.santuario(r) is bool) and str(m.santuario(r)) == "delfi" else 0.0)
			"esercito_da":
				var t := _miglior_marcia(g)
				v = (10.0 if not t.is_empty() and t["da"] == r else 0.0) + m.op(r, g) - m.fort(r, g) - minaccia(g, r) * 0.3
			"esercito_a":
				var t := _miglior_marcia(g)
				v = (10.0 if not t.is_empty() and t["a"] == r else 0.0) + valore_regione(g, r)
				var nem := 0
				for h in m.altri_in(r, g):
					nem += m.op(r, h)
				if nem > m.op(d.get("da", r), g) - m.fort(d.get("da", r), g):
					v -= 8.0
				if m.ctrl(r) == g:
					v -= 4.0
			"rinforzi":
				v = m.op(r, g) - minaccia(g, r) * 0.4
			"mostro":
				var c := m.ctrl(r)
				if c == g:
					v = -5.0
				elif c >= 0:
					v = 3.0 + m.op(r, c) * 0.3
				else:
					v = 0.5
				v -= m.op(r, g)
				for h in m.n():
					if h == g or m.G[h]["pos"] == "":
						continue
					var dh := m.distanze(h)
					# un cacciatore vicino alla vittoria non deve trovarsi il mostro a portata
					if dh["ammazzamostri"] <= 1:
						v -= 4.0 / maxf(1.0, Dati.distanza(r, m.G[h]["pos"]) + 1.0) * 2.0
					# i templi e le terre di chi sta per vincere sono il bersaglio migliore
					if m.ctrl(r) == h and (dh["prediletto"] <= 1 and m.R[r]["tempio"] or dh["signore"] <= 1):
						v += 3.0
				# vicino al mio eroe, se posso cacciarlo
				if m.G[g]["pos"] != "" and Dati.distanza(r, m.G[g]["pos"]) <= m.attr(g, "velocita"):
					v += 0.8
			"perseo":
				v = 0.0
				for mo in m.mostri_in(r):
					v = maxf(v, stima_caccia(g, mo) * 6.0)
				if m.G[g]["glorie"].has(Dati.terra(r)) and m.ctrl(r) != g:
					v = maxf(v, valore_regione(g, r) * 0.6)
				if r == m.G[g]["pos"]:
					v += 0.5
			_:
				v = m.rng.randf()
		if v > bv:
			bv = v
			best = r
	return best

func carte(g: int, d: Dictionary) -> Variant:
	var l: Array = d["carte"].duplicate()
	var k := int(d["min"])
	if d.get("cosa", "") == "graie":
		return l.filter(func(c): return Dati.COMBATTIMENTO[c]["forza"] <= 1 and Dati.COMBATTIMENTO[c]["arma"] != "scudo")
	# le più deboli; jolly e scudi si tengono
	l.sort_custom(func(a, b): return _pregio(a) < _pregio(b))
	return l.slice(0, k)

func _pregio(c: String) -> float:
	var x: Dictionary = Dati.COMBATTIMENTO[c]
	var v := float(x["forza"]) - float(x["perdite"]) * 0.3
	if x["arma"] == "jolly":
		v += 3.0
	if x["arma"] == "scudo":
		v += 1.5
	return v

func _somma_migliori(g: int, k: int) -> int:
	var v := []
	for c in _m().G[g]["mano"]:
		v.append(int(Dati.COMBATTIMENTO[c]["forza"]))
	v.sort()
	v.reverse()
	var t := 0
	for i in mini(k, v.size()):
		t += v[i]
	return t
