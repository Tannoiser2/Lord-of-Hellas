#!/usr/bin/env python3
"""Grafica italiana delle carte e plance delle espansioni (regole Reworked).

Uso: DUMP=<cartella delle immagini estratte dal modulo TTS> python3 tools/grafica_espansioni.py [passi separati da virgola]
La cartella è quella prodotta dall'estrazione del modulo (una sottocartella per mazzo, un png per carta).
Come per la scatola base, la grafica originale resta: i testi inglesi vengono cancellati e riscritti in italiano.
"""
import json, os, sys
import cv2
import numpy as np
from PIL import Image

DUMP = os.environ.get('DUMP', '/home/claude/esp/dump')
PASSI = sys.argv[1].split(',') if len(sys.argv) > 1 else None
sys.argv = sys.argv[:1] + ['/home/claude/tts']
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import prepara_grafica as P  # noqa: E402
import carte as C  # noqa: E402

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
E = json.load(open(R + '/assets/dati/espansioni.json'))
REG = dict(C.REGIONI)
REG.update(E['REGIONI_NUOVE'])
MOSTRI = dict(C.MOSTRI)
MOSTRI.update(E['MOSTRI_NUOVI'])
ARTEFATTI = dict(C.ARTEFATTI)
ARTEFATTI.update(E['ARTEFATTI_NUOVI'])
ROM = {1: 'I', 2: 'II', 3: 'III'}
SB = DUMP + '/Scripted_Components_Bag/'


def apri(p, scala=1.0):
    im = Image.open(DUMP + '/' + p if not p.startswith('/') else p).convert('RGB')
    if scala != 1.0:
        im = im.resize((int(im.width * scala), int(im.height * scala)), Image.LANCZOS)
    return im


def scontorna(f):
    """Toglie lo sfondo a tinta unita (nero o bianco) delle foto delle miniature, partendo dai bordi."""
    a = np.array(f.convert('RGBA'))
    if a[:, :, 3].min() < 250:
        return f.convert('RGBA')
    rgb = np.ascontiguousarray(a[:, :, :3])
    h, w = rgb.shape[:2]
    chiaro = rgb[0, 0].mean() > 128
    if not chiaro:
        # sfondo nero: basta una soglia (le ombre della miniatura non sono mai nere del tutto)
        m = (rgb.max(axis=2) > 14).astype(np.uint8)
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
        m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        n_, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
        tieni = np.zeros_like(m)
        for i in range(1, n_):
            if st[i, cv2.CC_STAT_AREA] > max(150, h * w * 0.002):
                tieni[lab == i] = 1
        a[:, :, 3] = cv2.GaussianBlur(tieni * 255, (3, 3), 0)
        return Image.fromarray(a)
    t = 14 if chiaro else 42
    m = np.zeros((h + 2, w + 2), np.uint8)
    for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        cv2.floodFill(rgb.copy(), m, p, (0, 0, 0), (t, t, t), (t, t, t), cv2.FLOODFILL_MASK_ONLY | cv2.FLOODFILL_FIXED_RANGE | (255 << 8) | 4)
    figura = (m[1:-1, 1:-1] == 0).astype(np.uint8)
    figura = cv2.morphologyEx(figura, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(figura, 8)
    if n > 1:
        grande = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
        figura = (lab == grande).astype(np.uint8)
    # buchi interni (fra gambe e braccia) del colore dello sfondo
    vicino = (np.abs(rgb.astype(int) - rgb[0, 0].astype(int)).max(axis=2) <= (8 if chiaro else 6)).astype(np.uint8)
    n2, lab2, st2, _ = cv2.connectedComponentsWithStats(vicino, 4)
    for i in range(1, n2):
        if not chiaro and st2[i, cv2.CC_STAT_AREA] > h * w * 0.002:
            figura[lab2 == i] = 0
    alfa = cv2.GaussianBlur(figura * 255, (3, 3), 0)
    a[:, :, 3] = alfa
    return Image.fromarray(a)


def cancella_scuro(im, box, soglia=120, allarga=2, raggio=5):
    """Come P.cancella ma per testo scuro su fondo chiaro."""
    a = np.array(im)
    W, H = im.size
    x0, y0, x1, y1 = int(box[0] * W), int(box[1] * H), int(box[2] * W), int(box[3] * H)
    g = cv2.cvtColor(a[y0:y1, x0:x1], cv2.COLOR_RGB2GRAY)
    m = (g < soglia).astype(np.uint8) * 255
    if allarga:
        m = cv2.dilate(m, np.ones((allarga * 2 + 1, allarga * 2 + 1), np.uint8))
    full = np.zeros((H, W), np.uint8)
    full[y0:y1, x0:x1] = m
    out = cv2.inpaint(cv2.cvtColor(a, cv2.COLOR_RGB2BGR), full, raggio, cv2.INPAINT_TELEA)
    im.paste(Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB)))


