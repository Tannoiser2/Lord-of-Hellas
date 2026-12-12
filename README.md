# Lords of Hellas - versione digitale

Conversione digitale in Godot 4.7 del gioco da tavolo **Lords of Hellas** (Adam Kwapiński, Awaken Realms), scatola base,
da 2 a 4 eroi. Grafica dal modulo Tabletop Simulator «Lords of Hellas - Reworked», carte, plance e imprese tradotte in italiano.

Si gioca qui: https://tannoiser2.github.io/Lord-of-Hellas/

## Cosa c'è

- **Tutte le regole della scatola base**: eroi (Elena, Achille, Perseo, Eracle), azioni normali e speciali, battaglie con le
  carte combattimento, caccia ai 7 mostri con attacchi ed evoluzioni, 9 imprese, 3 monumenti con preghiera e poteri,
  templi e Scelta di Benedizioni (36 benedizioni), 20 artefatti, Oracolo di Delfi, eventi, le 4 condizioni di vittoria
  e le regole per 2 e 3 giocatori.
- **Mappa 2D o 3D** con le pedine del gioco (eroi e mostri come sagome delle miniature, opliti, templi in 3D, monumenti
  che crescono di livello). Pan, zoom e rotazione con mouse e con le dita (iPad: un dito sposta, due dita pizzicano e ruotano).
- **Avversari al computer** che seguono le priorità dell'Automa non ufficiale di @STEELHE4RT (Comando = Signore della
  Guerra, Forza = Ammazzamostri, Velocità = Prediletto degli Dei) e i consigli dei giocatori esperti (non disperdere gli
  opliti, usurpare con la Gloria, rubare l'ultima ferita ai mostri, costruire il monumento quando gli altri hanno ancora
  azioni, togliere templi e regioni a chi sta per vincere).
- **Gioco online** con stanze su Firebase (progetto condiviso della ludoteca, radice `lordsofhellas`): chi ospita sceglie
  «Online» per uno o più posti e manda il link; chi entra vede il tavolo e decide dal suo schermo. La partita si salva a
  ogni turno (in locale e su Firebase) e si riprende dal menu.
- **Partita guidata**, **Consigliere** (spiega ogni decisione e propone una mossa) e **regolamento completo** in 20 pagine.
- **Replay** continuo della partita alla fine.

## Struttura

| Cartella | Contenuto |
|---|---|
| `scripts/motore.gd` | il motore delle regole (coroutine con domande e risposte, salvataggi) |
| `scripts/ia.gd` | gli avversari del computer |
| `scripts/main.gd` | menu, tavolo, pannelli, partita online |
| `scripts/mappa2d.gd`, `mappa3d.gd`, `pezzi.gd` | la mappa e le pedine |
| `scripts/guida.gd`, `regole.gd` | il Consigliere e il regolamento |
| `assets/dati/carte.json` | tutti i testi italiani (generato da `tools/carte.py`) |
| `assets/img` | grafica (generata da `tools/prepara_grafica.py` a partire dal modulo TTS) |
| `web/` | pagina web e ponte JavaScript (Firebase, suoni) |
| `tests/` | partite automatiche (`sim.gd`) e prova online nel browser (`casa.mjs`) |

## Comandi utili

```
godot --headless --path . -s tests/sim.gd -- 20 4        # 20 partite fra computer a 4 giocatori
python3 tools/controlla_glifi.py                          # ogni carattere esiste nei font
tools/costruisci_web.sh                                   # versione web in build/web
node tests/casa.mjs build/web /tmp/casa 120               # prova online (rete locale, senza Firebase)
```

## Pubblicazione

La versione web si pubblica solo a mano: Actions → *Pubblica* → *Run workflow*, oppure con un commit che nel messaggio
contiene `[pubblica]`. La cartella `ludoteca/` presenta il gioco nella ludoteca digitale.

## Scelte di adattamento

- Testi delle carte con gli errata del modulo TTS (Falange, Aiuto ad Atlante, Toro di Creta, Tuono di Zeus).
- Re dei Re con la regione del monumento neutrale: vince chi l'ha completato (come nella patch di @STEELHE4RT).
- Espansioni del modulo (Troia, Atlantide, altri dei e mostri) non incluse: sul tabellone le loro zone sono scurite.
