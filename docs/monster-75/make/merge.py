# -*- coding: utf-8 -*-
# sheet_*.json 을 시안 페이지용 all.json 하나로
import json,os,re,sys; sys.path.insert(0,os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); from data import R
D=sys.argv[1]; F={}
sys.argv=['',D,'']; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from fx import attack
import numpy as np; from PIL import Image
def reach(k,v):                                  # 때리는 순간 몸이나 무기가 앞으로 닿는 끝
    n=v['clips']['p2_attack' if k[0]=='z' else 'attack']['at']+4; a=np.array(Image.open(f'{D}/{k}.png').convert('RGBA'))[...,3]; c=a[n//8*v['hh']:n//8*v['hh']+v['hh'],n%8*v['w']:n%8*v['w']+v['w']]>0; return int(np.nonzero(c.sum(0)>2)[0].max())-v['foot'][0]
for g in 'abcz': F.update(json.load(open(f'{D}/sheet_{g}.json')))
for k,v in F.items():
    v['low']=v.pop('diff')<=.33 and k!='c10'; v.pop('edge'); v['atk']=attack(k); v['reach']=reach(k,v)
    v.pop('fx',None)
    if not v['skills']: v.pop('skills')
old=json.load(open(f'{D}/all.json')) if os.path.exists(f'{D}/all.json') else {}
json.dump(dict(old,figs=F),open(f'{D}/all.json','w'),ensure_ascii=False,separators=(',',':')); print(len(F),sum(v['frames'] for v in F.values()),list(old.get('rooms',[])[0]) if old.get('rooms') else None)
