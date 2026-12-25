# 다듬은 모션(v2)을 tools/art/pack_monsters.js 가 읽는 형식으로 내보낸다. 한 장은 모두 같은 시간이라, 오래 머물 장은 되풀이해 적는다.
import sys,json,os,numpy as np; from PIL import Image
O=sys.argv[1]; W=272; os.makedirs(O+'/app',exist_ok=True); K={}
def put(kind,src,idx,length,wind=0,hit=0):
    a=np.array(Image.open(f'{O}/{src}.png')); f=[a[:,i*W:i*W+W] for i in idx]; Image.fromarray(np.concatenate(f,1)).save(f'{O}/app/dawn_guardian_{kind}.png',optimize=True)
    K[kind]=dict(w=W,h=216,ox=124,oy=200,cols=len(f),n=len(f),len=length,t=[wind,hit])
for p in (1,2,3):
    put(f'{p}_idle',f'body{p}',[0,1,2,3],2); put(f'{p}_hit',f'body{p}',[4,4,5,0],.6); put(f'{p}_walk',f'v2/walk{p}',range(10),1.3 if p==3 else 1.1)
    put(f'{p}_attack',f'v2/attack{p}',[*range(12),11],1.3,.46,.6)
put('1_summon','v2/summon',[0,1,2,3,4,5,4,5,4,5, 6,7,8,9,10,11],1.6,.95,1)                                  # 예고 1초, 지팡이가 바닥을 찍을 때 졸개가 나온다
put('2_seal','v2/seal2',[0,1,1,2,3,4,5,6,7,8,3,4,5,6, 9,9,10,10,10,11,11,11],2.2,1.35,1.4)                  # 예고 1.4초, 열쇠를 내지를 때 봉인
put('3_seal','v2/seal3',[0,1,1,2,3,4,5,6,7,8,2,3,4,5, 6,7,8,8,9,9,10,10],2.2,1.35,1.4)
put('3_close','v2/close',[0,1,2,3,4,3,4,3,4,5,6,6,7,7, 8,9,10,9,11,11,12,13,14,15],2.4,1.35,1.4)            # 문이 다 닫힌 순간 피해
put('1_phase2','v2/turn12',[0,1,2,3,4,5,6,7,8,9,10,11,11,12,13,14,15,16],2.2)
put('2_phase3','v2/turn23',range(19),2.8)
put('3_down','v2/down',[0,1,2,3,5,6,7,8,9,10,10,10,*range(12,20)],2.4)
json.dump(dict(id='dawn_guardian',dots=1,kinds=K),open(O+'/app/dawn_guardian.json','w'),indent=1); print({k:v['n'] for k,v in K.items()},sum(v['n'] for v in K.values()))
