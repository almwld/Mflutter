#!/usr/bin/env python3
"""Generate MudabbirOld.ttf: original dotless angular Arabic display face.

Build: python3 -m pip install fonttools==4.63.0
       python3 tooling/fonts/build_mudabbir_old.py [output.ttf]
The face is experimental artwork, not a facsimile or a certified Qur'anic font.
Qur'anic annotation signs stay unmapped so the app's Amiri fallback can render them.
"""
from pathlib import Path
import math, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.ttLib import TTFont

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path('assets/fonts/MudabbirOld.ttf')
LETTERS = [
(0x0621,'hamza','hamza'),(0x0622,'alef_madda','alef'),(0x0623,'alef_hamza_above','alef'),
(0x0624,'waw_hamza','waw'),(0x0625,'alef_hamza_below','alef'),(0x0626,'yeh_hamza','yeh'),
(0x0627,'alef','alef'),(0x0628,'beh','bowl'),(0x0629,'teh_marbuta','loop'),
(0x062A,'teh','bowl'),(0x062B,'theh','bowl'),(0x062C,'jeem','deep'),
(0x062D,'hah','deep'),(0x062E,'khah','deep'),(0x062F,'dal','diag'),(0x0630,'thal','diag'),
(0x0631,'reh','desc'),(0x0632,'zain','desc'),(0x0633,'seen','teeth'),(0x0634,'sheen','teeth'),
(0x0635,'sad','closed'),(0x0636,'dad','closed'),(0x0637,'tah','tall'),(0x0638,'zah','tall'),
(0x0639,'ain','eye'),(0x063A,'ghain','eye'),(0x0641,'feh','stem'),(0x0642,'qaf','stem'),
(0x0643,'kaf','kaf'),(0x0644,'lam','alef'),(0x0645,'meem','meem'),(0x0646,'noon','bowl'),
(0x0647,'heh','loop'),(0x0648,'waw','waw'),(0x0649,'alef_maksura','bowl'),
(0x064A,'yeh','yeh'),(0x0671,'alef_wasla','alef')]
RIGHT={0x0621,0x0622,0x0623,0x0624,0x0625,0x0627,0x0629,0x062F,0x0630,0x0631,0x0632,0x0648,0x0671}
MARKS=list(range(0x064B,0x0656))+[0x0670]
G={}; M={}; O=['.notdef','space']; C={0x20:'space'}

def poly(p, pts):
    area=sum(pts[i][0]*pts[(i+1)%len(pts)][1]-pts[(i+1)%len(pts)][0]*pts[i][1] for i in range(len(pts)))
    if area<0: pts=list(reversed(pts))
    p.moveTo(pts[0]); [p.lineTo(q) for q in pts[1:]]; p.closePath()
