"""Tutti i dati di Lords of Hellas (scatola base) in italiano: mappa, eroi, carte, mostri, imprese.

È l'unica fonte dei testi: tools/prepara_grafica.py li usa per ricomporre le carte in italiano sulla grafica
originale e scrive assets/dati/carte.json, che il gioco (scripts/dati.gd) legge all'avvio.
Le parole tra ** vanno in grassetto sulle carte.
"""

# ------------------------------------------------------------------ mappa
# terre (colori) -> regioni
TERRE = {
    'rossa': {'n': 'Terra Rossa', 'c': '#c8382c', 'r': ['macedonia', 'calcidica', 'tessaglia', 'epiro']},
    'gialla': {'n': 'Terra Gialla', 'c': '#d9a722', 'r': ['acarnania', 'etolia', 'locride', 'focide']},
    'blu': {'n': 'Terra Blu', 'c': '#3f8fc4', 'r': ['eubea', 'beozia', 'corinzia', 'attica']},
    'verde': {'n': 'Terra Verde', 'c': '#6f9b2e', 'r': ['acaia', 'elide', 'arcadia', 'messenia']},
    'bronzo': {'n': 'Terra di Bronzo', 'c': '#a8784a', 'r': ['argolide', 'laconia', 'creta']},
}

# p = popolazione, citta: 0 nessuna, 1 città, 2 Sparta; santuario: luogo per un tempio ('delfi' = Oracolo)
# a = punto del tabellone (spazio 1600x1600) dove stanno le pedine
REGIONI = {
    'macedonia': {'n': 'Macedonia', 'p': 2, 'citta': 1, 'santuario': False, 'a': [430, 268]},
    'calcidica': {'n': 'Calcidica', 'p': 4, 'citta': 1, 'santuario': True, 'a': [905, 335]},
    'tessaglia': {'n': 'Tessaglia', 'p': 4, 'citta': 1, 'santuario': False, 'a': [420, 525], 'monumento': 'zeus'},
    'epiro': {'n': 'Epiro', 'p': 2, 'citta': 0, 'santuario': True, 'a': [190, 395]},
    'acarnania': {'n': 'Acarnania', 'p': 4, 'citta': 1, 'santuario': False, 'a': [165, 705], 'monumento': 'ermes'},
    'etolia': {'n': 'Etolia', 'p': 2, 'citta': 0, 'santuario': True, 'a': [300, 785]},
    'locride': {'n': 'Locride', 'p': 2, 'citta': 1, 'santuario': False, 'a': [505, 640]},
    'focide': {'n': 'Focide', 'p': 5, 'citta': 0, 'santuario': 'delfi', 'a': [665, 805]},
    'eubea': {'n': 'Eubea', 'p': 2, 'citta': 1, 'santuario': False, 'a': [985, 685]},
    'beozia': {'n': 'Beozia', 'p': 2, 'citta': 1, 'santuario': False, 'a': [855, 850]},
    'corinzia': {'n': 'Corinzia', 'p': 2, 'citta': 0, 'santuario': True, 'a': [600, 1000]},
    'attica': {'n': 'Attica', 'p': 5, 'citta': 1, 'santuario': True, 'a': [830, 990], 'monumento': 'atena'},
    'acaia': {'n': 'Acaia', 'p': 2, 'citta': 1, 'santuario': False, 'a': [330, 960]},
    'elide': {'n': 'Elide', 'p': 4, 'citta': 1, 'santuario': True, 'a': [200, 1010]},
    'arcadia': {'n': 'Arcadia', 'p': 2, 'citta': 1, 'santuario': False, 'a': [440, 1185]},
    'messenia': {'n': 'Messenia', 'p': 3, 'citta': 0, 'santuario': True, 'a': [290, 1320]},
    'argolide': {'n': 'Argolide', 'p': 3, 'citta': 1, 'santuario': False, 'a': [650, 1215]},
    'laconia': {'n': 'Laconia', 'p': 5, 'citta': 2, 'santuario': False, 'a': [665, 1335]},
    'creta': {'n': 'Creta', 'p': 2, 'citta': 0, 'santuario': True, 'a': [940, 1420]},
}

CONFINI = [
    ('macedonia', 'calcidica'), ('macedonia', 'tessaglia'), ('macedonia', 'epiro'),
    ('epiro', 'tessaglia'), ('epiro', 'acarnania'), ('epiro', 'etolia'),
    ('tessaglia', 'etolia'), ('tessaglia', 'locride'),
    ('acarnania', 'etolia'), ('etolia', 'locride'), ('locride', 'focide'),
    ('focide', 'beozia'), ('locride', 'acaia'),
    ('beozia', 'corinzia'), ('beozia', 'attica'), ('corinzia', 'attica'),
    ('corinzia', 'acaia'), ('corinzia', 'arcadia'), ('corinzia', 'argolide'),
    ('acaia', 'elide'), ('acaia', 'arcadia'), ('elide', 'arcadia'), ('elide', 'messenia'),
    ('arcadia', 'messenia'), ('arcadia', 'argolide'), ('arcadia', 'laconia'),
    ('messenia', 'laconia'), ('argolide', 'laconia'),
]
# rotte marittime (tratteggiate sul tabellone): valgono come confini
ROTTE = [
    ('tessaglia', 'eubea'), ('calcidica', 'eubea'), ('eubea', 'beozia'), ('eubea', 'creta'),
    ('attica', 'creta'), ('argolide', 'creta'), ('laconia', 'creta'),
]

MONUMENTI = {
    'zeus': {'n': 'Zeus', 'regione': 'tessaglia', 'attr': 'forza', 'colore': '#c8382c',
             'poteri': ['', 'Pesca 1 Carta Combattimento.', 'Pesca 2 Carte Combattimento.', 'Pesca 3 Carte Combattimento.', 'Pesca 3 Carte Combattimento.'],
             'valori': [0, 1, 2, 3, 3], 'artefatto': 'tuono'},
    'atena': {'n': 'Atena', 'regione': 'attica', 'attr': 'comando', 'colore': '#3f8fc4',
              'poteri': ['', 'Recluta 1 Oplita in una tua Regione.', 'Recluta 2 Opliti nelle tue Regioni.', 'Recluta 3 Opliti nelle tue Regioni.', 'Recluta 3 Opliti nelle tue Regioni.'],
              'valori': [0, 1, 2, 3, 3], 'artefatto': 'civetta'},
    'ermes': {'n': 'Ermes', 'regione': 'acarnania', 'attr': 'velocita', 'colore': '#d9a722',
              'poteri': ['', 'Sposta un tuo Esercito di 1 Regione.', 'Sposta un tuo Esercito di 2 Regioni.', 'Sposta un tuo Esercito di 3 Regioni.', 'Sposta un tuo Esercito di 3 Regioni.'],
              'valori': [0, 1, 2, 3, 3], 'artefatto': 'calzari'},
}

