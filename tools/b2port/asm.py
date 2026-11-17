"""mini assembler for the 1998 PET BASIC source (BASIC.asm dialect)
usage: asm.py dir main.asm verfile out.bin out.sym"""
import sys, re, os
D, MAIN, VER, OUTB, OUTS = sys.argv[1:6]
ALIAS={'BNC':'BCC','BL':'BCC','BC':'BCS','BGE':'BCS','BNV':'BVC','BV':'BVS','BNM':'BPL','BM':'BMI',
 'BE':'BEQ','BZ':'BEQ','BNZ':'BNE','CLB':'SEC','SBB':'SBC','BB':'BCC','BNB':'BCS'}
OPS={}
def op(m,**k): OPS[m]=k
for m,b in dict(ADC=0x61,AND=0x21,CMP=0xC1,EOR=0x41,LDA=0xA1,ORA=0x01,SBC=0xE1,STA=0x81).items():
    t=dict(izx=b,zp=b+4,imm=b+8,abs=b+12,izy=b+16,zpx=b+20,aby=b+24,abx=b+28)
    if m=='STA': del t['imm']
    op(m,**t)
for m,b in dict(ASL=0x02,ROL=0x22,LSR=0x42,ROR=0x62).items(): op(m,zp=b+4,acc=b+8,abs=b+12,zpx=b+20,abx=b+28)
op('DEC',zp=0xC6,abs=0xCE,zpx=0xD6,abx=0xDE); op('INC',zp=0xE6,abs=0xEE,zpx=0xF6,abx=0xFE)
op('LDX',imm=0xA2,zp=0xA6,abs=0xAE,zpy=0xB6,aby=0xBE); op('LDY',imm=0xA0,zp=0xA4,abs=0xAC,zpx=0xB4,abx=0xBC)
op('STX',zp=0x86,abs=0x8E,zpy=0x96); op('STY',zp=0x84,abs=0x8C,zpx=0x94)
op('CPX',imm=0xE0,zp=0xE4,abs=0xEC); op('CPY',imm=0xC0,zp=0xC4,abs=0xCC); op('BIT',zp=0x24,abs=0x2C)
op('JMP',abs=0x4C,ind=0x6C); op('JSR',abs=0x20)
for m,b in dict(BPL=0x10,BMI=0x30,BVC=0x50,BVS=0x70,BCC=0x90,BCS=0xB0,BNE=0xD0,BEQ=0xF0).items(): op(m,rel=b)
for m,b in dict(BRK=0,PHP=8,CLC=0x18,PLP=0x28,SEC=0x38,RTI=0x40,PHA=0x48,CLI=0x58,RTS=0x60,PLA=0x68,SEI=0x78,
  DEY=0x88,TXA=0x8A,TYA=0x98,TXS=0x9A,TAY=0xA8,TAX=0xAA,CLV=0xB8,TSX=0xBA,INY=0xC8,DEX=0xCA,CLD=0xD8,INX=0xE8,NOP=0xEA,SED=0xF8).items(): op(m,imp=b)
def lines(fn):
    for l in open(os.path.join(D,fn),encoding='latin1'):
        l=l.rstrip('\r\n')
        m=re.match(r'\s+INCLUDE\s+(\S+)',l)
        if m:
            f=m.group(1); yield from lines(VER if f=='ver' else f)
        else: yield l
SRC=list(lines(MAIN))
sym={}
def ev(e,pc,final):
    s=e; out=''; i=0; expect=True
    while i<len(s):
        c=s[i]
        if c=="'": out+=str(ord(s[i+1])); i+=2; expect=False; continue
        if c=='$': m=re.match(r'\$([0-9A-Fa-f]+)',s[i:]); out+=str(int(m.group(1),16)); i+=len(m.group(0)); expect=False; continue
        if c=='%': m=re.match(r'%([01]+)',s[i:]); out+=str(int(m.group(1),2)); i+=len(m.group(0)); expect=False; continue
        if c.isdigit(): m=re.match(r'\d+',s[i:]); out+=m.group(0); i+=len(m.group(0)); expect=False; continue
        if c.isalpha() or c=='_':
            m=re.match(r'[A-Za-z_][A-Za-z0-9_]*',s[i:]); n=m.group(0)
            if n in sym: out+=str(sym[n])
            elif final: raise KeyError(n)
            else: return None
            i+=len(n); expect=False; continue
        if c=='*' and expect: out+=str(pc); i+=1; expect=False; continue
        if c in '<>':
            # unary lo/hi applies to rest of expression
            r=ev(s[i+1:],pc,final)
            if r is None: return None
            r = r&0xff if c=='>' else (r>>8)&0xff   # this dialect: > = low, < = high
            return eval(out+str(r)) if out else r
        if c=='/': out+='//'; i+=1; expect=True; continue
        out+=c; i+=1; expect = c in '+-*(/'
    return eval(out)&0xffff if out else 0
