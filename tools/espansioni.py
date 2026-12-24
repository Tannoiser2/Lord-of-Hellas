#!/usr/bin/env python3
"""Testi italiani delle espansioni (regole «Lords of Hellas Reworked 1.51»): scrive assets/dati/espansioni.json.

Fonte: il modulo TTS «Lords of Hellas - Reworked» (carte e plance) e il suo regolamento.
Formato del testo come in carte.py: **parola** = grassetto.
Uso: python3 tools/espansioni.py
"""
import json, os

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

# ------------------------------------------------------------------ nuove regioni (Atlantide 5 giocatori, Troia 6)
TERRE_NUOVE = {
    'viola': {'n': 'Atlantide', 'regioni': ['atlantide_nord', 'cerchio_interno', 'atlantide_sud']},
    'marrone': {'n': 'Troade', 'regioni': ['troia', 'misia', 'lesbo', 'ionia']},
}

# ------------------------------------------------------------------ mazzo degli eventi Reworked (25): regione, livello del mostro da piazzare, livelli da attivare
EVENTI_R = [
    ('macedonia', 1, 3, 2), ('calcidica', 2, 1, 3), ('epiro', 3, 2, 1), ('tessaglia', 1, 3, 2), ('acarnania', 1, 1, 3),
    ('etolia', 2, 1, 3), ('locride', 3, 1, 2), ('focide', 3, 1, 2), ('eubea', 1, 3, 2), ('beozia', 2, 3, 1),
    ('corinzia', 2, 3, 1), ('attica', 3, 2, 1), ('acaia', 3, 1, 2), ('elide', 3, 1, 2), ('arcadia', 1, 2, 3),
    ('messenia', 1, 3, 2), ('argolide', 2, 3, 1), ('laconia', 3, 2, 1), ('creta', 2, 3, 1),
    ('atlantide_nord', 2, 3, 1), ('cerchio_interno', 3, 2, 1), ('atlantide_sud', 1, 2, 3),
    ('misia', 2, 1, 3), ('lesbo', 3, 1, 2), ('ionia', 1, 3, 2),
]
EVENTI_REWORKED = [{'id': 'e%02d' % i, 'regione': r, 'piazza': p, 'attiva': [a, b], 'img': ['ev_r', i]}
                   for i, (r, p, a, b) in enumerate(EVENTI_R)]

# livelli dei mostri (Reworked): 2 per livello (3 con 5-6 giocatori)
LIVELLI_MOSTRI = {
    1: ['chimera', 'ciclope', 'sirena', 'sfinge', 'talos'],
    2: ['ceto', 'chirone', 'idra', 'minotauro', 'satiro'],
    3: ['aracne', 'cerbero', 'medusa', 'pitone', 'tifone'],
}

# ------------------------------------------------------------------ eroi nuovi
EROI_NUOVI = {
    'cassandra': {'n': 'Cassandra', 'colore_preferito': 'gialla',
                  'abilita': 'Dopo ogni **Scelta di Benedizioni** pesca 1 **Benedizione** in più: puoi scambiarla con quella che hai preso o scartarla.',
                  'bonus': 'Cassandra inizia con 1 solo **Oplita**, ma metti comunque un **Segnalino di Controllo** nella **Regione** di partenza, qualunque sia la sua **Popolazione**.',
                  'consiglio': 'Cassandra vive di benedizioni: punta ai templi che fanno partire la Scelta e costruisci il tuo eroe con i poteri degli dei.'},
    'odisseo': {'n': 'Odisseo', 'colore_preferito': 'blu',
                'abilita': 'Quando Odisseo è in una **Regione** con una **Città** o **Sparta**, la **Popolazione** di quella **Regione** è ridotta di 1 per te.',
                'bonus': 'All\'inizio della partita Odisseo può partire in una **Regione** diversa da quella dei tuoi **Opliti**.',
                'consiglio': 'Odisseo prende le città con meno soldati: portalo dove vuoi conquistare e fai seguire l\'esercito.'},
    'cleito': {'n': 'Cleito', 'colore_preferito': 'viola',
               'abilita': 'Invece del **Movimento dell\'Eroe** puoi guarire 1 **Infortunio** di Cleito.',
               'bonus': 'Cleito inizia con 1 **Sacerdote** nella tua **Riserva**.',
               'consiglio': 'Cleito si cura da sola: è perfetta per cacciare i mostri uno dopo l\'altro senza fermarsi a prepararsi.'},
    'ettore': {'n': 'Ettore', 'colore_preferito': 'rossa',
               'abilita': 'I tuoi **Opliti** fortificati danno +1 in più alla **Forza dell\'Esercito**.',
               'bonus': 'Ettore inizia con **Comando** 2.',
               'consiglio': 'Ettore difende le città meglio di chiunque: tieni un oplita fortificato in ogni città importante.'},
}

# ------------------------------------------------------------------ mostri nuovi (plance)
MOSTRI_NUOVI = {
    'ceto': {'n': 'Ceto', 'ferite': [['mazza', ''], ['spada', ''], ['arco', 'P'], ['torcia', 'A'], ['spada', ''], ['mazza', '']],
             'speciale': 'Infliggi 2 **Infortuni**. Scarta metà delle tue **Carte Combattimento** (per eccesso).',
             'regione': 'Uccidi 1 **Oplita** in 3 diverse **Regioni** con un **Porto** (il massimo possibile).',
             'passiva': 'Ceto sta su una **Rotta Marittima**: **Eroi** e **Opliti** non possono usare la **Rotta** su cui si trova.',
             'premio': 'tentacolo', 'mare': True},
    'chirone': {'n': 'Chirone', 'ferite': [['arco', ''], ['arco', ''], ['lancia', 'A'], ['mazza', ''], ['ascia', ''], ['spada', '']],
                'speciale': 'Infliggi 1 **Infortunio**. Scarta 1 **Artefatto** (se ne hai).',
                'regione': 'Se è ferito: uccidi 1 **Oplita** in ogni **Regione** di questa **Terra**. Se non è ferito: guarisci 1 **Infortunio** a ogni **Eroe** in questa **Terra**.',
                'passiva': '', 'premio': 'lancia_cenere'},
    'sirena': {'n': 'Sirena', 'ferite': [['arco', ''], ['arco', ''], ['lancia', 'P'], ['lancia', '']],
               'speciale': 'La **Caccia** termina subito. L\'**Eroe** finisce sulla plancia della Sirena ed è fuori gioco: dopo il prossimo **Costruisci Monumento** torna in gioco in **Eubea**.',
               'regione': 'Uccidi 2 **Opliti**.',
               'passiva': 'La Sirena si muove solo fra **Regioni** con un **Porto**.', 'premio': 'corona_sirena'},
    'talos': {'n': 'Talos', 'ferite': [['torcia', ''], ['spada', ''], ['mazza', 'P'], ['mazza', 'A'], ['torcia', ''], ['torcia', '']],
              'speciale': 'La **Caccia** termina subito. Infliggi 1 **Infortunio** (sceglie chi controlla Talos l\'**Attributo**) e Talos guarisce 1 sua **Ferita** (non di **Mazza**).',
              'regione': 'Uccidi 1 **Oplita** in una **Regione** della **Terra** in cui si trova Talos.',
              'passiva': '', 'premio': ''},
    'satiro': {'n': 'Satiro', 'ferite': [['arco', 'A'], ['ascia', 'P'], ['spada', ''], ['mazza', ''], ['spada', '']],
               'speciale': 'La **Caccia** termina subito. Chi controlla il Satiro può mettere l\'**Eroe** in qualsiasi **Regione**.',
               'regione': 'Uccidi 1 **Oplita**. Togli qualsiasi **Segnalino di Controllo** da questa **Regione**.',
               'passiva': 'Nessuno può mettere **Segnalini di Controllo** nella **Regione** in cui si trova il Satiro.', 'premio': 'flauto_pan'},
    'aracne': {'n': 'Aracne', 'ferite': [['mazza', 'A'], ['torcia', ''], ['spada', 'P'], ['torcia', ''], ['torcia', '']],
               'speciale': 'La **Caccia** termina subito. L\'**Eroe** finisce sulla plancia di Aracne ed è fuori gioco: dopo il prossimo **Costruisci Monumento** torna in gioco nella **Regione** di Aracne.',
               'regione': 'Uccidi 1 **Oplita** in ogni **Regione** di questa **Terra**.',
               'passiva': '', 'premio': 'filo_aracne'},
    'tifone': {'n': 'Tifone', 'ferite': [['mazza', ''], ['ascia', 'A'], ['mazza', ''], ['arco', ''], ['ascia', 'P'], ['spada', 'P'], ['mazza', '']],
               'speciale': 'Scarta 1 **Benedizione** a scelta. L\'**Eroe** perde 1 in un **Attributo** a scelta.',
               'regione': 'Uccidi metà degli **Opliti** nella **Regione** (per eccesso).',
               'passiva': '', 'premio': 'aitne'},
    'pitone': {'n': 'Pitone', 'ferite': [['lancia', 'A'], ['torcia', ''], ['ascia', 'P'], ['mazza', ''], ['spada', ''], ['arco', '']],
               'speciale': 'Infliggi 1 **Infortunio**. Se la **Forza** dell\'**Eroe** è minore di 4, la **Caccia** termina subito.',
               'regione': 'Uccidi 1 **Oplita**. Sposta Pitone in una **Regione** con un **Santuario** (ma senza **Tempio**).',
               'passiva': 'Nessuno può **Costruire un Tempio** nella **Regione** in cui si trova Pitone.', 'premio': 'omphalos'},
}

