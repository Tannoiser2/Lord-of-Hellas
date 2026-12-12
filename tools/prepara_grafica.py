#!/usr/bin/env python3
"""Ricava la grafica del gioco dal modulo TTS di Lords of Hellas e ricompone le carte in italiano.

Uso: python3 tools/prepara_grafica.py <cartella del modulo TTS estratto (quella con Mods/)>
Il modulo (.ttsmod) è uno zip: estrarlo prima (unzip) in una cartella qualsiasi.

Le carte: la grafica originale resta, i testi inglesi vengono cancellati (inpainting dei pixel chiari del testo)
e riscritti in italiano con il font Kanit (simile a quello delle carte), grassetto dove il testo ha **...**.
"""
import glob, json, os, re, subprocess, sys
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carte as C  # noqa: E402

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
FONT = R + '/assets/font/'
OUT = R + '/assets/img/'
TTS = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/tts'
IMG = TTS + '/Mods/Images/'
MOD = TTS + '/Mods/Models/'

FOGLI = {
    'cc24': ('E32B3BFE7E8AA9AF', 4, 6), 'cc6': ('D2F3F5B9D816D234', 4, 2),
    'ma171': ('AF8D2121D949B1A2', 4, 2), 'ma43': ('DB1775665B28DB94', 4, 2), 'ma172': ('656401F7D10C07CD', 4, 2),
    'ev198': ('80370D79CD420A76', 4, 2), 'evatlante': ('475739072F9D2C1B', 1, 1), 'ev199': ('278AD08082836088', 4, 2),
    'ev200': ('641C1F86909221C0', 4, 2), 'art29': ('8B80139E88A8A083', 4, 4), 'art174': ('41D10219CAC932D3', 4, 4),
    'tuono': ('3D2F3F27A8065372', 1, 1), 'bz55': ('4AD520491B1B580D', 2, 4), 'bz56': ('222988831762EE75', 2, 4),
    'ba49': ('EC6F23C54C7B69BD', 2, 4), 'bah50': ('AB7084758892A411', 2, 4), 'bh51': ('83C5B492BCC67000', 2, 4),
    'tempio': ('80E43F937BD5D12D', 2, 4),
}
_cache = {}


def trova(suf):
    l = glob.glob(IMG + '*' + suf + '.*')
    if not l:
        raise SystemExit('immagine non trovata: ' + suf)
    return l[0]


