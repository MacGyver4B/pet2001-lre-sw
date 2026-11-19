"""324993 LRE (BASIC 4, basic/lre-a000.bin) -> BASIC 2 version lre-a000-b2.bin
usage: python3 b2ext.py out.bin"""
import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys
from py65.devices.mpu6502 import MPU
from py65.disassembler import Disassembler
r = bytearray(open(ROOT + '/basic/lre-a000.bin', 'rb').read()); B = 0xA000
MAP = {0xB3FF:0xC389, 0xB5A3:0xC52C, 0xB74A:0xC6C4, 0xB77C:0xC6F7, 0xB8F6:0xC873, 0xB930:0xC8AD,
       0xBADF:0xC9E2, 0xBB46:0xCA45, 0xBD84:0xCC8B, 0xBD89:0xCC90, 0xBD98:0xCC9F, 0xBEEF:0xCDF2,
       0xBEF2:0xCDF5, 0xBEF5:0xCDF8, 0xBF00:0xCE03, 0xC12B:0xCF6D, 0xC4BC:0xD26D, 0xC8D4:0xD678,
       0xC986:0xD733, 0xC99D:0xD773, 0xCAF2:0xD8C8, 0xCB5E:0xD934, 0xCC45:0xDA1B, 0xCCD8:0xDAAE,
       0xCD0D:0xDAE3, 0xCDD1:0xDBA7, 0xCF83:0xDCD9, 0xD14B:0xDEA1, 0xD399:0xE0F9,
       0xF2E0:0xF2AC, 0xF563:0xF524,                      # kernal CLOSE / OPEN (LA in $D2)
       0xB000:0xC000, 0xB001:0xC001, 0xB406:0xC392, 0xB425:0xC3B1}
L4 = {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16) for l in open(ROOT + '/basic/lre_a000.lbl') if '$' in l}
CODE = [(0xA000, 0xA02A), (0xA0BE, 0xA7ED), (0xA916, 0xACDB), (L4['b_drive'], L4['b_drive_end'])]
m = MPU()
for i, b in enumerate(r): m.memory[B + i] = b
dis = Disassembler(m); n_rel = 0; left = []
for s, e in CODE:
    pc = s
    while pc < e:
        n, t = dis.instruction_at(pc)
        if n == 3:
            a = r[pc - B + 1] | r[pc - B + 2] << 8
            if a in MAP:
                v = MAP[a]; r[pc - B + 1] = v & 0xFF; r[pc - B + 2] = v >> 8; n_rel += 1
            elif 0xB000 <= a < 0xE800 or 0xF000 <= a < 0xFF93:
                left.append('%04X %s' % (pc, t))
        pc += n
assert not left, left
def chk(a, want):
    got = bytes(r[a - B:a - B + len(want)]); assert got == bytes(want), '%04X %s' % (a, got.hex())
def put(a, data): r[a - B:a - B + len(data)] = bytes(data)
# BASIC keyword table $B0B2 -> $C092 (tokenizer, LIST)
chk(0xA189, [0xA9, 0xB0, 0x85, 0x20, 0xA9, 0xB2]); put(0xA18A, [0xC0]); put(0xA18E, [0x92])
chk(0xA296, [0xA0, 0xB0, 0x84, 0x20, 0xA0, 0xB2]); put(0xA297, [0xC0]); put(0xA29B, [0x92])
lbl = {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16) for l in open(ROOT + '/ext2/ext2.lbl') if '$' in l}
# tokenizer: end of the BASIC table -> HRE table with tokens from $DB on
chk(0xA1F0, [0xA9, 0xAF, 0x85, 0x20]); cs = lbl['crswitch']; put(0xA1F0, [0x4C, cs & 0xFF, cs >> 8])
# new code (init, FONT/CAPS/GFXBASIC, hooks)
x = open(ROOT + '/ext2/ext2.bin', 'rb').read()                 # image from $A000
put(0xA000, x[:0xA019 - 0xA000])
put(0xA058, x[0xA058 - 0xA000:lbl['coldhook'] + 9 - 0xA000])
put(0xA019, [0xAA] * (0xA02A - 0xA019))  # (init + GFXBASIC end before $A019)           # BASIC 4 RESTCHR etc. unused
put(L4['coldhook'], [0xFF] * 11)                   # BASIC 4 coldhook unused
open(sys.argv[1], 'wb').write(r)
print('relocated %d references; xhook $%04X crhook $%04X coldhook $%04X' % (n_rel, lbl['xhook'], lbl['crhook'], lbl['coldhook']))
