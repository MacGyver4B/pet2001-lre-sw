import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
from py65.devices.mpu6502 import MPU
card=open(ROOT + '/dist/lre-card.bin','rb').read()
m=MPU(); mem=m.memory
for a in range(0xA000,0x10000): mem[a]=card[0x8000+a-0x8000]
mem[0x03bf]=1
def call(addr,A=0):
    sp=m.sp
    mem[0x0300]=0x20; mem[0x0301]=addr&255; mem[0x0302]=addr>>8; mem[0x0303]=0xdb  # JSR addr ; STP-ish marker
    m.pc=0x0300; m.a=A
    n=0
    while m.pc!=0x0303:
        m.step(); n+=1
        assert n<2000000
    return n
def setxy(x,y): mem[0x3a8]=x>>8; mem[0x3a9]=x&255; mem[0x3aa]=y>>8; mem[0x3ab]=y&255
call(0xe900,7); call(0xe900,0); call(0xe900,2)
for d in range(8):
    setxy(160,100); mem[0x3a5]=60; mem[0x3a7]=30; call(0xe900,0x10|d)
def pix(x,y):
    r=199-y; a=0x8000+(r>>3)*320+(r&7)+(x&0x1f8); return (mem[a]>>(7-(x&7)))&1
# down-left ray: from (160,100) to (100,70)
for x in range(140,110,-1):
    col=''.join('#' if pix(x,y) else '.' for y in range(70,101))
    print(x,col)