def riempi(im, box, col=None):
    """Copre la zona con il colore medio del suo bordo (per i riquadri di testo a tinta unita)."""
    a = np.array(im)
    W, H = im.size
    x0, y0, x1, y1 = int(box[0] * W), int(box[1] * H), int(box[2] * W), int(box[3] * H)
    if col is None:
        bordo = np.concatenate([a[y0, x0:x1], a[y1 - 1, x0:x1], a[y0:y1, x0], a[y0:y1, x1 - 1]])
        col = tuple(int(v) for v in np.median(bordo, axis=0))
    a[y0:y1, x0:x1] = col
    im.paste(Image.fromarray(a))


# ------------------------------------------------------------------ eventi Reworked
def eventi():
    for e in E['EVENTI_REWORKED']:
        i = e['img'][1]
        im = apri('Event_Deck/%02d_.png' % i, 3.0)
        cancella_scuro(im, (0.1, 0.0, 0.92, 0.09), soglia=110, allarga=3)
        P.scrivi(im, (0.12, 0.008, 0.88, 0.085), REG[e['regione']]['n'], 48, reg='CinzelDecorative-Bold.ttf', bold='CinzelDecorative-Bold.ttf',
                 col=(25, 22, 20), ombra=False)
        cancella_scuro(im, (0.0, 0.3, 0.3, 0.56), soglia=170, allarga=5)
        P.scrivi(im, (0.005, 0.34, 0.29, 0.42), 'Piazza:', 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(25, 22, 20), ombra=False)
        P.scrivi(im, (0.005, 0.43, 0.29, 0.52), ROM[e['piazza']], 46, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(25, 22, 20), ombra=False)
        cancella_scuro(im, (0.0, 0.79, 1.0, 0.99), soglia=170, allarga=5)
        P.scrivi(im, (0.1, 0.8, 0.9, 0.885), 'Attiva:', 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(25, 22, 20), ombra=False)
        P.scrivi(im, (0.1, 0.885, 0.9, 0.975), '%s  poi  %s' % (ROM[e['attiva'][0]], ROM[e['attiva'][1]]), 44, reg='Kanit-SemiBold.ttf',
                 bold='Kanit-SemiBold.ttf', col=(25, 22, 20), ombra=False)
        P.salva(im, 'carte/' + e['id'])
    im = apri('Event_Deck/00_.png', 3.0)
    im = Image.new('RGB', im.size, (30, 34, 40))
    P.salva(im, 'carte/dorso_evento')


# ------------------------------------------------------------------ evoluzioni, imprese nuove (stessa impaginazione della base)
EVOL_IMG = {'m_satiro1': 0, 'm_satiro2': 1, 'm_aracne1': 2, 'm_aracne2': 3, 'm_tifone1': 30, 'm_pitone1': 31, 'm_pitone2': 32,
            'm_tifone2': 33, 'm_chirone1': 34, 'm_chirone2': 35}
EVOL_DECK = {'m_ceto1': 3, 'm_sirena1': 5, 'm_ceto2': 4, 'm_sirena2': 6}
IMPRESE_IMG = {'piritoo': SB + 'Events/Events_Deck/06_.png', 'persefone': SB + 'Events/Events_Deck/04_.png', 'graie': SB + 'Events/Events_Deck/05_.png',
               'briseide': SB + 'Events/Deck/00_.png', 'andromeda': SB + 'Events/Deck/01_.png', 'tindaro': SB + 'Events/Deck/02_.png'}


