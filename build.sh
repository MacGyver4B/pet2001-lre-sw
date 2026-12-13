#!/bin/sh
# Rebuild dist/lre-card.bin (graphics keyboard) and dist/lre-card-b.bin (business keyboard) (needs acme and python3 with py65)
set -e
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/driver" && acme build_lre.asm
cd "$ROOT/basic"  && acme -l lre_a000.lbl lre_a000.asm
cd "$ROOT/disk"   && for s in 0 1; do acme -DSET=$s -o disk$s.bin -l disk$s.lbl disk.asm; done
cd "$ROOT/wedge"  && for s in 0 1; do acme -DSET=$s -o wedge$s.bin -l wedge$s.lbl wedge.asm; done
cd "$ROOT/ext2"   && acme -DDINIT=$(awk '$1=="dinit"{print $3}' "$ROOT/disk/disk0.lbl") -DBDRIVE=$(awk '$1=="b_drive"{print $3}' "$ROOT/basic/lre_a000.lbl") -l ext2.lbl ext2.asm && python3 b2ext.py lre-a000-b2.bin
cd "$ROOT/attr"   && for s in 0 1; do acme -DSET=$s -o attr$s.bin -l attr$s.lbl attr.asm; acme -DSET=$s -o rpt$s.bin -l rpt$s.lbl rpt.asm; done; for s in 0 1; do acme -DSET=$s -DATTRCHR=$(awk '$1=="chrout"{print $3}' attr$s.lbl) -o bkey$s.bin -l bkey$s.lbl bkey.asm; done
cd "$ROOT/rom"    && acme boot.asm && python3 build_card.py "$ROOT/dist/lre-card.bin" n && python3 build_card.py "$ROOT/dist/lre-card-b.bin" b
python3 -c "import zlib,sys;[print('%s CRC32 %08X'%(f.split('/')[-1],zlib.crc32(open(f,'rb').read()))) for f in sys.argv[1:]]" "$ROOT/dist/lre-card.bin" "$ROOT/dist/lre-card-b.bin"
