#!/usr/bin/env python3
"""Impara i pesi dell'IA dalle posizioni raccolte con tests/dati_ia.gd (logit condizionale: chi vince fra i giocatori al tavolo).
Uso: python3 tools/impara_ia.py gruppo=file1,file2 [gruppo=...]"""
import json, sys, os
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'dati', 'ia_pesi.json')
pesi = json.load(open(OUT)) if os.path.exists(OUT) else {}
for arg in sys.argv[1:]:
    gr, fs = arg.split('=')
    X, Y, P = [], [], []
    k = 0
    for f in fs.split(','):
        for riga in open(f):
            d = json.loads(riga); k += 1
            n = len(d['t'][0])
            for t in d['t']:
                a = np.array(t, np.float32)
                X.append(np.vstack([a, np.zeros((6 - n, a.shape[1]), np.float32)])); P.append(n); Y.append(d['v']); 
    part = X and np.array(X); y = np.array(Y); n = np.array(P)
    masc = np.arange(6)[None, :] < n[:, None]
    taglio = int(len(y) * .85)
    w = np.zeros(part.shape[2]); v = np.zeros_like(w); mm = np.zeros_like(w)
    def perdita(w, s):
        z = part[s] @ w; z = np.where(masc[s], z, -1e9); z -= z.max(1, keepdims=True); p = np.exp(z); p /= p.sum(1, keepdims=True)
        return p
    tr = slice(0, taglio); te = slice(taglio, None)
    for it in range(1, 1501):
        p = perdita(w, tr); e = p.copy(); e[np.arange(taglio), y[tr]] -= 1
        gr_ = np.einsum('ij,ijk->k', e, part[tr]) / taglio + 2e-3 * w
        mm = .9 * mm + .1 * gr_; v = .999 * v + .001 * gr_ ** 2
        w -= .03 * (mm / (1 - .9 ** it)) / (np.sqrt(v / (1 - .999 ** it)) + 1e-8)
    p = perdita(w, te); yt = y[te]
    print(gr, 'partite', k, 'posizioni', len(y), 'logloss', round(float(-np.log(p[np.arange(len(yt)), yt] + 1e-9).mean()), 3),
          'caso', round(float(np.log(n[te]).mean()), 3), 'giusti', round(float((p.argmax(1) == yt).mean()), 3))
    print(' ', [round(float(x), 2) for x in w])
    pesi[gr] = [round(float(x), 4) for x in w]
json.dump(pesi, open(OUT, 'w'))