# evoluzioni dei mostri nuovi
EVOLUZIONI_NUOVE = [
    {'id': 'm_satiro1', 'mostro': 'satiro', 'regione': 'ionia', 'evolve': {'regola': 'satiro_eroe'},
     'testo': 'Quando il Satiro si attiva, chi lo controlla può muovere un qualsiasi **Eroe** invece di muovere il Satiro.'},
    {'id': 'm_satiro2', 'mostro': 'satiro', 'regione': 'etolia', 'evolve': {'ferite': ['lancia']}, 'testo': ''},
    {'id': 'm_aracne1', 'mostro': 'aracne', 'regione': 'troia', 'evolve': {'ferite': ['ascia']}, 'testo': ''},
    {'id': 'm_aracne2', 'mostro': 'aracne', 'regione': 'misia', 'evolve': {'ferite': ['mazza'], 'ultima': True},
     'testo': 'Questa **Ferita** va inflitta per ultima.'},
    {'id': 'm_tifone1', 'mostro': 'tifone', 'regione': 'acaia', 'evolve': {'regola': 'attacchi_tutti_piu1'},
     'testo': 'Finché Tifone è in gioco, la **Forza** delle **Carte Attacco** di tutti i **Mostri** in gioco aumenta di 1.'},
    {'id': 'm_tifone2', 'mostro': 'tifone', 'regione': 'cerchio_interno', 'evolve': {'ferite': ['torcia']}, 'testo': ''},
    {'id': 'm_pitone1', 'mostro': 'pitone', 'regione': 'focide', 'evolve': {'regola': 'tre_attacchi'},
     'testo': 'Durante una **Caccia**, chi controlla Pitone pesca 3 **Carte Attacco del Mostro** e ne sceglie 1.'},
    {'id': 'm_pitone2', 'mostro': 'pitone', 'regione': 'lesbo', 'evolve': {'ferite': ['mazza']}, 'testo': ''},
    {'id': 'm_chirone1', 'mostro': 'chirone', 'regione': 'laconia', 'evolve': {'regola': 'uccide_due'},
     'testo': 'Quando fa l\'**Attacco alla Regione**, uccide 2 **Opliti** (invece di 1).'},
    {'id': 'm_chirone2', 'mostro': 'chirone', 'regione': 'tessaglia', 'evolve': {'ferite': ['arco']}, 'testo': ''},
    {'id': 'm_ceto1', 'mostro': 'ceto', 'regione': 'calcidica', 'evolve': {'regola': 'uccide_due'},
     'testo': 'L\'**Attacco alla Regione** uccide 2 **Opliti** invece di 1.'},
    {'id': 'm_ceto2', 'mostro': 'ceto', 'regione': 'creta', 'evolve': {'ferite': ['spada']}, 'testo': ''},
    {'id': 'm_sirena1', 'mostro': 'sirena', 'regione': 'laconia', 'evolve': {'regola': 'sirena_uccide'},
     'testo': 'Quando muovi i tuoi **Opliti** nella **Regione** della Sirena, uccidi 1 di questi **Opliti**.'},
    {'id': 'm_sirena2', 'mostro': 'sirena', 'regione': 'atlantide_nord', 'evolve': {'ferite': ['arco']}, 'testo': ''},
]

# ------------------------------------------------------------------ artefatti nuovi
ARTEFATTI_NUOVI = {
    # dei mostri nuovi
    'lancia_cenere': {'n': 'Lancia di cenere', 'tipo': 'mostro', 'mostro': 'chirone',
                      'testo': 'Usala quando giochi una **Carta Combattimento**: aggiungi 2 al suo valore.'},
    'aitne': {'n': 'Aitne', 'tipo': 'mostro', 'mostro': 'tifone',
              'testo': 'Uccidi 1 **Oplita** in ogni **Regione** della **Terra** in cui si trova il tuo **Eroe**.'},
    'omphalos': {'n': 'Omphalos', 'tipo': 'mostro', 'mostro': 'pitone',
                 'testo': '**Recluta** fino a 2 **Opliti** in **Focide** (se non ci sono **Opliti** nemici).'},
    'flauto_pan': {'n': 'Flauto di Pan', 'tipo': 'mostro', 'mostro': 'satiro',
                   'testo': 'Muovi un qualsiasi **Eroe** come se avesse **Velocità** 1.'},
    'filo_aracne': {'n': 'Filo di Aracne', 'tipo': 'mostro', 'mostro': 'aracne',
                    'testo': 'Scegli un **Eroe** in una **Regione** confinante con quella del tuo **Eroe**: la prossima volta che farebbe il **Movimento dell\'Eroe**, invece si rialza e resta fermo.'},
    'corona_sirena': {'n': 'Corona della Sirena', 'tipo': 'mostro', 'mostro': 'sirena',
                      'testo': '**Recluta** fino a 1 **Oplita** in ogni **Regione** che controlli con una **Città** o **Sparta**.'},
    'tentacolo': {'n': 'Tentacolo di Ceto', 'tipo': 'mostro', 'mostro': 'ceto',
                  'testo': 'Usalo quando il tuo **Eroe** è in una **Regione** con un **Porto**: prendi il controllo di quella **Regione** e puoi **Reclutarvi** 1 **Oplita**.'},
    # neutrali nuovi
    'calice_elio': {'n': 'Calice d\'oro di Elio', 'tipo': 'neutrale',
                    'testo': 'Usalo prima di un **Movimento degli Opliti**, di un **Movimento dell\'Eroe** o di una **Caccia**: un **Attributo** a scelta aumenta di 1 per questa azione (massimo 5).'},
    'bastone_tiresia': {'n': 'Bastone di Tiresia', 'tipo': 'neutrale',
                        'testo': 'Usalo durante una **Caccia**: guarda le **Carte Attacco del Mostro** pescate e scegli tu quella che viene giocata.'},
    'vaso_pandora_r': {'n': 'Vaso di Pandora', 'tipo': 'neutrale', 'testo': 'Attiva tutti i **Mostri** sulla **Mappa**.'},
}

