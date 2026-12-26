#!/usr/bin/env python3
"""Draws art/textures/fruit_clump.png: a tree's fruit as its leaves are drawn (owner, 26 Dec: "treating fruits different
than trees" was wrong, "weird with their shiny" look): flat matte tones, cut out, with leaves lapping over. Nine kinds, three
by three (FruitClumps.Kind). Red is how light, green is fruit (1) or leaf (0), alpha the cut-out; the colours come from the
tree (shaders/fruit3d.gdshader). Our own drawing. Run (pip install cairocffi): python3 tools/make_fruit_clump.py
"""
import math
from pathlib import Path

import cairocffi as cairo
import cv2
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "art" / "textures" / "fruit_clump.png"
S=512
def leaf(c,x,y,ang,L,W,t):
    c.save(); c.translate(x,y); c.rotate(ang)
    def path(k=1.0):
        c.move_to(0,0); c.curve_to(L*.25,-W*k,L*.65,-W*.95*k,L,0); c.curve_to(L*.65,W*.95*k,L*.25,W*k,0,0); c.close_path()
    c.set_source_rgb(t*.55,0,0); c.save(); c.translate(2,7); path(1.08); c.fill(); c.restore()
    c.set_source_rgb(t,0,0); path(); c.fill()
    c.set_source_rgb(t*.82,0,0); c.set_line_width(5); c.move_to(L*.05,0); c.line_to(L*.85,0); c.stroke(); c.restore()
def body(c,x,y,r,sy=1.0,tilt=0.0):
    def disc(dx,dy,k,v):
        c.save(); c.translate(x,y); c.rotate(tilt); c.scale(1,sy); c.arc(0,0,r,0,7); c.clip(); c.new_path(); c.arc(dx*r,dy*r,r*k,0,7); c.set_source_rgb(v,1,0); c.fill(); c.restore()
    c.save(); c.translate(x,y); c.rotate(tilt); c.scale(1,sy); c.arc(0,0,r,0,7); c.set_source_rgb(.66,1,0); c.fill(); c.restore()
    disc(-.10,-.12,.93,.86)      # its own colour
    disc(-.24,-.30,.60,.94)
def cell(kind):
    sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(sf); m=S/2
    if kind==0:
        leaf(c,m+10,m-110,math.radians(200),190,52,.74); leaf(c,m+10,m-110,math.radians(-35),190,50,.80)
        body(c,m,m+36,150); leaf(c,m-6,m-128,math.radians(28),185,54,1.0); leaf(c,m+4,m-124,math.radians(150),150,46,.90)
    if kind==1:
        leaf(c,m,m-120,math.radians(195),210,52,.74); leaf(c,m,m-120,math.radians(-20),215,52,.80)
        body(c,m+92,m-6,112); body(c,m-72,m+66,122); leaf(c,m+4,m-140,math.radians(70),175,52,1.0); leaf(c,m-4,m-136,math.radians(160),180,50,.90)
    if kind==2:
        leaf(c,m+10,m-130,math.radians(200),190,50,.74); leaf(c,m+10,m-130,math.radians(-30),190,50,.80)
        body(c,m,m+34,122,1.32,math.radians(12)); leaf(c,m-8,m-150,math.radians(32),180,52,1.0); leaf(c,m+4,m-146,math.radians(150),150,46,.90)
    if kind==3:
        leaf(c,m,m-100,math.radians(185),215,54,.74); leaf(c,m,m-100,math.radians(-8),215,54,.80)
        body(c,m-98,m+10,82); body(c,m+92,m+4,82); body(c,m+2,m+98,88); leaf(c,m,m-130,math.radians(95),170,50,1.0); leaf(c,m,m-126,math.radians(20),190,48,.92)
    def stalk(pts,w,t=.80):
        c.set_source_rgb(t,0,0); c.set_line_width(w); c.set_line_cap(cairo.LINE_CAP_ROUND); c.move_to(*pts[0]); c.curve_to(*pts[1],*pts[2],*pts[3]); c.stroke()
    def pod(x,y,ang,L,W,bend,sun=.94):           # a curved fruit: its shade, its own colour, its sunny side
        c.save(); c.translate(x,y); c.rotate(ang)
        for off,w,v in((0,W,.66),(-W*.16,W*.80,.86),(-W*.42,W*.30,sun)):
            c.move_to(0,off); c.curve_to(L*.3,off+bend*.9-w*.5,L*.7,off+bend-w*.5,L*(1-.02*(W-w)/W),off*.2)
            c.curve_to(L*.75,off+bend+w*.62,L*.3,off+bend*.9+w*.62,0,off); c.close_path(); c.set_source_rgb(v,1,0); c.fill()
        c.restore()
    if kind==4:                                   # coconuts
        stalk([(m,20),(m-10,70),(m-6,110),(m,170)],16)
        for x,y,r in((m-104,m-60,86),(m+100,m-66,86),(m,m-84,84),(m-62,m+64,92),(m+68,m+60,90)): body(c,x,y,r)
    if kind==5:                                   # dates, in hanging strings
        for sx,ex in((-1,-120),(1,122),(0,2)):
            stalk([(m,14),(m+ex*.3,60),(m+ex*.9,110),(m+ex,m+110)],10,.98)
            for q in range(7):
                y=120+q*48; x=m+ex*(.62+.38*min(1,q/3)); 
                for d in(-1,1): body(c,x+d*(25-q*1.5),y+(d>0)*20,25,1.38,d*-.35)
    if kind==6:                                   # a hand of bananas, two rows
        stalk([(m,6),(m-6,60),(m,100),(m+4,150)],20)
        for row,(y,n,L) in enumerate(((250,5,205),(130,6,215))):
            for q in range(n):
                u=(q-(n-1)/2)/((n-1)/2); pod(m+u*96,y-10*(1-abs(u)),math.pi/2-u*.42,L,58,-26*u)
        c.set_source_rgb(.72,0,0); c.arc(m,128,40,math.pi,0); c.fill()
    if kind==7:                                   # one big knobbly fruit
        stalk([(m,10),(m,40),(m,60),(m,90)],20); body(c,m,m+26,142,1.40)
        for q in range(46):
            r=math.sqrt((q+.5)/46)*122; a=q*2.399963; x,y=m+math.cos(a)*r,m+26+math.sin(a)*r*1.4
            c.set_source_rgb(.70 if y<m+60 else .60,1,0); c.arc(x,y,6,0,7); c.fill()
    if kind==8:                                   # pods
        stalk([(m,30),(m,60),(m-4,90),(m,130)],10)
        for x,ang,b in((-6,2.1,-34),(6,1.0,34),(0,1.6,20)): pod(m+x,120,ang,270,54,b)
    a=np.frombuffer(sf.get_data(),np.uint8).reshape(S,S,4).astype(np.float32); al=a[...,3:4]
    rgb=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0).clip(0,255).astype(np.uint8); A=al[...,0].astype(np.uint8); solid=(A>8).astype(np.uint8)
    for _ in range(16):
        d=cv2.dilate(rgb,np.ones((3,3),np.uint8)); s2=cv2.dilate(solid,np.ones((3,3),np.uint8)); q=(solid==0)&(s2==1); rgb[q]=d[q]; solid=s2
    return np.dstack([rgb,A])
o=np.vstack([np.hstack([cell(r*3+q) for q in range(3)]) for r in range(3)])
cv2.imwrite(str(OUT),cv2.resize(o,(768,768),interpolation=cv2.INTER_AREA))
