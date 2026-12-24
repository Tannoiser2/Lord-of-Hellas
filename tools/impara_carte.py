"""Valore di benedizioni, artefatti e Muse dalle partite di tests/dati_carte.gd: python3 tools/impara_carte.py file.json... -> assets/dati/ia_carte.json"""
import json,sys
tot={}
for f in sys.argv[1:]:
    d=json.load(open(f)); p=sum(w for n,w in d['c'].values())/max(1,sum(n for n,w in d['c'].values()))
    for k,(n,w) in d['c'].items():
        t=tot.setdefault(k,[0,0.]); t[0]+=n; t[1]+=w-n*p
v={k:round(d/(n+40),3) for k,(n,d) in tot.items()}   # avvicinato a zero se visto poche volte
json.dump(v,open('assets/dati/ia_carte.json','w'),indent=0,sort_keys=True)
for k,x in sorted(v.items(),key=lambda a:-a[1]): print(k,x,tot[k][0],end=' | ')