def carta(foglio, i):
    suf, nx, ny = FOGLI[foglio]
    if suf not in _cache:
        _cache[suf] = Image.open(trova(suf)).convert('RGB')
    im = _cache[suf]
    w, h = im.width // nx, im.height // ny
    x, y = (i % nx) * w, (i // nx) * h
    return im.crop((x, y, x + w, y + h))


# ------------------------------------------------------------------ testo
def fnt(nome, sz):
    return ImageFont.truetype(FONT + nome, sz)


def parole(testo):
    """'Usa **due** carte.' -> parole, ognuna lista di segmenti (testo, grassetto): la punteggiatura resta attaccata."""
    out, cur = [], []
    for k, parte in enumerate(re.split(r'\*\*', testo)):
        for p in re.findall(r'\S+|\s+', parte):
            if p.isspace():
                if cur:
                    out.append(cur)
                cur = []
            else:
                cur.append((p, k % 2 == 1))
    if cur:
        out.append(cur)
    return out


def _lw(par, f, fb):
    return sum((fb if b else f).getlength(t) for t, b in par)


def righe(testo, w, f, fb):
    ll, cur, lw = [], [], 0
    sp = f.getlength(' ')
    for par in parole(testo):
        pw = _lw(par, f, fb)
        extra = pw + (sp if cur else 0)
        if cur and lw + extra > w:
            ll.append(cur)
            cur, lw = [par], pw
        else:
            cur.append(par)
            lw += extra
    if cur:
        ll.append(cur)
    return ll


def scrivi(im, box, testo, sz, reg='Kanit-Regular.ttf', bold='Kanit-SemiBold.ttf', col=(244, 240, 232), allinea='c',
           interl=1.12, ombra=True, minimo=9, maiuscolo=False):
    if not testo:
        return
    if maiuscolo:
        testo = testo.upper()
    W, H = im.size
    x0, y0, x1, y1 = box[0] * W, box[1] * H, box[2] * W, box[3] * H
    bw, bh = x1 - x0, y1 - y0
    while True:
        f, fb = fnt(reg, sz), fnt(bold, sz)
        ll = righe(testo, bw, f, fb)
        lh = sz * interl
        if (len(ll) * lh <= bh and all(sum(_lw(p, f, fb) for p in l) + f.getlength(' ') * (len(l) - 1) <= bw for l in ll)) or sz <= minimo:
            break
        sz -= 1
    d = ImageDraw.Draw(im)
    tot = len(ll) * lh
    y = y0 + (bh - tot) / 2
    sp = f.getlength(' ')
    for l in ll:
        lw = sum(_lw(p, f, fb) for p in l) + sp * (len(l) - 1)
        x = x0 + (bw - lw) / 2 if allinea == 'c' else x0
        for par in l:
            for p, b in par:
                ff = fb if b else f
                if ombra:
                    d.text((x + max(1, sz // 14), y + max(1, sz // 14)), p, font=ff, fill=(0, 0, 0))
                d.text((x, y), p, font=ff, fill=col)
                x += ff.getlength(p)
            x += sp
        y += lh


def cancella(im, box, soglia_v=150, soglia_s=95, allarga=2, raggio=5):
    """Toglie il testo chiaro nella zona: maschera dei pixel chiari poco saturi + inpainting."""
    a = np.array(im)
    W, H = im.size
    x0, y0, x1, y1 = int(box[0] * W), int(box[1] * H), int(box[2] * W), int(box[3] * H)
    zona = a[y0:y1, x0:x1]
    hsv = cv2.cvtColor(zona, cv2.COLOR_RGB2HSV)
    m = ((hsv[:, :, 2] > soglia_v) & (hsv[:, :, 1] < soglia_s)).astype(np.uint8) * 255
    if allarga:
        m = cv2.dilate(m, np.ones((allarga * 2 + 1, allarga * 2 + 1), np.uint8))
    full = np.zeros((H, W), np.uint8)
    full[y0:y1, x0:x1] = m
    bgr = cv2.cvtColor(a, cv2.COLOR_RGB2BGR)
    out = cv2.inpaint(bgr, full, raggio, cv2.INPAINT_TELEA)
    im.paste(Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB)))


def parole_ocr(im, box):
    """Parole trovate da tesseract nella zona: [(testo, x0, y0, x1, y1)] in pixel dell'immagine."""
    W, H = im.size
    x0, y0, x1, y1 = int(box[0] * W), int(box[1] * H), int(box[2] * W), int(box[3] * H)
    z = im.crop((x0, y0, x1, y1)).resize(((x1 - x0) * 3, (y1 - y0) * 3))
    g = cv2.cvtColor(np.array(z), cv2.COLOR_RGB2GRAY)
    _, g = cv2.threshold(g, 140, 255, cv2.THRESH_BINARY_INV)
    p = '/tmp/_ocr.png'
    cv2.imwrite(p, g)
    r = subprocess.run(['tesseract', p, '-', '--psm', '11', 'tsv'], capture_output=True, text=True).stdout
    out = []
    for riga in r.splitlines()[1:]:
        c = riga.split('\t')
        if len(c) < 12 or not c[11].strip():
            continue
        l, t, w, h = map(int, c[6:10])
        out.append((c[11].strip(), x0 + l / 3, y0 + t / 3, x0 + (l + w) / 3, y0 + (t + h) / 3))
    return out


def salva(im, nome, q=86):
    p = OUT + nome + '.webp'
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, 'WEBP', quality=q, method=4)


# ------------------------------------------------------------------ carte
def carte_combattimento():
    for c in C.COMBATTIMENTO:
        im = carta(*c['img'])
        teschi = c['perdite'] > 0
        if c['su']:
            cancella(im, (0.07, 0.49, 0.93, 0.605))
            scrivi(im, (0.09, 0.497, 0.91, 0.588), c['su'], 25, interl=1.05)
        cancella(im, (0.12, 0.728, 0.88, 0.782))
        scrivi(im, (0.12, 0.73, 0.88, 0.78), c['nome'], 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        bx = (0.05, 0.79, 0.86 if teschi else 0.95, 0.96)
        cancella(im, bx)
        scrivi(im, (bx[0] + 0.02, bx[1], bx[2] - 0.01, bx[3]), c['testo'], 26)
        salva(im, 'carte/' + c['id'])


def carte_attacco():
    for c in C.ATTACCHI:
        im = carta(*c['img'])
        cancella(im, (0.08, 0.485, 0.92, 0.59))
        scrivi(im, (0.08, 0.49, 0.92, 0.585), c['nome'], 50, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        if c['forza'] is None:
            cancella(im, (0.09, 0.6, 0.91, 0.705))
            scrivi(im, (0.1, 0.605, 0.9, 0.70), c['forza_testo'], 26)
        cancella(im, (0.25, 0.72, 0.75, 0.782))
        scrivi(im, (0.25, 0.722, 0.75, 0.78), 'Effetto:', 26)
        cancella(im, (0.05, 0.79, 0.95, 0.96))
        scrivi(im, (0.06, 0.80, 0.94, 0.95), c['testo'], 28)
        salva(im, 'carte/' + c['id'])


SOST = {'discard': 'Scarta', 'sacrifice': 'Sacrifica'}


def carte_eventi():
    for q in C.IMPRESE:
        im = carta(*q['img'])
        _testa_evento(im, C.REGIONI[q['regione']]['n'], q['n'])
        # le parole Discard / Sacrifice nei gradini
        for (t, a, b, c, d) in parole_ocr(im, (0.02, 0.3, 0.29, 0.76)):
            k = re.sub('[^a-z]', '', t.lower())
            if k in SOST:
                W, H = im.size
                bx = (a / W - 0.005, b / H - 0.006, c / W + 0.005, d / H + 0.006)
                cancella(im, bx, soglia_v=130, allarga=2)
                hpx = (d - b)
                scrivi(im, (bx[0] - 0.02, bx[1] - 0.005, bx[2] + 0.05, bx[3] + 0.005), SOST[k], int(hpx * 1.3), reg='Kanit-SemiBold.ttf', ombra=False)
        cancella(im, (0.25, 0.748, 0.75, 0.80))
        scrivi(im, (0.25, 0.75, 0.75, 0.80), 'Premio', 26, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        cancella(im, (0.07, 0.815, 0.93, 0.955))
        scrivi(im, (0.09, 0.82, 0.91, 0.95), q['premio'], 26)
        salva(im, 'carte/' + q['id'])
    for e in C.EVENTI_MOSTRO:
        im = carta(*e['img'])
        _testa_evento(im, C.REGIONI[e['regione']]['n'], C.MOSTRI[e['mostro']]['n'])
        cancella(im, (0.25, 0.748, 0.75, 0.80))
        scrivi(im, (0.25, 0.75, 0.75, 0.80), 'Evoluzione:', 26)
        if e['testo']:
            cancella(im, (0.07, 0.815, 0.93, 0.955))
            scrivi(im, (0.09, 0.82, 0.91, 0.95), e['testo'], 26)
        salva(im, 'carte/' + e['id'])


def _testa_evento(im, regione, nome):
    cancella(im, (0.14, 0.06, 0.665, 0.31), soglia_v=150, allarga=3)
    scrivi(im, (0.155, 0.13, 0.66, 0.178), regione.upper(), 30, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf', allinea='l', ombra=False)
    scrivi(im, (0.155, 0.178, 0.66, 0.305), nome.upper(), 48, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf', allinea='l', interl=0.95, ombra=False)


def carte_artefatti():
    for k, a in C.ARTEFATTI.items():
        im = carta(*a['img'])
        if a['img'][0] == 'tuono':
            cancella(im, (0.08, 0.04, 0.92, 0.135))
            scrivi(im, (0.08, 0.045, 0.92, 0.13), a['n'].upper(), 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
            cancella(im, (0.1, 0.545, 0.9, 0.9))
            scrivi(im, (0.1, 0.55, 0.9, 0.9), a['testo'], 27)
        else:
            cancella(im, (0.1, 0.04, 0.9, 0.15))
            scrivi(im, (0.1, 0.045, 0.9, 0.145), a['n'], 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf', col=(225, 222, 214))
            cancella(im, (0.11, 0.5, 0.89, 0.9))
            scrivi(im, (0.12, 0.51, 0.88, 0.89), a['testo'], 22)
            im = im.resize((im.width * 3 // 2, im.height * 3 // 2), Image.LANCZOS)
        salva(im, 'carte/' + k)


def carte_benedizioni():
    for k, b in C.BENEDIZIONI.items():
        im = carta(*b['img'])
        cancella(im, (0.06, 0.1, 0.94, 0.26))
        scrivi(im, (0.08, 0.11, 0.92, 0.25), b['n'].upper(), 40, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        cancella(im, (0.09, 0.33, 0.93, 0.85), allarga=2)
        scrivi(im, (0.1, 0.36, 0.92, 0.82), b['testo'], 34)
        salva(im, 'carte/' + k)


def carte_tempio():
    for t in C.TEMPLI:
        im = carta(*t['img'])
        celle = {1: 0.12, 2: 0.355, 3: 0.58, 4: 0.82, 5: 0.18, 6: 0.41, 7: 0.64, 8: 0.87}
        for n, cx in celle.items():
            y0, y1 = (0.228, 0.295) if n <= 4 else (0.537, 0.595)
            if n in t['scelte']:
                cancella(im, (cx - 0.085, y0, cx + 0.085, y1), soglia_v=140)
                scrivi(im, (cx - 0.085, y0 + 0.005, cx + 0.085, y1 - 0.005), 'SCELTA', 26, ombra=False)
        cancella(im, (0.04, 0.66, 0.26, 0.93))
        scrivi(im, (0.05, 0.68, 0.25, 0.91), 'Oracolo di Delfi', 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        cancella(im, (0.4, 0.66, 0.94, 0.92))
        scrivi(im, (0.42, 0.67, 0.92, 0.91), t['testo'], 30)
        salva(im, 'carte/tempio_' + t['id'])


def plance_mostri(nomi):
    for k, m in C.MOSTRI.items():
        im = Image.open(nomi[{'ciclope': 'Cyclops', 'idra': 'Hydra', 'medusa': 'Medusa', 'sfinge': 'Sphinx', 'cerbero': 'Cerberus',
                              'chimera': 'Chimera', 'minotauro': 'Minotaur'}[k] + ' Tray']).convert('RGB')
        cancella(im, (0.055, 0.08, 0.31, 0.185))
        scrivi(im, (0.06, 0.085, 0.305, 0.18), m['n'].upper(), 60, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        for (y0, y1, t) in [(0.305, 0.375, 'ATTACCO SPECIALE'), (0.545, 0.615, 'ATTACCO ALLA REGIONE'), (0.805, 0.87, 'PREMIO')]:
            cancella(im, (0.06, y0, 0.305, y1))
            scrivi(im, (0.065, y0 + 0.005, 0.30, y1 - 0.005), t, 30, reg='Kanit-SemiBold.ttf', bold='Kanit-SemiBold.ttf')
        cancella(im, (0.055, 0.38, 0.31, 0.535))
        scrivi(im, (0.065, 0.385, 0.30, 0.53), m['speciale'], 30)
        cancella(im, (0.055, 0.62, 0.31, 0.80))
        if m['passiva']:
            scrivi(im, (0.065, 0.625, 0.30, 0.69), m['regione'], 24)
            scrivi(im, (0.065, 0.70, 0.30, 0.795), 'Passiva: ' + m['passiva'], 20)
        else:
            scrivi(im, (0.065, 0.625, 0.30, 0.795), m['regione'], 30)
        cancella(im, (0.055, 0.87, 0.31, 0.945))
        scrivi(im, (0.065, 0.875, 0.30, 0.94), C.ARTEFATTI[m['premio']]['n'], 30)
        salva(im, 'mostri/plancia_' + k)


def plance_eroi(nomi):
    for k, e in C.EROI.items():
        en = {'elena': 'Helen', 'achille': 'Achilles', 'perseo': 'Perseus', 'eracle': 'Heracles'}[k]
        sorg = Image.open(nomi[en + ' Board']).convert('RGBA').rotate(180)
        alfa = sorg.split()[3]
        im = sorg.convert('RGB')
        for (bx, t, sz) in [((0.45, 0.115, 0.715, 0.195), 'ABILITÀ SPECIALE', 34), ((0.465, 0.465, 0.715, 0.55), 'BONUS INIZIALE', 34)]:
            cancella(im, bx, soglia_v=135, soglia_s=120)
            scrivi(im, bx, t, sz, reg='Kanit-Bold.ttf', bold='Kanit-Bold.ttf', col=(215, 212, 205))
        cancella(im, (0.45, 0.19, 0.715, 0.42), soglia_v=150)
        scrivi(im, (0.455, 0.195, 0.71, 0.415), e['abilita'], 26)
        cancella(im, (0.465, 0.55, 0.715, 0.73), soglia_v=150)
        scrivi(im, (0.47, 0.56, 0.71, 0.72), e['bonus'], 26)
        cancella(im, (0.04, 0.76, 0.27, 0.97), soglia_v=150)
        scrivi(im, (0.06, 0.78, 0.30, 0.96), e['n'].upper(), 90, reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf', allinea='l')
        cancella(im, (0.008, 0.56, 0.048, 0.95), soglia_v=150)
        # scritta verticale «EROE»
        t = Image.new('RGBA', (300, 70), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((0, 0), 'EROE', font=fnt('BebasNeue-Regular.ttf', 52), fill=(235, 235, 235))
        t = t.crop(t.getbbox()).rotate(90, expand=True)
        im.paste(t, (int(0.014 * im.width), int(0.93 * im.height) - t.height), t)
        im.putalpha(alfa)
        salva(im, 'eroi/plancia_' + k)


# ------------------------------------------------------------------ figure, segnalini, mappa
def figure(nomi):
    mappa = {'eroi/elena': 'Helen', 'eroi/achille': 'Achilles', 'eroi/perseo': 'Perseus', 'eroi/eracle': 'Heracles',
             'mostri/ciclope': 'Cyclops', 'mostri/idra': 'Hydra', 'mostri/medusa': 'Medusa', 'mostri/sfinge': 'Sphinx',
             'mostri/cerbero': 'Cerberus', 'mostri/chimera': 'Chimera', 'mostri/minotauro': 'Minotaur',
             'monumenti/zeus': 'Monument of Zeus', 'monumenti/atena': 'Monument of Athena', 'monumenti/ermes': 'Monument of Hermes'}
    for col, en in [('rosso', 'Red'), ('verde', 'Green'), ('blu', 'Blue'), ('giallo', 'Yellow')]:
        mappa['pedine/oplita_' + col] = en + ' Hoplite'
        mappa['pedine/sacerdote_' + col] = en + ' Priest'
    for k, en in mappa.items():
        im = Image.open(nomi[en]).convert('RGBA')
        bb = im.getbbox()
        if bb:
            im = im.crop(bb)
        if max(im.size) > 900:
            im.thumbnail((900, 900), Image.LANCZOS)
        p = OUT + k + '.webp'
        os.makedirs(os.path.dirname(p), exist_ok=True)
        im.save(p, 'WEBP', quality=88, method=4)


def segnalini():
    glorie = {'bronzo': 'B751531B50CB62B2', 'blu': 'FC8A4AFB01D345D1', 'rossa': '1C36BFF8D4CA5657', 'verde': '046D39DA4F121996', 'gialla': 'FA6C4BB30506BDA2'}
    for t, suf in glorie.items():
        im = Image.open(trova(suf)).convert('RGBA')
        im.thumbnail((256, 256), Image.LANCZOS)
        im.save(OUT + 'segnalini/gloria_' + t + '.webp', 'WEBP', quality=88)
    for nome, suf in [('azione_usata', '6113759B533B3AFF'), ('attributo', 'E5D282680D940E5B')]:
        im = Image.open(trova(suf)).convert('RGBA')
        im.thumbnail((256, 256), Image.LANCZOS)
        im.save(OUT + 'segnalini/' + nome + '.webp', 'WEBP', quality=88)
    # facce del dado dei mostri: 2 x 3 (muovi, muovi, azione / niente, azione, muovi o azione)
    d = Image.open(glob.glob(IMG + '*Osbf9kB*')[0]).convert('RGB')
    w, h = d.width // 3, d.height // 3
    facce = ['muovi', 'muovi', 'azione', 'niente', 'azione', 'scelta']
    for i, f in enumerate(facce):
        x, y = (i % 3) * w, (1 + i // 3) * h
        c = d.crop((x + 10, y + 10, x + w - 10, y + h - 10)).resize((128, 128), Image.LANCZOS)
        c.save(OUT + 'segnalini/dado_' + f + ('2' if facce[:i].count(f) else '') + '.webp', 'WEBP', quality=90)


def mappa():
    m = Image.open(trova('798687B50F1075A43E5A85E6DD669C5292FCE72A')).convert('RGB')
    S = m.width
    # le terre delle espansioni (Troia e Atlantide) e gli spazi non usati: scuriti
    ov = Image.new('L', m.size, 0)
    d = ImageDraw.Draw(ov)
    k = S / 1600
    d.polygon([(1120 * k, 0), (S, 0), (S, 1000 * k), (1180 * k, 1000 * k), (1110 * k, 900 * k), (1110 * k, 420 * k), (1070 * k, 300 * k), (1100 * k, 180 * k)], fill=255)
    d.polygon([(1135 * k, 1060 * k), (S, 1060 * k), (S, S), (1135 * k, S)], fill=255)
    d.rectangle((990 * k, 1430 * k, 1075 * k, 1530 * k), fill=255)   # spazio arancione di Creta (espansione)
    d.rectangle((265 * k, 1415 * k, 380 * k, 1585 * k), fill=255)    # spazio del monumento in Messenia (espansione)
    ov = ov.filter(__import__('PIL.ImageFilter', fromlist=['GaussianBlur']).GaussianBlur(9 * k))
    scuro = Image.eval(m, lambda v: int(v * 0.28))
    from PIL import ImageEnhance
    scuro = ImageEnhance.Color(scuro).enhance(0.25)
    m = Image.composite(scuro, m, ov)
    g = m.resize((3200, 3200), Image.LANCZOS)
    g.save(OUT + 'mappa.webp', 'WEBP', quality=84, method=4)
    m.resize((1024, 1024), Image.LANCZOS).save(OUT + 'mappa_piccola.webp', 'WEBP', quality=80)


def modelli():
    os.makedirs(R + '/assets/modelli', exist_ok=True)
    for nome, suf in [('tempio', '169A482E8DCD877004'), ('delfi', '26C26D77C811A16D7A'), ('porto', '2B70608C028B8781F916')]:
        f = glob.glob(MOD + '*' + suf + '.obj')[0]
        open(R + '/assets/modelli/' + nome + '.obj', 'w').write(open(f, encoding='latin-1').read())
    tex = trova('D00F74F60CD34BFC2B')
    im = Image.open(tex).convert('RGB')
    im.thumbnail((1024, 1024))
    im.save(R + '/assets/modelli/pietra.png')


def copertina():
    w = glob.glob(TTS + '/Mods/Workshop/*.png')
    if w:
        im = Image.open(w[0]).convert('RGB')
        os.makedirs(R + '/ludoteca', exist_ok=True)
        im.save(R + '/ludoteca/copertina.webp', 'WEBP', quality=86)


def plance_armate(nomi):
    """Plance degli eserciti (azioni speciali, sacerdoti, attributi) tradotte in italiano."""
    W0, H0 = 1653.0, 686.0

    def bx(x0, y0, x1, y1):
        return (x0 / W0, y0 / H0, x1 / W0, y1 / H0)

    def verticale(im, testo, x, y_basso, alt, col=(236, 236, 236)):
        f = fnt('BebasNeue-Regular.ttf', int(alt))
        t = Image.new('RGBA', (int(f.getlength(testo)) + 8, int(alt * 1.25)), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((2, 0), testo, font=f, fill=col)
        t = t.rotate(90, expand=True)
        im.paste(t, (int(x), int(y_basso - t.height)), t)

    def linea(im, x0, x1, y):
        ImageDraw.Draw(im).line((x0, y, x1, y), fill=(225, 200, 200), width=2)

    tit = dict(reg='BebasNeue-Regular.ttf', bold='BebasNeue-Regular.ttf')
    for col, en in {'rosso': 'Red', 'verde': 'Green', 'blu': 'Blue', 'giallo': 'Yellow'}.items():
        sorg = Image.open(nomi[en + ' Army Board']).convert('RGBA')
        alfa = sorg.split()[3]
        im = sorg.convert('RGB')
        # testi da togliere (solo le zone di testo: le illustrazioni restano)
        for z in [(84, 162, 270, 388), (284, 162, 470, 205), (492, 162, 680, 205), (698, 160, 962, 618),
                  (84, 398, 270, 445), (284, 398, 470, 445), (492, 398, 680, 445),
                  (16, 340, 62, 620), (520, 50, 553, 132), (994, 470, 1034, 660), (1196, 500, 1236, 660), (1396, 550, 1436, 660)]:
            cancella(im, bx(*z), soglia_v=140, soglia_s=110, allarga=2)
        scrivi(im, bx(88, 165, 266, 200), 'PREPARAZIONE', 38, **tit)
        scrivi(im, bx(88, 200, 266, 220), '**SCEGLINE 2 FRA:**', 17)
        scrivi(im, bx(88, 222, 266, 252), 'Guarisci 1 **infortunio**', 19)
        linea(im, 120, 236, 257)
        scrivi(im, bx(88, 261, 266, 309), 'Pesca 1 **carta combattimento**', 19)
        linea(im, 120, 236, 314)
        scrivi(im, bx(88, 318, 266, 384), 'Recluta 1 **oplita** (nella **regione** del tuo **eroe**)', 19)
        scrivi(im, bx(288, 166, 466, 202), 'CACCIA', 40, **tit)
        scrivi(im, bx(496, 166, 676, 202), 'USURPAZIONE', 40, **tit)
        scrivi(im, bx(88, 402, 266, 442), 'COSTRUISCI TEMPIO', 36, **tit)
        scrivi(im, bx(288, 402, 466, 442), 'RECLUTAMENTO', 40, **tit)
        scrivi(im, bx(496, 402, 676, 442), 'MARCIA', 40, **tit)
        scrivi(im, bx(702, 166, 958, 204), 'COSTRUISCI MONUMENTO', 40, **tit)
        scrivi(im, bx(706, 210, 954, 262), 'Tutti i **giocatori** tolgono i sacerdoti da tutti i **monumenti**', 19)
        linea(im, 760, 900, 272)
        scrivi(im, bx(706, 278, 954, 330), 'Aggiungi il livello successivo al **monumento** scelto', 19)
        linea(im, 760, 900, 338)
        scrivi(im, bx(706, 344, 954, 396), 'Prendi un **sacerdote** per ogni **tempio** che controlli', 19)
        scrivi(im, bx(702, 420, 958, 456), 'FINE DEL GIRO', 40, **tit)
        scrivi(im, bx(706, 458, 954, 506), 'Tutti i **giocatori** tolgono i segnalini **azione usata**', 19)
        linea(im, 760, 900, 514)
        scrivi(im, bx(706, 520, 954, 568), 'Tira il **dado dei mostri** per ogni **mostro** sulla **mappa**', 19)
        linea(im, 760, 900, 576)
        scrivi(im, bx(706, 580, 954, 612), 'Pesca una **carta evento**', 19)
        verticale(im, 'AZIONI SPECIALI', 20, 616, 40)
        verticale(im, 'SACERDOTI', 523, 130, 26)
        verticale(im, 'COMANDO', 997, 656, 36)
        verticale(im, 'FORZA', 1199, 656, 36)
        verticale(im, 'VELOCITÀ', 1399, 656, 36)
        im.putalpha(alfa)
        salva(im, 'armate/plancia_' + col)


def icone():
    os.makedirs(OUT + 'icone', exist_ok=True)
    for arma, (f, i) in {'arco': ('cc24', 0), 'torcia': ('cc24', 6), 'mazza': ('cc24', 8), 'ascia': ('cc24', 12), 'lancia': ('cc24', 15), 'spada': ('cc24', 20)}.items():
        c = carta(f, i)
        w, h = c.size
        ic = c.crop((int(0.045 * w), int(0.04 * h), int(0.215 * w), int(0.155 * h))).resize((96, 96), Image.LANCZOS)
        ic.save(OUT + 'icone/' + arma + '.webp', 'WEBP', quality=90)


if __name__ == '__main__':
    os.makedirs(OUT + 'segnalini', exist_ok=True)
    nomi = {}
    d = json.load(open(glob.glob(TTS + '/Mods/Workshop/*.json')[0]))
    imgs = {os.path.basename(f).rsplit('.', 1)[0]: f for f in glob.glob(IMG + '*')}

    def walk(o):
        n = o.get('Nickname', '')
        ci = o.get('CustomImage') or {}
        f = imgs.get(re.sub(r'[^A-Za-z0-9]', '', ci.get('ImageURL', '') or ''))
        if n and f and n not in nomi:
            nomi[n] = f
        for c in o.get('ContainedObjects') or []:
            walk(c)
    for o in d['ObjectStates']:
        walk(o)
    passi = sys.argv[2].split(',') if len(sys.argv) > 2 else ['mappa', 'figure', 'segnalini', 'modelli', 'copertina', 'combattimento',
                                                               'attacchi', 'eventi', 'artefatti', 'benedizioni', 'templi', 'mostri', 'eroi', 'armate', 'icone']
    for p in passi:
        print('...', p)
        {'mappa': mappa, 'figure': lambda: figure(nomi), 'segnalini': segnalini, 'modelli': modelli, 'copertina': copertina,
         'combattimento': carte_combattimento, 'attacchi': carte_attacco, 'eventi': carte_eventi, 'artefatti': carte_artefatti,
         'benedizioni': carte_benedizioni, 'templi': carte_tempio, 'mostri': lambda: plance_mostri(nomi), 'eroi': lambda: plance_eroi(nomi), 'armate': lambda: plance_armate(nomi), 'icone': icone}[p]()
    print('fatto')
