import sys
from py65.devices.mpu6502 import MPU
from py65.disassembler import Disassembler
ORG=0x8800; d=open('drv8800.bin','rb').read(); END=ORG+len(d)
m=MPU()
for i,b in enumerate(d): m.memory[ORG+i]=b
dis=Disassembler(m)
code=set(); starts=set(); todo=[int(x,16) for x in sys.argv[1:]] or [0x8800+3*i for i in range(8)]
ext=set()
BR={0x10,0x30,0x50,0x70,0x90,0xb0,0xd0,0xf0}
while todo:
    a=todo.pop()
    if not(ORG<=a<END) : ext.add(a); continue
    if a in starts: continue
    starts.add(a)
    while ORG<=a<END:
        if a in code and a!=min(starts,key=lambda x:0): pass
        op=m.memory[a]; l,t=dis.instruction_at(a)
        if '???' in t: print(f'!! illegal at {a:04X}'); break
        for i in range(l): code.add(a+i)
        if op in BR:
            off=m.memory[a+1]; tgt=a+2+(off-256 if off>127 else off); todo.append(tgt)
        if op==0x20: todo.append(m.memory[a+1]|m.memory[a+2]<<8)
        if op==0x4c: todo.append(m.memory[a+1]|m.memory[a+2]<<8); break
        if op in (0x60,0x40,0x6c,0x00): break
        a+=l
        if a in starts: break
# gaps
gaps=[];a=ORG
while a<END:
    if a not in code:
        b=a
        while a<END and a not in code: a+=1
        gaps.append((b,a))
    else: a+=1
print('code bytes',len(code),'external targets',sorted(hex(x) for x in ext))
for b,e in gaps: print(f'gap {b:04X}-{e-1:04X} ({e-b}):', d[b-ORG:min(e,b+24)-ORG].hex(' '))
