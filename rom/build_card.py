"""Build the 27512 image of the PET 2001 LRE CPU card.
set 0 = image $0000-$7FFF (BASIC 2), set 1 = $8000-$FFFF (BASIC 4)
CPU address A maps to image offset set*$8000 + (A - $8000).
usage: python3 build_card.py out.bin [n|b]
  n = graphics keyboard (editors 901447-24 auto, 901447-29), default
  b = business keyboard (editors 901474-01, 901474-02) + attr/bkey.asm: key repeat,
      REPEAT = character set, SHIFT+REPEAT = text/graphics, CHR$(8)/CHR$(9) lock/unlock"""
import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys, os, hashlib

R = _os.path.join(ROOT, 'roms')
HERE = os.path.dirname(os.path.abspath(__file__))


def rd(name, size=None):
    b = open(os.path.join(R, name) if not os.path.isabs(name) else name, 'rb').read()
    if size is not None:
        assert len(b) == size, (name, len(b), size)
    return b


KB = sys.argv[2] if len(sys.argv) > 2 else 'n'
assert KB in ('n', 'b')
img = bytearray(b'\xff' * 0x10000)


def put(set_, addr, data):
    off = set_ * 0x8000 + (addr - 0x8000)
    assert 0xA000 <= addr and addr + len(data) <= 0x10000
    assert not (addr < 0xE900 and addr + len(data) > 0xE800), 'overlaps I/O page'
    img[off:off + len(data)] = data


boot = open(os.path.join(HERE, 'boot.bin'), 'rb').read()
BOOT = 0xEFC0


# ---- editor attributes (attr/): code + editor patches, per set
def attr(set_):
    lbl = {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16)
           for l in open(ROOT + '/attr/attr%d.lbl' % set_) if '$' in l}
    return lbl, open(ROOT + '/attr/attr%d.bin' % set_, 'rb').read()
def edpatch(ed, sites, lbl):
    """sites: (addr, expected bytes, label, kind) kind J=JMP, S=JSR; rest of the expected bytes -> NOP"""
    for a, want, name, kind in sites:
        o = a - 0xE000
        assert bytes(ed[o:o + len(want)]) == bytes(want), '%04X %s' % (a, bytes(ed[o:o+len(want)]).hex())
        t = lbl[name]
        new = [0x4C if kind == 'J' else 0x20, t & 0xFF, t >> 8]
        if name != 'chrout':
            new += [0xEA] * (len(want) - 3)
        ed[o:o + len(new)] = bytes(new)
def edsites(base):   # addresses differ between the editors, the code is the same
    b = base
    return [(b['chrout'], [0x48, 0x85, 0xD9], 'chrout', 'J'),
            (b['pstore'], [0x20, b['store'] & 0xFF, b['store'] >> 8], 'pstore', 'S'),
            (b['del'], [0xC8, 0xB1, 0xC4, 0x88, 0x91, 0xC4, 0xC8, 0xC4, 0xD5, 0xD0, 0xF5], 'del', 'S'),
            (b['ins'], [0xA4, 0xD5, 0x88, 0xB1, 0xC4, 0xC8, 0x91, 0xC4, 0x88, 0xC4, 0xC6, 0xD0, 0xF5, 0xA9, 0x20, 0x91, 0xC4], 'ins', 'S'),
            (b['scroll'], [0xA0, 0x00, 0x84, 0xC4], 'scroll', 'J'),
            (b['cp40'], [0xB1, 0xC4, 0x91, 0xC7, 0x88, 0x10, 0xF9], 'cp40', 'S'),
            (b['clr40'], [0xA0, 0x27, 0xA9, 0x20, 0x91, 0xC4, 0x88, 0x10, 0xFB], 'clr40', 'S'),
            (b['cls'], [0xA9, 0x20, 0x9D, 0x00, 0x80, 0x9D, 0x00, 0x81, 0x9D, 0x00, 0x82, 0x9D, 0x00, 0x83, 0xCA, 0xD0, 0xF1], 'cls', 'S')]
