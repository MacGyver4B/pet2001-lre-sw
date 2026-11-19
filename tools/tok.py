"""Tokenizer for BASIC 4 + HRE extension (324993: tokens $DB..$EE). usage: tok.py in.bas out.prg"""
import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys,json
B4=json.load(open(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), 'b4kw.json')))
HRE=['INIT','MAP','PSPACE','PLOT','DPLOT','CHPLOT','CHRORI','CHRSIZ','LINTYP','CSCR','DISPLAY',
     'IDPLOT','IPLOT','CURSOR','MODE','HCOPY','TSTP','TSTB','ICRCL','ARCUS','FONT','GFXBASIC','CAPS','DRIVE']
TAB=[(k,0xDB+i) for i,k in enumerate(HRE)]+[(k,0x80+i) for i,k in enumerate(B4)]
def tok(line):
    out=bytearray(); i=0; s=line.upper(); q=False; rem=False; data=False
    while i<len(s):
        c=s[i]
        if c=='"': q=not q; out.append(0x22); i+=1; continue
        if q:
            o=line[i]
            if 'A'<=o<='Z': out.append(ord(o)+0x80)
            elif 'a'<=o<='z': out.append(ord(o)-0x20)
            else: out.append(ord(o))
            i+=1; continue
        if rem: out.append(ord(c)); i+=1; continue
        if c=='?': out.append(0x99); i+=1; continue
        for k,t in TAB:
            if s.startswith(k,i):
                out.append(t); i+=len(k)
                if k=='REM': rem=True
                break
        else:
            out.append(ord(c)); i+=1
    return bytes(out)
addr=0x401; prog=bytearray()
for ln in open(sys.argv[1]):
    ln=ln.rstrip('\n')
    if not ln.strip(): continue
    n,_,rest=ln.strip().partition(' ')
    body=tok(rest)+b'\0'
    nxt=addr+4+len(body)
    prog+=bytes([nxt&255,nxt>>8,int(n)&255,int(n)>>8])+body; addr=nxt
prog+=b'\0\0'
open(sys.argv[2],'wb').write(bytes([1,4])+prog)
print('bytes',len(prog))
