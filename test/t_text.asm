!to "t_text.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
        sei
        ldx #0                   ; screen codes, bit 7 set for half of them
-       txa : and #$bf : sta $8000,x : sta $8100,x : sta $8200,x : sta $8300,x
        inx : bne -
        lda #$00 : sta $fb : lda #$88 : sta $fc   ; attribute plane at $8800
        ldx #0                   ; row
--      txa : and #3             ; bank = row & 3
        ldy #39
-       sta ($fb),y
        dey : bpl -
        clc : lda $fb : adc #40 : sta $fb : bcc + : inc $fc
+       inx : cpx #25 : bne --
        lda #$02 : sta $8f80     ; ATTREN on, text mode
wrel    ldx #9                   ; first wait until RETURN from RUN is released
wrl     stx $e810 : lda $e812 : cmp #$ff : bne wrel
        dex : bpl wrl
wkey    ldx #9                   ; wait for any key (PIA1 scan, IRQ off)
wrow    stx $e810 : lda $e812 : cmp #$ff : bne got
        dex : bpl wrow : bmi wkey
got     lda #$00 : sta $8f80     ; ATTREN off
        lda #147 : jsr $ffd2     ; clear screen
        cli : rts