# ------------------------------------------------------------------ carte combattimento nuove (Dark Ages)
COMBATTIMENTO_NUOVE = [
    {'id': 'cd0', 'arma': 'spada', 'forza': 2, 'eff': 'offerte', 'perdite': 1},
    {'id': 'cd1', 'arma': 'mazza', 'forza': 2, 'eff': 'offerte', 'perdite': 1},
    {'id': 'cd2', 'arma': 'jolly', 'forza': 3, 'eff': 'improvviso', 'perdite': 2},
    {'id': 'cd3', 'arma': 'scudo', 'forza': 2, 'eff': 'carica_finale', 'perdite': 1},
    {'id': 'cd4', 'arma': 'arco', 'forza': 1, 'eff': 'ritirata', 'perdite': 0},
    {'id': 'cd5', 'arma': 'torcia', 'forza': 1, 'eff': 'ritirata', 'perdite': 0},
]
EFFETTI_NUOVI = {
    'offerte': ('Offerte agli dei', 'Se vinci una **Battaglia** in una **Regione** con un **Santuario** o un **Tempio**, aggiungi 1 **Sacerdote** alla tua **Riserva**.'),
    'improvviso': ('Attacco improvviso', 'Se è la prima **Carta Combattimento** giocata nella **Battaglia**, vale 7.'),
    'carica_finale': ('Carica finale', 'Se sei l\'attaccante, la **Battaglia** finisce subito dopo che hai giocato questa carta.'),
    'ritirata': ('Ritirata tattica', 'Puoi ritirarti subito dalla **Battaglia**: non subisci perdite (nemmeno quelle delle carte giocate). L\'avversario subisce comunque le sue.'),
}

# ------------------------------------------------------------------ imprese nuove e correzioni Reworked
IMPRESE_NUOVE = [
    {'id': 'piritoo', 'n': 'Le nozze di Piritoo', 'regione': 'attica',
     'gradini': [{'M': 1}, {'M': 1, 'L': 2}, {'M': 1, 'L': 3}],
     'premio': 'Tieni questa carta. Scartala durante un **Movimento degli Opliti** per muovere tutti i tuoi **Opliti** invece di un numero pari al tuo **Comando**.', 'tieni': True},
    {'id': 'persefone', 'n': 'Salvare Persefone', 'regione': 'atlantide_sud', 'regione_alt': 'epiro',
     'gradini': [{'B': 1}, {'B': 1, 'P': 1}, {'B': 1, 'sacrifica': 1}],
     'premio': 'Usa un livello a scelta (anche non costruito) di un **Monumento** a scelta.'},
    {'id': 'graie', 'n': 'Le Graie', 'regione': 'atlantide_nord', 'regione_alt': 'focide',
     'gradini': [{'S': 5}, {'S': 6}, {'S': 7}],
     'premio': 'Tieni questa carta. Durante una **Caccia**, dopo aver inflitto una **Ferita**, puoi scartarla per infliggere 1 **Ferita** in più di qualsiasi tipo.', 'tieni': True},
    {'id': 'briseide', 'n': 'Il rapimento di Briseide', 'regione': 'lesbo', 'regione_alt': 'acaia',
     'gradini': [{'V': 2, 'infortuni': 1}, {'V': 3, 'infortuni': 1}, {'V': 3, 'infortuni': 2}],
     'premio': 'Tieni questa carta. Scartala durante una **Battaglia** per aggiungere 3 alla tua **Forza dell\'Esercito**, se il tuo **Eroe** è nella stessa **Regione**.', 'tieni': True},
    {'id': 'andromeda', 'n': 'Il salvataggio di Andromeda', 'regione': 'troia', 'regione_alt': 'argolide',
     'gradini': [{'G': 1}, {'G': 1, 'A': 1}, {'G': 1, 'A': 2}],
     'premio': 'Prendi il controllo di una **Regione** neutrale con **Popolazione** 3 o meno e **Reclutavi** 2 **Opliti**.'},
    {'id': 'tindaro', 'n': 'Ridare il potere a Tindaro', 'regione': 'laconia',
     'gradini': [{'L': 2, 'scarta': 1}, {'L': 3, 'scarta': 1}, {'L': 4, 'scarta': 1}],
     'premio': 'Prendi il controllo della **Laconia**: gli **Opliti** nemici che ci sono si ritirano.'},
]
PREMI_IMPRESE_REWORKED = {
    'toro': {'premio': 'Tieni questa carta. All\'inizio di una **Sfida fra Eroi** puoi scartarla per aggiungere 3 alla tua **Forza**.', 'tieni': True},
}

# ------------------------------------------------------------------ carte Opportunità (5)
OPPORTUNITA = [
    {'id': 'op_arruolamento', 'n': 'Arruolamento d\'emergenza', 'testo': 'Scarta 1 **Carta Combattimento**. **Recluta** 2 **Opliti** in una **Regione** che controlli.'},
    {'id': 'op_rinvigorimento', 'n': 'Rinvigorimento', 'testo': 'Sacrifica 1 **Sacerdote**. Togli fino a 2 **Segnalini Azione Usata** da qualsiasi tua **Azione Speciale**.'},
    {'id': 'op_consiglio', 'n': 'Consiglio di guerra', 'testo': 'Scarta 1 **Segnalino Gloria**. Pesca 2 **Carte Combattimento**.'},
    {'id': 'op_sangue', 'n': 'Potere dal sangue', 'testo': 'Infliggi 2 **Infortuni** al tuo **Eroe**. Ricarica un **Artefatto** a scelta.'},
    {'id': 'op_donazione', 'n': 'Donazione al tempio', 'testo': 'Scarta 1 **Artefatto** (anche se usato). Aggiungi 1 **Sacerdote** alla tua **Riserva**.'},
]