def rptpatch(ed, a, name, br=0x1C):
    """key repeat: CMP $97:BEQ out -> JMP rpt:NOP"""
    t = [int(l.split('$')[1].split()[0], 16) for l in open(ROOT + '/attr/%s.lbl' % name) if l.split('=')[0].strip() == 'rpt'][0]
    o = a - 0xE000
    assert bytes(ed[o:o + 4]) == bytes([0xC5, 0x97, 0xF0, br]), '%04X' % a
    ed[o:o + 4] = bytes([0x4C, t & 0xFF, t >> 8, 0xEA])
def blbl(set_):
    return {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16)
            for l in open(ROOT + '/attr/bkey%d.lbl' % set_) if '$' in l}
def bpatch(ed, bl, at_key, at_init, at_chr, want_key, al):
    """business editor: key scan end -> bkey, editor init -> binit, CHROUT -> bchr (then attr chrout)"""
    o = at_key - 0xE000
    assert bytes(ed[o:o + len(want_key)]) == bytes(want_key), 'bkey %04X' % at_key
    ed[o:o + len(want_key)] = bytes(jmp(bl['bkey']) + [0xEA] * (len(want_key) - 3))
    o = at_init - 0xE000
    assert bytes(ed[o:o + 5]) == bytes([0xA9, 0x0E, 0x8D, 0x4C, 0xE8]), 'binit %04X' % at_init
    ed[o:o + 5] = bytes(jsr(bl['binit']) + [0xEA, 0xEA])
    o = at_chr - 0xE000
    assert bytes(ed[o:o + 3]) == bytes(jmp(al['chrout'])), 'bchr %04X' % at_chr
    ed[o:o + 3] = bytes(jmp(bl['bchr']))
ED4 = dict(chrout=0xE202, pstore=0xE182, store=0xE606, **{'del': 0xE23F}, ins=0xE2D5, scroll=0xE369, cp40=0xE414, clr40=0xE430, cls=0xE068)
ED2 = dict(chrout=0xE3D8, pstore=0xE35A, store=0xE6EA, **{'del': 0xE415}, ins=0xE4AB, scroll=0xE540, cp40=0xE5ED, clr40=0xE609, cls=0xE246)


def dlbl(set_):
    return {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16)
            for l in open(ROOT + '/disk/disk%d.lbl' % set_) if '$' in l}
def wlbl(set_):
    return {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16)
            for l in open(ROOT + '/wedge/wedge%d.lbl' % set_) if '$' in l}
def dpatch(img, base, a, want, new):
    o = a - base
    assert bytes(img[o:o + len(want)]) == bytes(want), 'disk patch %04X: %s' % (a, bytes(img[o:o + len(want)]).hex())
    img[o:o + len(new)] = bytes(new)
def jsr(a): return [0x20, a & 0xFF, a >> 8]
def jmp(a): return [0x4C, a & 0xFF, a >> 8]
def kpatch(k, d, at_def, at_end, at_set, endchk):   # kernal LOAD/SAVE/VERIFY parameters
    dpatch(k, 0xF000, at_def, [0xE8, 0x86, 0xD4], jsr(d['kdef']))
    dpatch(k, 0xF000, at_end, jsr(endchk), jsr(d['kend']))
    dpatch(k, 0xF000, at_set, [0x86, 0xD4] + jsr(endchk), jsr(d['kset']) + [0xEA, 0xEA])

# ---- set 0: BASIC 2 + Basic Expand ----
exp12 = rd('BASIC2expand-12k-auto.bin', 0x3000)       # $B000 Expand (+stub $BFF8), $C000 BASIC 2
assert exp12[0x1000:] == rd('basic-2.901465-01-02.bin', 0x2000)
# graphics BASIC for BASIC 2 (324993 relocated, ext2/): hooks patched into BASIC 2
x2 = {l.split('=')[0].strip(): int(l.split('$')[1].split()[0], 16)
      for l in open(ROOT + '/ext2/ext2.lbl') if '$' in l}
