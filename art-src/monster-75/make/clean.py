# -*- coding: utf-8 -*-
# 받은 그림 오른쪽 아래에 옅게 겹친 별 무늬를 걷어낸다. 검은 바탕 시트(map4)에 남은 농도를 재서 거꾸로 뺀다.
import numpy as np; from PIL import Image
def opened(F,name):
    a=np.array(Image.open(F[name]).convert('RGB')); y,x=slice(610,692),slice(1198,1280)
    al=np.array(Image.open(F['map4']).convert('RGB'))[y,x].astype(float).max(2)/255; al[al<.03]=0
    p=a[y,x].astype(float); q=(p-255*al[...,None])/(1-al[...,None]); a[y,x]=np.clip(np.rint(np.where(al[...,None]>0,q,p)),0,255); return a
