class_name Regole
extends RefCounted
## Il regolamento completo in italiano, a pagine (scatola base), con la guida passo passo e le strategie.

static func pagine() -> Array:
	return [
		{"t": "Benvenuto in Hellas", "img": "mappa_piccola", "c": """Dopo la caduta dell'impero miceneo la Grecia è nel caos. Esseri misteriosi e tecnologicamente avanzati sono scesi dal cielo: i Greci li chiamano [b]dei[/b] (Zeus, Atena, Ermes) e ne innalzano i monumenti. Con loro sono arrivati i [b]mostri[/b]. Alcuni eroi cercano di riportare l'ordine, ma la sete di potere li mette l'uno contro l'altro.

Tu guidi un [b]eroe[/b] e il suo [b]esercito di opliti[/b]. Con l'eroe cacci i mostri, compi imprese e usurpi le regioni; con gli opliti conquisti il territorio. Costruisci templi, prega ai monumenti per diventare più forte e decidi tu quando finisce ogni giro costruendo un monumento.

[b]Non ci sono punti[/b]: vince chi per primo raggiunge una delle condizioni di vittoria, in qualsiasi momento.

[b]Come leggere questa guida[/b]
Le prime pagine ti accompagnano passo passo nel primo turno; poi trovi il regolamento completo, punto per punto, e alla fine i consigli strategici e le scelte fatte per la versione digitale. Durante la partita il [b]Consigliere[/b] (riquadro azzurro a destra) ti spiega ogni decisione e ti suggerisce una mossa: puoi seguirla con un tocco."""},
		{"t": "Guida: il primo turno", "c": """[b]1. Scegli l'eroe.[/b] Achille vince le battaglie dove si trova; Eracle caccia i mostri (parte con Forza 2); Elena ferma gli eserciti nemici e parte con un artefatto; Perseo vola dove vuole dopo la Preparazione e parte con una Gloria.

[b]2. Scegli la regione di partenza.[/b] Ci metti l'eroe e 2 opliti. Se la popolazione (il numero accanto al nome) è 2 o meno, la controlli subito: cerca una regione con [b]città[/b] (simbolo a due colonne: ti darà opliti) o con un [b]santuario[/b] (la torre luminosa: ci costruirai un tempio).

[b]3. Le azioni normali.[/b] Nel riquadro a destra trovi «Muovi opliti», «Muovi l'eroe», «Preghiera» (se hai sacerdoti) e gli artefatti. Puoi farle in qualsiasi ordine, ognuna una volta, oppure saltarle.
- Muovi gli opliti: tocca la regione di partenza, poi quella di arrivo, poi quanti. Per prendere una regione neutrale devi portarci tanti opliti quanto la sua popolazione.
- Muovi l'eroe: tocca la regione di arrivo (fino alla tua Velocità).

[b]4. L'azione speciale.[/b] Alla fine scegli UNA azione speciale: Reclutamento (opliti nelle città), Marcia (un esercito intero), Costruisci Tempio, Caccia, Usurpazione, Preparazione o Costruisci Monumento. L'azione usata resta bloccata finché qualcuno non costruisce un monumento.

[b]Un buon primo turno[/b]: muovi 1-2 opliti verso una regione neutrale vicina (popolazione 2) per prenderla, porta l'eroe verso un mostro o un'impresa, poi Reclutamento se hai una città, oppure Marcia per conquistare con tutto l'esercito."""},
		{"t": "Guida: il giro e i monumenti", "c": """Il turno passa al giocatore successivo. Le azioni speciali si consumano una dopo l'altra: quando un giocatore sceglie [b]Costruisci Monumento[/b], il giro finisce per tutti:
- il monumento scelto sale di un livello;
- tutti i sacerdoti tornano dai monumenti alla scorta;
- chi ha costruito prende 1 sacerdote per ogni tempio che controlla;
- tutti riprendono le azioni speciali e ricaricano gli artefatti;
- [b]Fase dei Mostri[/b]: si tira il dado per ogni mostro (si muove, attacca la sua regione, niente, oppure sceglie chi ha costruito);
- [b]Fase degli Eventi[/b]: arriva una nuova impresa o un mostro (se c'è già, si evolve e diventa più forte).

[b]Quando costruire?[/b] Quando hai già usato le azioni che ti servivano e gli avversari no: perdono le azioni che non hanno fatto in tempo a usare. È il «chi cede per primo» del gioco.

[b]Il Consigliere[/b] valuta tutto questo per te: leggi i suoi consigli nei primi turni, poi prova a decidere da solo."""},
		{"t": "Condizioni di vittoria", "c": """La partita finisce [b]subito[/b] quando un giocatore raggiunge una di queste condizioni:

[b]1. Signore della Guerra di Hellas[/b] - controllare [b]2 Terre[/b]. Una Terra è l'insieme delle regioni dello stesso colore (rossa, gialla, blu, verde, bronzo). In 3 giocatori la Terra blu non conta; in 2 giocatori servono 3 Terre.

[b]2. Prediletto degli Dei[/b] - controllare [b]5 regioni con un tempio[/b] (l'Oracolo di Delfi conta come tempio).

[b]3. Ammazzamostri[/b] - avere ucciso [b]3 mostri[/b].

[b]4. Re dei Re[/b] - si attiva quando un monumento arriva al livello 5. Chi l'ha completato mette 3 segnalini sulla carta di attivazione e ne toglie uno ogni volta che fa un'azione speciale: quando toglie l'ultimo, vince chi controlla la regione di quel monumento (nella versione digitale, se la regione è neutrale vince chi l'ha completato, come nella patch di @STEELHE4RT). In 2 giocatori questa condizione non si usa.

Le condizioni restano tutte valide contemporaneamente: tieni d'occhio gli avversari! Il riquadro di ogni giocatore mostra templi, mostri e terre."""},
		{"t": "La mappa", "img": "mappa_piccola", "c": """[b]Regione[/b]: la più piccola zona con un nome. Il numero accanto al nome è la [b]popolazione[/b]: quanti opliti servono per prendere una regione neutrale.
[b]Terra[/b]: le 3 o 4 regioni dello stesso colore.
- Rossa: Macedonia, Calcidica, Tessaglia, Epiro
- Gialla: Acarnania, Etolia, Locride, Focide
- Blu: Eubea, Beozia, Corinzia, Attica
- Verde: Acaia, Elide, Arcadia, Messenia
- Bronzo: Argolide, Laconia, Creta

[b]Città[/b] (Macedonia, Calcidica, Tessaglia, Acarnania, Locride, Eubea, Beozia, Attica, Acaia, Elide, Arcadia, Argolide): con il Reclutamento danno 2 opliti; un oplita può fortificarsi in città (+1 in difesa). [b]Sparta[/b] in Laconia dà 4 opliti e +2.
[b]Santuari[/b] (Calcidica, Epiro, Etolia, Corinzia, Attica, Elide, Messenia, Creta e l'[b]Oracolo di Delfi[/b] in Focide): ci si costruiscono i templi.
[b]Rotte marittime[/b] (linee tratteggiate): valgono come confini. Tessaglia-Eubea, Calcidica-Eubea, Eubea-Beozia, Eubea-Creta, Attica-Creta, Argolide-Creta, Laconia-Creta. Il ponte collega Locride e Acaia.
[b]Monumenti[/b]: Zeus in Tessaglia, Atena in Attica, Ermes in Acarnania. Chi controlla quella regione ha l'[b]artefatto del dio[/b].
Le zone scure del tabellone (Troia, Atlantide) sono delle espansioni e non si usano."""},
		{"t": "Eroi e attributi", "img": "eroi/plancia_achille", "c": """Ogni eroe ha tre [b]attributi[/b] da 1 a 5:
- [b]Comando[/b]: quanti opliti puoi muovere con il Movimento degli opliti.
- [b]Forza[/b]: quante carte combattimento peschi all'inizio di una caccia.
- [b]Velocità[/b]: di quante regioni si muove l'eroe.
Gli attributi salgono pregando ai monumenti, con le imprese e alcune benedizioni; un infortunio porta un attributo a 1 finché non guarisci.

[b]Elena[/b] - Abilità: gli opliti nemici non possono entrare nella sua regione, a meno che anche il loro eroe non ci sia. Bonus: inizia con un artefatto neutrale (ne pesca 3 e ne tiene uno).
[b]Achille[/b] - Abilità: nella battaglia della sua regione aggiunge la sua Velocità o Forza (la più bassa). Bonus: Velocità 2.
[b]Perseo[/b] - Abilità: dopo la Preparazione si mette in qualsiasi regione (non per iniziare un'impresa). Bonus: il Segnalino Gloria del colore della regione di partenza.
[b]Eracle[/b] - Abilità: all'inizio del turno può scartare una Gloria per pescare 2 artefatti neutrali e tenerne uno. Bonus: Forza 2.

Ogni giocatore ha 15 opliti e al massimo 4 sacerdoti (nella riserva più quelli sui monumenti) e può tenere 4 carte combattimento (fuori dalla caccia)."""},
		{"t": "Preparazione della partita", "c": """1. I monumenti partono dal livello 1, con il loro artefatto del dio.
2. Si sceglie a caso una [b]carta Tempio[/b]: dice quali templi fanno scattare la Scelta di Benedizioni e il premio dell'Oracolo di Delfi. In 2 e 3 giocatori si usano solo 6 templi (più l'Oracolo).
3. Si mescolano gli eventi (imprese e mostri), gli attacchi dei mostri, le carte combattimento, gli artefatti neutrali e le benedizioni.
4. Si pescano 7 eventi: le imprese vanno negli spazi delle imprese (massimo 3, le altre si ignorano), i mostri compaiono nella regione indicata (un mostro già presente si ignora e si pesca un'altra carta). Poi tutto torna nel mazzo.
5. Ognuno pesca 1 carta combattimento.
6. Il primo giocatore sceglie eroe ed esercito e mette eroe e 2 opliti in una regione (se la popolazione è 2 o meno la controlla); poi tocca agli altri in senso antiorario, mai in una regione con un altro eroe. Si applica il bonus iniziale.
7. [b]L'ultimo a scegliere inizia[/b]; si gioca in senso orario."""},
		{"t": "Il turno", "c": """Nel tuo turno:
1. [b]Azioni normali[/b], in qualsiasi ordine, ognuna al massimo una volta (oppure nessuna):
- Movimento degli opliti (fino al Comando)
- Movimento dell'eroe (fino alla Velocità) oppure un gradino dell'impresa
- Preghiera (1 sacerdote a un monumento)
- Uso degli artefatti (tutti quelli che vuoi, ma insieme: dopo un'altra azione non puoi più usarne fuori da battaglie e cacce)
2. [b]Una Azione Speciale[/b], obbligatoria: segna l'azione come usata e chiude il turno.

L'eroe non agisce nelle regioni che attraversa: solo prima o dopo il movimento.

[b]Preghiera[/b]: manda 1 sacerdote dalla riserva a un monumento con un posto libero (i posti sono pari al livello). L'attributo del dio sale di 1 per sempre e usi il potere del livello:
- Zeus (Forza): livello II pesca 1 carta, III 2 carte, IV-V 3 carte.
- Atena (Comando): livello II recluta 1 oplita in una tua regione, III 2, IV-V 3.
- Ermes (Velocità): livello II muovi un tuo esercito di 1 regione, III di 2, IV-V di 3.
Il sacerdote resta sul monumento fino al prossimo monumento costruito."""},
		{"t": "Movimento degli opliti", "c": """Muovi fino a tanti opliti quanto il tuo [b]Comando[/b], ognuno in una regione confinante (anche via rotta marittima). Possono partire da regioni diverse; nessun oplita si muove due volte.

- In una regione [b]neutrale[/b] senza nemici: la controlli quando i tuoi opliti arrivano alla sua popolazione.
- In una regione [b]nemica senza opliti[/b]: la prendi subito, anche con 1 solo oplita (non è una battaglia).
- In una regione [b]con opliti nemici[/b]: battaglia, dopo aver finito tutti i movimenti; l'attaccante sceglie l'ordine delle battaglie.

[b]Fortificare[/b]: in una tua regione con città puoi far entrare un oplita in città (conta come un movimento). Gli opliti fortificati danno +1 (+2 a Sparta) quando si combatte lì e muoiono per ultimi; non possono partire con la Marcia. Uscire dalla città conta come movimento.

Il controllo resta anche se te ne vai: il segnalino rimane finché qualcuno non prende la regione.
Se un effetto ti fa muovere di più regioni, puoi attraversare solo regioni neutrali o tue (senza nemici), ma puoi fermarti in una regione nemica.
Medusa impedisce di uscire dalla sua regione; Elena impedisce ai nemici di entrare nella sua."""},
		{"t": "Le azioni speciali", "c": """[b]Reclutamento[/b] - 2 opliti in ogni tua regione con città (4 a Sparta); uno può nascere già fortificato.
[b]Marcia[/b] - sposta un numero qualsiasi di opliti di una regione in una confinante (anche quelli già mossi nel turno, non i fortificati). Può scatenare una battaglia.
[b]Costruisci Tempio[/b] - in una tua regione con santuario: prendi 1 sacerdote. Se il numero del tempio è segnato «SCELTA» sulla carta Tempio, inizia una Scelta di Benedizioni; l'Oracolo di Delfi dà il premio scritto sulla carta Tempio.
[b]Caccia[/b] - affronta un mostro nella regione del tuo eroe.
[b]Usurpazione[/b] - se hai il Segnalino Gloria del colore della regione dell'eroe, la controlli subito e ci recluti 1 oplita; gli opliti nemici si ritirano senza perdite. La Gloria non si spende.
[b]Preparazione[/b] - due scelte (anche uguali): guarire 1 infortunio, pescare 1 carta combattimento, reclutare 1 oplita nella regione dell'eroe (non se c'è un altro esercito; in una regione nemica vuota la conquisti).
[b]Costruisci Monumento[/b] - sempre disponibile: alza di un livello un monumento e chiude il giro (vedi «Il giro e i monumenti»).

[b]Due giocatori[/b]: prima di costruire il monumento puoi rifare una delle azioni speciali già usate."""},
		{"t": "Mostri ed eventi", "img": "mostri/plancia_cerbero", "c": """I mostri compaiono con gli eventi. Ogni plancia indica le [b]ferite[/b] da infliggere (da 4 a 7, con l'arma richiesta), l'[b]attacco speciale[/b] (in caccia), l'[b]attacco alla regione[/b] (nella Fase dei Mostri), eventuali effetti passivi e l'artefatto che si ottiene uccidendolo.

[b]Fase dei Mostri[/b] (dopo ogni monumento): chi ha costruito tira il dado per ogni mostro: [b]muove[/b] (lui sceglie la regione confinante), [b]azione[/b] (attacco alla regione), [b]niente[/b], [b]muove o azione[/b] (sceglie lui).
- Ciclope: 1 infortunio a tutti gli eroi nella sua regione e in quelle confinanti.
- Idra: uccide 1 oplita nella sua regione e in ogni confinante.
- Medusa, Sfinge: uccidono 1 oplita. Medusa: gli opliti non escono dalla sua regione. Sfinge: nessuno recluta nella sua regione.
- Cerbero: uccide 3 opliti.
- Chimera: uccide 1 oplita e vola nella regione del monumento più alto; nessuno può pregare al monumento dove si trova.
- Minotauro: uccide 1 oplita e chi controlla la regione sacrifica 1 sacerdote.
Se ci sono opliti di più giocatori, sceglie chi tira il dado.

[b]Fase degli Eventi[/b]: si pesca un evento. Impresa: va in uno spazio libero (se sono pieni si scarta). Mostro: se è già in gioco [b]si evolve[/b] (più ferite o una regola nuova, fino alla fine); se non c'è compare; se è stato ucciso si pesca un'altra carta."""},
		{"t": "La caccia", "c": """Con l'azione Caccia scegli un mostro nella regione dell'eroe e peschi tante carte combattimento quanto la tua [b]Forza[/b] (durante la caccia non c'è limite di carte). Poi si ripete:

[b]1. L'eroe attacca[/b] - devi infliggere almeno una ferita, scartando una carta con l'arma richiesta da una casella scoperta. Puoi infliggerne quante vuoi. Combinazioni per una ferita di qualsiasi tipo: 3 archi, 3 torce, 2 mazze, 2 spade, oppure la carta [b]energetica[/b] (Carica). Se non infliggi nessuna ferita la caccia finisce.
[b]2. Il mostro attacca[/b] - il giocatore alla tua sinistra pesca 2 carte attacco e ne sceglie una. Puoi:
- [b]difenderti[/b] giocando carte con valore totale almeno pari alla forza dell'attacco: poi peschi 2 carte; lo [b]scudo[/b] para qualsiasi attacco ma subisci 1 infortunio e peschi 1 carta;
- [b]non difenderti[/b]: subisci l'effetto (infortuni, fine della caccia...) e peschi 1 carta.

La caccia finisce bene quando dai l'ultima ferita; finisce male se non ferisci, se un attacco non parato la chiude o al quarto infortunio (dopo una caccia fallita subisci un altro infortunio). Le ferite restano sul mostro: il prossimo cacciatore troverà il lavoro a metà!

[b]Infortuni[/b]: ognuno porta un attributo a scelta a 1 finché non guarisci; al massimo 3."""},
		{"t": "Premi della caccia", "c": """[b]Caccia riuscita[/b] (ultima ferita):
- prendi il [b]Segnalino Gloria[/b] del colore della regione (anche se ce l'ha un altro giocatore);
- scegli [b]un[/b] premio: l'artefatto del mostro, oppure un sacerdote o un artefatto neutrale se in questa caccia hai coperto una casella con quel simbolo (bordo blu = sacerdote, bordo giallo = artefatto);
- il mostro va accanto alla tua plancia: con 3 mostri vinci.

[b]Caccia fallita[/b]: scegli comunque un premio tra le caselle sacerdote o artefatto che hai coperto in questa caccia.

Se uccidi un mostro senza cacciarlo (Tuono di Zeus, Tiro mortale...) non hai premi, ma prendi Gloria e trofeo.

[b]Carte attacco dei mostri[/b]: Attacco (3-5, 1 infortunio), Attacco possente (2 infortuni), Attacco selvaggio (1 infortunio e una carta scartata a caso), Attacco rapido (1 infortunio, tieni carte pari alla Velocità), Brutta ferita (1 infortunio e -1 per sempre all'attributo più alto), Richiamo (la caccia finisce), Furia (forza = ferite del mostro; se eri già ferito finisce), Carica (1 + ferite scoperte, 2 infortuni), Furia scatenata (1 + 2 per ferita coperta, attacco speciale), Attacco a sorpresa (1 + carte in mano, 1 infortunio, scarti metà), Attacco speciale (quello della plancia)."""},
		{"t": "La battaglia", "c": """Si combatte quando opliti di due giocatori si trovano nella stessa regione. Tutti gli opliti presenti partecipano.

[b]1. Carte combattimento[/b]: il difensore gioca una carta o passa, poi l'attaccante, a turno, finché passano entrambi; chi passa non gioca più. L'effetto della carta si applica subito e il suo valore si aggiunge alla forza. Non puoi giocare carte con più teschi (perdite) degli opliti che hai in battaglia.
[b]2. Forza dell'esercito[/b]: 1 per oplita, più le carte, la fortificazione (+1 città, +2 Sparta, per chi ha opliti fortificati), Achille, benedizioni e artefatti. Vince la forza più alta; [b]in parità vince il difensore[/b].
[b]3. Perdite e ritirata[/b]: ognuno uccide tanti suoi opliti quanti i teschi delle carte che ha giocato; chi perde ne uccide uno in più e si ritira con gli altri. L'attaccante torna da dove è venuto; il difensore va in una regione confinante non controllata da altri e senza opliti nemici, o muore. I fortificati muoiono per ultimi.
[b]4. Controllo[/b]: chi vince prende la regione. [b]Vittoria di Pirro[/b]: se all'attaccante non resta nessun oplita, non la prende.

[b]Le carte[/b]: Fortificazione (+2 se difendi una città), Gloria (+3 con la Gloria di quella Terra), Sostegno locale (difendendo una città recluti 2 opliti lì), Attacco sul fianco (+2 se hai più opliti), Falange (+1 ogni 2 opliti), Trappola (+ il tuo Comando), Accerchiamento (se vinci il nemico perde 3 opliti invece di 1), Manovra tattica (+2 se il tuo Comando è maggiore), Raffica di giavellotti (se hai più opliti uccidi subito 1 nemico), Assalto (+2 se attacchi), Rinforzi (porti opliti da una regione confinante), Attacco furioso e Carica (solo valore)."""},
		{"t": "Imprese", "img": "carte/amazzoni", "c": """Un'impresa si inizia finendo il movimento dell'eroe nella sua regione, se hai i requisiti di almeno un gradino: puoi partire dal gradino più alto di cui hai i requisiti, pagando i costi indicati (scarta carte, sacrifica sacerdoti, subisci infortuni). L'eroe esce dalla mappa e sale sulla carta.

Nei turni successivi, al posto del movimento dell'eroe, sali di un gradino (la Velocità non conta e non servono più requisiti). Al [b]terzo gradino[/b] l'impresa è compiuta: l'eroe torna nella regione dell'impresa (non può muoversi in quel turno), prendi il premio e il Segnalino Gloria di quella Terra. Un'impresa iniziata non si può abbandonare; un altro eroe può iniziarla da un gradino più alto e finirla prima di te.

[b]Le 9 imprese[/b] (simboli: bandiera = Comando, braccio = Forza, ala = Velocità):
- Regina delle Amazzoni (Calcidica): Comando 2 / +1 sacerdote / sacrifica 1 sacerdote. Premio: +1 Forza e 2 carte.
- Spedizione per il Vello d'Oro (Arcadia): Comando 2 / +Velocità 2 / +1 artefatto. Premio: 3 opliti in una tua regione.
- Caccia di Calidone (Etolia): Velocità 2 e 2 città / 3 città / Velocità 3. Premio: 2 opliti in ogni tua città.
- I buoi di Gerione (Beozia): Forza 2 / 4 / 4 e scarta 2. Premio: un attributo a 3.
- Cattura del Toro di Creta (Creta): Velocità o Forza 3 / 3 e scarta 2 / 4 e scarta 2. Premio: una Gloria libera.
- Liberare Prometeo (Macedonia): scarta 1 / 2 / 4 carte. Premio: 1 sacerdote e 2 opliti.
- Le stalle di Augia (Elide): Velocità 2 / +2 infortuni. Premio: una volta, 2 azioni speciali in un turno.
- Aiuto ad Atlante (Messenia): Forza 2 / 4 / 5. Premio: una volta, riprendi tutte le azioni e peschi 2 carte.
- Gli uccelli di Stinfalo (Corinzia): 1 sacerdote / +2 templi / 2 sacerdoti e 2 templi. Premio: 3 artefatti, ne tieni 1."""},
		{"t": "Artefatti", "img": "carte/tuono", "c": """Gli artefatti si usano quando sono [b]carichi[/b]; dopo l'uso si scaricano fino al prossimo monumento costruito. Sono visibili a tutti.

[b]Degli dei[/b] (di chi controlla la regione del monumento; passano carichi al nuovo padrone): Tuono di Zeus (1 ferita a un mostro o 1 infortunio a un eroe nemico), Civetta di Atena (peschi 2 carte e ne tieni 1), Calzari di Ermes (l'eroe va in qualsiasi regione).
[b]Dei mostri[/b]: Frecce avvelenate (Idra), Testa della Sfinge, Sangue di Medusa, Catene adamantine (Cerbero), Occhio del Ciclope, Corno del Minotauro, Fuoco della Chimera.
[b]Neutrali[/b]: Occhio delle Graie, Vaso di Pandora, Caduceo, Cornucopia, Ambrosia, Tromba della Fama, Filo di Arianna, Freccia di Apollo, Harpe, Egida.

Nella versione digitale gli artefatti «da battaglia» e «da caccia» (Harpe, Caduceo, Freccia di Apollo, Occhio delle Graie, Corno del Minotauro, Sangue di Medusa, Frecce avvelenate, Egida) vengono proposti al momento giusto; gli altri si usano dal pannello del turno. Tocca una carta per leggerla in grande."""},
		{"t": "Templi e benedizioni", "img": "carte/tempio_t0", "c": """Ogni tempio costruito ti dà 1 sacerdote; a ogni monumento che costruisci prendi un sacerdote per ogni tempio che controlli (fino al limite di 4).

La [b]carta Tempio[/b] numera i templi nell'ordine di costruzione: quelli segnati «SCELTA» fanno partire la [b]Scelta di Benedizioni[/b]. Chi ha costruito pesca tante benedizioni quanti i giocatori più una, ne sceglie una e passa le altre al giocatore alla sua destra, e così via; l'ultima si scarta. L'[b]Oracolo di Delfi[/b] non ha numero: dà il premio scritto sulla carta (3 artefatti, un'azione speciale in più, un sacerdote e una scelta di benedizioni, +1 a due attributi, carte fino al limite).

Le [b]benedizioni[/b] sono poteri permanenti, visibili a tutti: 12 di Zeus (caccia ed eroe), 12 di Atena (battaglia e reclutamento), 12 di Ermes (movimento). Quelle che si usano «al posto di» un'azione normale compaiono nel pannello del turno; le altre funzionano da sole."""},
		{"t": "Due e tre giocatori", "c": """[b]Tre giocatori[/b]
- Per il Signore della Guerra la Terra blu non conta.
- Si usano solo 6 templi (più l'Oracolo di Delfi).

[b]Due giocatori[/b]
- Signore della Guerra: servono 3 Terre.
- Re dei Re non si usa.
- Prima di Costruisci Monumento puoi rifare un'azione speciale già usata. Se i monumenti sono tutti completi puoi comunque usare l'azione, senza alzare livelli.
- Si usano 6 templi.

[b]Da soli[/b]
Il gioco base non ha il solitario: nella versione digitale giochi contro uno o più avversari del computer, che seguono le priorità dell'Automa non ufficiale di @STEELHE4RT (Comando = conquista delle Terre, Forza = caccia, Velocità = templi) e i consigli dei giocatori esperti."""},
		{"t": "Strategie", "c": """Consigli dei giocatori esperti (anche il computer li segue):

- [b]Scegli presto una strada, ma resta flessibile[/b]: gli avversari ti bloccheranno quella più evidente. Le quattro vittorie sono tutte in gioco insieme.
- [b]Il tempo è tutto[/b]: Costruisci Monumento azzera le azioni di tutti. Usa prima le tue azioni migliori e costruisci quando gli altri ne hanno ancora molte da fare.
- [b]La Gloria è un'arma[/b]: con il Segnalino Gloria di una Terra puoi usurpare una regione senza combattere, e la Gloria non si consuma. Tienila d'occhio: chi uccide un mostro o compie un'impresa in quella Terra te la ruba.
- [b]Attento all'Ammazzamostri[/b]: secondo molte recensioni è la vittoria più facile e la più difficile da fermare, perché non dipende dal territorio. L'unico modo è uccidere tu i mostri (o spingerli lontano dal cacciatore quando li muovi) appena qualcuno ne ha due.
- [b]Parti isolato[/b]: una partenza lontana dagli altri eroi dà un grande vantaggio nei primi giri.
- [b]Non trascurare i sacerdoti[/b]: chi ne ha pochi resta con un eroe debole per tutta la partita.
- [b]Ruba l'ultima ferita[/b]: le ferite restano sul mostro. Lascia che gli altri lo indeboliscano e dai tu il colpo finale.
- [b]15 opliti sono pochi[/b]: non disperderti. Una regione vuota la può prendere chiunque con un solo oplita.
- [b]I templi sono la vittoria più silenziosa[/b]: 5 templi bastano. Se qualcuno ne ha 3-4, attaccalo o usurpa i suoi templi.
- [b]Pregare rende forti[/b]: ogni sacerdote alza un attributo per sempre; i templi ti ridanno sacerdoti a ogni monumento che costruisci.
- [b]Eroi[/b]: Achille vuole battaglie; Eracle caccia (Forza 2 dall'inizio); Elena protegge il cuore del tuo regno; Perseo vola con la Preparazione verso mostri e regioni da usurpare.
- [b]Il monumento al livello 4[/b]: completarlo apre il Re dei Re. Fallo solo se controlli bene quella regione."""},
		{"t": "Reworked: cosa cambia", "img": "carte/e00", "c": """Il [b]Reworked[/b] (versione 1.51, regole dei fan) si attiva in [b]Nuova partita > Regole opzionali[/b]. Cambia molte cose: queste pagine le riassumono tutte.

[b]Preparazione[/b]
- Si mescolano [b]giocatori + 1 imprese[/b]: 3 vanno sul tabellone, le altre restano coperte e arrivano quando se ne libera uno spazio (al Costruisci Monumento).
- I mostri sono divisi in [b]tre livelli[/b] (I: Chimera, Ciclope, Sirena, Sfinge, Talos; II: Ceto, Chirone, Idra, Minotauro, Satiro; III: Aracne, Cerbero, Medusa, Pitone, Tifone). Se ne pescano [b]2 per livello[/b]: solo quelli sono in gioco.
- Il [b]mazzo degli eventi[/b] ha una carta per regione: dice dove compare un mostro e di che livello, e quali livelli si attivano. Si pescano tanti eventi quanti i giocatori per piazzare i primi mostri; poi entrano nel mazzo le carte evoluzione dei mostri scelti.
- Accanto ai mazzi ci sono sempre [b]2 carte scoperte[/b]: eventi, carte combattimento e artefatti neutrali; e per ogni dio 2 benedizioni scoperte (1 con meno di 4 giocatori).
- Si sceglie il [b]colore[/b] nell'ordine di turno, poi l'[b]eroe[/b] e la [b]Terra di partenza[/b] in ordine inverso. Si parte con l'eroe e 2 opliti in una regione di quella Terra; niente bonus iniziali (salvo l'opzione apposita).
- Tutti partono con il segnalino «azione usata» su [b]Costruisci Monumento[/b].

[b]Nuovi eroi[/b]: Cassandra (benedizioni), Odisseo (le città gli costano 1 di popolazione in meno), Cleito (si cura invece di muoversi), Ettore (i fortificati danno +1)."""},
		{"t": "Reworked: il turno", "c": """[b]Azioni normali, in quest'ordine[/b] (puoi saltarle, ma non tornare indietro):
1. [b]Preghiera[/b] (un sacerdote a un monumento: +1 all'attributo e il potere del livello).
2. [b]Movimento dell'eroe[/b] (oppure Cleito si cura). Chi compie un'impresa resta «stanco» fino a fine turno: non caccia, non marcia, non sfida.
3. [b]Movimento degli opliti[/b]: fino a [b]Comando[/b] opliti, ognuno fino a [b]Velocità[/b] regioni; non si attraversano regioni nemiche o neutrali con opliti nemici (ma ci si può fermare).
4. [b]Sfida fra eroi[/b]: se il tuo eroe è con un eroe che ha almeno una Gloria. Se rifiuta, ti cede una Gloria; se accetta, l'avversario pesca 1 carta + 1 per ogni suo oplita lì, e ognuno parte dalla sua Forza (+1 se controlla la regione). A turno si giocano carte: conta solo il valore, almeno una a testa, non più della Velocità. Chi vince prende una Gloria (quella della Terra della sfida, se c'è); se perde lo sfidante senza Glorie subisce un infortunio.
Gli artefatti si usano quando vuoi.

[b]Azione speciale[/b], poi il segnalino passa: se avevi quello su Costruisci Monumento, si sposta sull'azione appena fatta (così nessuno costruisce due turni di fila).
- [b]Caccia[/b]: puoi anche, invece, [b]attivare un mostro[/b] qualsiasi.
- [b]Usurpazione[/b]: oltre che con la Gloria, puoi prendere una regione [b]neutrale[/b] se la tua [b]Forza supera la popolazione[/b] e non ci sono altri eroi.

[b]Fine del turno[/b]: scarti fino al tuo [b]Comando[/b] (al massimo 5; +1 a chi controlla Troia), si rimettono le carte scoperte e solo ora si controlla la vittoria.

[b]Pescare[/b]: puoi prendere le carte scoperte o pescare dal mazzo; dopo aver pescato dal mazzo, in quell'azione non puoi più prendere le scoperte."""},
		{"t": "Reworked: monumenti e mostri", "img": "mostri/plancia_tifone", "c": """[b]Costruisci Monumento[/b]
1. Un monumento sale di livello (non oltre il 5) e [b]ottieni subito i suoi effetti[/b], come se avessi pregato. Al livello 5 scatta il Re dei Re: dopo altre 3 tue azioni speciali vince chi controlla la regione del monumento.
2. Tutti i sacerdoti lasciano i monumenti; tu prendi 1 sacerdote per ogni tuo tempio.
3. [b]Evento[/b]: scegli uno dei 2 eventi scoperti o pesca dal mazzo (le evoluzioni pescate si applicano subito). Compare il primo mostro libero del livello indicato, nella regione della carta; poi si attivano tutti i mostri del livello di sinistra, poi quelli del livello di destra.
4. Le imprese vuote si riempiono, tutti riprendono le azioni (con il segnalino su Costruisci Monumento), gli artefatti si ricaricano e le carte scoperte si rinnovano.

[b]Attivazione di un mostro[/b] (al posto del dado): fa il suo [b]attacco alla regione[/b] se può farlo per intero; altrimenti [b]calpesta[/b] (va in una regione confinante e uccide 1 oplita); se non può, [b]si muove[/b]. Troia non è mai bersaglio.

[b]La caccia Reworked[/b]: peschi carte pari alla Forza. Ogni round [b]prima attacca il mostro[/b] (il giocatore a sinistra sceglie fra 2 carte attacco), poi colpisci tu. Se non infliggi ferite la caccia finisce e subisci un infortunio. Poi peschi 2 carte se ti sei difeso, 1 se no.
- Mostro ucciso: prendi il suo artefatto, [b]tutti[/b] i premi delle tue ferite e la Gloria della Terra; il [b]trofeo[/b] va a chi gli ha inflitto più ferite (a parità decidi tu).
- Caccia fallita: un solo premio delle ferite inflitte.

[b]Mostri nuovi[/b]: Ceto, Chirone (opzione), Sirena, Talos, Satiro, Aracne, Tifone e Pitone, ognuno con la sua plancia (toccala nella riga «Mostri»)."""},
		{"t": "Reworked: vittoria, templi e carte", "img": "carte/tempio_tr0", "c": """[b]Condizioni di vittoria[/b] (controllate solo alla fine del tuo turno):
- [b]Signore della Guerra[/b]: 2 Terre (3 in due giocatori).
- [b]Prediletto degli Dei[/b]: 5 regioni con un tempio (4 in due giocatori).
- [b]Ammazzamostri[/b]: 3 trofei.
- [b]Cercatore di Gloria[/b] (nuova): 4 Segnalini Gloria.
- [b]Re dei Re[/b]: come sopra.

[b]Templi e benedizioni[/b]: la carta Tempio Reworked indica quali templi fanno partire una [b]Scelta di Benedizioni[/b] (al massimo 3 in tutta la partita). A partire da chi ha costruito, ognuno prende una benedizione scoperta, oppure un sacerdote. Le benedizioni rimaste prendono un cubetto rosso: chi le prende più avanti pesca anche una carta combattimento. Cassandra può poi scambiare la sua con una scoperta dello stesso dio.
L'[b]Oracolo di Delfi[/b] dà il premio scritto sulla carta Tempio (tocca la carta per leggerlo).
Alcune benedizioni della scatola base escono dal gioco (Armeria, Sostegno, Volontari, ...).

[b]Carte nuove[/b]: Offerte agli dei (sacerdote se vinci dove c'è un santuario o un tempio), Attacco improvviso (vale 7 se è la prima carta della battaglia), Carica finale (se attacchi, la battaglia finisce subito), Ritirata tattica (ti ritiri senza perdite). Nuovi artefatti: Calice d'oro di Elio, Bastone di Tiresia e quelli dei mostri nuovi. Nuove imprese: Salvare Persefone, Le Graie, Il rapimento di Briseide, Il salvataggio di Andromeda, Ridare il potere a Tindaro, Le nozze di Piritoo (si comincia con almeno un mostro ucciso; il premio, scartato durante un Movimento degli Opliti, li fa muovere tutti)."""},
		{"t": "Reworked: porti e nuovi dei", "img": "carte/tridente", "c": """[b]Porti[/b] (opzione «Porti»; con 5-6 giocatori ci sono sempre)
Ci sono porti in Calcidica, Acarnania, Beozia, Messenia e Creta (più Atlantide Nord con 5 giocatori e Lesbo con 6); sulla mappa li riconosci dall'ancora.
- Un [b]eroe[/b] in una regione con un porto può andare in qualsiasi altro porto come se fosse confinante (conta un passo).
- Gli [b]opliti[/b] usano i porti solo con la [b]Marcia[/b]: da un porto verso qualsiasi altro porto.
- Entrano in gioco la [b]Sirena[/b] (si muove solo fra porti) e [b]Ceto[/b].
- [b]Ceto[/b] sta su una [b]rotta marittima[/b], non in una regione: finché è lì eroi e opliti non possono usare quella rotta. Quando si attiva uccide 1 oplita in 3 regioni diverse con un porto (tutti i porti occupati, se sono meno) e poi va su un'altra rotta. Lo caccia un eroe che si trova a uno dei due capi della sua rotta.

[b]Nuovi dei in modalità semplice[/b] (un'opzione per ognuno)
- [b]Poseidone[/b] al posto di Atena, in Attica: +1 al Comando; ai livelli 2-5 recluti 2, 3, 4, 4 opliti in una tua regione con un porto.
- [b]Apollo[/b] al posto di Ermes, in Acarnania: +1 alla Velocità; ai livelli 2-5, una, due o tre volte, guarisci un infortunio oppure uccidi un oplita nemico.
- [b]Ade[/b] al posto di Zeus, in Tessaglia: +1 alla Forza; al livello 2 muovi un mostro, al 3 lo muovi oppure gli fai fare l'attacco alla regione, dal 4 entrambe le cose.
Ogni dio porta il suo artefatto (Tridente, Liuto, Elmo), che va a chi controlla la regione del monumento, e il suo mazzo di benedizioni, che sostituisce quello del dio rimpiazzato."""},
		{"t": "Reworked: 5 e 6 giocatori", "img": "mappa_6", "c": """Con il Reworked attivo si può giocare in [b]5 o 6[/b] (Nuova partita: scegli il numero di eroi).

[b]Cinque giocatori: Atlantide[/b] (Terra viola, a sud-est): Atlantide Nord (porto), il Cerchio Interno e Atlantide Sud. Entra l'esercito [b]viola[/b].
- Nel [b]Cerchio Interno[/b] c'è la [b]Fabbrica[/b]: si costruisce come un tempio (conta come tempio, non usa i numeri della carta Tempio) e risveglia [b]Talos[/b], che si mette lì.
- Chi controlla il Cerchio Interno [b]comanda Talos[/b]: una volta per turno (azione «Comanda Talos») e ogni volta che si attivano i mostri di livello I, gli fa fare l'attacco alla regione o un passo. Il suo eroe non può cacciarlo. Se nessuno controlla la regione, Talos si comporta come un normale mostro di livello I.
- Si pescano 3 mostri per livello invece di 2 e i porti ci sono sempre.

[b]Sei giocatori: anche la Troade[/b] (Terra marrone, a nord-est): Troia, Misia, Lesbo (porto) e Ionia. Entra l'esercito [b]marrone[/b].
- [b]Troia[/b] ha le mura: chi difende Troia con almeno un oplita ha +2 alla Forza dell'Esercito; chi la controlla ha 1 carta in più nel limite della mano. I mostri non entrano mai a Troia e non la attaccano.

Le condizioni di vittoria restano quelle del Reworked: 2 Terre, 5 templi, 3 mostri, 4 Glorie o il Re dei Re."""},
		{"t": "Reworked: moduli (1)", "img": "carte/co_cavallo", "c": """Ogni modulo si attiva da solo in [b]Regole opzionali[/b]. Le carte dei moduli in gioco si vedono con il pulsante «Carte in tavola», in basso a destra.

[b]Oricalco e costrutti[/b]: un segnalino di oricalco (l'esagono rosso-dorato) in ogni città, tranne Sparta e Troia. L'eroe che finisce lì il suo movimento, senza iniziare o finire un'impresa, lo prende. All'inizio del turno puoi spendere oricalco: 1 per ricaricare un artefatto, oppure il costo di uno dei 3 [b]costrutti[/b] scoperti per usarlo subito (poi esce dal gioco). I costrutti scoperti si rimettono a 3 al Costruisci Monumento.

[b]Potenziamenti dell'esercito[/b]: ogni colore ha 3 potenziamenti. Il primo è quello in alto; il secondo lo scegli fra i due in basso; non ce n'è un terzo. Si ottengono nella Scelta di Benedizioni, al posto della benedizione, oppure al Costruisci Monumento: chi controlla più città (Sparta e Troia valgono 2) potenzia l'esercito, e a parità tutti i pari merito. I potenziamenti presi si leggono nella scheda del giocatore.

[b]Carte Opportunità[/b]: 5 carte scoperte per tutti. Se il tuo eroe ha Velocità 2 o più, nel tuo turno puoi usarne una (una sola per turno); poi esce dal gioco.

[b]Carta di Sparta[/b]: una carta a caso dà un potere a chi ha un oplita fortificato a Sparta (in Laconia): Marcia sfiancante, I più giovani alle armi oppure Addestramento duro."""},
		{"t": "Reworked: moduli (2)", "img": "mostri/plancia_kronos", "c": """[b]Vaso di Pandora[/b] (serve Zeus): a ogni Costruisci Monumento la calamità in corso viene scartata (alcune hanno un effetto proprio allora), chi ha costruito prende il vaso di Pandora (anche da un altro giocatore) e si rivela la calamità successiva, che resta fino al monumento seguente. Il vaso di Pandora attiva tutti i mostri.

[b]Variante della Scelta di Benedizioni[/b]: tutte le benedizioni in un solo mazzo; nella Scelta ognuno, a partire da chi ha costruito, pesca 2 carte più 1 per ogni tempio che ha costruito, ne tiene una (o prende un sacerdote) e rimette le altre in fondo.

[b]Chirone e l'addestramento[/b]: quando Chirone compare, una carta Addestramento va in uno spazio delle imprese (o aspetta che se ne liberi uno). Si inizia come un'impresa finendo il movimento nella regione di Chirone e [b]mostrando[/b] le carte combattimento con i simboli richiesti dal gradino. Chi la completa la tiene: è una carta combattimento in più, che non conta nel limite della mano e che, dopo l'uso, torna in mano al Costruisci Monumento. Se Chirone muore, l'addestramento finisce.

[b]Caccia a Crono[/b]: con 3 trofei non si vince più. Quando qualcuno ha 2 trofei, sceglie la regione di uno degli eventi scoperti e lì si risveglia [b]Crono[/b], con 4 carte Catena (più l'Ira di Crono, per ultima, con 4 o più giocatori). Si caccia solo con almeno 2 trofei; si feriscono le catene una alla volta: chi spezza una catena la tiene e può usarne il potere «Attivo» nel suo turno; quando si rivela la catena successiva il giocatore a sinistra ne applica l'effetto (movimento di Crono, distruzione di un monumento, terrore). Crono si attiva a ogni Costruisci Monumento: calpesta una regione confinante, infligge un infortunio a ogni eroe lì e uccide un oplita. Se infligge il quarto infortunio a un eroe gli prende una Gloria, che va a chi lo ferisce la volta dopo. Quando cade, vince chi gli ha inflitto più ferite."""},
		{"t": "Reworked: dei in modalità attiva (1)", "img": "carte/calliope", "c": """Opzione «Un dio in modalità attiva»: il dio scelto sta in [b]Messenia[/b] con il monumento già completo (non si costruisce e non dà il Re dei Re). Gli si manda un sacerdote con la Preghiera, come agli altri, fino a 5 sacerdoti; i sacerdoti tornano via al Costruisci Monumento.

[b]Zeus, Atena, Ermes[/b] (al loro posto in Tessaglia, Attica e Acarnania vanno Ade, Poseidone e Apollo semplici): l'attributo non sale per sempre, ma aumenta di 1 per ogni tuo sacerdote sul monumento (al massimo 5) finché restano lì. Poi:
- Zeus: peschi fino a 3 carte, oppure ignori la calamità in corso (vaso di Pandora) finché il sacerdote resta.
- Atena: recluti fino a 3 opliti in una tua regione, oppure potenzi l'esercito.
- Ermes: muovi un esercito fino a 3 regioni, oppure chiedi il favore di un dio assente: il Fulmine di Zeus, un potenziamento di Atena (uno solo), un porto di Poseidone (2 la prima volta), 2 oricalco di Efesto, 2 mele d'oro di Atlante, una Porta degli Inferi di Ade (2 la prima volta), dopo la quale agiscono i mostri: con un sacerdote su Ermes il tuo eroe passa da una Porta aperta all'altra.

[b]Poseidone[/b] (porti sempre in gioco): la tua [b]flotta[/b] è il numero di porti che controlli (al massimo 5). Pregando recluti tanti opliti quanta è la flotta in un tuo porto; nelle battaglie in un porto la flotta si aggiunge alla Forza dell'Esercito (non più dei tuoi opliti lì).

[b]Apollo[/b]: pregando prendi una delle 2 [b]Muse[/b] scoperte (o cambi la tua); la prima volta la Musa si mette dove è il tuo eroe. Ogni Musa ha un potere nella Terra in cui si trova. Dopo il movimento dell'eroe puoi muovere la Musa (fino alla tua Velocità). Con l'Usurpazione la Musa può prendere una regione di una Terra la cui Gloria non è di nessuno, poi lascia il gioco.

[b]Efesto[/b]: pregando [b]riforgi[/b] una carta combattimento: la scarti e prendi una delle 3 Reliquie scoperte con lo stesso simbolo (lo scudo diventa lo Scudo a specchio, il jolly la Falce adamantina), oppure prendi un Fulmine (uno solo alla volta). Le Reliquie si giocano come carte combattimento, non contano nel limite della mano e dopo l'uso tornano al Costruisci Monumento; i Fulmini si scartano."""},
		{"t": "Reworked: dei in modalità attiva (2)", "img": "mappa_piccola", "c": """[b]Ade[/b]: ogni giocatore comincia con 5 opliti negli [b]Inferi[/b]; c'è una [b]Porta degli Inferi[/b] (anello viola) nella regione di partenza di ogni eroe, più una in Messenia (in Epiro con 2 giocatori). Ogni oplita ucciso va negli Inferi invece che nella riserva.
- La tua [b]Risurrezione[/b] vale le Porte aperte che controlli più i tuoi sacerdoti su Ade. Fra il movimento dell'eroe e quello degli opliti richiami altrettanti opliti dagli Inferi sulle Porte (al massimo 4 per Porta; su una Porta sigillata solo se la controlli). Lì sono al sicuro.
- Se il tuo eroe è su una Porta, i tuoi opliti che ci sono si [b]risvegliano[/b] nella regione (anche combattendo), quelli nemici tornano nelle riserve.
- Al posto del movimento dell'eroe puoi [b]sigillare[/b] la Porta dove si trova (sacrifichi un sacerdote: arriva un Guerriero di Ade) o [b]riaprirla[/b] (usando un artefatto dei mostri, oppure scartando 2 carte e subendo un infortunio). Dopo averla riaperta puoi spostare i tuoi opliti da una Porta all'altra.
- I mostri vicini a una Porta aperta possono passare a qualsiasi altra Porta aperta senza mostri.

[b]Atlante[/b] (porti sempre in gioco): nel giardino delle Esperidi ci sono 3 [b]mele d'oro[/b] più 2 per giocatore. Prima del movimento degli opliti puoi mandare al monumento 1 oplita da ogni tuo porto e dalla Messenia (6 posti): una mela per ognuno. Le mele si usano quando vuoi: salvano fino a 2 tuoi opliti, oppure evitano o guariscono un infortunio. Al Costruisci Monumento chi ha più opliti su Atlante prende il [b]bonus di Atlante[/b] (+1 a un attributo finché lo tiene) e gli opliti tornano nelle riserve.
Quando le mele finiscono, Atlante cede: ogni Costruisci Monumento i porti, in ordine, possono mandargli un oplita e il [b]sovraccarico[/b] (da 15) scende di 3 più 2 per ogni posto vuoto. A 0 il cielo crolla: vince chi ha il bonus di Atlante; se non ce l'ha nessuno, perdono tutti.
[b]Eroi in aiuto[/b]: quando Atlante cede si scoprono accanto a lui 2 carte combattimento (3 con 5 o più giocatori), e il sovraccarico scende anche del valore di quelle non coperte. Al posto del movimento, un eroe che può passare per la Messenia ne copre una, se la sua Forza è almeno pari al valore: resta lì fino al Costruisci Monumento, poi prende la carta e torna in Messenia. Compare anche l'impresa «Aiuto ad Atlante»: finché nessuno la compie, gli ultimi 3 spazi del sovraccarico si saltano."""},
		{"t": "Reworked: tutti gli dei (All-in)", "img": "mappa_6", "c": """Opzione «Tutti gli dei insieme (All-in)»: si gioca sulla mappa completa, con Atlantide e la Troade, e con tutti i moduli accesi (Crono, Chirone, porti, oricalco, potenziamenti, Opportunità, Pandora, Sparta, mazzo unico delle benedizioni). È pensata per 6 giocatori.

[b]Gli dei[/b]: Zeus, Atena ed Ermes si costruiscono come sempre. Gli altri sono già completi, in modalità attiva: [b]Ade[/b] in Messenia, [b]Efesto[/b] a Creta, [b]Poseidone[/b] ad Atlantide Nord, [b]Apollo[/b] in Misia, [b]Atlante[/b] fuori dal tabellone.

[b]Atlante[/b] qui dà soltanto mele d'oro, senza bonus e senza crollo del cielo: al Costruisci Monumento chi ha più sacerdoti da lui prende una mela in più (a parità nessuno). Finite le mele, lascia il gioco.

[b]In 2 o 3 giocatori[/b] ognuno comanda il doppio delle forze: 30 opliti e 8 sacerdoti (qui con un colore solo, invece dei due della scatola). Per vincere servono [b]4 Terre[/b], [b]7 templi[/b] oppure abbattere [b]Crono[/b]; il Cercatore di Gloria e il Re dei Re restano uguali."""},
		{"t": "La versione digitale", "c": """[b]Come si gioca qui[/b]
- A destra il pannello della decisione in corso e, sopra, il Consigliere. In basso la tua mano: le carte sono i comandi (toccale per giocarle in battaglia e in caccia, o per sceglierle). A sinistra (in alto, se tieni lo schermo in verticale) i giocatori: tocca un riquadro per vedere plancia, artefatti e benedizioni.
- Nel riquadro di ogni giocatore: prima riga Comando, Forza e Velocità (in rosso se c'è un infortunio); riga dorata Terre, templi e mostri verso la vittoria; terza riga opliti sulla mappa + riserva, sacerdoti e carte in mano.
- Sopra la mappa, a sinistra i mostri (le tacche sono le ferite) e a destra gli dei (le tacche sono i livelli del monumento): toccali per leggere tutto. «Carte in tavola» mostra in grande imprese, carta Tempio, carte scoperte e moduli.
- I colori delle azioni sono quelli del regolamento: blu gli eserciti, rosso la caccia, giallo le regioni.
- Sulla mappa: tocca le regioni evidenziate. Trascina per spostare la vista, pizzica per lo zoom, ruota con due dita (o con il tasto destro del mouse). Il pulsante 3D mostra il tabellone in tre dimensioni.
- Partita online: scegli «Online» per un posto e apri la stanza; gli amici entrano con il link o il codice. La partita si salva su Firebase a ogni turno e si può riprendere dal menu.

[b]Scelte di adattamento[/b]
- Regole della scatola base, con gli errata del modulo TTS (Falange, Aiuto ad Atlante, Toro di Creta, Tuono di Zeus).
- «3 Velocità / 3 Forza» del Toro di Creta: basta uno dei due.
- Le Stalle di Augia: i gradini 2 e 3 costano 2 infortuni.
- Re dei Re con la regione neutrale: vince chi ha completato il monumento.
- Uccisioni dei mostri con opliti di più giocatori: sceglie chi ha costruito il monumento.
- Le espansioni (Atlantide, la Troade, altri dei e mostri) si giocano con il Reworked, dalle Regole opzionali.
- Il computer [b]esperto[/b] prova molti turni possibili su copie della partita prima di muovere, senza guardare le carte coperte; quello [b]facile[/b] segue regole più semplici. Si sceglie in Nuova partita."""},
	]