a2 = bytearray(rd(ROOT + '/ext2/lre-a000-b2.bin', 0x1000))
_al, _ab = attr(0)                                    # file starts at 'scroll' ($A10A), main part at 'chrout'
for a0, a1, free in ((_al['scroll'], _al['scrend'], False), (_al['chrout'], _al['attrend'], True)):
    if free:
        assert all(b in (0xAA, 0xFF) for b in a2[a0 - 0xA000:a1 - 0xA000]), 'attr overlaps at %04X' % a0
    a2[a0 - 0xA000:a1 - 0xA000] = _ab[a0 - _al['scroll']:a1 - _al['scroll']]
if KB == 'n':                                         # key repeat at $AE90 (business: in bkey, see below)
    _r0 = open(ROOT + '/attr/rpt0.bin', 'rb').read()
    assert all(b in (0xAA, 0xFF) for b in a2[0xAE90 - 0xA000:0xAE90 - 0xA000 + len(_r0)]), 'key repeat overlaps'
    a2[0xAE90 - 0xA000:0xAE90 - 0xA000 + len(_r0)] = _r0
put(0, 0xA000, bytes(a2))
e12 = bytearray(exp12)
def p2(a, want, new):                                 # patch BASIC 2 ($C000-$DFFF in exp12 at +$1000)
    o = a - 0xB000
    assert e12[o:o + len(want)] == bytes(want), '%04X' % a
    e12[o:o + len(new)] = bytes(new)
xh, ch2 = x2['xhook'], x2['crhook']
p2(0xC3A5, [0x20, 0x95, 0xC4], [0x20, ch2 & 0xFF, ch2 >> 8])   # main loop: tokenize
p2(0xC3AE, [0x20, 0x95, 0xC4], [0x20, ch2 & 0xFF, ch2 >> 8])
p2(0xC6FA, [0x20, 0x00, 0xC7], [0x20, xh & 0xFF, xh >> 8])     # EXECST: execute statement
p2(0xC850, [0x4C, 0x00, 0xC7], [0x4C, xh & 0xFF, xh >> 8])     # IF ... THEN statement
d0 = dlbl(0); db0 = open(ROOT + '/disk/disk0.bin', 'rb').read()
assert all(b == 0 for b in e12[0xBC00 - 0xB000:0xBC00 - 0xB000 + len(db0)]), 'disk0: space not free'
e12[0xBC00 - 0xB000:0xBC00 - 0xB000 + len(db0)] = db0
w0 = wlbl(0); wb0 = open(ROOT + '/wedge/wedge0.bin', 'rb').read()   # DOS wedge short commands (wedge/)
assert w0['partb'] == 0xBA12 and len(wb0) == w0['partaend'] - 0xBA12
assert all(b == 0 for b in e12[0xBA12 - 0xB000:0xBA12 - 0xB000 + len(wb0)]), 'wedge0: space not free'
e12[0xBA12 - 0xB000:0xBA12 - 0xB000 + len(wb0)] = wb0
p2(0xC392, jsr(0xC46F), jsr(w0['wedge']))             # main loop: INLIN through the wedge
for a in (0xB83F, 0xB863):                            # Basic Expand DSTATUS, DCOMMAND: unit 8 -> default
    dpatch(e12, 0xB000, a, [0xA9, 0x08, 0x85, 0xD4], jsr(d0['beunit']) + [0xEA])
dpatch(e12, 0xB000, 0xB9F2, [0xA9, 0x08, 0x85, 0xD4, 0x60], jmp(d0['bename']) + [0xEA, 0xEA])  # name parser: ",n"
o = e12.find(b'APPEN\xc4'); assert o == 0xB343 - 0xB000, hex(o)  # Basic Expand keyword APPEND -> MERGE
e = e12.index(0, o)
tail = bytes(e12[o + 6:e])
e12[o:e + 1] = b'MERG\xc5' + tail + b'\x00\x00'
if KB == 'b':                                         # business extras (attr/bkey.asm) in free Basic Expand space
    bk0 = open(ROOT + '/attr/bkey0.bin', 'rb').read(); bl0 = blbl(0)
    assert all(b == 0 for b in e12[0xBE00 - 0xB000:0xBE00 - 0xB000 + len(bk0)]), 'bkey0: space not free'
    e12[0xBE00 - 0xB000:0xBE00 - 0xB000 + len(bk0)] = bk0
