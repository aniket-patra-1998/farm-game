#!/usr/bin/env python3
"""Draws art/textures/frond_leaves.png: a palm's feather frond (the upper half) and a banana's paddle leaf (under it), as the
trees' clumps of leaves are drawn (owner, 26 Dec: the palms "look pretty bad as compared to current trees"). The base is at
the left. Red is how light, alpha the cut-out; the colour comes from the tree (FrondMesh, shaders/frond3d.gdshader). Our own
drawing. Run (pip install cairocffi): python3 tools/make_frond_leaves.py
"""
import math
import random
from pathlib import Path

import cairocffi as cairo
import cv2
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "art" / "textures" / "frond_leaves.png"


def picture(sf,W,H,k):
    a=np.frombuffer(sf.get_data(),np.uint8).reshape(H,W,4).astype(np.float32); al=a[...,3:4]
    rgb=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0).clip(0,255).astype(np.uint8); al8=al[...,0].astype(np.uint8)
    solid=(al8>8).astype(np.uint8)
    for _ in range(16):
        d=cv2.dilate(rgb,np.ones((3,3),np.uint8)); s2=cv2.dilate(solid,np.ones((3,3),np.uint8)); m=(solid==0)&(s2==1); rgb[m]=d[m]; solid=s2
    out=np.dstack([rgb,al8]); return cv2.resize(out,(W//k,H//k),interpolation=cv2.INTER_AREA)
def feather(pairs=17,seed=3):
    W,H=1024,512; rng=random.Random(seed); sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(sf)
    x0,x1=20,W-90
    def g(v): c.set_source_rgb(v,v,v)
    items=[]
    for i in range(pairs):
        s=(i+.6)/pairs
        L=H*.46*(math.sin(math.pi*(.13+.80*s))**.55)
        for side in(-1,1): items.append((s,side,L*rng.uniform(.94,1.05)))
    items.sort(key=lambda q:q[0])              # the ones nearer the tip lie over
    for s,side,L in items:
        x=x0+(x1-x0)*s; ang=side*math.radians(74-40*s+rng.uniform(-3,3)); w=H*.052*(1.15-.35*s)
        t=rng.choice((.80,.90,1.0))
        c.save(); c.translate(x,H/2); c.rotate(ang)
        for off,ww,v in((3,1.16,t*.62),(0,1.0,None)):
            c.save(); c.translate(0,off*side)
            if v is None:
                gr=cairo.LinearGradient(0,0,L,0); gr.add_color_stop_rgb(0,*(t*.70,)*3); gr.add_color_stop_rgb(.45,*(t*.95,)*3); gr.add_color_stop_rgb(1,*(min(1,t*1.04),)*3); c.set_source(gr)
            else: g(v)
            c.move_to(0,-w*.5); c.curve_to(L*.3,-w*1.15*ww,L*.72,-w*1.0*ww,L,w*.35); c.curve_to(L*.72,w*1.0*ww,L*.3,w*1.15*ww,0,w*.5); c.close_path(); c.fill(); c.restore()
        g(t*.80); c.set_line_width(2.6); c.move_to(L*.06,0); c.line_to(L*.8,w*.08); c.stroke(); c.restore()
    # the end leaflet and the rib
    c.save(); c.translate(x1-20,H/2); g(1); L=100; c.move_to(0,-11); c.curve_to(L*.3,-24,L*.7,-20,L,0); c.curve_to(L*.7,20,L*.3,24,0,11); c.close_path(); c.fill(); c.restore()
    g(1.0); c.move_to(0,H/2-9); c.line_to(x1,H/2-3); c.line_to(x1,H/2+3); c.line_to(0,H/2+9); c.close_path(); c.fill()
    g(.72); c.set_line_width(2.4); c.move_to(0,H/2+8); c.line_to(x1,H/2+3); c.stroke()
    return picture(sf,W,H,2)
def paddle(seed=5):
    W,H=1024,384; rng=random.Random(seed); sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(sf); m=H/2
    n=60; edge=lambda s:H*.47*(math.sin(math.pi*min(1,.05+.95*s))**.5)*(1 if s<.93 else 1)
    pts=[(16+(W-32)*i/n,edge(i/n)) for i in range(n+1)]
    c.move_to(pts[0][0],m-pts[0][1]*.5)
    for x,e in pts: c.line_to(x,m-e)
    for x,e in reversed(pts): c.line_to(x,m+e)
    c.close_path(); c.save(); c.clip()
    for side in(-1,1):
        k=15
        for i in range(-2,k+2):
            s=(i+.5)/k; x=16+(W-32)*s; t=(.84,.96,.90,1.0)[i%4]*(1 if side<0 else .92)
            gr=cairo.LinearGradient(0,m,0,m+side*H*.47); gr.add_color_stop_rgb(0,*(t*.80,)*3); gr.add_color_stop_rgb(.5,*(t,)*3); gr.add_color_stop_rgb(1,*(min(1,t*1.03),)*3); c.set_source(gr)
            wx=(W-32)/k*.54; lean=W*.075
            c.move_to(x-wx,m); c.line_to(x+wx,m); c.line_to(x+wx+lean,m+side*H*.5); c.line_to(x-wx+lean,m+side*H*.5); c.close_path(); c.fill()
            c.set_source_rgb(*(t*.74,)*3); c.set_line_width(3); c.move_to(x+wx,m); c.line_to(x+wx+lean,m+side*H*.5); c.stroke()
    c.restore()
    c.set_operator(cairo.OPERATOR_CLEAR)       # the wind's splits in its edge
    for s,side,d in((.34,-1,.42),(.55,1,.5),(.68,-1,.46),(.80,1,.36)):
        x=16+(W-32)*s; e=edge(s); c.move_to(x+W*.075*(1-d),m+side*e*(1-d)); c.line_to(x+W*.075-12,m+side*(e+30)); c.line_to(x+W*.075+16,m+side*(e+30)); c.close_path(); c.fill()
    c.set_operator(cairo.OPERATOR_OVER); c.set_source_rgb(1,1,1); c.move_to(0,m-11); c.line_to(W-26,m-2); c.line_to(W-26,m+2); c.line_to(0,m+11); c.close_path(); c.fill()
    c.set_source_rgb(.7,.7,.7); c.set_line_width(3); c.move_to(0,m+10); c.line_to(W-26,m+2); c.stroke()
    return picture(sf,W,H,2)

sheet = np.zeros((512, 512, 4), np.uint8)
sheet[:256] = feather()
sheet[256:448] = paddle()
cv2.imwrite(str(OUT), sheet)
