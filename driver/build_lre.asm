; LRE driver at $E900 (card ROM, behind the I/O mirror). Must end before BOOT at $EF80.
!to "lredrv-e900.bin",plain
*= $E900
!src "lredrv.asm"
!warn "end ", *
