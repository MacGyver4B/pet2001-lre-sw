; PET 2001 LRE - BOOT (identical in both ROM sets)
; any key held at reset (also SHIFT LOCK) -> set 1 (BASIC 4), else set 0 (BASIC 2)
!to "boot.bin",plain
*=$efc0

PIA1_PA  = $e810
PIA1_CRA = $e811
PIA1_PB  = $e812
PIA1_CRB = $e813
SETREG   = $ff00
GFLAG    = $03bf        ; LRE driver: 0 = text shown, 1 = graphics shown
CURATTR  = $03bd        ; editor: bank for printed characters

boot    sei
        cld
        ldx #$ff
        txs
        inx
        stx GFLAG           ; /RES turned graphics off: driver flag = text
        stx CURATTR         ; editor attributes: bank 0
        stx PIA1_CRA        ; CRA: select DDRA
        lda #$0f
        sta PIA1_PA         ; PA0-3 output (row to 74145)
        lda #$04
        sta PIA1_CRA        ; CRA: port A
        sta PIA1_CRB        ; CRB: port B (DDRB = input after reset)
        ldy #9
        ldx #0              ; set 0 = BASIC 2
-       sty PIA1_PA
        lda PIA1_PB         ; 0 bit = key down
        cmp #$ff
        bne key
        dey
        bpl -
        bmi go
key     inx                 ; set 1 = BASIC 4
go      stx SETREG          ; D0 -> EPROM A15, we keep running here
        lda rsthi,x
        pha
        lda rstlo,x
        pha
        rts                 ; -> original kernal reset

rstlo   !byte <($fcd1-1), <($fd16-1)   ; kernal 2 (901465-03), kernal 4 (901465-22)
rsthi   !byte >($fcd1-1), >($fd16-1)
bootend
!if * > $f000 { !error "BOOT too long" }
