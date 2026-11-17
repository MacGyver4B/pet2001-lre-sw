import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
B4R=open(ROOT + '/../roms/basic-4.901465-23-20-21.bin','rb').read()
B2R=open(ROOT + '/../roms/basic-2.901465-01-02.bin','rb').read()+open(ROOT + '/../roms/edit-2-n.901447-24.bin','rb').read()
s4={}; s2={}
for k,v in (l.split() for l in open('b4.sym')): s4[k]=int(v,16)
for k,v in (l.split() for l in open('b2.sym')): s2[k]=int(v,16)
L4=sorted((v,k) for k,v in s4.items() if v>=0xb000)
def r4(a,n): return B4R[a-0xb000:a-0xb000+n]
def r2(a,n): return B2R[a-0xc000:a-0xc000+n]
def map4(a,n=6):
    best=None
    for v,k in L4:
        if v<=a and k in s2 and (best is None or v>best[0]): best=(v,k)
    v,k=best; b=s2[k]+(a-v)
    return b,k,a-v, r4(a,n)==r2(b,n)
if __name__=='__main__':
    import sys
    for x in sys.argv[1:]:
        a=int(x,16); b,k,o,ok=map4(a); print('%04X -> %04X  %s+%d %s'%(a,b,k,o,'OK' if ok else 'DIFF'))

from py65.devices.mpu6502 import MPU
from py65.disassembler import Disassembler
def mk(rom,base):
    m=MPU()
    for i,b in enumerate(rom): m.memory[base+i]=b
    return Disassembler(m),m
D4=mk(B4R,0xb000); D2=mk(B2R,0xc000)
def ops(D,a,n=5):
    dis,m=D; out=[]
    for _ in range(n):
        k,t=dis.instruction_at(a); op=m.memory[a]
        out.append((op, tuple(m.memory[a+1:a+k]) if k<3 else k)); a+=k
    return out
def check(a):
    b,k,o,ok=map4(a); return b,k,o,ops(D4,a)==ops(D2,b)