put(0, 0xB000, bytes(e12))
if KB == 'n':
    ed2 = bytearray(rd('edit-2-n-auto.bin', 0x800))   # JMP $BFF8 after power-on message
    i = ed2.find(bytes([0x4C, 0xF8, 0xBF])); assert i > 0 and ed2.count(bytes([0x4C, 0xF8, 0xBF])) == 1
else:
    ed2 = bytearray(rd('edit-2-b.901474-01.bin', 0x800))
    assert hashlib.md5(ed2).hexdigest() == '7f87889ca7ee2537f0c1993d35d0fb18', 'edit-2-b: not the original 901474-01'
    i = 0x1B4; assert ed2[i:i + 3] == bytes([0x4C, 0x89, 0xC3])   # JMP READY after power-on message
ed2[i + 1:i + 3] = bytes([x2['coldhook'] & 0xFF, x2['coldhook'] >> 8])   # -> Basic Expand + graphics BASIC
edpatch(ed2, edsites(ED2), attr(0)[0])
if KB == 'n':
    rptpatch(ed2, 0xE6C4, 'rpt0')
else:
    bpatch(ed2, bl0, 0xE6B6, 0xE220, ED2['chrout'], [0xC5, 0x97, 0xF0, 0x2A], attr(0)[0])
put(0, 0xE000, bytes(ed2))
k2 = bytearray(rd('kernal-2.901465-03.bin', 0x1000))
assert k2[0xFFC:0xFFE] == bytes([0xD1, 0xFC])
k2[0xFFC:0xFFE] = bytes([BOOT & 0xFF, BOOT >> 8])
kpatch(k2, d0, 0xF446, 0xF44F, 0xF455, 0xF50E)
dpatch(k2, 0xF000, 0xF33D, jsr(0xF466), jsr(w0['lchk']))   # IEEE LOAD: file not found (wedge/wedge.asm)
put(0, 0xF000, k2)

# ---- set 1: BASIC 4 ----
lre_a = ROOT + '/basic/lre-a000.bin'
if os.path.exists(lre_a):
    a1 = bytearray(open(lre_a, 'rb').read())        # patched 324993 (needs driver at $E900)
    w1 = wlbl(1); wb1 = open(ROOT + '/wedge/wedge1.bin', 'rb').read()   # DOS wedge part B at $AD59
    _wb = wb1[:w1['partbend'] - w1['partb']]
    assert w1['partb'] == 0xAD59 and all(b in (0xAA, 0xFF) for b in a1[0xAD59 - 0xA000:0xAD59 - 0xA000 + len(_wb)]), 'wedge1 B: space not free'
    a1[0xAD59 - 0xA000:0xAD59 - 0xA000 + len(_wb)] = _wb
    put(1, 0xA000, bytes(a1))
