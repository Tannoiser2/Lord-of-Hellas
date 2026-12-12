#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font (niente quadratini).

Uso: python3 tools/controlla_glifi.py
Legge le stringhe di scripts/*.gd, i testi italiani di assets/dati/carte.json e la pagina web e le confronta
con i font usati per i testi (Kanit, Cinzel Decorative). Esce con errore se manca qualcosa.
"""
import glob, json, os, re, sys
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testi = []
for f in glob.glob(R + '/scripts/*.gd'):
    src = open(f, encoding='utf-8').read()
    src = '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
    testi += re.findall(r'"((?:[^"\\]|\\.)*)"', src)
    testi += re.findall(r'"""(.*?)"""', src, re.S)

def raccogli(x):
    if isinstance(x, str):
        testi.append(x)
    elif isinstance(x, dict):
        for v in x.values():
            raccogli(v)
    elif isinstance(x, list):
        for v in x:
            raccogli(v)
raccogli(json.load(open(R + '/assets/dati/carte.json', encoding='utf-8')))
src = open(R + '/web/shell.html', encoding='utf-8').read()
src = re.sub(r'(?<!:)//[^\n]*', '', src)
testi += re.findall(r'>([^<>{}]+)<', src)
caratteri = set(''.join(testi)) - set('\n\t\r^\\')
errori = 0
for font in sorted(glob.glob(R + '/assets/font/Kanit-*.ttf') + glob.glob(R + '/assets/font/Cinzel*.ttf')):
    cmap = TTFont(font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    nome = os.path.basename(font)
    if manca:
        print(f'{nome}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(c):04X}' for c in manca))
        errori += 1
    else:
        print(f'{nome}: tutti i {len(caratteri)} caratteri presenti')
sys.exit(1 if errori else 0)
