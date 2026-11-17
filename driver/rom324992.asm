; complete HRE ROM 324992-02 ($9000-$9FFF): loader + driver image for $8800
!to "rebuild-324992.bin",plain
DRV = $8800
*= $9000
        jmp start               ; 9000
copy    lda #>drvimg            ; 9003  copy 8 pages $9100 -> DRV, verify
        ldx #>DRV
        ldy #0
        sty $60
        sta $61
        sty $62
        stx $63
        ldx #8
-       lda ($60),y
        sta ($62),y
        cmp ($62),y
        bne fail
        iny
        bne -
        inc $61
        inc $63
        dex
        bne -
        rts                     ; C=1: ok
fail    clc
        rts
start   jsr copy                ; 9028
        jmp $a000               ; HRE BASIC extension 324993
        !fill $90c0-*, $ff
        !text "(C) 1984 COMMODORE ELECTRONICS LTD  324992-02"
        !fill $90ff-*, $ff
        !byte $a1               ; 90ff checksum byte
drvimg
!pseudopc DRV {
!src "hredrv.asm"
}
        !fill $a000-*, $ff