def _evento_base(im, regione, nome, etichetta, testo):
    if im.width < 600:
        im = im.resize((im.width * 2, im.height * 2), Image.LANCZOS)
    P._testa_evento(im, regione, nome)
    P.cancella(im, (0.25, 0.748, 0.75, 0.80))
    P.scrivi(im, (0.25, 0.75, 0.75, 0.80), etichetta, 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
    if testo:
        P.cancella(im, (0.07, 0.815, 0.93, 0.955))
        P.scrivi(im, (0.09, 0.82, 0.91, 0.95), testo, 26)
    return im


def evoluzioni():
    for e in E['EVOLUZIONI_NUOVE']:
        if e['id'] in EVOL_IMG:
            p = SB + 'Events/Events_Deck/%02d_.png' % EVOL_IMG[e['id']]
        else:
            p = SB + 'Events/Deck/%02d_.png' % EVOL_DECK[e['id']]
        im = _evento_base(apri(p), REG[e['regione']]['n'] if e['regione'] in REG else e['regione'], MOSTRI[e['mostro']]['n'], 'Evoluzione:', e['testo'])
        P.salva(im, 'carte/' + e['id'])


def imprese():
    for q in E['IMPRESE_NUOVE']:
        im = apri(IMPRESE_IMG[q['id']])
        if im.width < 600:
            im = im.resize((im.width * 2, im.height * 2), Image.LANCZOS)
        P._testa_evento(im, REG[q['regione']]['n'], q['n'])
        # i gradini: si riscrivono per intero nella colonna di sinistra
        for j, gr in enumerate(q['gradini']):
            y0 = [0.31, 0.46, 0.61][j]
            P.cancella(im, (0.02, y0, 0.29, y0 + 0.14), soglia_v=140)
            P.scrivi(im, (0.03, y0 + 0.005, 0.285, y0 + 0.135), _gradino(gr), 22, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.25, 0.748, 0.75, 0.80))
        P.scrivi(im, (0.25, 0.75, 0.75, 0.80), 'Premio', 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.07, 0.815, 0.93, 0.955))
        P.scrivi(im, (0.09, 0.82, 0.91, 0.95), q['premio'], 26)
        P.salva(im, 'carte/' + q['id'])


def _gradino(gr):
    l = []
    for k, v in gr.items():
        l.append({'B': '%d Benedizion%s' % (v, 'e' if v == 1 else 'i'), 'S': 'Somma attributi %d' % v, 'G': '%d Glori%s' % (v, 'a' if v == 1 else 'e'),
                  'M': '%d Mostr%s uccis%s' % (v, 'o' if v == 1 else 'i', 'o' if v == 1 else 'i'),
                  'A': '%d Artefatt%s' % (v, 'o' if v == 1 else 'i'), 'P': '%d Sacerdot%s' % (v, 'e' if v == 1 else 'i'),
                  'sacrifica': 'Sacrifica %d' % v, 'scarta': 'Scarta %d' % v, 'L': 'Comando %d' % v, 'V': 'Velocità %d' % v,
                  'infortuni': '%d Infortun%s' % (v, 'io' if v == 1 else 'i')}.get(k, k))
    return ', '.join(l)


# ------------------------------------------------------------------ carte combattimento nuove
COMB_IMG = {'cd0': 2, 'cd1': 5, 'cd2': 14, 'cd3': 16, 'cd4': 31, 'cd5': 32}


