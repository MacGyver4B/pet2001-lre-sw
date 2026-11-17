; PET 2001 LRE - editor attributes (font bank per character), C64 colour codes select bank 0-15
; assembled per ROM set:  acme -DSET=0|1 ...
; attribute RAM $8800-$8BE7 = screen + $0800, only reachable in text mode (GFLAG = 0)
!to "attr.bin",plain
GFLAG   = $03bf
CURATTR = $03bd         ; current bank for printed characters (BOOT clears it)
atmp    = $03bc         ; temp for attron/attroff
LRE_ON  = $8f80         ; bit1 ATTREN
SCRPTR  = $c4           ; $c4/$c5 current line,   $c7/$c8 second pointer
SCRNDX  = $c6
SWRPFL  = $d5           ; last column of the logical line
SQUOFL  = $cd           ; quote mode
CHICNT  = $dc           ; insert count
BOTWIN  = $e1

!if SET = 1 {           ; BASIC 4 editor 901447-29
        *= $e67e
CHRCONT = $e207         ; CHROUT after PHA:STA $D9:TXA:PHA
SCRCONT = $e36d         ; scroll up after LDY #0:STY $C4
STORE   = $e606         ; LDY SCRNDX:STA (SCRPTR),Y
} else {                ; BASIC 2 editor 901447-24 (auto)
        *= $ad60
CHRCONT = $e3dd
SCRCONT = $e544
STORE   = $e6ea         ; waits for retrace, then LDY SCRNDX:STA (SCRPTR),Y
}

; ---- CHROUT entry: C64 colour codes outside quote/insert mode set the bank, print nothing
chrout  stx $d9                 ; (HOLDCH is overwritten by the original right away)
        ldx #15
-       cmp codes,x
        beq +
        dex
        bpl -
chr0    ldx $d9
        pha                     ; original CHROUT start
        sta $d9
        txa
        pha
        jmp CHRCONT
+       lda SQUOFL
        ora CHICNT
        php
        lda codes,x
        plp
        bne chr0
        stx CURATTR
        ldx $d9
        rts
codes   !byte $90,$05,$1c,$9f,$9c,$1e,$1f,$9e,$81,$95,$96,$97,$98,$99,$9a,$9b

; ---- switch ($c4)/($c7) to attribute RAM and back (IRQ off meanwhile: the cursor blink uses ($c4))
attron  php
        sei
        pla
        sta atmp
        lda SCRPTR+1
        ora #$08
        sta SCRPTR+1
        rts
attroff lda SCRPTR+1
        and #$f7
        sta SCRPTR+1
        lda atmp
        pha
        plp
        rts

; ---- print a character: screen as before + current bank into the attribute RAM
pstore  jsr STORE
        pha
        lda GFLAG
        bne +
        jsr attron
        lda CURATTR
        sta (SCRPTR),y
        jsr attroff
+       pla
        rts

; ---- DEL: shift left (Y = cursor-1 on entry, ends with Y = SWRPFL like the original)
del     tya
        pha
        jsr dloop
        pla
        ldx GFLAG
        bne +
        tay
        jsr attron
        jsr dloop
        lda #0     
        sta (SCRPTR),y
        jsr attroff
+       rts                     ; caller: LDA #$20:STA (SCRPTR),Y
dloop   iny
        lda (SCRPTR),y
        dey
        sta (SCRPTR),y
        iny
        cpy SWRPFL
        bne dloop
        rts

; ---- INST: shift right from the end to the cursor, space (current bank) at the cursor
ins     jsr iloop
        lda #$20
        sta (SCRPTR),y
        ldx GFLAG
        bne +
        jsr attron
        jsr iloop
        lda #0     
        sta (SCRPTR),y
        jsr attroff
        lda #$20
+       rts
iloop   ldy SWRPFL
-       dey
        lda (SCRPTR),y
        iny
        sta (SCRPTR),y
        dey
        cpy SCRNDX
        bne -
        rts

!if SET = 0 { mainend = * : !warn "main end ", * : *= $a10a }     ; BASIC 2 set: scroll in the free rest of the old BASIC 4 dispatcher
; ---- scroll up (1 or 2 lines): attribute RAM first, then the original routine
scroll  lda GFLAG
        bne ++
        ldy #0
        sty SCRPTR
        lda #$88
        sta $c8
        sta SCRPTR+1
        lda #$28
        bit BOTWIN
        bmi +
        lda #$50
+       sta $c7
        php
        sei
-       lda ($c7),y
        sta (SCRPTR),y
        iny
        bne -
        inc $c8
        inc SCRPTR+1
        lda #$8c
        cmp $c8
        bne -
        lda #$e8
        sta SCRPTR
        dec SCRPTR+1
        lda #0     
-       dec SCRPTR
        dec $c7
        sta (SCRPTR),y
        bne -
        plp
++      ldy #0
        sty SCRPTR
        jmp SCRCONT

!if SET = 0 { scrend = * : !warn "scroll end ", * : !if * > $a151 { !error "scroll too long" } : *= mainend }
; ---- insert line: copy one line ($c4) -> ($c7), Y = 39 on entry
cp40    jsr cloop
        lda GFLAG
        bne +
        jsr attron
        lda $c8                 ; destination pointer too
        ora #$08
        sta $c8
        jsr cloop
        lda $c8
        and #$f7
        sta $c8
        jsr attroff
+       rts
cloop   ldy #39
-       lda (SCRPTR),y
        sta ($c7),y
        dey
        bpl -
        rts

; ---- insert line: clear the new line ($c4)
clr40   lda #$20
        jsr floop
        lda GFLAG
        bne +
        jsr attron
        lda #0     
        jsr floop
        jsr attroff
+       rts
floop   ldy #39
-       sta (SCRPTR),y
        dey
        bpl -
        rts

; ---- clear screen: X = 0 on entry and exit, A = $20
cls     lda #$20
-       sta $8000,x
        sta $8100,x
        sta $8200,x
        sta $8300,x
        dex
        bne -
        lda GFLAG
        bne +
-       sta $8800,x
        sta $8900,x
        sta $8a00,x
        sta $8b00,x
        dex
        bne -
        lda #$02                ; text mode, attributes on
        sta LRE_ON
+       lda #$20
        rts


attrend = *
!warn "attr end ", *