ATTRIBUTI = {'comando': 'Comando', 'forza': 'Forza', 'velocita': 'Velocità'}

EROI = {
    'elena': {'n': 'Elena', 'colore_preferito': 'blu',
              'abilita': 'Gli **Opliti** dei nemici non possono entrare in una **Regione** con Elena, a meno che anche l\'**Eroe** di quel giocatore non sia nella **Regione**.',
              'bonus': 'Pesca 3 **Artefatti Neutrali** e inizia la partita con uno di essi.',
              'consiglio': 'Elena blocca gli eserciti nemici: mettila nella regione che vuoi difendere. Ottima per chi punta al controllo delle Terre e dei templi.'},
    'achille': {'n': 'Achille', 'colore_preferito': 'rossa',
                'abilita': 'Aggiungi la **Velocità** o la **Forza** di Achille (la più bassa) alla tua **Forza dell\'Esercito** nella **Battaglia** nella **Regione** in cui si trova.',
                'bonus': 'Achille inizia con **Velocità** 2.',
                'consiglio': 'Achille rende le battaglie molto più facili dove si trova: alza Forza e Velocità insieme e guida l\'attacco.'},
    'perseo': {'n': 'Perseo', 'colore_preferito': 'verde',
               'abilita': 'Dopo aver usato l\'**Azione Speciale** «Preparazione», metti Perseo in qualsiasi **Regione** della **Mappa**. Non puoi iniziare un\'**Impresa** in questo modo.',
               'bonus': 'Prendi il **Segnalino Gloria** dello stesso colore della tua **Regione** di partenza.',
               'consiglio': 'Perseo attraversa la mappa in un attimo: caccia mostri, completa imprese e usurpa regioni lontane con la Gloria.'},
    'eracle': {'n': 'Eracle', 'colore_preferito': 'gialla',
               'abilita': 'All\'inizio del tuo turno puoi scartare un **Segnalino Gloria** per pescare 2 **Artefatti Neutrali** e tenerne uno.',
               'bonus': 'Eracle inizia con **Forza** 2.',
               'consiglio': 'Eracle è il cacciatore di mostri: parte con Forza 2 e trasforma la Gloria in artefatti.'},
}

COLORI_ESERCITI = {'rosso': '#c8382c', 'verde': '#5f9a2c', 'blu': '#3a7fc0', 'giallo': '#e0b020'}
NOMI_ESERCITI = {'rosso': 'Rosso', 'verde': 'Verde', 'blu': 'Blu', 'giallo': 'Giallo'}

ARMI = {'arco': 'arco', 'torcia': 'torcia', 'mazza': 'mazza', 'ascia': 'ascia', 'lancia': 'lancia',
        'spada': 'spada', 'jolly': 'arma energetica', 'scudo': 'scudo'}

# ------------------------------------------------------------------ carte combattimento (30)
SU = {
    'arco': 'Usa 3 **Carte Combattimento** con il simbolo dell\'arco per infliggere una **Ferita** di qualsiasi tipo.',
    'torcia': 'Usa 3 **Carte Combattimento** con il simbolo della torcia per infliggere una **Ferita** di qualsiasi tipo.',
    'mazza': 'Usa 2 **Carte Combattimento** con il simbolo della mazza per infliggere una **Ferita** di qualsiasi tipo.',
    'spada': 'Usa 2 **Carte Combattimento** con il simbolo della spada per infliggere una **Ferita** di qualsiasi tipo.',
    'jolly': 'Usala per infliggere una **Ferita** di qualsiasi tipo.',
    'scudo': 'Usala per difenderti da qualsiasi **Carta Attacco del Mostro**, ma subisci 1 **Infortunio** e peschi solo 1 **Carta Combattimento**.',
    'ascia': '', 'lancia': '',
}
EFFETTI = {
    'fortificazione': ('Fortificazione', 'Se difendi una **Regione** con una **Città** o **Sparta**, aggiungi 2 alla tua **Forza dell\'Esercito**.'),
    'gloria': ('Gloria', 'Se hai il **Segnalino Gloria** della **Terra** in cui si combatte la **Battaglia**, aggiungi 3 alla tua **Forza dell\'Esercito**.'),
    'sostegno': ('Sostegno locale', 'Se difendi una **Regione** con una **Città** o **Sparta**, recluta 2 **Opliti** in quella **Regione** (contano nella **Forza dell\'Esercito**).'),
    'fianco': ('Attacco sul fianco', 'Se in questa **Battaglia** hai più **Opliti** del tuo avversario, aggiungi 2 alla tua **Forza dell\'Esercito**.'),
    'falange': ('Falange', 'Per ogni 2 tuoi **Opliti** in questa **Battaglia**, aggiungi 1 alla tua **Forza dell\'Esercito**.'),
    'trappola': ('Trappola', 'Aggiungi il valore di **Comando** del tuo **Eroe** alla tua **Forza dell\'Esercito**.'),
    'accerchiamento': ('Accerchiamento', 'Se vinci questa **Battaglia**, uccidi 3 **Opliti** nemici (invece di 1).'),
    'manovra': ('Manovra tattica', 'Se il **Comando** del tuo **Eroe** è maggiore di quello dell\'**Eroe** nemico, aggiungi 2 alla tua **Forza dell\'Esercito**.'),
    'furioso': ('Attacco furioso', ''),
    'giavellotti': ('Raffica di giavellotti', 'Se in questa **Battaglia** hai più **Opliti** del nemico, uccidi subito 1 **Oplita** nemico.'),
    'assalto': ('Assalto', 'Se attacchi, aggiungi 2 alla tua **Forza dell\'Esercito**.'),
    'carica': ('Carica', ''),
    'rinforzi': ('Rinforzi', 'Sposta un numero qualsiasi dei tuoi **Opliti** da una **Regione** confinante nella **Regione** in cui si combatte la **Battaglia**.'),
}
# (arma, forza, effetto, perdite, foglio, indice)
_CC = [
    ('arco', 1, 'fortificazione', 0, 'cc24', 0), ('arco', 1, 'gloria', 0, 'cc24', 1), ('arco', 1, 'sostegno', 0, 'cc24', 2),
    ('arco', 2, 'fianco', 1, 'cc24', 3), ('arco', 2, 'fianco', 1, 'cc24', 4), ('arco', 2, 'fianco', 1, 'cc24', 5),
    ('torcia', 1, 'fortificazione', 0, 'cc24', 6), ('torcia', 1, 'sostegno', 0, 'cc24', 7),
    ('mazza', 1, 'trappola', 1, 'cc24', 8), ('mazza', 2, 'accerchiamento', 1, 'cc24', 9), ('mazza', 2, 'manovra', 0, 'cc24', 10), ('mazza', 3, 'furioso', 1, 'cc24', 11),
    ('ascia', 2, 'giavellotti', 0, 'cc24', 12), ('ascia', 3, 'furioso', 1, 'cc24', 13), ('ascia', 4, 'assalto', 2, 'cc24', 14),
    ('lancia', 2, 'giavellotti', 0, 'cc24', 15),
    ('torcia', 1, 'gloria', 0, 'cc24', 16), ('torcia', 2, 'falange', 1, 'cc24', 17), ('torcia', 2, 'falange', 1, 'cc24', 18), ('torcia', 2, 'falange', 1, 'cc24', 19),
    ('spada', 1, 'trappola', 1, 'cc24', 20), ('spada', 2, 'accerchiamento', 1, 'cc24', 21), ('spada', 2, 'manovra', 0, 'cc24', 22), ('spada', 3, 'furioso', 1, 'cc24', 23),
    ('lancia', 3, 'furioso', 1, 'cc6', 0), ('lancia', 4, 'assalto', 2, 'cc6', 1),
    ('jolly', 5, 'carica', 2, 'cc6', 2), ('jolly', 5, 'carica', 2, 'cc6', 3),
    ('scudo', 0, 'rinforzi', 0, 'cc6', 4), ('scudo', 0, 'rinforzi', 0, 'cc6', 5),
]
COMBATTIMENTO = []
for i, (arma, f, eff, per, fo, ix) in enumerate(_CC):
    COMBATTIMENTO.append({'id': 'c%02d' % i, 'arma': arma, 'forza': f, 'eff': eff, 'perdite': per,
                          'nome': EFFETTI[eff][0], 'testo': EFFETTI[eff][1], 'su': SU[arma], 'img': [fo, ix]})

