class_name IAProva
extends RefCounted
## L'IA esperta: prima di giocare il turno prova i piani possibili (dove va l'eroe, quale Azione Speciale, dove vanno gli opliti)
## su copie della partita, giocando fino al suo turno successivo, e sceglie quello che rende di più.
## Non bara: nelle copie le carte in mano agli altri e tutti i mazzi coperti vengono rimescolati.

static func _mescola(l: Array, rng: RandomNumberGenerator) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = l[i]
		l[i] = l[j]
		l[j] = t

## la partita vista da g, con i segreti estratti a sorte
static func _ignota(st: Dictionary, g: int, rng: RandomNumberGenerator) -> void:
	var sacco: Array = st["mc"]
	var quante := []
	for h in st["G"].size():
		quante.append(0)
		if h == g:
			continue
		var note: Array = st["G"][h].get("addestr", [])
		var restano := []
		for c in st["G"][h]["mano"]:
			if note.has(c):
				restano.append(c)
			else:
				sacco.append(c)
				quante[h] += 1
		st["G"][h]["mano"] = restano
	_mescola(sacco, rng)
	for h in quante.size():
		for i in quante[h]:
			st["G"][h]["mano"].append(sacco.pop_back())
	for k in ["ma", "me", "mart", "mben", "mev", "mq"]:
		_mescola(st[k], rng)
	for d in st["mbd"]:
		_mescola(st["mbd"][d], rng)

