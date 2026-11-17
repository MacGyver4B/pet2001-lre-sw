# code/data map for lre-a000.bin by recursive descent
from py65.devices.mpu6502 import MPU
OP=MPU().disassemble
LEN={'imp':1,'acc':1,'imm':2,'zpg':2,'zpx':2,'zpy':2,'inx':2,'iny':2,'rel':2,'abs':3,'abx':3,'aby':3,'ind':3}
B=0xA000
def load(f): return open(f,'rb').read()
def trace(d,entries,stops=()):
    code={}  # addr->len
    todo=list(entries)
    while todo:
        pc=todo.pop()
        while B<=pc<B+len(d) and pc not in code and pc not in stops:
            m,mode=OP[d[pc-B]]
            if m=='???': raise SystemExit('bad opcode at %04X'%pc)
            n=LEN[mode]; code[pc]=n
            opd=d[pc-B+1]|(d[pc-B+2]<<8 if n==3 else 0) if n>1 else None
            if mode=='rel':
                t=pc+2+((opd^0x80)-0x80); todo.append(t)
            if m in('JMP','JSR') and mode=='abs': todo.append(opd)
            if m in('RTS','RTI','BRK') or (m=='JMP'): break
            pc+=n
    return code