# ------------------------------------------------------------------ attacchi dei mostri (18)
_MA = [
    ('furia', 'Furia', None, '**Forza**: numero di simboli **Ferita** sulla **Plancia del Mostro**.', 'Infliggi 1 **Infortunio**. Se l\'**Eroe** ha già un **Infortunio**, la **Caccia** termina subito.', 'ma171', 0),
    ('furia', 'Furia', None, '**Forza**: numero di simboli **Ferita** sulla **Plancia del Mostro**.', 'Infliggi 1 **Infortunio**. Se l\'**Eroe** ha già un **Infortunio**, la **Caccia** termina subito.', 'ma171', 1),
    ('attacco', 'Attacco', 3, '', 'Infliggi 1 **Infortunio**.', 'ma171', 2),
    ('attacco', 'Attacco', 4, '', 'Infliggi 1 **Infortunio**.', 'ma171', 3),
    ('attacco', 'Attacco', 5, '', 'Infliggi 1 **Infortunio**.', 'ma171', 4),
    ('brutta', 'Brutta ferita', 4, '', 'Infliggi 1 **Infortunio**. Riduci per sempre di 1 l\'**Attributo** più alto dell\'**Eroe**.', 'ma171', 5),
    ('richiamo', 'Richiamo', 3, '', 'La **Caccia** termina subito.', 'ma171', 6),
    ('richiamo', 'Richiamo', 4, '', 'La **Caccia** termina subito.', 'ma171', 7),
    ('selvaggio', 'Attacco selvaggio', 4, '', 'Infliggi 1 **Infortunio**. Scarta 1 **Carta Combattimento** a caso.', 'ma43', 0),
    ('selvaggio', 'Attacco selvaggio', 5, '', 'Infliggi 1 **Infortunio**. Scarta 1 **Carta Combattimento** a caso.', 'ma43', 1),
    ('possente', 'Attacco possente', 4, '', 'Infliggi 2 **Infortuni**.', 'ma43', 2),
    ('speciale', 'Attacco speciale', 3, '', 'Vedi l\'**Attacco Speciale** sulla **Plancia del Mostro**.', 'ma43', 3),
    ('speciale', 'Attacco speciale', 4, '', 'Vedi l\'**Attacco Speciale** sulla **Plancia del Mostro**.', 'ma43', 4),
    ('rapido', 'Attacco rapido', 4, '', 'Infliggi 1 **Infortunio**. Riduci le tue **Carte Combattimento** al valore della tua **Velocità**. Scarta le altre.', 'ma43', 5),
    ('rapido', 'Attacco rapido', 5, '', 'Infliggi 1 **Infortunio**. Riduci le tue **Carte Combattimento** al valore della tua **Velocità**. Scarta le altre.', 'ma43', 6),
    ('carica', 'Carica', None, '1 + 1 per ogni simbolo **Ferita** scoperto.', 'Infliggi 2 **Infortuni**.', 'ma43', 7),
    ('scatenato', 'Furia scatenata', None, '1 + 2 per ogni simbolo **Ferita** coperto.', 'Vedi l\'**Attacco Speciale** sulla **Plancia del Mostro**.', 'ma172', 4),
    ('sorpresa', 'Attacco a sorpresa', None, '1 + il numero di **Carte Combattimento** del cacciatore.', 'Infliggi 1 **Infortunio**. Scarta metà delle tue **Carte Combattimento** (per eccesso).', 'ma172', 5),
]
ATTACCHI = []
for i, (t, nome, f, ftesto, eff, fo, ix) in enumerate(_MA):
    ATTACCHI.append({'id': 'a%02d' % i, 'tipo': t, 'nome': nome, 'forza': f, 'forza_testo': ftesto, 'testo': eff, 'img': [fo, ix]})