# ------------------------------------------------------------------ carte Calamità (vaso di Pandora, 9)
CALAMITA = [
    {'id': 'ca_ira', 'n': 'Ira degli dei', 'testo': 'Fino al prossimo **Costruisci Monumento** nessuno può usare le **Benedizioni**. Quando questa carta viene scartata, ogni giocatore deve togliere 1 delle sue **Benedizioni**.'},
    {'id': 'ca_rivolta', 'n': 'Rivolta popolare', 'testo': 'Fino al prossimo **Costruisci Monumento** la **Popolazione** di tutte le **Regioni** aumenta di 2 e nessuno può fare l\'**Usurpazione**. Quando questa carta viene scartata, togli tutti i **Segnalini di Controllo** dalle **Regioni** dove la **Popolazione** è maggiore degli **Opliti** presenti.'},
    {'id': 'ca_energia', 'n': 'Energia prosciugata', 'testo': 'Quando questa carta viene scartata, tutti gli **Artefatti** diventano usati.'},
    {'id': 'ca_mostri', 'n': 'Furia dei mostri', 'testo': 'Tutte le **Ferite** di tutti i **Mostri** guariscono. Alla prossima attivazione dei mostri ogni **Mostro** fa il suo **Attacco alla Regione**.'},
    {'id': 'ca_tempeste', 'n': 'Tempeste', 'testo': 'Fino al prossimo **Costruisci Monumento** gli **Opliti** non possono usare le **Rotte Marittime**. Uccidi 1 **Oplita** in ogni **Regione** toccata da almeno una **Rotta Marittima**.'},
    {'id': 'ca_peste', 'n': 'Peste', 'testo': 'All\'inizio del proprio **Turno** ogni giocatore deve uccidere 1 dei suoi **Opliti** oppure infliggere 1 **Infortunio** al suo **Eroe** (un **Eroe** non può avere più di 3 **Infortuni**).'},
    {'id': 'ca_speranza', 'n': 'Speranza', 'testo': 'Al prossimo **Costruisci Monumento** salta l\'attivazione dei mostri: fai invece una **Scelta di Benedizioni**.'},
    {'id': 'ca_paura', 'n': 'Paura', 'testo': 'Tutti gli **Opliti** nella stessa **Regione** di un **Mostro** devono andarsene. Fino al prossimo **Costruisci Monumento** gli **Opliti** non possono entrare in una **Regione** con un **Mostro**.'},
    {'id': 'ca_terremoto', 'n': 'Terremoto', 'testo': 'Uccidi tutti gli **Opliti** fortificati sulla mappa. Tutti i giocatori segnano il **Reclutamento** con un **Segnalino Azione Usata** (non è disponibile fino al prossimo **Costruisci Monumento**).'},
]

# ------------------------------------------------------------------ benedizioni dei nuovi dei (quelle tolte dal Reworked restano fuori)
BENEDIZIONI_NUOVE = {
    # Apollo (tolte: Grazia di Apollo, Favore di Apollo, Volontari del tempio)
    'convertiti': {'dio': 'apollo', 'n': 'Convertiti', 'testo': 'Quando fai l\'**Usurpazione** in una **Regione** con un **Tempio**, aggiungi 1 **Sacerdote** alla tua **Riserva**.'},
    'caccia_rituale': {'dio': 'apollo', 'n': 'Caccia rituale', 'testo': 'Quando fai la **Caccia** in una **Regione** con un **Tempio**, pesca 2 **Carte Combattimento** in più.'},
    'vigore': {'dio': 'apollo', 'n': 'Vigore', 'testo': 'Quando ricevi questa **Benedizione** puoi togliere 1 tuo **Segnalino Azione Usata**. Quando fai la **Preparazione** puoi guarire 1 **Infortunio** in più.'},
    'tempio_guarigione': {'dio': 'apollo', 'n': 'Tempio della guarigione', 'testo': 'Quando fai il **Movimento dell\'Eroe**, se il tuo **Eroe** è in una **Regione** con un **Tempio**, puoi guarire 1 **Infortunio** invece di muoverti.'},
    'pergamene_spade': {'dio': 'apollo', 'n': 'Dalle pergamene alle spade', 'testo': 'Quando fai **Costruisci Tempio** o **Costruisci Monumento**, pesca 1 **Carta Combattimento**.'},
    'ispirazione_divina': {'dio': 'apollo', 'n': 'Ispirazione divina', 'testo': 'Per ogni tuo **Sacerdote** su un **Monumento** aggiungi 2 alla tua **Forza dell\'Esercito**.'},
    'templi_gloriosi': {'dio': 'apollo', 'n': 'Templi gloriosi', 'testo': 'In **Battaglia**, se controlli più **Templi** del tuo avversario, ottieni +1 alla **Forza dell\'Esercito**.'},
    # Ade (tolte: Peste, Signore dei mostri, Lingua dei morti)
    'tempio_morte': {'dio': 'ade', 'n': 'Tempio della morte', 'testo': 'Quando fai **Costruisci Tempio**, scegli e uccidi 1 **Oplita** di un altro giocatore.'},
    'manto_ade': {'dio': 'ade', 'n': 'Manto di Ade', 'testo': 'Quando vinci una **Battaglia** le tue perdite diminuiscono di 1.'},
    'logoramento': {'dio': 'ade', 'n': 'Logoramento', 'testo': 'Quando ricevi questa **Benedizione** pesca 1 **Carta Combattimento**. In **Battaglia** il tuo avversario conta come se avesse già 1 simbolo di perdita.'},
    'prezzo_vittoria': {'dio': 'ade', 'n': 'Il prezzo della vittoria', 'testo': 'Dopo una **Battaglia** a cui hai partecipato, se sono morti almeno 2 **Opliti**, pesca 1 **Carta Combattimento**.'},
    'controllo_mostri': {'dio': 'ade', 'n': 'Controllo dei mostri', 'testo': 'Dopo la **Preparazione** scegli 1 **Mostro**: puoi muoverlo e/o fargli fare l\'**Attacco alla Regione**.'},
    'ecatombe': {'dio': 'ade', 'n': 'Ecatombe', 'testo': 'Quando fai l\'**Usurpazione**, uccidi tutti gli **Opliti** nella **Regione** del tuo **Eroe**.'},
    'invisibilita': {'dio': 'ade', 'n': 'Invisibilità', 'testo': 'Quando ricevi questa **Benedizione** aggiungi 1 **Sacerdote** alla tua **Riserva**. Ignori tutti gli effetti passivi di tutti i **Mostri**.'},
    # Efesto (tolte: Dono di Efesto, Premio di Efesto, Controllo dell\'energia)
    'energia_vitale': {'dio': 'efesto', 'n': 'Energia vitale', 'testo': 'Sacrifica 1 **Sacerdote** per ricaricare un qualsiasi **Artefatto** o per renderlo usato.'},
    'potenza_fuoco': {'dio': 'efesto', 'n': 'Potenza di fuoco', 'testo': 'In **Battaglia** o in una **Sfida fra Eroi** usa 1 tuo **Artefatto** carico per aggiungere 2 alla tua **Forza**.'},
    'duello': {'dio': 'efesto', 'n': 'Duello', 'testo': 'Quando ricevi questa **Benedizione** pesca 1 **Carta Combattimento**. Dopo il **Movimento dell\'Eroe** puoi scartare 1 **Carta Combattimento** per infliggere 1 **Infortunio** a un altro **Eroe** nella stessa **Regione**.'},
    'offerta_votiva': {'dio': 'efesto', 'n': 'Offerta votiva', 'testo': 'Invece della **Preghiera** scarta 1 tuo **Artefatto** per aumentare di 1 un **Attributo** del tuo **Eroe**.'},
    'maestro_assedio': {'dio': 'efesto', 'n': 'Maestro d\'assedio', 'testo': 'I tuoi avversari non ricevono bonus dai loro **Opliti** fortificati.'},
    'tempio_forgia': {'dio': 'efesto', 'n': 'Tempio-fucina', 'testo': 'Quando ricevi questa **Benedizione** aggiungi 1 **Sacerdote** alla tua **Riserva**. Quando fai **Costruisci Tempio** puoi ricaricare 1 **Artefatto**.'},
    'carica_fuoco': {'dio': 'efesto', 'n': 'Caricato dal fuoco', 'testo': 'Quando ricevi questa **Benedizione** pesca 1 **Carta Combattimento**. Puoi scartare una **Carta Combattimento** con la **Torcia** per ricaricare 1 **Artefatto**.'},
    # Poseidone (tolte: Sacerdoti guerrieri, Discorso infuocato, Capo della coalizione)
    'leva_obbligatoria': {'dio': 'poseidone', 'n': 'Leva obbligatoria', 'testo': 'Dopo aver messo un **Segnalino di Controllo** in una **Regione** con **Popolazione** maggiore di 3, pesca 1 **Carta Combattimento**.'},
    'veterani': {'dio': 'poseidone', 'n': 'Veterani', 'testo': 'Quando fai il **Reclutamento**, pesca 1 **Carta Combattimento**.'},
    'conquista_spada': {'dio': 'poseidone', 'n': 'Conquista con la spada', 'testo': 'Puoi fare l\'**Usurpazione** su una **Regione** neutrale senza il suo **Segnalino Gloria**: scarta invece una **Carta Combattimento** con valore maggiore o uguale alla **Popolazione** di quella **Regione**.'},
    'esperienza': {'dio': 'poseidone', 'n': 'Imparare dall\'esperienza', 'testo': 'Dopo aver vinto una **Battaglia** o una **Sfida fra Eroi**, puoi pescare 1 **Carta Combattimento**.'},
    'egemonia': {'dio': 'poseidone', 'n': 'Egemonia', 'testo': 'All\'inizio di ogni tuo **Turno**, se controlli tutte le **Regioni** di una **Terra**, pesca 1 **Carta Combattimento**.'},
    'tiranno': {'dio': 'poseidone', 'n': 'Tiranno', 'testo': 'In **Battaglia**, se controlli più **Regioni** del tuo avversario, aggiungi 2 alla tua **Forza dell\'Esercito**.'},
    'predoni_mare': {'dio': 'poseidone', 'n': 'Predoni del mare', 'testo': 'Nel **Movimento degli Opliti** puoi muovere 1 **Oplita** in più usando una **Rotta Marittima**.'},
}
# benedizioni della scatola base che il Reworked toglie dal gioco
BENEDIZIONI_TOLTE = ['armeria', 'sostegno_b', 'caccia_selvaggia', 'sempre_pronti', 'volontari', 'manovra_restrittiva',
                     'lotta_estenuante', 'apprendista', 'marcia_assassina']

