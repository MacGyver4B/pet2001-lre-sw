"""LRE 64K character EPROM, demo set v3: letters from the EF936x 5x8 font
(software copy in HRE ROM 324992-02 at $9578, 96 chars x 5 columns, bit0 = top row,
columns stored right-to-left).  Bank (4K) = [G 128][T 128][G hi][T hi]."""
import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys
R=ROOT+'/roms/'; FF=_os.environ.get('FUNFONTS','../PET-FunFonts')+'/FontSets/FontSet-01/'
SG=_os.environ.get('SEMIGFX','../SemiGraphicGen')+'/'; U=_os.environ.get('UPLOADS','.')+'/'
def rd(p): return open(p,'rb').read()
pet=rd(R+'characters-2.901447-10.bin'); PG,PT=pet[:1024],pet[1024:]
hre=rd(R+'hre-9000.324992-02.bin'); EFO=0x578
de=rd('/tmp/324242-01.bin'); sp=rd(U+'bd251965-characters.901640-01.bin')
c64=rd(U+'0e90eced-chargen-901225-01.bin'); gx=rd(U+'fcd62526-galax-charset.bin')
def ff(n): return rd(FF+'font8-128-'+n+'.bin')
def ef(a):                       # ASCII -> 8 row bytes, glyph in pixel columns 1..5
    cols=hre[EFO+(a-32)*5:EFO+(a-32)*5+5][::-1]
    return bytearray(sum(((cols[j]>>r)&1)<<(6-j) for j in range(5)) for r in range(8))
KEEP={0,28,30,31}                 # @ £ ↑ ← from the PET
def efset(text):
    gs=[bytearray(PG[c*8:c*8+8] if not text else PT[c*8:c*8+8]) for c in range(128)]
    for c in range(64):
        if c in KEEP: continue
        a = c+64 if c<32 else c          # 1-26 A-Z / 27,29 [ ] / 32-63 ASCII
        if text and 1<=c<=26: a=c+96     # a-z
        gs[c]=ef(a)
    if text:
        for c in range(65,91): gs[c]=ef(c)
    return gs
L=lambda text: set(range(64))|(set(range(65,91)) if text else set())
PUNCT={ord(c) for c in ',.-*#/:;()&%$"!?'}|{96}   # + shift-space (NBSP)
ALNUM=lambda text: set(range(1,27))|set(range(48,58))|PUNCT|(set(range(65,91)) if text else set())
DOTG=[]                           # glyphs . ! ? : gap under the dot as well
def style(fn,codes=L):
    out=[]
    for text in (0,1):
        gs=efset(text); Ls=codes(text)
        DOTG[:]=[gs[ord(c)] for c in ',.:;!?']
        out.append(b''.join(bytes(fn(g) if c in Ls else g) for c,g in enumerate(gs)))
    return out
ident=lambda g:g
bold=lambda g: bytearray((b|(b>>1))&0xff for b in g)
ital=lambda g: bytearray((b>>1) if r<2 else ((b<<1)&0xff if r>=5 else b) for r,b in enumerate(g))
bital=lambda g: ital(bold(g))
def under(g):                     # underline in row 7, broken around descenders (1 px gap)
    if g in DOTG:                 # , . : ; ! ? : line only left of the glyph, 1 px gap
        d=0
        for r in g[4:]: d|=r      # lower part only (the dot)
        hi=0x80
        while hi and not d&hi: hi>>=1
        line=0
        m=hi<<2
        while m<=0x80: line|=m; m<<=1
        return bytearray(list(g[:7])+[g[7]|line])
    d=g[7]; dil=(d|(d<<1)|(d>>1))&0xff
    return bytearray(list(g[:7])+[g[7]|(0xff&~dil)])
down=lambda g: bytearray([0]+list(g[:7]))
right=lambda g: bytearray(b>>1 for b in g)
inv=lambda f: bytes(b^0xff for b in f)
def bank(G,T): return G+T+inv(G)+inv(T)
def bank256(G2,T2): return G2[:1024]+T2[:1024]+G2[1024:]+T2[1024:]
banks=[
 ('PET original 901447-10', bank(PG,PT)),
 ('EF9365 normal',          bank(*style(ident))),
 ('EF9365 fett',            bank(*style(bold))),
 ('EF9365 kursiv',          bank(*style(ital))),
 ('EF9365 fett kursiv',     bank(*style(bital))),
 ('EF9365 unterstrichen',   bank(*style(under,ALNUM))),
 ('Deutsch DIN 324242',     bank(de[:1024],de[1024:2048])),
 ('SuperPET ASCII/APL (Platzhalter Griechisch)', bank(sp[2048:3072],sp[3072:4096])),
 ('C64 901225-01',          bank(c64[:1024],c64[2048:3072])),
 ('EF9365 1 Zeile runter (Welle)', bank(*style(down))),
 ('EF9365 1 Pixel rechts (Zittern)', bank(*style(right))),
 ('Leer (Blinken)',         bytes(4096)),
 ('Blockgrafik 2x4 / 4x2',  bank256(rd(SG+'font8-256x1-semi8-2x4.bin'),rd(SG+'font8-256x1-semi8-4x2.bin'))),
 ('Galax',                  bank(gx[:1024],gx[1024:])),
 ('ghostwriter / gothic',   bank(ff('ghostwriter'),ff('gothic'))),
 ('computer3 / script',     bank(ff('computer3'),ff('script'))),
]
img=b''.join(b for _,b in banks); assert len(img)==65536
open(sys.argv[1],'wb').write(img)
open(sys.argv[2],'wb').write(b''.join(ef(a) for a in range(32,128)))   # 8x8 EF font for the driver
for i,(n,_) in enumerate(banks): print(f'{i:2d} {n}')