# ------------------------------------------------------------------ mostri
# ferite: [arma, premio] premio '' / 'P' (sacerdote) / 'A' (artefatto neutrale)
MOSTRI = {
    'ciclope': {'n': 'Ciclope', 'ferite': [['torcia', ''], ['torcia', ''], ['ascia', 'P'], ['mazza', ''], ['mazza', '']],
                'speciale': 'Infliggi 1 **Infortunio**. Riduci per sempre di 1 un **Attributo** dell\'**Eroe**.',
                'regione': 'Infliggi 1 **Infortunio** a tutti gli **Eroi** nella **Regione** del Ciclope e in tutte le **Regioni** confinanti.',
                'passiva': '', 'premio': 'occhio_ciclope'},
    'idra': {'n': 'Idra', 'ferite': [['spada', ''], ['torcia', ''], ['mazza', ''], ['spada', 'P'], ['mazza', 'A'], ['torcia', '']],
             'speciale': 'Guarisci tutte le **Ferite** dell\'Idra.',
             'regione': 'Uccidi 1 **Oplita** nella **Regione** dell\'Idra e in ogni **Regione** confinante.',
             'passiva': '', 'premio': 'frecce'},
    'medusa': {'n': 'Medusa', 'ferite': [['arco', ''], ['torcia', 'P'], ['arco', ''], ['lancia', 'A'], ['arco', ''], ['torcia', '']],
               'speciale': 'Infliggi 1 **Infortunio**. Se la **Velocità** dell\'**Eroe** è minore di 3, la **Caccia** termina subito.',
               'regione': 'Uccidi 1 **Oplita**.',
               'passiva': 'Gli **Opliti** non possono uscire da una **Regione** in cui c\'è Medusa.', 'premio': 'sangue_medusa'},
    'sfinge': {'n': 'Sfinge', 'ferite': [['arco', ''], ['arco', ''], ['mazza', ''], ['lancia', 'P'], ['mazza', '']],
               'speciale': 'Infliggi 1 **Infortunio**. Se il **Comando** dell\'**Eroe** è minore di 3, la **Caccia** termina subito.',
               'regione': 'Uccidi 1 **Oplita**.',
               'passiva': 'Nessuno può **Reclutare Opliti** in alcun modo in una **Regione** in cui c\'è la Sfinge.', 'premio': 'testa_sfinge'},
    'cerbero': {'n': 'Cerbero', 'ferite': [['torcia', ''], ['spada', ''], ['spada', ''], ['arco', 'P'], ['mazza', 'A'], ['spada', ''], ['spada', '']],
                'speciale': 'Infliggi 3 **Infortuni**.',
                'regione': 'Uccidi 3 **Opliti**.',
                'passiva': '', 'premio': 'catene'},
    'chimera': {'n': 'Chimera', 'ferite': [['arco', ''], ['ascia', ''], ['arco', ''], ['mazza', 'P']],
                'speciale': 'Infliggi 1 **Infortunio**. Tieni 1 delle tue **Carte Combattimento** e scarta le altre.',
                'regione': 'Uccidi 1 **Oplita**. Sposta la Chimera nella **Regione** con il **Monumento** più alto.',
                'passiva': 'Se la Chimera è in una **Regione** con un **Monumento**, nessuno può mandare **Sacerdoti** a quel **Monumento**.', 'premio': 'fuoco_chimera'},
    'minotauro': {'n': 'Minotauro', 'ferite': [['lancia', 'P'], ['ascia', 'P'], ['torcia', ''], ['spada', ''], ['spada', '']],
                  'speciale': 'Infliggi 2 **Infortuni**. Scarta metà delle tue **Carte Combattimento** (per eccesso).',
                  'regione': 'Uccidi 1 **Oplita**. Chi controlla la **Regione** deve sacrificare 1 **Sacerdote**.',
                  'passiva': '', 'premio': 'corno_minotauro'},
}