# ------------------------------------------------------------------ carte Tempio Reworked (7): posizioni della Scelta di Benedizioni (al massimo 3 Scelte per partita)
TEMPLI_REWORKED = [
    {'id': 'tr0', 'scelte': [2, 3, 5, 7]}, {'id': 'tr1', 'scelte': [2, 3, 5, 7]}, {'id': 'tr2', 'scelte': [2, 3, 5, 7]},
    {'id': 'tr3', 'scelte': [3, 5, 7]}, {'id': 'tr4', 'scelte': [2, 3, 5, 7]}, {'id': 'tr5', 'scelte': [3, 5, 8]},
    {'id': 'tr6', 'scelte': [3, 6, 8]},
]
MAX_SCELTE_BENEDIZIONI = 3
# premi dell'Oracolo di Delfi (uno a caso per partita)
PREMI_ORACOLO = [
    {'id': 'or_monumento', 'testo': 'Costruisci un **Monumento** al livello successivo e ottieni i suoi effetti.', 'k': 'monumento'},
    {'id': 'or_attributi', 'testo': 'Aumenta per sempre di 1 due **Attributi** diversi.', 'k': 'attributi'},
    {'id': 'or_azione', 'testo': 'In questo **Turno** puoi fare un\'**Azione Speciale** in più.', 'k': 'azione'},
    {'id': 'or_carte', 'testo': 'Pesca **Carte Combattimento** fino al tuo limite.', 'k': 'carte'},
    {'id': 'or_artefatto', 'testo': 'Pesca un **Artefatto Neutrale**.', 'k': 'artefatto'},
    {'id': 'or_mostro', 'testo': 'Scegli un **Mostro**: fallo muovere, calpestare o fare il suo **Attacco Speciale**.', 'k': 'mostro'},
    {'id': 'or_monumento2', 'testo': 'Costruisci un **Monumento** al livello successivo e ottieni i suoi effetti.', 'k': 'monumento'},
]

# ------------------------------------------------------------------ nuovi dei: artefatti e poteri dei monumenti (modo semplice e modo attivo)
ARTEFATTI_DEI = {
    'liuto_apollo': {'n': 'Liuto di Apollo', 'tipo': 'dio', 'dio': 'apollo', 'testo': 'Durante il tuo **Costruisci Monumento** puoi non attivare i **Mostri** che vuoi.'},
    'martello_efesto': {'n': 'Martello di Efesto', 'tipo': 'dio', 'dio': 'efesto', 'testo': 'Ricarica un tuo **Artefatto**.'},
    'elmo_ade': {'n': 'Elmo di Ade', 'tipo': 'dio', 'dio': 'ade', 'testo': 'Usalo quando il tuo **Eroe** sta per subire un **Infortunio**: lo eviti. Si può usare anche nel turno di un altro giocatore.'},
    'tridente': {'n': 'Tridente di Poseidone', 'tipo': 'dio', 'dio': 'poseidone', 'testo': 'Scegli una **Regione** con un **Porto**: uccidi 1 **Oplita** in quella **Regione**.'},
}
DEI = {
    'zeus': {'n': 'Zeus', 'attr': 'forza', 'semplice': 'tessaglia', 'colore': '#d9b44a',
             'poteri': ['Solo +1 alla **Forza**.', 'Pesca 1 **Carta Combattimento**.', 'Pesca 2 **Carte Combattimento**.', 'Pesca 3 **Carte Combattimento**.', 'Pesca 3 **Carte Combattimento**.'],
             'attivo': 'La tua **Forza** aumenta di 1 per ogni tuo **Sacerdote** sul monumento (fino a quando vengono tolti). Poi pesca fino a 3 **Carte Combattimento** (oppure, con il vaso di Pandora, ignora la **Calamità** in corso).'},
    'atena': {'n': 'Atena', 'attr': 'comando', 'semplice': 'attica', 'colore': '#4a8fd9',
              'poteri': ['Solo +1 al **Comando**.', '**Recluta** 1 **Oplita** in una tua **Regione**.', '**Recluta** 2 **Opliti** in una tua **Regione**.', '**Recluta** 3 **Opliti** in una tua **Regione**.', '**Recluta** 3 **Opliti** in una tua **Regione**.'],
             'attivo': 'Il tuo **Comando** aumenta di 1 per ogni tuo **Sacerdote** sul monumento. Poi **Recluta** fino a 3 **Opliti** in una tua **Regione** oppure potenzia il tuo esercito.'},
    'ermes': {'n': 'Ermes', 'attr': 'velocita', 'semplice': 'acarnania', 'colore': '#4ad98f',
              'poteri': ['Solo +1 alla **Velocità**.', 'Muovi un tuo esercito di 1 **Regione**.', 'Muovi un tuo esercito fino a 2 **Regioni**.', 'Muovi un tuo esercito fino a 3 **Regioni**.', 'Muovi un tuo esercito fino a 3 **Regioni**.'],
              'attivo': 'La tua **Velocità** aumenta di 1 per ogni tuo **Sacerdote** sul monumento. Poi muovi un tuo esercito fino a 3 **Regioni** oppure chiedi il favore di un dio che non è in gioco.'},
    'poseidone': {'n': 'Poseidone', 'attr': 'comando', 'semplice': 'attica', 'colore': '#2bb3b3', 'sostituisce': 'atena',
                  'poteri': ['Solo +1 al **Comando**.', '**Recluta** 2 **Opliti** in una tua **Regione** con un **Porto**.', '**Recluta** 3 **Opliti** in una tua **Regione** con un **Porto**.', '**Recluta** 4 **Opliti** in una tua **Regione** con un **Porto**.', '**Recluta** 4 **Opliti** in una tua **Regione** con un **Porto**.'],
                  'attivo': 'In una tua **Regione** con un **Porto** recluta tanti **Opliti** quanta è la tua **Flotta** (i porti che controlli, al massimo 5).'},
    'apollo': {'n': 'Apollo', 'attr': 'velocita', 'semplice': 'acarnania', 'colore': '#e0a030', 'sostituisce': 'ermes',
               'poteri': ['Solo +1 alla **Velocità**.', 'Guarisci 1 **Infortunio** oppure uccidi 1 **Oplita**.', 'Due volte: guarisci 1 **Infortunio** oppure uccidi 1 **Oplita**.', 'Tre volte: guarisci 1 **Infortunio** oppure uccidi 1 **Oplita**.', 'Tre volte: guarisci 1 **Infortunio** oppure uccidi 1 **Oplita**.'],
               'attivo': 'Prendi una delle 2 **Muse** scoperte e metti la tua Musa nella **Regione** del tuo **Eroe** (se è già in gioco, cambi la sua carta).'},
    'ade': {'n': 'Ade', 'attr': 'forza', 'semplice': 'tessaglia', 'colore': '#9a4ad9', 'sostituisce': 'zeus',
            'poteri': ['Solo +1 alla **Forza**.', 'Scegli un **Mostro** e muovilo.', 'Scegli un **Mostro**: muovilo oppure fagli fare l\'**Attacco alla Regione**.', 'Scegli un **Mostro**: muovilo e fagli fare l\'**Attacco alla Regione** (in qualsiasi ordine).', 'Scegli un **Mostro**: muovilo e fagli fare l\'**Attacco alla Regione** (in qualsiasi ordine).'],
            'attivo': 'Il tuo valore di **Risurrezione** è uguale ai tuoi **Sacerdoti** sul monumento più le **Porte degli Inferi** che controlli.'},
    'efesto': {'n': 'Efesto', 'attr': '', 'semplice': '', 'colore': '#d96a2b',
               'poteri': [], 'attivo': '**Riforgia** una **Carta Combattimento**: scartala e prendi una delle 3 **Reliquie** scoperte con lo stesso simbolo (o un **Fulmine**).'},
    'atlante': {'n': 'Atlante', 'attr': '', 'semplice': '', 'colore': '#b0a080', 'poteri': [],
                'attivo': 'Nel **Movimento degli Opliti** manda 1 **Oplita** da ogni tuo **Porto** e dalla **Messenia** al monumento di Atlante: per ognuno prendi una **Mela d\'oro**.'},
}