def rect(p,x0,y0,x1,y1): poly(p,[(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
def line(p,pts,t=80):
    for (x,y),(a,b) in zip(pts,pts[1:]):
        dx,dy=a-x,b-y; d=math.hypot(dx,dy) or 1; nx,ny=-dy/d*t/2,dx/d*t/2
        poly(p,[(round(x+nx),round(y+ny)),(round(a+nx),round(b+ny)),(round(a-nx),round(b-ny)),(round(x-nx),round(y-ny))])
def loop(p,x0,y0,x1,y1,t=80):
    rect(p,x0,y0,x1,y0+t); rect(p,x0,y1-t,x1,y1); rect(p,x0,y0,x0+t,y1); rect(p,x1-t,y0,x1,y1)
def skeleton(p,s,cp):
    if s=='alef':
        rect(p,300,210,390,820); rect(p,230,210,470,290)
        if cp in (0x0622,0x0671): line(p,[(300,840),(390,890)],42)
    elif s=='bowl': line(p,[(90,570),(90,300),(180,220),(500,220),(590,300)]); rect(p,500,220,590,310)
    elif s=='deep': line(p,[(90,570),(90,310),(190,220),(500,220),(590,300),(500,70),(390,30)])
    elif s=='diag': line(p,[(110,650),(300,480),(520,220)],100); rect(p,440,170,600,250)
    elif s=='desc': line(p,[(100,610),(310,420),(540,220),(470,70)],92)
    elif s=='teeth': line(p,[(80,220),(80,520),(190,220),(190,500),(300,220),(300,480),(420,220),(600,220)])
    elif s=='closed': loop(p,90,220,600,620,82); rect(p,480,220,600,300)
    elif s=='tall': rect(p,150,220,240,800); loop(p,220,430,590,650,75)
    elif s=='eye': line(p,[(90,250),(200,520),(360,610),(520,520),(600,300),(480,220),(260,220),(150,300)])
    elif s=='stem': line(p,[(100,220),(100,450),(210,570),(440,570),(570,450),(570,220)]); rect(p,470,520,560,810)
    elif s=='kaf': rect(p,160,220,250,800); line(p,[(210,560),(470,430),(560,430)],72); line(p,[(250,220),(560,220)])
    elif s=='meem': loop(p,180,260,540,620,82); line(p,[(180,300),(100,220),(100,120)])
    elif s=='loop': loop(p,130,250,570,680,85); rect(p,480,250,570,330)
    elif s=='waw': loop(p,190,480,540,720,78); line(p,[(240,480),(370,320),(470,180)])
    elif s=='yeh': line(p,[(90,500),(190,250),(430,220),(580,300)]); line(p,[(420,220),(520,100),(610,70)],75)
    else: line(p,[(170,450),(330,600),(470,500),(330,400),(470,300)],78)

p=TTGlyphPen(None); rect(p,80,0,620,700); rect(p,160,80,540,620); G['.notdef']=p.glyph(); M['.notdef']=(700,0)
p=TTGlyphPen(None); G['space']=p.glyph(); M['space']=(300,0)
for n,b in [('join_left',(-120,220,250,300)),('join_right',(450,220,820,300))]:
    p=TTGlyphPen(None); rect(p,*b); G[n]=p.glyph(); M[n]=(0,0); O.append(n)

for cp,n,s in LETTERS:
    base=f'base_{n}_{cp:04X}'; p=TTGlyphPen(None); skeleton(p,s,cp); G[base]=p.glyph(); M[base]=(0,0); O.append(base)
    forms=('isol','fina') if cp in RIGHT else ('isol','init','medi','fina')
    for form in forms:
        gn=f'{n}_{cp:04X}.{form}'; p=TTGlyphPen(G); p.addComponent(base,(1,0,0,1,0,0))
        if form in ('init','medi'): p.addComponent('join_left',(1,0,0,1,0,0))
        if form in ('fina','medi'): p.addComponent('join_right',(1,0,0,1,0,0))
        G[gn]=p.glyph(); M[gn]=(700,0); O.append(gn)
    C[cp]=f'{n}_{cp:04X}.isol'

for cp in MARKS:
    gn=f'mark{cp:04X}'; p=TTGlyphPen(None)
    if cp in (0x064B,0x064D): line(p,[(-34,15),(0,55)],22); line(p,[(12,15),(46,55)],22)
    elif cp==0x064C: loop(p,-25,0,45,72,18)
    elif cp in (0x064E,0x0650,0x0670): line(p,[(-32,0),(35,58)],25)
    elif cp==0x064F: loop(p,-25,0,42,64,20)
    elif cp==0x0651: line(p,[(-42,5),(-15,48),(12,5),(40,48)],24)
    elif cp==0x0652: loop(p,-28,0,42,70,18)
    else: line(p,[(-42,5),(0,55),(42,5)],22)
    G[gn]=p.glyph(); M[gn]=(0,0); O.append(gn); C[cp]=gn

fea=['languagesystem DFLT dflt;','languagesystem arab dflt;']
for tag in ('isol','init','medi','fina'):
    fea.append(f'feature {tag} {{')
    for cp,n,s in LETTERS:
        src=f'{n}_{cp:04X}.isol'; dst=f'{n}_{cp:04X}.{tag}'
        if dst in G: fea.append(f' sub {src} by {dst};')
    fea.append(f'}} {tag};')
top=[f'mark{cp:04X}' for cp in MARKS if cp not in (0x064D,0x0650)]
bottom=[f'mark{cp:04X}' for cp in (0x064D,0x0650)]
fea += ['markClass ['+' '.join(top)+'] <anchor 0 0> @TOP;','markClass ['+' '.join(bottom)+'] <anchor 0 0> @BOTTOM;']
bases=[f'{n}_{cp:04X}.{f}' for cp,n,s in LETTERS for f in ('isol','init','medi','fina') if f'{n}_{cp:04X}.{f}' in G]
fea += ['feature mark {',' pos base ['+' '.join(bases)+'] <anchor 350 820> mark @TOP;',' pos base ['+' '.join(bases)+'] <anchor 350 160> mark @BOTTOM;','} mark;']

fb=FontBuilder(1000,isTTF=True); fb.setupGlyphOrder(O); fb.setupCharacterMap(C); fb.setupGlyf(G)
fb.setupHorizontalMetrics(M); fb.setupHorizontalHeader(ascent=900,descent=-250,lineGap=120)
fb.setupNameTable({'familyName':'Mudabbir Old Kufic','styleName':'Regular','uniqueFontIdentifier':'MudabbirOldKufic-2026.12','fullName':'Mudabbir Old Kufic Regular','psName':'MudabbirOldKufic-Regular','version':'Version 1.000','manufacturer':'Mudabbir Project','designer':'Original procedural geometry','description':'Experimental dotless angular Arabic display face.'})
fb.setupOS2(sTypoAscender=900,sTypoDescender=-250,sTypoLineGap=120,usWinAscent=900,usWinDescent=250,usWeightClass=400,usWidthClass=5,fsSelection=0x40,sxHeight=500,sCapHeight=700)
fb.setupPost(italicAngle=0,underlinePosition=-100,underlineThickness=50,isFixedPitch=0); fb.setupMaxp()
font=fb.font; addOpenTypeFeaturesFromString(font,'\n'.join(fea)); OUT.parent.mkdir(parents=True,exist_ok=True); font.save(OUT)
check=TTFont(OUT); assert {'GSUB','GPOS'} <= set(check.keys()); assert len(check.getBestCmap())==len(C)
print(f'{OUT}: {OUT.stat().st_size} bytes, {len(check.getGlyphOrder())} glyphs, {len(check.getBestCmap())} cmap entries')