# ------------------------------------------------------------------ eventi: imprese e mostri
# requisiti di un gradino: L comando, F forza, V velocita, VF velocità o forza, P sacerdoti, C città, T templi, A artefatti
# costi: scarta (carte), sacrifica (sacerdoti), infortuni
IMPRESE = [
    {'id': 'amazzoni', 'n': 'Regina delle Amazzoni', 'regione': 'calcidica', 'img': ['ev198', 0],
     'gradini': [{'L': 2}, {'L': 2, 'P': 1}, {'L': 2, 'sacrifica': 1}],
     'premio': 'Aumenta la tua **Forza** di 1 e pesca 2 **Carte Combattimento**.'},
    {'id': 'vello', 'n': 'Spedizione per il Vello d\'Oro', 'regione': 'arcadia', 'img': ['ev198', 1],
     'gradini': [{'L': 2}, {'L': 2, 'V': 2}, {'L': 2, 'V': 2, 'A': 1}],
     'premio': '**Recluta** 3 **Opliti** in una **Regione** che controlli.'},
    {'id': 'calidonia', 'n': 'Caccia di Calidone', 'regione': 'etolia', 'img': ['ev198', 2],
     'gradini': [{'V': 2, 'C': 2}, {'V': 2, 'C': 3}, {'V': 3, 'C': 3}],
     'premio': '**Recluta** 2 **Opliti** in ogni **Regione** che controlli con una **Città** o **Sparta**.'},
    {'id': 'gerione', 'n': 'I buoi di Gerione', 'regione': 'beozia', 'img': ['ev198', 3],
     'gradini': [{'F': 2}, {'F': 4}, {'F': 4, 'scarta': 2}],
     'premio': 'Porta a 3 uno degli **Attributi** del tuo **Eroe**.'},
    {'id': 'toro', 'n': 'Cattura del Toro di Creta', 'regione': 'creta', 'img': ['ev198', 4],
     'gradini': [{'VF': 3}, {'VF': 3, 'scarta': 2}, {'VF': 4, 'scarta': 2}],
     'premio': 'Prendi un **Segnalino Gloria** che non sia in possesso di un altro giocatore.'},
    {'id': 'prometeo', 'n': 'Liberare Prometeo', 'regione': 'macedonia', 'img': ['ev198', 5],
     'gradini': [{'scarta': 1}, {'scarta': 2}, {'scarta': 4}],
     'premio': 'Aggiungi 1 **Sacerdote** alla tua **Riserva** e **Recluta** 2 **Opliti** in una **Regione** che controlli.'},
    {'id': 'stalle', 'n': 'Le stalle di Augia', 'regione': 'elide', 'img': ['ev198', 6],
     'gradini': [{'V': 2}, {'V': 2, 'infortuni': 2}, {'V': 2, 'infortuni': 2}],
     'premio': 'Tieni questa carta. Scartala per giocare 2 **Azioni Speciali** in un **Turno** (invece di 1).', 'tieni': True},
    {'id': 'atlante', 'n': 'Aiuto ad Atlante', 'regione': 'messenia', 'img': ['evatlante', 0],
     'gradini': [{'F': 2}, {'F': 4}, {'F': 5}],
     'premio': 'Tieni questa carta. In qualsiasi momento puoi scartarla per togliere tutti i tuoi **Segnalini Azione Usata** e pescare 2 **Carte Combattimento**.', 'tieni': True},
    {'id': 'stinfalo', 'n': 'Gli uccelli di Stinfalo', 'regione': 'corinzia', 'img': ['ev199', 0],
     'gradini': [{'P': 1}, {'P': 1, 'T': 2}, {'P': 2, 'T': 2}],
     'premio': 'Pesca 3 **Artefatti Neutrali** e tienine uno.'},
]
EVENTI_MOSTRO = [
    {'id': 'm_idra1', 'mostro': 'idra', 'regione': 'calcidica', 'img': ['ev199', 1], 'evolve': {'ferite': ['arco', 'arco']}, 'testo': ''},
    {'id': 'm_sfinge1', 'mostro': 'sfinge', 'regione': 'tessaglia', 'img': ['ev199', 2], 'evolve': {'ferite': ['torcia', 'torcia']}, 'testo': ''},
    {'id': 'm_minotauro1', 'mostro': 'minotauro', 'regione': 'beozia', 'img': ['ev199', 3], 'evolve': {'ferite': ['spada']}, 'testo': ''},
    {'id': 'm_ciclope1', 'mostro': 'ciclope', 'regione': 'eubea', 'img': ['ev199', 4], 'evolve': {'ferite': ['mazza']}, 'testo': ''},
    {'id': 'm_chimera1', 'mostro': 'chimera', 'regione': 'arcadia', 'img': ['ev199', 5], 'evolve': {'ferite': ['mazza', 'spada']}, 'testo': ''},
    {'id': 'm_medusa1', 'mostro': 'medusa', 'regione': 'focide', 'img': ['ev199', 6], 'evolve': {'ferite': ['ascia']}, 'testo': ''},
    {'id': 'm_cerbero1', 'mostro': 'cerbero', 'regione': 'locride', 'img': ['ev199', 7], 'evolve': {'ferite': ['lancia']}, 'testo': ''},
    {'id': 'm_minotauro2', 'mostro': 'minotauro', 'regione': 'creta', 'img': ['ev200', 0], 'evolve': {'regola': 'sacerdote_caccia'},
     'testo': 'Per iniziare una **Caccia** devi avere almeno 1 **Sacerdote** nella tua **Riserva**.'},
    {'id': 'm_cerbero2', 'mostro': 'cerbero', 'regione': 'epiro', 'img': ['ev200', 1], 'evolve': {'regola': 'primo_attacco'},
     'testo': 'La prima **Carta Attacco del Mostro** aggiunge 3 alla sua **Forza**. Se non ti difendi, la **Caccia** termina, oltre agli altri effetti.'},
    {'id': 'm_medusa2', 'mostro': 'medusa', 'regione': 'attica', 'img': ['ev200', 2], 'evolve': {'regola': 'pesca_velocita'},
     'testo': 'All\'inizio di una **Caccia** peschi **Carte Combattimento** pari alla tua **Velocità** invece che alla tua **Forza**.'},
    {'id': 'm_ciclope2', 'mostro': 'ciclope', 'regione': 'acarnania', 'img': ['ev200', 3], 'evolve': {'regola': 'attacchi_piu1'},
     'testo': 'Aggiungi 1 alla **Forza** di tutte le **Carte Attacco del Mostro** del Ciclope.'},
    {'id': 'm_chimera2', 'mostro': 'chimera', 'regione': 'macedonia', 'img': ['ev200', 4], 'evolve': {'regola': 'entra_uccide'},
     'testo': 'Ogni volta che degli **Opliti** entrano in una **Regione** con la Chimera, uccidine uno.'},
    {'id': 'm_idra2', 'mostro': 'idra', 'regione': 'argolide', 'img': ['ev200', 5], 'evolve': {'regola': 'tre_ferite'},
     'testo': 'Se l\'Idra ha 3 o più **Ferite**, aggiungi 2 alla **Forza** di tutte le sue **Carte Attacco del Mostro**.'},
    {'id': 'm_sfinge2', 'mostro': 'sfinge', 'regione': 'messenia', 'img': ['ev200', 6], 'evolve': {'regola': 'comando3'},
     'testo': 'Per iniziare una **Caccia**, l\'**Eroe** deve avere **Comando** almeno 3.'},
]