# ------------------------------------------------------------------ Muse (Apollo in modo attivo)
MUSE = [
    {'id': 'calliope', 'n': 'Calliope', 'testo': 'Gli altri giocatori non possono fare l\'**Usurpazione** nelle **Regioni** della **Terra** di Calliope dove c\'è un tuo **Segnalino di Controllo**.'},
    {'id': 'clio', 'n': 'Clio', 'testo': 'Dopo aver vinto una **Battaglia** in una **Regione** della **Terra** di Clio, prendi il **Segnalino Gloria** di quella **Terra**.'},
    {'id': 'erato', 'n': 'Erato', 'testo': 'Invece di muovere Erato puoi **Reclutare** 1 **Oplita** in una **Regione** che controlli in questa **Terra**.'},
    {'id': 'euterpe', 'n': 'Euterpe', 'testo': 'La **Popolazione** di tutte le **Regioni** della **Terra** di Euterpe aumenta di 1, ma per te diminuisce di 1.'},
    {'id': 'melpomene', 'n': 'Melpomene', 'testo': 'Gli altri giocatori subiscono 1 perdita in più in ogni **Battaglia** nelle **Regioni** della **Terra** di Melpomene.'},
    {'id': 'polimnia', 'n': 'Polimnia', 'testo': 'Se difendi, puoi **Reclutare** 1 **Oplita** prima di ogni **Battaglia** nelle **Regioni** della **Terra** di Polimnia.'},
    {'id': 'talia', 'n': 'Talia', 'testo': 'Le abilità delle altre **Muse** non valgono nelle **Regioni** della **Terra** di Talia.'},
    {'id': 'tersicore', 'n': 'Tersicore', 'testo': 'Puoi impedire l\'attivazione dei **Mostri** nella **Terra** di Tersicore.'},
    {'id': 'urania', 'n': 'Urania', 'testo': 'Gli **Opliti** nella stessa **Terra** di Urania possono morire solo in **Battaglia**.'},
]

# ------------------------------------------------------------------ Reliquie (Efesto in modo attivo): carta combattimento + potere
RELIQUIE = [
    {'id': 're_eurito', 'n': 'Arco di Eurito', 'arma': 'arco', 'forza': 2, 'perdite': 0,
     'su': 'Usalo con un\'altra **Carta Combattimento** con l\'**Arco** per infliggere una **Ferita** di qualsiasi tipo.',
     'testo': 'In una **Battaglia** nella **Regione** del tuo **Eroe** aggiungi la **Forza** del tuo **Eroe** alla **Forza dell\'Esercito**.'},
    {'id': 're_giustizia', 'n': 'Spada della giustizia', 'arma': 'spada', 'forza': 3, 'perdite': 1,
     'su': 'Quando la usi per difenderti, infliggi al **Mostro** una **Ferita** di **Spada**.',
     'testo': 'Dopo questa carta l\'avversario può giocare 1 sola **Carta Combattimento**, poi entrambi devono passare.'},
    {'id': 're_scettro', 'n': 'Scettro di Zeus', 'arma': 'mazza', 'forza': 4, 'perdite': 1,
     'su': 'Infliggi tutte le **Ferite** aggiunte da 1 carta **Evoluzione**.', 'testo': ''},
    {'id': 're_bidente', 'n': 'Bidente di Ade', 'arma': 'lancia', 'forza': 2, 'perdite': 0,
     'su': 'Se uccidi il **Mostro** con questa carta (ultima **Ferita**), in questo **Turno** puoi fare 1 **Azione Speciale** in più.',
     'testo': 'Se vinci questa **Battaglia**, **Recluti** qui 1 **Oplita** per ogni simbolo di perdita sulle carte giocate da entrambi.'},
    {'id': 're_labrys', 'n': 'Labrys', 'arma': 'ascia', 'forza': 5, 'perdite': 2, 'su': '', 'testo': ''},
    {'id': 're_specchio', 'n': 'Scudo a specchio', 'arma': 'scudo', 'forza': 0, 'perdite': 0,
     'su': 'Usalo per difenderti da qualsiasi **Carta Attacco del Mostro** (senza **Infortunio**). Peschi 1 sola **Carta Combattimento**.',
     'testo': 'Copia l\'ultima **Carta Combattimento** giocata dall\'avversario (valore, effetto e perdite).'},
    {'id': 're_falce', 'n': 'Falce adamantina', 'arma': 'jolly', 'forza': 4, 'perdite': 2,
     'su': 'Infliggi una **Ferita** di qualsiasi tipo. Pesca 1 **Carta Combattimento**.',
     'testo': 'Se il tuo **Eroe** è nella **Regione** della **Battaglia**, aggiungi 2 alla **Forza dell\'Esercito**.'},
] + [{'id': 're_fulmine%d' % i, 'n': 'Fulmine', 'arma': 'jolly', 'forza': 0, 'perdite': 0, 'fulmine': True,
      'su': 'Infliggi una **Ferita** di qualsiasi tipo, poi scarta questa carta.',
      'testo': 'Aggiungi 1 alla **Forza dell\'Esercito**. Dopo la **Battaglia** l\'avversario uccide 1 dei suoi **Opliti**. Scarta questa carta dopo l\'uso.'} for i in range(6)]