out_close=[]
def assemble(final):
    global flags
    pc=0; mem={}; skip=[]; dsect=False; savepc=0
    for ln,l in enumerate(SRC):
        if not l.strip() or l[0] in ';*': continue
        f=l.split(';')[0] if "'" not in l else l
        if "'" in l:
            # strip comment not inside quote
            q=False; cut=len(l)
            for k,ch in enumerate(l):
                if ch=="'": q=not q if l[k-1:k] not in ('#',) else q
                if ch==';' and not (k>0 and l[k-1]=="'"): cut=k; break
            f=l[:cut]
        parts=f.split('\t') if '\t' in f else f.split()
        if f[0] in ' \t': lab=''; rest=f.strip().split(None,1)
        else:
            sp=f.split(None,1); lab=sp[0]; rest=sp[1].split(None,1) if len(sp)>1 else []
        mn=rest[0].upper() if rest else ''; arg=rest[1].strip() if len(rest)>1 else ''
        if mn in ('IFDEF','IFNDEF'):
            skip.append((arg in flags)!=(mn=='IFDEF') or bool(skip and skip[-1])); continue
        if mn=='ENDIF': skip.pop(); continue
        if skip and skip[-1]: continue
        if mn=='DFLAG': flags.add(lab); continue
        if mn=='EQU':
            v=ev(arg,pc,final)
            if v is not None: sym[lab]=v
            continue
        if lab: sym[lab]=pc
        if mn=='': continue
        if mn=='ORG': pc=ev(arg,pc,True); continue
        if mn=='DSECT': dsect=True; savepc=pc; pc=0; continue
        if mn=='DEND': dsect=False; pc=savepc; continue
        def emit(bs):
            nonlocal pc
            for b in bs:
                if not dsect: mem[pc]=b&0xff
                pc+=1
        def val(e):
            v=ev(e,pc,final); return 0x1234 if v is None else v
        if mn=='DS': pc+=val(arg); continue
        if mn in ('DB','DW','ASC'):
            items=re.findall(r"'(?:[^']|'')*'|[^,]+",arg)
            for it in items:
                it=it.strip()
                if it.startswith("'") and it.endswith("'") and (mn=='ASC' or len(it)>3): emit([ord(c) for c in it[1:-1].replace("''","'")])
                elif mn=='DW': v=val(it); emit([v&0xff,v>>8])
                else: emit([val(it)])
            continue
        mn=ALIAS.get(mn,mn)
        if mn not in OPS: raise SystemExit('line %d: %s'%(ln+1,l))
        t=OPS[mn]; a=arg
        if 'imp' in t: emit([t['imp']]); continue
        if 'rel' in t:
            v=ev(a,pc,final); d=0 if v is None else v-(pc+2)
            if final and not -128<=d<=127: raise SystemExit('branch range line %d'%(ln+1))
            emit([t['rel'],d&0xff]); continue
        if a=='A' and 'acc' in t: emit([t['acc']]); continue
        if a=='' and 'acc' in t: emit([t['acc']]); continue
        if a.startswith('#'): emit([t['imm'],val(a[1:])]); continue
        m=re.match(r'\((.*)\),Y$',a,re.I)
        if m: emit([t['izy'],val(m.group(1))]); continue
        m=re.match(r'\((.*),X\)$',a,re.I)
        if m: emit([t['izx'],val(m.group(1))]); continue
        m=re.match(r'\((.*)\)$',a)
        if m and mn=='JMP': v=val(m.group(1)); emit([t['ind'],v&0xff,v>>8]); continue
        idx=''
        m=re.match(r'(.*),([XY])$',a,re.I)
        if m: a=m.group(1); idx=m.group(2).upper()
        v=ev(a,pc,final); known=v is not None
        if not known: v=0x1234
        zpm={'':'zp','X':'zpx','Y':'zpy'}[idx]; abm={'':'abs','X':'abx','Y':'aby'}[idx]
        if (zp_known.get(ln,known and v<256)) and zpm in t:
            zp_known[ln]=True; emit([t[zpm],v])
        else:
            zp_known[ln]=False; emit([t[abm],v&0xff,v>>8])
    return mem
zp_known={}
for p in range(3):
    flags=set(); mem=assemble(False)
flags=set(); mem=assemble(True)
lo,hi=min(k for k in mem if k>=0x8000),max(mem)
img=bytes(mem.get(a,0xAA) for a in range(lo,hi+1))
open(OUTB,'wb').write(img)
open(OUTS,'w').write(''.join('%s %04X\n'%(k,v) for k,v in sorted(sym.items())))
print('%s: $%04X-$%04X, %d symbols'%(MAIN,lo,hi,len(sym)))