# ------------------------------------------------------------------ artefatti (20)
ARTEFATTI = {
    # degli dei (sotto i monumenti)
    'tuono': {'n': 'Tuono di Zeus', 'tipo': 'dio', 'img': ['tuono', 0],
              'testo': 'Infliggi 1 **Ferita** a qualsiasi **Mostro** sulla **Mappa**. Oppure infliggi 1 **Infortunio** a un **Eroe** nemico (il nemico sceglie l\'**Attributo**).'},
    'civetta': {'n': 'Civetta di Atena', 'tipo': 'dio', 'img': ['art29', 0], 'testo': 'Pesca 2 **Carte Combattimento** e tienine 1.'},
    'calzari': {'n': 'Calzari di Ermes', 'tipo': 'dio', 'img': ['art29', 1],
                'testo': 'Metti il tuo **Eroe** in qualsiasi **Regione** della **Mappa** (non conta come **Movimento dell\'Eroe**).'},
    # dei mostri
    'frecce': {'n': 'Frecce avvelenate', 'tipo': 'mostro', 'img': ['art29', 4],
               'testo': 'Usalo all\'inizio di una **Caccia** per infliggere 1 **Ferita** qualsiasi al **Mostro** e pescare 1 **Carta Combattimento**.'},
    'testa_sfinge': {'n': 'Testa della Sfinge', 'tipo': 'mostro', 'img': ['art29', 5],
                     'testo': 'Metti il tuo **Segnalino Controllo** su una **Regione Neutrale** con il tuo **Eroe** e **Recluta** 1 **Oplita** lì.'},
    'sangue_medusa': {'n': 'Sangue di Medusa', 'tipo': 'mostro', 'img': ['art29', 6],
                      'testo': 'Usalo dopo una **Battaglia**. Puoi ignorare 1 tuo **Simbolo Perdite** o aggiungerne 1 al totale del nemico.'},
    'catene': {'n': 'Catene adamantine', 'tipo': 'mostro', 'img': ['art29', 7], 'testo': 'Uccidi 3 **Opliti** in una **Regione** con il tuo **Eroe**.'},
    'occhio_ciclope': {'n': 'Occhio del Ciclope', 'tipo': 'mostro', 'img': ['art29', 8],
                       'testo': 'Aggiungi 1 **Sacerdote** alla tua **Riserva** se il tuo **Eroe** è in una **Regione** con un **Tempio**.'},
    'corno_minotauro': {'n': 'Corno del Minotauro', 'tipo': 'mostro', 'img': ['art29', 9],
                        'testo': 'Usalo quando difendi in una **Battaglia**. Sposta subito un numero qualsiasi dei tuoi **Opliti** dalle **Regioni** confinanti nella **Regione** della **Battaglia**.'},
    'fuoco_chimera': {'n': 'Fuoco della Chimera', 'tipo': 'mostro', 'img': ['art29', 10], 'testo': 'Uccidi 1 **Oplita** in una **Regione** con il tuo **Eroe**.'},
    # neutrali
    'occhio_graie': {'n': 'Occhio delle Graie', 'tipo': 'neutrale', 'img': ['art29', 3],
                     'testo': 'Usalo durante una **Caccia** o una **Battaglia**. Puoi scartare un numero qualsiasi di **Carte Combattimento** e poi pescarne altrettante.'},
    'vaso_pandora': {'n': 'Vaso di Pandora', 'tipo': 'neutrale', 'img': ['art29', 11],
                     'testo': 'Risolvi una **Fase dei Mostri** in più (tira il **Dado dei Mostri** per ogni **Mostro**). Decidi tu movimenti e scelte del dado.'},
    'caduceo': {'n': 'Caduceo', 'tipo': 'neutrale', 'img': ['art29', 12],
                'testo': 'Usalo prima di una **Battaglia**. Il tuo nemico deve scartare 1 **Carta Combattimento** a sua scelta.'},
    'cornucopia': {'n': 'Cornucopia', 'tipo': 'neutrale', 'img': ['art29', 13],
                   'testo': '**Recluta** 2 **Opliti** in una **Regione** che controlli con una **Città** o **Sparta**.'},
    'ambrosia': {'n': 'Ambrosia', 'tipo': 'neutrale', 'img': ['art29', 14], 'testo': 'Guarisci tutti gli **Infortuni** del tuo **Eroe**.'},
    'tromba_fama': {'n': 'Tromba della Fama', 'tipo': 'neutrale', 'img': ['art29', 15],
                    'testo': 'Togli un **Segnalino Azione Usata** da una delle tue **Azioni Speciali**.'},
    'filo_arianna': {'n': 'Filo di Arianna', 'tipo': 'neutrale', 'img': ['art174', 0], 'testo': 'Sposta un **Mostro** a scelta di 1 o 2 **Regioni**.'},
    'freccia_apollo': {'n': 'Freccia di Apollo', 'tipo': 'neutrale', 'img': ['art174', 1],
                       'testo': 'Usala prima di una **Battaglia** in una **Regione** confinante con quella del tuo **Eroe**. Aggiungi 2 alla tua **Forza dell\'Esercito** in questa **Battaglia**.'},
    'harpe': {'n': 'Harpe', 'tipo': 'neutrale', 'img': ['art174', 2], 'testo': 'Usala prima di una **Battaglia** o di una **Caccia**. Pesca 1 **Carta Combattimento**.'},
    'egida': {'n': 'Egida', 'tipo': 'neutrale', 'img': ['art174', 3], 'testo': 'Usala per proteggere 1 o 2 tuoi **Opliti** dalla morte.'},
}

