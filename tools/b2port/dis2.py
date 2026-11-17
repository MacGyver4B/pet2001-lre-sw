import sys,re
from py65.devices.mpu6502 import MPU
from py65.disassembler import Disassembler
f,base,s,e=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16),int(sys.argv[4],16)
symf=sys.argv[5] if len(sys.argv)>5 else 'b4.sym'
d=open(f,'rb').read(); m=MPU()
for i,b in enumerate(d): m.memory[(base+i)&0xffff]=b
S={}
for k,v in (l.split() for l in open(symf)): S.setdefault(int(v,16),k)
dis=Disassembler(m); pc=s
while pc<e:
    n,t=dis.instruction_at(pc)
    mm=re.search(r'\$([0-9a-f]{2,4})\b',t); c=''
    if mm:
        a=int(mm.group(1),16)
        if a in S and not t.split()[1].startswith('#'): c=S[a]
    print('%04X  %-9s %-16s %s'%(pc,' '.join('%02X'%m.memory[pc+k] for k in range(n)),t,c)); pc+=n