RIFORGIA = {'scudo': 're_specchio', 'jolly': 're_falce'}

# ------------------------------------------------------------------ Costrutti (oricalco)
COSTRUTTI = [
    {'id': 'co_cavallo', 'n': 'Cavallo di Troia', 'costo': 3, 'testo': 'Fai una **Marcia** verso una **Città** o **Sparta** confinante. Se lì c\'è una **Battaglia**, aggiungi 2 alla **Forza dell\'Esercito**.'},
    {'id': 'co_catene', 'n': 'Catene di Prometeo', 'costo': 2, 'testo': 'Metti questa carta sulla plancia di un **Mostro**: non si attiva la prossima volta. Finché la carta è in gioco, ignora l\'effetto passivo di quel **Mostro**.'},
    {'id': 'co_ali', 'n': 'Ali di Dedalo', 'costo': 1, 'testo': 'Metti il tuo **Eroe** in una **Regione** qualsiasi.'},
    {'id': 'co_ara', 'n': 'Ara', 'costo': 1, 'testo': 'Fai una **Preghiera** in più, a un **Monumento** qualsiasi, anche senza posti liberi.'},
    {'id': 'co_briglie', 'n': 'Briglie di Atena', 'costo': 3, 'testo': 'Se il tuo **Eroe** è in una **Regione** con un **Mostro**, puoi spostarli entrambi in una **Regione** qualsiasi e far fare lì al **Mostro** il suo **Attacco alla Regione**.'},
    {'id': 'co_trono', 'n': 'Trono d\'oro', 'costo': 2, 'testo': 'Usalo quando il tuo **Eroe** è in una **Regione** neutrale: ne prendi il controllo.'},
    {'id': 'co_specchio', 'n': 'Specchio di Archimede', 'costo': 2, 'testo': 'Scegli una **Regione** confinante con una dove hai un **Oplita** fortificato: uccidi fino a 2 **Opliti** in quella **Regione**.'},
    {'id': 'co_argo', 'n': 'Argo', 'costo': 2, 'testo': 'Fai una **Marcia** lungo una **Rotta Marittima**.'},
    {'id': 'co_galatea', 'n': 'Galatea', 'costo': 2, 'testo': 'Scegli 1 delle tue **Azioni Speciali** disponibili (non **Costruisci Monumento**): tutti gli altri giocatori la segnano con un **Segnalino Azione Usata**, se non l\'hanno già.'},
    {'id': 'co_carro', 'n': 'Carro dei Cabiri', 'costo': 2, 'testo': 'Muovi il tuo **Eroe** in una **Regione** confinante. Se c\'è un **Mostro**, subisce 1 **Ferita**; se ci sono **Opliti** nemici, ne uccidi uno.'},
]

# ------------------------------------------------------------------ addestramento di Chirone (6): gradini = simboli di carte da mostrare
ADDESTRAMENTO_CHIRONE = [
    {'id': 'ch_imperdonabile', 'n': 'Imperdonabile', 'arma': 'arco', 'forza': 1, 'perdite': 0,
     'gradini': [['arco'], ['ascia'], ['arco', 'arco']], 'testo': 'L\'avversario subisce 2 perdite in più.'},
    {'id': 'ch_estenuante', 'n': 'Lotta estenuante', 'arma': 'torcia', 'forza': 2, 'perdite': 1,
     'gradini': [['torcia'], ['lancia'], ['torcia', 'torcia']], 'testo': 'Metti 1 **Segnalino Azione Usata** sulla **Marcia** dell\'avversario.'},
    {'id': 'ch_calderone', 'n': 'Calderone', 'arma': 'mazza', 'forza': 2, 'perdite': 1,
     'gradini': [['mazza'], ['mazza', 'mazza'], ['mazza', 'mazza']], 'testo': 'Aggiungi 1 alla **Forza dell\'Esercito** per ogni **Regione** confinante che controlli (senza contare le **Rotte Marittime**).'},
    {'id': 'ch_fallimento', 'n': 'Fallimento tattico', 'arma': 'spada', 'forza': 1, 'perdite': 1,
     'gradini': [['arco'], ['arco', 'spada'], ['spada', 'spada']], 'testo': 'Dopo la **Battaglia** l\'avversario scarta tutte le **Carte Combattimento** dalla mano tranne una.'},
    {'id': 'ch_impeto', 'n': 'Impeto', 'arma': 'lancia', 'forza': 4, 'perdite': 1,
     'gradini': [['spada'], ['lancia', 'spada'], ['lancia', 'lancia']], 'testo': 'Se vinci questa **Battaglia**, pesca 1 **Carta Combattimento**.'},
    {'id': 'ch_disperate', 'n': 'Misure disperate', 'arma': 'ascia', 'forza': 5, 'perdite': 3,
     'gradini': [['mazza'], ['ascia', 'mazza'], ['ascia', 'ascia']], 'testo': ''},
]

# ------------------------------------------------------------------ potenziamenti dell'esercito (per colore): sopra, poi uno dei due sotto
POTENZIAMENTI = {
    'marrone': ['In **Battaglia**, se difendi, puoi fortificare 1 **Oplita**.',
                'Se difendi, pesca 1 **Carta Combattimento** in più prima della **Battaglia** se hai **Opliti** fortificati in **Battaglia**.',
                'Prima di una **Battaglia** in cui difendi puoi spostare nella **Regione** della **Battaglia** quanti vuoi dei tuoi **Opliti** fortificati in altre **Città**.'],
    'viola': ['Quando prendi il controllo di una **Regione** con un **Tempio**, **Recluta** lì 1 **Oplita**.',
              'Se attacchi in una **Regione** con un **Santuario** o un **Tempio**, +1 alla **Forza dell\'Esercito**.',
              'Prima di una **Battaglia** in una **Regione** con una **Rotta Marittima** o un **Porto** a cui partecipi, pesca 1 **Carta Combattimento** (senza superare il limite).'],
    'giallo': ['La **Popolazione** di tutte le **Regioni** diminuisce di 1 per te.',
               'Quando un avversario entra in una tua **Regione** senza tuoi **Opliti**, toglie il tuo **Segnalino di Controllo** ma non mette il suo: la **Regione** torna neutrale.',
               'I tuoi **Opliti** non possono essere uccisi dall\'**Attacco alla Regione** dei **Mostri**.'],
    'blu': ['+1 alla **Forza dell\'Esercito** se in **Battaglia** hai meno **Opliti** dell\'avversario.',
            'Se difendi puoi giocare **Carte Combattimento** anche oltre il limite delle perdite.',
            'Se attacchi puoi giocare **Carte Combattimento** anche oltre il limite delle perdite.'],
    'verde': ['In **Battaglia** puoi scegliere chi gioca per primo le **Carte Combattimento**.',
              'Se attacchi, +1 alla **Forza dell\'Esercito** per ogni **Regione** confinante con tuoi **Opliti**.',
              'Se difendi, +1 alla **Forza dell\'Esercito** per ogni **Regione** confinante con tuoi **Opliti**.'],
    'rosso': ['Dopo una **Battaglia** uccidi 1 **Oplita** in più dell\'avversario.',
              'L\'avversario non può ritirarsi da una **Battaglia** contro di te; se vinci, uccidi tutti i suoi **Opliti** di quella **Battaglia**.',
              'Puoi uccidere 2 tuoi **Opliti** nella stessa **Regione** di un **Mostro** per infliggergli 1 **Ferita**.'],
}