# ------------------------------------------------------------------ benedizioni (36)
BENEDIZIONI = {
    # Zeus
    'punto_debole': {'dio': 'zeus', 'n': 'Punto debole', 'img': ['bz55', 0], 'testo': 'All\'inizio di una **Caccia**, scarta 1 **Carta Combattimento** per infliggere 1 **Ferita** di qualsiasi tipo.'},
    'sacrificio': {'dio': 'zeus', 'n': 'Sacrificio di carne', 'img': ['bz55', 1], 'testo': 'Durante una **Caccia**, sacrifica 1 **Sacerdote** della tua **Riserva** per guarire 1 **Infortunio** e pescare 1 **Carta Combattimento**.'},
    'ira_eroe': {'dio': 'zeus', 'n': 'Ira dell\'eroe', 'img': ['bz55', 2], 'testo': 'Dopo il tuo **Movimento dell\'Eroe**, scarta 1 **Carta Combattimento** per uccidere 2 **Opliti** nella **Regione** del tuo **Eroe**.'},
    'sostegno_b': {'dio': 'zeus', 'n': 'Sostegno locale', 'img': ['bz55', 3], 'testo': 'La **Popolazione** di tutte le **Regioni** è ridotta di 1 a tuo favore (minimo 1).'},
    'caccia_ispirata': {'dio': 'zeus', 'n': 'Caccia ispiratrice', 'img': ['bz55', 4], 'testo': 'Quando inizi una **Caccia**, aggiungi 1 **Sacerdote** alla tua **Riserva**.'},
    'addestramento': {'dio': 'zeus', 'n': 'Addestramento', 'img': ['bz55', 5], 'testo': 'Quando usi l\'**Azione Speciale** «Preparazione», pesca 1 **Carta Combattimento** in più.'},
    'gloria_zeus': {'dio': 'zeus', 'n': 'Gloria di Zeus', 'img': ['bz55', 6], 'testo': 'Quando usi l\'**Azione Speciale** «Usurpazione», puoi **Reclutare** fino a 3 **Opliti** (invece di 1).'},
    'flessioni': {'dio': 'zeus', 'n': 'Flessioni', 'img': ['bz55', 7], 'testo': 'Invece del **Movimento dell\'Eroe**, pesca 1 **Carta Combattimento**.'},
    'caccia_selvaggia': {'dio': 'zeus', 'n': 'Caccia selvaggia', 'img': ['bz56', 0], 'testo': 'Invece del **Movimento dell\'Eroe**, riduci per sempre di 1 la tua **Forza** per iniziare una **Caccia**.'},
    'forza_divina': {'dio': 'zeus', 'n': 'Forza divina', 'img': ['bz56', 1], 'testo': 'Aggiungi 1 alla **Forza** del tuo **Eroe** quando ricevi questa **Benedizione**. Ogni volta che qualcuno costruisce un **Monumento**, puoi guarire 1 **Infortunio** del tuo **Eroe**.'},
    'armeria': {'dio': 'zeus', 'n': 'Armeria', 'img': ['bz56', 2], 'testo': 'Prendi 2 **Carte Combattimento** quando ricevi questa **Benedizione**. Il tuo limite di **Carte Combattimento** è 6 invece di 4.'},
    'tiro_mortale': {'dio': 'zeus', 'n': 'Tiro mortale', 'img': ['bz56', 3], 'testo': 'Scarta una **Carta Combattimento** con l\'arco per infliggere 1 **Ferita** a un **Mostro** o uccidere 2 **Opliti** nella **Regione** del tuo **Eroe**.'},
    # Atena
    'manovra_restrittiva': {'dio': 'atena', 'n': 'Manovra restrittiva', 'img': ['ba49', 0], 'testo': 'Quando difendi in una **Battaglia**, il tuo nemico può giocare solo 1 **Carta Combattimento**.'},
    'morale': {'dio': 'atena', 'n': 'Morale incrollabile', 'img': ['ba49', 1], 'testo': 'Quando l\'avversario ha più **Opliti** di te in una **Battaglia**, uccidi 1 **Oplita** del suo **Esercito** prima che la **Battaglia** inizi.'},
    'piano': {'dio': 'atena', 'n': 'Piano perfetto', 'img': ['ba49', 2], 'testo': 'Quando giochi una **Carta Combattimento** in una **Caccia** o in una **Battaglia**, sacrifica 1 **Sacerdote** per aggiungere 3 alla sua **Forza**.'},
    'preghiera_battaglia': {'dio': 'atena', 'n': 'Preghiera di battaglia', 'img': ['ba49', 3], 'testo': 'Usala in qualsiasi momento. Sacrifica 1 **Sacerdote** per pescare 1 **Carta Combattimento**.'},
    'niente_logoramento': {'dio': 'atena', 'n': 'Nessun logoramento', 'img': ['ba49', 4], 'testo': 'In una **Battaglia** puoi ignorare i **Simboli Perdite** della prima **Carta Combattimento** che giochi.'},
    'sempre_pronti': {'dio': 'atena', 'n': 'Sempre pronti', 'img': ['ba49', 5], 'testo': 'All\'inizio di una **Battaglia**, pesca 1 **Carta Combattimento** se non ne hai.'},
    'volontari': {'dio': 'atena', 'n': 'Volontari locali', 'img': ['ba49', 6], 'testo': 'Invece del **Movimento degli Opliti**, puoi reclutare 2 **Opliti** in una **Regione** che controlli.'},
    'mobilitazione': {'dio': 'atena', 'n': 'Mobilitazione', 'img': ['ba49', 7], 'testo': 'Quando usi l\'**Azione Speciale** «Reclutamento», puoi **Reclutare** 2 **Opliti** in più in una **Regione** che controlli.'},
    'difesa_salda': {'dio': 'atena', 'n': 'Difesa salda', 'img': ['bah50', 0], 'testo': 'Quando difendi in una **Battaglia**, aggiungi 1 alla tua **Forza dell\'Esercito**.'},
    'presenza_eroica': {'dio': 'atena', 'n': 'Presenza eroica', 'img': ['bah50', 1], 'testo': 'Se una **Battaglia** si combatte in una **Regione** con il tuo **Eroe**, aggiungi 2 alla tua **Forza dell\'Esercito**.'},
    'tattico': {'dio': 'atena', 'n': 'Tattico astuto', 'img': ['bah50', 2], 'testo': 'Ogni **Carta Combattimento** che giochi in **Battaglia** aggiunge 1 alla tua **Forza dell\'Esercito**.'},
    'dono_atena': {'dio': 'atena', 'n': 'Dono di Atena', 'img': ['bah50', 3], 'testo': 'Dopo aver vinto una **Battaglia**, aggiungi 1 **Sacerdote** alla tua **Riserva**.'},
    # Ermes
    'tempio_ermes': {'dio': 'ermes', 'n': 'Tempio di Ermes', 'img': ['bah50', 4], 'testo': 'Aggiungi 1 **Sacerdote** alla tua **Riserva** quando prendi questa **Benedizione**. Dopo l\'**Azione Speciale** «Costruisci Tempio», esegui subito un\'altra **Azione Speciale**.'},
    'esilio': {'dio': 'ermes', 'n': 'Esilio', 'img': ['bah50', 5], 'testo': 'Infliggi 1 **Infortunio** al tuo **Eroe** per spostare un **Mostro** dalla **Regione** del tuo **Eroe** in qualsiasi **Regione** della **Mappa**.'},
    'stivali_alati': {'dio': 'ermes', 'n': 'Stivali alati', 'img': ['bah50', 6], 'testo': 'Invece del **Movimento degli Opliti**, puoi spostare 1 tuo **Oplita** in qualsiasi **Regione** della **Mappa**.'},
    'marcia_forzata': {'dio': 'ermes', 'n': 'Marcia forzata', 'img': ['bah50', 7], 'testo': 'Con l\'**Azione Speciale** «Marcia» puoi spostare il tuo **Esercito** di 2 **Regioni**.'},
    'imboscata': {'dio': 'ermes', 'n': 'Imboscata!', 'img': ['bh51', 0], 'testo': 'Se un nemico attacca una tua **Regione** con un **Oplita Fortificato**, uccidi 1 suo **Oplita** prima della **Battaglia**.'},
    'retroguardia': {'dio': 'ermes', 'n': 'Retroguardia', 'img': ['bh51', 1], 'testo': 'Dopo l\'**Azione Speciale** «Marcia», puoi **Reclutare** 2 **Opliti** nella **Regione** da cui è partito il tuo **Esercito**.'},
    'lotta_estenuante': {'dio': 'ermes', 'n': 'Lotta estenuante', 'img': ['bh51', 2], 'testo': 'Puoi usare l\'**Azione Speciale** «Caccia» anche se ha un **Segnalino Azione Usata**: infliggi 1 **Infortunio** al tuo **Eroe** e metti un **Segnalino Azione Usata** su questa carta.'},
    'marcia_assassina': {'dio': 'ermes', 'n': 'Marcia assassina', 'img': ['bh51', 3], 'testo': 'Con l\'**Azione Speciale** «Marcia» puoi uccidere 2 **Opliti** del tuo **Esercito** e spostarlo in qualsiasi **Regione** della **Mappa**.'},
    'forza_risposta': {'dio': 'ermes', 'n': 'Forza di risposta', 'img': ['bh51', 4], 'testo': 'Quando difendi in una **Battaglia**, sposta subito nella **Regione** della **Battaglia** un numero di **Opliti** pari o inferiore alla **Velocità** del tuo **Eroe** da una **Regione** confinante.'},
    'bluff': {'dio': 'ermes', 'n': 'Bluff', 'img': ['bh51', 5], 'testo': 'In una **Battaglia**, dopo che tu e il tuo nemico avete passato, puoi giocare una **Carta Combattimento** in più.'},
    'apprendista': {'dio': 'ermes', 'n': 'Apprendista dell\'eroe', 'img': ['bh51', 6], 'testo': 'Invece del **Movimento dell\'Eroe**, puoi spostare un tuo **Oplita** di un numero di **Regioni** pari alla **Velocità** del tuo **Eroe**.'},
    'schivata': {'dio': 'ermes', 'n': 'Schivata avanzata', 'img': ['bh51', 7], 'testo': 'Aggiungi 1 alla **Velocità** del tuo **Eroe** quando ricevi questa **Benedizione**. Una volta per **Caccia** puoi aggiungere la tua **Velocità** alla **Forza** di una **Carta Combattimento** in difesa.'},
}