## gioca il piano su una copia e torna la probabilità di vittoria di g al suo turno successivo
static func prova(m: Motore, g: int, piano: Dictionary, seme: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var st := m.foto().duplicate(true)
	_ignota(st, g, rng)
	var c := Motore.new()
	c.finti = true
	c.copia = true
	c.rng.seed = seme * 7 + 1
	c.applica_foto(st)
	c.T = m.T.duplicate(true)
	var ia := IA.new()
	ia.motore = c
	var p := piano.duplicate(true)
	p["t"] = c.T
	p["fatte"] = {}
	if not p.has("speciale"):
		p["speciale"] = p.get("f_sp", "preparazione")
	ia.piano[g] = p
	c.domanda.connect(func(h: int, d: Dictionary): c.rispondi(int(d["id"]), ia.decidi(h, d)))
	var porti: Array = Dati.PORTI.duplicate()
	var rotta: Array = Dati.ROTTA
	# tutto risponde subito: queste coroutine finiscono senza aspettare
	c.corpo_turno(g)
	if not c.fine:
		for i in range(1, c.n()):
			c.turno_di = (g + i) % c.n()
			c.turno(c.turno_di)
			if c.fine:
				break
	if not c.fine:
		c.turno_di = g
	if Dati.PORTI.size() != porti.size():
		Dati.PORTI.clear()
		Dati.PORTI.append_array(porti)
	Dati.ROTTA = rotta
	var v := IAValore.valore(c, g)
	c.domanda.disconnect(c.domanda.get_connections()[0]["callable"])
	ia.motore = null
	c.free()
	return v

## i piani da provare: azione speciale x destinazione dell'eroe (il primo è quello delle regole a priorità)
static func _piani(m: Motore, g: int) -> Array:
	var ia := IA.new()
	ia.motore = m
	var pos: String = m.G[g]["pos"]
	var mete := [""]
	if pos != "" and m.G[g]["impresa"].is_empty() and not m.T["eroe"]:
		var punti := {}
		var raggio := m.mete_eroe(g)
		for r in raggio + [pos]:
			if not Dati.REGIONI.has(r):
				continue
			var v := ia.valore_regione(g, r) * 0.35 if m.ctrl(r) != g else 0.4
			if m.impresa_in(r) != "":
				v += 3.0
			for mo in m.mostri_a_tiro(r):
				v += 1.0 + 4.0 * ia.stima_caccia(g, mo) + ia.bonus_mostro(g, mo)
			if m.G[g]["glorie"].has(Dati.terra(r)) and m.ctrl(r) != g:
				v += 3.0
			for p in m.X.get("porte", []):
				if p["r"] == r and int(p["op"].get(g, 0)) > 0:
					v += 2.5
			if m.X.get("ori", []).has(r):
				v += 1.0
			for h in m.eroi_in(r):
				if h != g and m.rw() and not m.G[h]["glorie"].is_empty():
					v += 1.5
			punti[r] = v
		var l := punti.keys()
		l.sort_custom(func(a, b): return punti[a] > punti[b])
		mete = [ia.meta_eroe(g, "")]
		for r in l:
			if mete.size() >= 6:
				break
			if not mete.has(r):
				mete.append(r)
		if not mete.has(pos):
			mete.append(pos)
	var piani := [{}]
	for sp in ["caccia", "tempio", "usurpazione", "marcia", "reclutamento", "preparazione", "monumento"]:
		if m.G[g]["usate"].has(sp):
			continue
		if sp in ["tempio", "marcia", "reclutamento"] and m.perche_no(g, sp) != "" and sp != "tempio":
			continue
		for i in mete.size():
			var r: String = mete[i]
			var p := {"f_sp": sp}
			if r != "":
				p["f_eroe"] = r
				# la caccia e l'usurpazione dipendono da dove va l'eroe, le altre azioni molto meno
				if sp == "caccia" and m.mostri_a_tiro(r).is_empty():
					continue
				if sp == "usurpazione" and m.ctrl(r) == g:
					continue
				if not (sp in ["caccia", "usurpazione"]) and i >= 3 and r != pos:
					continue
			piani.append(p)
	# al posto del movimento dell'eroe: aiutare Atlante, sigillare o aprire una Porta degli Inferi
	var extra := []
	if not m.T["eroe"]:
		if not m.aiuti_atlante(g).is_empty():
			extra.append("aiuto_atlante")
		if m.X.has("porte") and pos != "":
			for x in m.porte_in(pos):
				extra.append("apri_porta" if x["sigillo"] else "sigilla")
				break
	for e in extra:
		for sp in ["tempio", "reclutamento", "marcia", "preparazione", "monumento"]:
			if not m.G[g]["usate"].has(sp):
				piani.append({"f_sp": sp, "f_extra": e, "f_eroe": pos})
	return piani

## varianti di un piano: altri bersagli per opliti e marcia
static func _varianti(m: Motore, g: int, p: Dictionary) -> Array:
	var ia := IA.new()
	ia.motore = m
	var l := []
	var visti := {}
	var q := {}
	for x in m._mosse_opliti(g, {}):
		var a: String = x["a"]
		if a == "fortezza" or a == "fuori" or m.ctrl(a) == g:
			continue
		q[a] = ia.valore_regione(g, a)
	var ks := q.keys()
	ks.sort_custom(func(a, b): return q[a] > q[b])
	for a in ks.slice(0, 4):
		var v := p.duplicate(true)
		v["f_opliti"] = a
		l.append(v)
	var fermi := p.duplicate(true)
	fermi["f_opliti"] = "fermi"
	l.append(fermi)
	if p.get("f_sp", "") == "marcia":
		for a in ks.slice(0, 3):
			var v := p.duplicate(true)
			v["f_marcia"] = a
			l.append(v)
	return l

## «valida» (facoltativa): se diventa falsa, la ricerca si interrompe e torna {}
static func cerca(m: Motore, g: int, quante: int, ms: int, valida := Callable()) -> Dictionary:
	var ini := Time.get_ticks_msec()
	var fetta := ini
	var lungo := 14          # ms di lavoro fra un fotogramma e l'altro (di più se i fotogrammi sono lenti)
	var seme: int = m.rng.seed + m.giro * 1000 + g * 77 + m.G[g]["mano"].size()
	var cand := []       # [piano, somma, volte]
	for p in _piani(m, g):
		cand.append([p, 0.0, 0])
	var fatte := 0
	var fase := 0
	while cand.size() > 1 or fase == 0:
		var giri: int = [1, 2, 3, 4, 6, 8, 12][mini(fase, 6)]
		for k in giri:
			seme += 1
			for c in cand:
				# stesso seme per tutti i piani: si confrontano nelle stesse condizioni
				c[1] += prova(m, g, c[0], seme)
				c[2] += 1
				fatte += 1
				if ms > 0 and Time.get_ticks_msec() - fetta > lungo and m.is_inside_tree():
					var prima := Time.get_ticks_msec()
					await m.get_tree().process_frame
					lungo = clampi(Time.get_ticks_msec() - prima, 14, 120)
					if not is_instance_valid(m) or (valida.is_valid() and not valida.call()):
						return {}
					fetta = Time.get_ticks_msec()
				if (ms > 0 and Time.get_ticks_msec() - ini > ms) and fase > 0:
					fatte = quante
			if fatte >= quante and fase > 0:
				break
		cand.sort_custom(func(a, b): return a[1] / a[2] > b[1] / b[2])
		if fatte >= quante:
			break
		if fase == 1:
			# affina i due migliori con altri bersagli per gli opliti
			var nuovi := []
			for c in cand.slice(0, 2):
				for v in _varianti(m, g, c[0]):
					nuovi.append([v, 0.0, 0])
			cand = cand.slice(0, 5)
			for c in nuovi:
				for k in 3:
					c[1] += prova(m, g, c[0], seme - k)
					c[2] += 1
					fatte += 1
				if ms > 0 and Time.get_ticks_msec() - fetta > lungo and m.is_inside_tree():
					var prima := Time.get_ticks_msec()
					await m.get_tree().process_frame
					lungo = clampi(Time.get_ticks_msec() - prima, 14, 120)
					if not is_instance_valid(m) or (valida.is_valid() and not valida.call()):
						return {}
					fetta = Time.get_ticks_msec()
			cand.append_array(nuovi)
			cand.sort_custom(func(a, b): return a[1] / a[2] > b[1] / b[2])
			cand = cand.slice(0, 6)
		else:
			cand = cand.slice(0, maxi(2, ceili(cand.size() * 0.4)))
			if cand.size() <= 2 and fase >= 4:
				break
		fase += 1
	return cand[0][0].duplicate(true)