b4 = bytearray(rd('basic-4.901465-23-20-21.bin', 0x3000))
ch = [int(l.split('$')[1].split()[0], 16) for l in open(ROOT + '/basic/lre_a000.lbl') if l.split('=')[0].strip() == 'coldhook'][0]
assert b4[0xD448 - 0xB000:0xD44B - 0xB000] == bytes([0x4C, 0xFF, 0xB3])
b4[0xD448 - 0xB000:0xD44B - 0xB000] = bytes([0x4C, ch & 0xFF, ch >> 8])   # cold start -> graphics BASIC on
d1 = dlbl(1)
dpatch(b4, 0xB000, 0xDC80, [0xA2, 0x08, 0x86, 0xD4], jsr(d1['b4def']) + [0xEA])   # disk parser start
dpatch(b4, 0xB000, 0xDD03, jmp(0xDE23), jmp(d1['b4end']))                        # disk parser end
dpatch(b4, 0xB000, 0xD9AF, [0xA9, 0x08, 0x85, 0xD4], jsr(d1['dsu']) + [0xEA])     # DS$
w1 = wlbl(1); wb1 = open(ROOT + '/wedge/wedge1.bin', 'rb').read()   # DOS wedge: part A $DEC2 here, part B $AD59 below
_wa = wb1[w1['parta'] - w1['partb']:w1['partaend'] - w1['partb']]
assert w1['parta'] == 0xDEC2 and all(b == 0xAA for b in b4[0xDEC2 - 0xB000:0xDEC2 - 0xB000 + len(_wa)]), 'wedge1 A: space not free'
b4[0xDEC2 - 0xB000:0xDEC2 - 0xB000 + len(_wa)] = _wa
dpatch(b4, 0xB000, 0xB406, jsr(0xB4E2), jsr(w1['wedge']))                        # main loop: INLIN through the wedge
put(1, 0xB000, bytes(b4))
ed4 = bytearray(rd('edit-4-n.901447-29.bin' if KB == 'n' else 'edit-4-b-noCRTC.901474-02.bin', 0x800))
if KB == 'b':
    assert hashlib.md5(ed4).hexdigest() == 'a09d11163a708b8dea90f1c5df33dca0', 'edit-4-b: not the original 901474-02'
al1, ab1 = attr(1)
o = al1['chrout'] - 0xE000
assert all(b == 0xAA for b in ed4[o:o + len(ab1)]), 'attr code: editor space not free'
ed4[o:o + len(ab1)] = ab1
edpatch(ed4, edsites(ED4), al1)
if KB == 'n':
    r1 = open(ROOT + '/attr/rpt1.bin', 'rb').read()
    o = 0xE50E - 0xE000
    assert all(b == 0xAA for b in ed4[o:o + len(r1)]), 'key repeat: editor space not free'
    ed4[o:o + len(r1)] = r1
    rptpatch(ed4, 0xE4EB, 'rpt1')
else:                                                 # business extras instead of the REPEAT-key logic
    bl1 = blbl(1)
    bpatch(ed4, bl1, 0xE4F7, 0xE042, ED4['chrout'], [0xA5, 0xA6, 0xC5, 0x97, 0xD0, 0x16], al1)
put(1, 0xE000, bytes(ed4))
k4 = bytearray(rd('kernal-4.901465-22.bin', 0x1000))
assert k4[0xFFC:0xFFE] == bytes([0x16, 0xFD])
k4[0xFFC:0xFFE] = bytes([BOOT & 0xFF, BOOT >> 8])
if KB == 'b':
    bk1 = open(ROOT + '/attr/bkey1.bin', 'rb').read()
    assert all(b == 0xAA for b in k4[0xFE80 - 0xF000:0xFE80 - 0xF000 + len(bk1)]), 'bkey1: space not free'
    k4[0xFE80 - 0xF000:0xFE80 - 0xF000 + len(bk1)] = bk1
db1 = open(ROOT + '/disk/disk1.bin', 'rb').read()
assert all(b == 0xAA for b in k4[0xFD60 - 0xF000:0xFD60 - 0xF000 + len(db1)]), 'disk1: space not free'
k4[0xFD60 - 0xF000:0xFD60 - 0xF000 + len(db1)] = db1
kpatch(k4, d1, 0xF485, 0xF48E, 0xF494, 0xF54D)
put(1, 0xF000, k4)

# ---- both sets: LRE GDP driver at $E900 (must end before BOOT) ----
drv = open(ROOT + '/driver/lredrv-e900.bin', 'rb').read()
assert 0xE900 + len(drv) <= BOOT, 'driver overlaps BOOT'
for s in (0, 1):
    put(s, 0xE900, drv)

# ---- both sets: BOOT (identical) ----
for s in (0, 1):
    put(s, BOOT, boot)

open(sys.argv[1], 'wb').write(img)
print('written', sys.argv[1], 'BOOT at $%04X (%d bytes)' % (BOOT, len(boot)))