# ------------------------------------------------------------------ carte tempio (5)
TEMPLI = [
    {'id': 't0', 'scelte': [2, 3, 5, 7], 'oracolo': 'artefatti', 'testo': 'Pesca 3 **Artefatti Neutrali** e tienine uno.', 'img': ['tempio', 0]},
    {'id': 't1', 'scelte': [2, 3, 5, 7], 'oracolo': 'azione', 'testo': 'Puoi giocare un\'altra **Azione Speciale** in questo turno.', 'img': ['tempio', 1]},
    {'id': 't2', 'scelte': [2, 3, 6, 8], 'oracolo': 'sacerdote', 'testo': 'Aggiungi 1 **Sacerdote** in più alla tua **Riserva** e inizia una **Scelta di Benedizioni**.', 'img': ['tempio', 2]},
    {'id': 't4', 'scelte': [3, 4, 6, 7], 'oracolo': 'attributi', 'testo': 'Aumenta per sempre di 1 due **Attributi** diversi.', 'img': ['tempio', 4]},
    {'id': 't6', 'scelte': [3, 4, 5, 7], 'oracolo': 'carte', 'testo': 'Pesca **Carte Combattimento** fino al tuo limite.', 'img': ['tempio', 6]},
]

AZIONI = {
    'preparazione': {'n': 'Preparazione', 'd': 'Scegli 2 tra: guarisci 1 Infortunio, pesca 1 Carta Combattimento, recluta 1 Oplita nella regione del tuo Eroe (anche la stessa due volte).'},
    'caccia': {'n': 'Caccia', 'd': 'Combatti un Mostro nella regione del tuo Eroe.'},
    'usurpazione': {'n': 'Usurpazione', 'd': 'Con un Segnalino Gloria del colore della regione del tuo Eroe ne prendi il controllo e recluti 1 Oplita: i nemici si ritirano senza perdite.'},
    'tempio': {'n': 'Costruisci Tempio', 'd': 'Costruisci un Tempio in una tua regione con un santuario e prendi 1 Sacerdote.'},
    'reclutamento': {'n': 'Reclutamento', 'd': 'Recluta 2 Opliti in ogni tua regione con una Città (4 a Sparta).'},
    'marcia': {'n': 'Marcia', 'd': 'Sposta un numero qualsiasi di Opliti da una regione a una regione confinante.'},
    'monumento': {'n': 'Costruisci Monumento', 'd': 'Aggiungi un livello a un Monumento. Fine del giro: tutti riprendono le azioni, gli artefatti si ricaricano, poi Fase dei Mostri e Fase degli Eventi.'},
}

if __name__ == '__main__':
    import json, os
    R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
    vicini = {r: [] for r in REGIONI}
    for a, b in CONFINI:
        vicini[a].append(b); vicini[b].append(a)
    mare = {r: [] for r in REGIONI}
    for a, b in ROTTE:
        mare[a].append(b); mare[b].append(a)
    terra_di = {}
    for t, x in TERRE.items():
        for r in x['r']:
            terra_di[r] = t
    for r, x in REGIONI.items():
        x['terra'] = terra_di[r]
        x['vicini'] = sorted(vicini[r]) + sorted(mare[r])
        x['mare'] = sorted(mare[r])
    out = dict(TERRE=TERRE, REGIONI=REGIONI, MONUMENTI=MONUMENTI, ATTRIBUTI=ATTRIBUTI, EROI=EROI,
               COLORI_ESERCITI=COLORI_ESERCITI, NOMI_ESERCITI=NOMI_ESERCITI, ARMI=ARMI,
               COMBATTIMENTO=COMBATTIMENTO, ATTACCHI=ATTACCHI, MOSTRI=MOSTRI, IMPRESE=IMPRESE,
               EVENTI_MOSTRO=EVENTI_MOSTRO, ARTEFATTI=ARTEFATTI, BENEDIZIONI=BENEDIZIONI, TEMPLI=TEMPLI, AZIONI=AZIONI)
    os.makedirs(R + '/assets/dati', exist_ok=True)
    json.dump(out, open(R + '/assets/dati/carte.json', 'w'), ensure_ascii=False, indent=1)
    # controllo: ogni regione ha almeno un vicino e il grafo è connesso
    vis, st = set(), ['macedonia']
    while st:
        r = st.pop()
        if r in vis: continue
        vis.add(r); st += REGIONI[r]['vicini']
    assert len(vis) == len(REGIONI), set(REGIONI) - vis
    print('carte.json scritto:', len(COMBATTIMENTO), 'combattimento,', len(ATTACCHI), 'attacchi,', len(IMPRESE), 'imprese,',
          len(EVENTI_MOSTRO), 'mostri,', len(ARTEFATTI), 'artefatti,', len(BENEDIZIONI), 'benedizioni')
