; PET 2001 LRE - business keyboard extras (lre-card-b.bin only)
;   key repeat without a second key (same as the graphics sets)
;   REPEAT          toggles the character set (upper/lower <-> upper/graphics)
;   SHIFT+REPEAT    toggles the LRE display (text <-> 320x200 graphics)
;   CHR$(8) locks both toggles, CHR$(9) unlocks them (like SHIFT+C= on the C64)
; acme -DSET=0|1 -DATTRCHR=<attr chrout> -o bkey$SET.bin -l bkey$SET.lbl bkey.asm
!to "bkey.bin",plain
LOCK    = $03ba         ; bit7: toggles locked
RPTOLD  = $03b9         ; set 1: REPEAT state of the last scan
RPTCNT  = $03bb
GFLAG   = $03bf         ; driver: 0 = text shown, 1 = graphics shown
LRE_ON  = $8f80         ; text mode:     write -> graphics on (bit1: keep ATTREN)
LRE_OFF = $9f80         ; graphics mode: write 1 -> graphics off
PCR     = $e84c         ; VIA PCR, bit1 = character set
LSTKEY  = $97
SHFLAG  = $98           ; bit0: SHIFT found by this scan
KBCODE  = $a6
KEYCNT  = $9e
SQUOFL  = $cd
CHICNT  = $dc
DELAY   = 25            ; IRQs until the first repeat
RATE    = 4
!if SET = 1 {           ; editor 901474-02, code in the free end of kernal 4
        *= $fe80
NEWKEY  = $e513         ; STA LSTKEY:TAX:BMI ...
PUTKEY  = $e518         ; LDA table,X ...
OUT     = $e546
RPTFLG  = $03f8         ; editor: 3 = REPEAT found by this scan
} else {                ; editor 901474-01, code in free Basic Expand space
        *= $be00
NEWKEY  = $e6ba
PUTKEY  = $e6bf
OUT     = $e6e4
RPTKEY  = 18            ; key number of REPEAT (table code $FF: no character)
}

; ---- editor init: replaces LDA #$0E:STA PCR (A = $0E on return)
binit   lda #0
        sta LOCK
        sta RPTOLD
        lda #$0e
        sta PCR
        rts

; ---- CHROUT entry: CHR$(8)/CHR$(9) outside quote/insert mode, everything else to the attribute code
bchr    cmp #$08
        beq +
        cmp #$09
        bne ++
+       ldx SQUOFL
        bne ++
        ldx CHICNT
        bne ++
        pha
        lsr                     ; 8: C=0 lock, 9: C=1 unlock
        lda #$80
        bcc +
        lda #0
+       sta LOCK
        pla
        rts
++      jmp ATTRCHR

; ---- key scan done
!if SET = 1 {
bkey    lda RPTFLG              ; replaces LDA KBCODE:CMP LSTKEY:BNE
        cmp RPTOLD
        beq +
        sta RPTOLD
        tax
        beq +                   ; released
        jsr toggle              ; pressed
+       lda KBCODE
} else {
bkey                            ; replaces CMP LSTKEY:BEQ (A = KBCODE)
}
        cmp LSTKEY
        beq same
        ldx #DELAY
        stx RPTCNT
!if SET = 0 {
        cmp #RPTKEY
        bne +
        jsr toggle
        lda #RPTKEY
+
}
        jmp NEWKEY
same    tax
        bmi out                 ; no key held
        ldy KEYCNT
        bne out                 ; only when the buffer is empty
        dec RPTCNT
        bne out
        ldy #RATE
        sty RPTCNT
        jmp PUTKEY
out     jmp OUT

; ---- REPEAT pressed (runs in the IRQ; driver commands run with SEI)
toggle  bit LOCK
        bmi ++
        lda SHFLAG
        lsr
        bcs +
        lda PCR                 ; REPEAT: character set
        eor #$02
        sta PCR
        rts
+       lda GFLAG               ; SHIFT+REPEAT: text <-> graphics (as TEXT/GRAPHIC, without CHR$(14)/(142))
        bne +
        lda #$03
        sta LRE_ON
        lda #$01
        sta GFLAG
        rts
+       lda #$01
        sta LRE_OFF
        lda #$00
        sta GFLAG
++      rts
bkeyend
!warn "bkey end ", *
