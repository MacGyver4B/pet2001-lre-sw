import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
# generates lre_a000.asm (ACME) from lre-a000.bin; names/comments from names.py
import trace as T, names as N
d=T.load(ROOT + '/basic/lre-a000.bin'); o=T.load(ROOT + '/basic/hre-a000.324993-02.bin'); B=0xA000
OP=T.OP; LEN=T.LEN
w=lambda a:d[a-B]|d[a-B+1]<<8
code=T.trace(d,N.ENTRIES)
istart=set(code); cov={}
for p,n in code.items():
    for k in range(n): cov[p+k]=p
# label targets
lab=dict(N.LABELS)
def inside(a):
    return any(s<a<e for s,e in list(N.WORDS.items())+list(N.TEXTS.items()))
def want(a,kind):
    if a in lab or inside(a): return
    lab[a]=('l%04x' if kind=='c' else 't%04x')%a
for p,n in code.items():
    m,mode=OP[d[p-B]]
    if mode=='rel': want(p+2+((d[p-B+1]^0x80)-0x80),'c')
    elif n==3:
        t=w(p+1)
        if B<=t<B+0x1000:
            if t in istart: want(t,'c')
            elif t not in cov: want(t,'d')
for a in N.DATALABELS: want(a,'d')
def ref(t,p=None):
    if t in lab: return lab[t]
    if t in cov:  # inside an instruction
        s=cov[t]; return '%s+%d'%(lab.get(s) or want(s,'c') or lab[s], t-s)
    # inside data: nearest label below
    best=max(a for a in lab if a<=t and a>=B)
    return '%s+%d'%(lab[best],t-best) if t-best<0x100 else '$%04x'%t
EXT=N.EXT
IMM=dict(N.IMM)
seq=sorted(code)
for i in range(len(seq)-1):
    p,q=seq[i],seq[i+1]
    if q!=p+code[p]: continue
    m1,md1=OP[d[p-B]]; m2,md2=OP[d[q-B]]
    if md1!='imm' or md2!='imm': continue
    if m1 in('LDA','LDX') and m2=='LDY': lo,hi,pl,ph=d[p-B+1],d[q-B+1],p,q
    elif m1=='LDY' and m2 in('LDA','LDX'): lo,hi,pl,ph=d[q-B+1],d[p-B+1],q,p
    else: continue
    v=hi<<8|lo; nm=None
    if v in EXT and '+' not in EXT[v][0]: nm=EXT[v][0]
    elif v in lab and B<=v<B+0x1000: nm=lab[v]
    if nm and pl not in IMM and ph not in IMM: IMM[pl]='#<'+nm; IMM[ph]='#>'+nm
def operand(p):
    m,mode=OP[d[p-B]]; n=LEN[mode]
    if n==1: return '',''
    if mode=='rel': return ref(p+2+((d[p-B+1]^0x80)-0x80)),''
    v=d[p-B+1] if n==2 else w(p+1)
    force=''
    if n==3 and v<0x100: force='+2'
    if mode=='imm': s=IMM.get(p,'#$%02x'%v)
    else:
        if n==3 and B<=v<B+0x1000: s=ref(v)
        elif v in EXT: s=EXT[v][0]
        elif v-1 in EXT and '+' not in EXT[v-1][0]: s=EXT[v-1][0]+'+1'
        elif n==2 and mode!='imm' and v in N.ZP: s=N.ZP[v]
        else: s='$%02x'%v if n==2 else '$%04x'%v
        s={'zpg':'%s','abs':'%s','zpx':'%s,x','abx':'%s,x','zpy':'%s,y','aby':'%s,y','inx':'(%s,x)','iny':'(%s),y','ind':'(%s)'}[mode]%s
    return s,force
out=[]
out.append(open('header.txt').read())
for v,(nm,cm) in sorted(EXT.items(),key=lambda x:x[0]):
    if '+' in nm: continue
    if v in N.EXTHDR: out.append(N.EXTHDR[v])
    out.append('%-10s= $%s%s'%(nm,('%02x' if v<0x100 else '%04x')%v,('             ; '+cm) if cm else ''))
out.append('\n*= $a000\n')
a=B; datab=[]
def flush(addr):
    global datab
    while datab:
        chunk=datab[:8]; datab=datab[8:]
        txt=''.join(chr(x) if 32<=x<127 and x!=34 else '.' for _,x in chunk)
        out.append('        !byte %-46s ; %04x %s'%(', '.join('$%02x'%x for _,x in chunk),chunk[0][0],txt))
while a<B+0x1000:
    if a in N.BLOCKS:
        flush(a); out.append(N.BLOCKS[a])
    if a in N.RAW:
        flush(a)
        if a in lab: out.append(lab[a])
        e,txt=N.RAW[a]; out.append(txt); a=e; continue
    if a in lab:
        flush(a); out.append(lab[a])
    if a in istart:
        flush(a)
        m,mode=OP[d[a-B]]; n=LEN[mode]; s,f=operand(a)
        cm=N.COMMENTS.get(a,'')
        if any(d[a-B+k]!=o[a-B+k] for k in range(n)): cm=('LRE: '+cm) if cm else 'LRE'
        line='        %-18s'%((m.lower()+f+' '+s).rstrip())
        out.append((line+' ; '+cm) if cm else line.rstrip())
        a+=n
    elif a in N.TEXTS:
        flush(a); e=N.TEXTS[a]; out.append('        !text %s'%N.textlit(d[a-B:e-B])); a=e
    elif a in N.WORDS:
        flush(a); e=N.WORDS[a]
        while a<e:
            t=w(a); s=ref(t+N.WORDADD.get(a,0)); add=N.WORDADD.get(a,0)
            out.append('        !word %s%s'%(s,'-%d'%add if add else '')+('   ; '+N.COMMENTS[a] if a in N.COMMENTS else ''))
            a+=2
    else:
        if a in N.COMMENTS: flush(a); out.append('        ; '+N.COMMENTS[a])
        datab.append((a,d[a-B])); a+=1
flush(a)
open('lre_a000.asm','w').write('\n'.join(out)+'\n')