def combattimento():
    su = {c['arma']: c['su'] for c in C.COMBATTIMENTO}
    for c in E['COMBATTIMENTO_NUOVE']:
        im = apri('Combat_Deck/%02d_.png' % COMB_IMG[c['id']])
        if im.width < 450:
            im = im.resize((496, int(im.height * 496 / im.width)), Image.LANCZOS)
        nome, testo = E['EFFETTI_NUOVI'][c['eff']]
        teschi = c['perdite'] > 0
        if su.get(c['arma']):
            P.cancella(im, (0.07, 0.49, 0.93, 0.605))
            P.scrivi(im, (0.09, 0.497, 0.91, 0.588), su[c['arma']], 25, interl=1.05)
        P.cancella(im, (0.12, 0.728, 0.88, 0.782))
        P.scrivi(im, (0.12, 0.73, 0.88, 0.78), nome, 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        bx = (0.05, 0.79, 0.86 if teschi else 0.95, 0.96)
        P.cancella(im, bx)
        P.scrivi(im, (bx[0] + 0.02, bx[1], bx[2] - 0.01, bx[3]), testo, 26)
        P.salva(im, 'carte/' + c['id'])


# ------------------------------------------------------------------ mostri nuovi: plance, figure, artefatti
TRAY = {'ceto': 'Monster_Boards_L2/Cetus_Tray_errata_d.png', 'chirone': SB + 'Monster_Boards/Chiron_Tray.png',
        'sirena': 'Monster_Boards_L1/Siren_Tray.png', 'talos': 'Monster_Boards_L1/Talos_Tray.png', 'satiro': SB + 'Monster_Boards/Satyr_Tray.png',
        'aracne': SB + 'Monster_Boards/ArachneTray.png', 'tifone': SB + 'Monster_Boards/Typhon_Tray.png', 'pitone': SB + 'Monster_Boards/Python_Tray.png'}
FIG = {'ceto': 'Cetus', 'chirone': 'Chiron', 'sirena': 'Siren', 'talos': 'Talos', 'satiro': 'Satyr', 'aracne': 'Arachne', 'tifone': 'Typhon', 'pitone': 'Python'}
ART_IMG = {'lancia_cenere': '00_Chiron', 'aitne': '01_Typhon', 'omphalos': '02_Python', 'flauto_pan': '03_Satyr', 'filo_aracne': '04_Arachne',
           'corona_sirena': '06_Siren', 'tentacolo': '07_Cetus'}


def mostri():
    for k, m in E['MOSTRI_NUOVI'].items():
        im = apri(TRAY[k])
        if im.width > 1300:
            im = im.resize((1182, int(im.height * 1182 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.055, 0.075, 0.31, 0.19))
        P.scrivi(im, (0.06, 0.085, 0.305, 0.18), m['n'].upper(), 60, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        for (y0, y1, t) in [(0.305, 0.375, 'ATTACCO SPECIALE'), (0.545, 0.615, 'ATTACCO ALLA REGIONE'), (0.805, 0.87, 'PREMIO')]:
            P.cancella(im, (0.06, y0, 0.305, y1))
            P.scrivi(im, (0.065, y0 + 0.005, 0.30, y1 - 0.005), t, 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.055, 0.375, 0.31, 0.545))
        P.scrivi(im, (0.065, 0.38, 0.30, 0.54), m['speciale'], 30)
        P.cancella(im, (0.055, 0.615, 0.31, 0.805))
        if m['passiva']:
            P.scrivi(im, (0.065, 0.62, 0.30, 0.69), m['regione'], 24)
            P.scrivi(im, (0.065, 0.70, 0.30, 0.80), 'Passiva: ' + m['passiva'], 20)
        else:
            P.scrivi(im, (0.065, 0.62, 0.30, 0.80), m['regione'], 30)
        P.cancella(im, (0.055, 0.87, 0.31, 0.945))
        P.scrivi(im, (0.065, 0.875, 0.30, 0.94), ARTEFATTI[m['premio']]['n'] if m['premio'] in ARTEFATTI else 'Nessuno', 30)
        P.salva(im, 'mostri/plancia_' + k)
        f = scontorna(Image.open(SB + 'Monster_Miniatures/%s.png' % FIG[k]))
        bb = f.getbbox()
        if bb:
            f = f.crop(bb)
        f.thumbnail((900, 900), Image.LANCZOS)
        f.save(P.OUT + 'mostri/' + k + '.webp', 'WEBP', quality=88, method=4)
    for k, base in ART_IMG.items():
        a = ARTEFATTI[k]
        im = apri(SB + 'Monster_Artifacts/%s_Artifact.png' % base)
        P.cancella(im, (0.06, 0.015, 0.94, 0.125), soglia_v=110, soglia_s=140, allarga=3)
        P.scrivi(im, (0.1, 0.035, 0.9, 0.105), a['n'].upper(), 36, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.1, 0.52, 0.9, 0.9))
        P.scrivi(im, (0.11, 0.53, 0.89, 0.89), a['testo'], 30)
        P.salva(im, 'carte/' + k)


NEUTRI = {'calice_elio': 'DeckCustom/22_.png', 'bastone_tiresia': 'DeckCustom/26_.png', 'vaso_pandora_r': 'DeckCustom/30_.png'}


def artefatti():
    for k, p in NEUTRI.items():
        a = ARTEFATTI[k]
        im = apri(p)
        im = im.resize((493, int(im.height * 493 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.05, 0.015, 0.95, 0.13), soglia_v=100, soglia_s=170, allarga=3)
        P.scrivi(im, (0.1, 0.035, 0.9, 0.115), a['n'], 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(225, 222, 214))
        P.cancella(im, (0.11, 0.55, 0.89, 0.92))
        P.scrivi(im, (0.12, 0.56, 0.88, 0.91), a['testo'], 26)
        P.salva(im, 'carte/' + k)


# ------------------------------------------------------------------ eroi nuovi
EROI_EN = {'cassandra': 'Cassandra', 'odisseo': 'Odysseus', 'cleito': 'Cleito', 'ettore': 'Hector'}


def eroi():
    nomi = {}
    for k, en in EROI_EN.items():
        nomi[en + ' Board'] = DUMP + '/' + en + '_Board.png'
    vecchi = C.EROI
    C.EROI = E['EROI_NUOVI']
    ren = {'cassandra': 'Cassandra', 'odisseo': 'Odysseus', 'cleito': 'Cleito', 'ettore': 'Hector'}
    orig = P.plance_eroi.__code__
    # plance_eroi usa una tabella fissa dei nomi inglesi: la si sostituisce temporaneamente
    src = __import__('inspect').getsource(P.plance_eroi).replace(
        "{'elena': 'Helen', 'achille': 'Achilles', 'perseo': 'Perseus', 'eracle': 'Heracles'}", repr(ren))
    ns = dict(P.__dict__)
    exec(src, ns)
    ns['C'] = C
    ns['plance_eroi'](nomi)
    C.EROI = vecchi
    for k, en in EROI_EN.items():
        f = scontorna(Image.open(DUMP + '/' + en + '.png'))
        bb = f.getbbox()
        if bb:
            f = f.crop(bb)
        f.thumbnail((900, 900), Image.LANCZOS)
        f.save(P.OUT + 'eroi/' + k + '.webp', 'WEBP', quality=88, method=4)


# ------------------------------------------------------------------ carte Tempio Reworked
def templi():
    for i, t in enumerate(E['TEMPLI_REWORKED']):
        im = apri('DeckCustom/%02d_.png' % (9 + i))
        im = im.resize((693, int(im.height * 693 / im.width)), Image.LANCZOS)
        W, H = im.size
        # le scritte DRAFT sotto i numeri
        celle = {1: 0.12, 2: 0.355, 3: 0.58, 4: 0.82, 5: 0.18, 6: 0.41, 7: 0.64, 8: 0.87}
        for n, cx in celle.items():
            if n in t['scelte']:
                y0, y1 = (0.215, 0.30) if n <= 4 else (0.52, 0.60)
                P.cancella(im, (cx - 0.09, y0, cx + 0.09, y1), soglia_v=140)
                P.scrivi(im, (cx - 0.09, y0 + 0.005, cx + 0.09, y1 - 0.005), 'SCELTA', 24, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', ombra=False)
        P.cancella(im, (0.04, 0.66, 0.26, 0.95))
        P.scrivi(im, (0.05, 0.68, 0.25, 0.93), 'Oracolo di Delfi', 28, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.salva(im, 'carte/tempio_' + t['id'])


# ------------------------------------------------------------------ dei nuovi: benedizioni, artefatti, monumenti
DECK_DIO = {'apollo': 'Apollo', 'ade': 'Hades', 'efesto': 'Hephaestus', 'poseidone': 'Poseidon'}
ART_DIO = {'liuto_apollo': 0, 'martello_efesto': 1, 'elmo_ade': 2, 'tridente': 3}
MON_DIO = {'apollo': 'Apollo', 'ade': 'Hades', 'poseidone': 'Poseidon', 'efesto': 'Hephestus'}


def dei():
    for k, b in E['BENEDIZIONI_NUOVE'].items():
        im = apri(SB + 'Blessing_Cards/%s_Blessing_Deck/00_.png' % DECK_DIO[b['dio']])
        im = im.resize((693, int(im.height * 693 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.06, 0.08, 0.94, 0.27), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.08, 0.11, 0.92, 0.25), b['n'].upper(), 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.08, 0.32, 0.93, 0.86), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.1, 0.36, 0.92, 0.82), b['testo'], 34)
        P.salva(im, 'carte/' + k)
    for k, i in ART_DIO.items():
        a = E['ARTEFATTI_DEI'][k]
        im = apri(SB + 'God_Cards/%02d_.png' % i)
        im = im.resize((493, int(im.height * 493 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.06, 0.015, 0.94, 0.13), soglia_v=110, soglia_s=150, allarga=3)
        P.scrivi(im, (0.1, 0.035, 0.9, 0.115), a['n'].upper(), 32, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.1, 0.52, 0.9, 0.92), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.11, 0.53, 0.89, 0.9), a['testo'], 28)
        P.salva(im, 'carte/' + k)
    for k, en in MON_DIO.items():
        f = scontorna(Image.open(SB + 'God_Monuments/Monument_of_%s.png' % en))
        bb = f.getbbox()
        if bb:
            f = f.crop(bb)
        f.thumbnail((900, 900), Image.LANCZOS)
        f.save(P.OUT + 'monumenti/' + k + '.webp', 'WEBP', quality=88, method=4)


# ------------------------------------------------------------------ mappe per 5 e 6 giocatori (Atlantide e Troade accese)
def mappe():
    from PIL import ImageDraw, ImageEnhance, ImageFilter
    m0 = Image.open(P.trova('798687B50F1075A43E5A85E6DD669C5292FCE72A')).convert('RGB')
    S = m0.width
    k = S / 1600
    troia = [(1120 * k, 0), (S, 0), (S, 1000 * k), (1180 * k, 1000 * k), (1110 * k, 900 * k), (1110 * k, 420 * k), (1070 * k, 300 * k), (1100 * k, 180 * k)]
    atl = [(1135 * k, 1060 * k), (S, 1060 * k), (S, S), (1135 * k, S)]
    for nome, scure in [('mappa_5', [troia]), ('mappa_6', [])]:
        ov = Image.new('L', m0.size, 0)
        d = ImageDraw.Draw(ov)
        for p in scure:
            d.polygon(p, fill=255)
        d.rectangle((990 * k, 1430 * k, 1075 * k, 1530 * k), fill=255)
        d.rectangle((265 * k, 1415 * k, 380 * k, 1585 * k), fill=255)
        ov = ov.filter(ImageFilter.GaussianBlur(9 * k))
        scuro = ImageEnhance.Color(Image.eval(m0, lambda v: int(v * 0.28))).enhance(0.25)
        m = Image.composite(scuro, m0, ov)
        m.resize((3200, 3200), Image.LANCZOS).save(P.OUT + nome + '.webp', 'WEBP', quality=84, method=4)


# ------------------------------------------------------------------ eserciti viola e marrone (5-6 giocatori)
def colori():
    for col, en, fig in [('viola', 'Purple', 'Figurine_Custom'), ('marrone', 'Brown', 'Brown_')]:
        for tipo, cart, nome in [('oplita', 'Hoplites/Hoplite/', 'Hoplite'), ('sacerdote', 'Priests/Priest/', 'Priest')]:
            p = SB + cart + ('Figurine_Custom.png' if col == 'viola' else 'Brown_%s.png' % nome)
            f = scontorna(Image.open(p))
            bb = f.getbbox()
            if bb:
                f = f.crop(bb)
            f.thumbnail((900, 900), Image.LANCZOS)
            f.save(P.OUT + 'pedine/%s_%s.webp' % (tipo, col), 'WEBP', quality=88, method=4)
        b = Image.open(SB + 'Player_Boards/%s_Army_Board.png' % en)
        b = b.resize((1653, int(b.height * 1653 / b.width)), Image.LANCZOS)
        # la forma della plancia è la stessa di quelle della scatola base: se ne usa la trasparenza
        alfa = Image.open(P.OUT + 'armate/plancia_rosso.webp').convert('RGBA').split()[3].resize(b.size)
        b = b.convert('RGB')
        b.putalpha(alfa)
        tmp = '/tmp/_armata_%s.png' % col
        b.save(tmp)
        src = __import__('inspect').getsource(P.plance_armate).replace(
            "{'rosso': 'Red', 'verde': 'Green', 'blu': 'Blue', 'giallo': 'Yellow'}", repr({col: en}))
        ns = dict(P.__dict__)
        exec(src, ns)
        ns['plance_armate']({en + ' Army Board': tmp})
    from PIL import ImageDraw
    for t, p in [('viola', DUMP + '/Glory_Token_6.png'), ('marrone', SB + 'Glory_Tokens/Glory_Token.png')]:
        im = Image.open(p).convert('RGB').resize((256, 256), Image.LANCZOS)
        m = Image.new('L', im.size, 0)
        ImageDraw.Draw(m).ellipse((3, 3, 252, 252), fill=255)
        im.putalpha(m)
        im.save(P.OUT + 'segnalini/gloria_' + t + '.webp', 'WEBP', quality=88)


# ------------------------------------------------------------------ moduli: costrutti, calamità, opportunità, Sparta
def moduli():
    for i, c in enumerate(E['COSTRUTTI']):
        im = apri(SB + 'Constructs/%02d_.png' % i)
        P.cancella(im, (0.06, 0.01, 0.94, 0.15), soglia_v=95, soglia_s=170, allarga=4)
        P.scrivi(im, (0.1, 0.03, 0.9, 0.11), c['n'].upper(), 32, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.1, 0.55, 0.9, 0.93), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.11, 0.56, 0.89, 0.92), c['testo'], 26)
        P.salva(im, 'carte/' + c['id'])
    for lista, sorg, testa in [('CALAMITA', 'DeckCustom/%02d_.png', 'CALAMITÀ:'), ('OPPORTUNITA', SB + 'Events/Events_Deck/%02d_.png', 'OPPORTUNITÀ:')]:
        for i, c in enumerate(E[lista]):
            im = apri(sorg % (i if lista == 'CALAMITA' else 36 + i))
            im = im.resize((745, int(im.height * 745 / im.width)), Image.LANCZOS)
            P.cancella(im, (0.08, 0.04, 0.7, 0.26), soglia_v=120, soglia_s=150, allarga=3)
            P.scrivi(im, (0.1, 0.055, 0.68, 0.105), testa, 40, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf', allinea='l', ombra=False)
            P.scrivi(im, (0.1, 0.105, 0.68, 0.25), c['n'].upper(), 70, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf', allinea='l', interl=0.95, ombra=False)
            P.cancella(im, (0.08, 0.72, 0.92, 0.95), soglia_v=120, soglia_s=150, allarga=3)
            P.scrivi(im, (0.1, 0.74, 0.9, 0.93), c['testo'], 26)
            P.salva(im, 'carte/' + c['id'])
    su = {x['arma']: x['su'] for x in C.COMBATTIMENTO}
    for i, c in enumerate(E['ADDESTRAMENTO_CHIRONE']):
        im = apri(SB + 'Chiron_Training_Deck/%02d_.png' % i)
        im = im.resize((496, int(im.height * 496 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.28, 0.49, 0.95, 0.6))
        P.scrivi(im, (0.29, 0.497, 0.93, 0.59), su.get(c['arma'], ''), 22, interl=1.05)
        P.cancella(im, (0.2, 0.72, 0.9, 0.785))
        P.scrivi(im, (0.2, 0.73, 0.9, 0.78), c['n'], 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        bx = (0.05, 0.8, 0.86 if c['perdite'] else 0.95, 0.97)
        P.cancella(im, bx)
        P.scrivi(im, (bx[0] + 0.02, bx[1], bx[2] - 0.01, bx[3]), c['testo'] or '-', 26)
        P.salva(im, 'carte/' + c['id'])
    for i, c in enumerate(E['SPARTA']):
        im = apri('Sparta_Cards_INCOMPLETE/Sparta_Cards/%02d_.png' % i, 2.5)
        P.cancella(im, (0.04, 0.45, 0.96, 0.98), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.06, 0.47, 0.94, 0.6), c['n'].upper(), 36, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf')
        P.scrivi(im, (0.07, 0.61, 0.93, 0.96), c['testo'], 22)
        P.salva(im, 'carte/' + c['id'])


# ------------------------------------------------------------------ Crono: figura, plancia, carte Catena
def crono():
    K = DUMP + '/Kronos_Contents_Incomplete/'
    a = np.array(Image.open(K + 'Kronos.png').convert('RGBA'))
    m = (a[:, :, :3].max(axis=2) > 6).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    n_, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    tieni = np.zeros_like(m)
    for i in range(1, n_):
        if st[i, cv2.CC_STAT_AREA] > 150:
            tieni[lab == i] = 1
    a[:, :, 3] = cv2.GaussianBlur(tieni * 255, (3, 3), 0)
    f = Image.fromarray(a)
    bb = f.getbbox()
    if bb:
        f = f.crop(bb)
    f.thumbnail((900, 900), Image.LANCZOS)
    f.save(P.OUT + 'mostri/kronos.webp', 'WEBP', quality=88, method=4)
    cr = E['CRONO']
    for i, c in enumerate(E['CATENE']):
        im = apri(K + 'Kronos_Chains_Deck/%02d_.png' % i)
        P.cancella(im, (0.2, 0.495, 0.8, 0.565), soglia_v=0, soglia_s=0, allarga=0) if False else None
        # i riquadri chiari: testo scuro su grigio chiaro
        cancella_scuro(im, (0.2, 0.495, 0.82, 0.57), soglia=120, allarga=3)
        P.scrivi(im, (0.22, 0.5, 0.8, 0.565), c['n'].upper(), 34, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(30, 30, 34), ombra=False)
        cancella_scuro(im, (0.1, 0.61, 0.9, 0.81), soglia=120, allarga=3)
        P.scrivi(im, (0.11, 0.62, 0.89, 0.8), '**Attivo:** ' + c['attivo'], 28, col=(30, 30, 34), ombra=False)
        cancella_scuro(im, (0.12, 0.84, 0.88, 0.95), soglia=120, allarga=3)
        pas = {'monumento': 'Distruzione del monumento', 'movimento': 'Movimento di Crono', 'terrore': 'Terrore'}.get(c['passivo'], '-')
        P.scrivi(im, (0.13, 0.845, 0.87, 0.945), '**Passivo:** ' + pas, 26, col=(30, 30, 34), ombra=False)
        P.salva(im, 'carte/' + c['id'])
    # plancia: la cornice di quella di Tifone con l'illustrazione di Crono
    im = apri(TRAY['tifone'])
    im = im.resize((1182, int(im.height * 1182 / im.width)), Image.LANCZOS)
    W, H = im.size
    arte = apri(K + 'Kronos_Chains_Deck/00_.png')
    arte = arte.crop((int(arte.width * 0.12), int(arte.height * 0.03), int(arte.width * 0.97), int(arte.height * 0.45)))
    box = (int(0.345 * W), int(0.07 * H), int(0.955 * W), int(0.925 * H))
    bw, bh = box[2] - box[0], box[3] - box[1]
    r = max(bw / arte.width, bh / arte.height)
    arte = arte.resize((int(arte.width * r), int(arte.height * r)), Image.LANCZOS)
    arte = arte.crop(((arte.width - bw) // 2, (arte.height - bh) // 2, (arte.width - bw) // 2 + bw, (arte.height - bh) // 2 + bh))
    im.paste(arte, box[:2])
    P.cancella(im, (0.055, 0.075, 0.31, 0.19))
    P.scrivi(im, (0.06, 0.085, 0.305, 0.18), 'CRONO', 60, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
    for (y0, y1, t) in [(0.305, 0.375, 'ATTACCO SPECIALE'), (0.545, 0.615, 'ATTACCO ALLA REGIONE'), (0.805, 0.87, 'PASSIVA')]:
        P.cancella(im, (0.06, y0, 0.305, y1))
        P.scrivi(im, (0.065, y0 + 0.005, 0.30, y1 - 0.005), t, 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
    P.cancella(im, (0.055, 0.375, 0.31, 0.545))
    P.scrivi(im, (0.065, 0.38, 0.30, 0.54), cr['speciale'], 26)
    P.cancella(im, (0.055, 0.615, 0.31, 0.805))
    P.scrivi(im, (0.065, 0.62, 0.30, 0.80), cr['regione'], 26)
    P.cancella(im, (0.055, 0.87, 0.31, 0.945))
    P.scrivi(im, (0.065, 0.872, 0.30, 0.945), 'Solo con 2 trofei. Ferite: sulle carte Catena.', 18)
    P.salva(im, 'mostri/plancia_kronos')


# ------------------------------------------------------------------ dei attivi: Muse, Reliquie, Porte degli Inferi
def attivi():
    for i, mu in enumerate(E['MUSE']):
        im = apri(SB + 'Muse_Deck/%02d_.png' % i)
        im = im.resize((560, int(im.height * 560 / im.width)), Image.LANCZOS)
        P.cancella(im, (0.15, 0.03, 0.85, 0.15), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.17, 0.045, 0.83, 0.135), mu['n'].upper(), 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        P.cancella(im, (0.13, 0.68, 0.87, 0.93), soglia_v=120, soglia_s=150, allarga=3)
        P.scrivi(im, (0.14, 0.69, 0.86, 0.92), mu['testo'], 26)
        P.salva(im, 'carte/' + mu['id'])
    f = scontorna(Image.open(SB + 'Muses/Muse.png'))
    bb = f.getbbox()
    if bb:
        f = f.crop(bb)
    f.thumbnail((700, 700), Image.LANCZOS)
    f.save(P.OUT + 'pedine/musa.webp', 'WEBP', quality=88, method=4)
    for i, re in enumerate(E['RELIQUIE']):
        im = apri(SB + 'Relic_Deck/%02d_.png' % i)
        im = im.resize((496, int(im.height * 496 / im.width)), Image.LANCZOS)
        if re['su']:
            P.cancella(im, (0.07, 0.49, 0.93, 0.605))
            P.scrivi(im, (0.09, 0.497, 0.91, 0.588), re['su'], 24, interl=1.05)
        P.cancella(im, (0.12, 0.728, 0.88, 0.782))
        P.scrivi(im, (0.12, 0.73, 0.88, 0.78), re['n'], 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        bx = (0.05, 0.79, 0.86 if re['perdite'] else 0.95, 0.96)
        P.cancella(im, bx)
        P.scrivi(im, (bx[0] + 0.02, bx[1], bx[2] - 0.01, bx[3]), re['testo'] or '-', 25)
        P.salva(im, 'carte/' + re['id'])
    import glob as _g
    m = _g.glob('/home/claude/tts/Mods/Models/*A5B5B299C977D06A9CD8A3DB0C7BB.obj')
    if m:
        open(R + '/assets/modelli/portale.obj', 'w').write(open(m[0], encoding='latin-1').read())


if __name__ == '__main__':
    tutti = {'eventi': eventi, 'evoluzioni': evoluzioni, 'imprese': imprese, 'combattimento': combattimento, 'mostri': mostri,
             'artefatti': artefatti, 'eroi': eroi, 'templi': templi, 'dei': dei, 'mappe': mappe, 'colori': colori, 'moduli': moduli, 'crono': crono, 'attivi': attivi}
    for p in (PASSI or list(tutti)):
        print('...', p)
        tutti[p]()
    print('fatto')