# ------------------------------------------------------------------ carte Sparta (una a caso)
SPARTA = [
    {'id': 'sp_marcia', 'n': 'Marcia sfiancante', 'testo': 'Se hai un **Oplita** fortificato a **Sparta** e fai la **Marcia**: prima di muovere l\'esercito puoi fare un **Movimento degli Opliti** in più.'},
    {'id': 'sp_giovani', 'n': 'I più giovani alle armi', 'testo': 'Se hai un **Oplita** fortificato a **Sparta** e qualcuno fa **Costruisci Monumento**: dopo che ha ricevuto i **Sacerdoti**, puoi sacrificare 1 tuo **Sacerdote** per **Reclutare** 4 **Opliti** in una tua **Regione**.'},
    {'id': 'sp_addestramento', 'n': 'Addestramento duro', 'testo': 'Se hai un **Oplita** fortificato a **Sparta** e fai il **Reclutamento**: dopo aver messo gli **Opliti** puoi uccidere 1 **Oplita** in **Laconia** per pescare 2 **Carte Combattimento**.'},
]

# ------------------------------------------------------------------ mappa: Atlantide (5 giocatori) e Troade (6 giocatori), porti
REGIONI_NUOVE = {
    'troia': {'n': 'Troia', 'p': 5, 'citta': 1, 'santuario': False, 'a': [1400, 150], 'terra': 'marrone', 'mura': True},
    'misia': {'n': 'Misia', 'p': 2, 'citta': 0, 'santuario': True, 'a': [1440, 520], 'terra': 'marrone'},
    'lesbo': {'n': 'Lesbo', 'p': 1, 'citta': 0, 'santuario': False, 'a': [1270, 640], 'terra': 'marrone'},
    'ionia': {'n': 'Ionia', 'p': 3, 'citta': 0, 'santuario': True, 'a': [1390, 830], 'terra': 'marrone'},
    'atlantide_nord': {'n': 'Atlantide Nord', 'p': 4, 'citta': 1, 'santuario': False, 'a': [1300, 1175], 'terra': 'viola'},
    'cerchio_interno': {'n': 'Cerchio Interno', 'p': 5, 'citta': 0, 'santuario': 'fabbrica', 'a': [1330, 1325], 'terra': 'viola'},
    'atlantide_sud': {'n': 'Atlantide Sud', 'p': 2, 'citta': 1, 'santuario': False, 'a': [1330, 1455], 'terra': 'viola'},
}
CONFINI_NUOVI = [('troia', 'misia'), ('misia', 'ionia'), ('atlantide_nord', 'cerchio_interno'), ('cerchio_interno', 'atlantide_sud')]
ROTTE_NUOVE = [('calcidica', 'troia'), ('troia', 'lesbo'), ('lesbo', 'eubea'), ('lesbo', 'ionia'), ('ionia', 'atlantide_nord'),
               ('creta', 'atlantide_sud')]
PORTI = ['calcidica', 'acarnania', 'beozia', 'messenia', 'creta']
PORTI_5 = ['atlantide_nord']
PORTI_6 = ['lesbo']
# imprese che con meno giocatori cambiano regione
REGIONI_ALTERNATIVE = {'andromeda': 'argolide', 'briseide': 'acaia', 'graie': 'focide', 'persefone': 'epiro'}

# variante «caccia a Crono»: le 7 carte Catena (ferite, effetto passivo quando si rivela, potere attivo per chi la completa)
CRONO = {
    'n': 'Crono',
    'speciale': 'La **Caccia** termina subito: l\'**Eroe** subisce 1 **Infortunio** e il giocatore a sinistra lo mette in una **Regione** qualsiasi.',
    'regione': 'Infligge 1 **Infortunio** a ogni **Eroe** nella sua **Regione**, poi uccide 1 **Oplita** lì (prima i fortificati).',
    'passiva': 'Si può cacciare solo con almeno 2 trofei. Se Crono infligge il quarto **Infortunio** a un **Eroe**, gli prende una **Gloria**. Se uccide l\'ultimo **Oplita** di una **Regione**, o si ferma dove non ce ne sono, la **Regione** torna neutrale.',
}
CATENE = [
    {'id': 'kr_scosse', 'n': 'Scosse sotterranee', 'ferite': ['lancia', 'spada'], 'passivo': 'monumento',
     'attivo': 'Scegli una **Terra**: uccidi 1 **Oplita** in ogni sua **Regione**.'},
    {'id': 'kr_gaia', 'n': 'Il dono di Gaia', 'ferite': ['ascia', 'spada', 'spada'], 'passivo': 'monumento',
     'attivo': 'Guarisci 2 **Ferite** di Crono o di un **Mostro**.'},
    {'id': 'kr_diluvio', 'n': 'Diluvio', 'ferite': ['ascia', 'spada', 'spada'], 'passivo': 'movimento',
     'attivo': 'Uccidi fino a 2 **Opliti** in Calcidica, Creta ed Eubea.'},
    {'id': 'kr_falce', 'n': 'Falce', 'ferite': ['arco', 'torcia'], 'passivo': 'terrore',
     'attivo': 'Attacca una **Regione** confinante con Crono: uccidi tutti gli **Opliti** e distruggi il **Tempio**.'},
    {'id': 'kr_popolo', 'n': 'Il popolo insorge', 'ferite': ['torcia', 'torcia'], 'passivo': 'movimento',
     'attivo': 'Scegli una **Regione** senza **Opliti** con un **Segnalino di Controllo**: toglilo.'},
    {'id': 'kr_richiamo', 'n': 'Richiamo', 'ferite': ['mazza', 'ascia'], 'passivo': 'terrore',
     'attivo': 'Prendi un **Mostro** non in gioco e mettilo in una **Regione** confinante con Crono.'},
    {'id': 'kr_ira', 'n': 'Ira di Crono', 'ferite': ['spada', 'mazza'], 'passivo': '',
     'attivo': 'Solo con 4 o più giocatori: entra in gioco scoperta e va ferita per ultima. Fai un\'azione in più nel tuo turno.'},
]
PASSIVI_CRONO = {'monumento': 'Distruzione del monumento: un monumento di livello 2-4 perde un livello.',
                 'movimento': 'Movimento di Crono: Crono calpesta una regione confinante e la caccia finisce.',
                 'terrore': 'Terrore: un attributo (maggiore di 1) dell\'eroe che caccia scende di 1.'}


def main():
    dati = {k: v for k, v in globals().items() if k.isupper() and k not in ('R',) and not k.startswith('_')}
    os.makedirs(R + '/assets/dati', exist_ok=True)
    json.dump(dati, open(R + '/assets/dati/espansioni.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('espansioni.json scritto:', ', '.join('%s %d' % (k, len(v)) for k, v in dati.items() if hasattr(v, '__len__')))


if __name__ == '__main__':
    main()
